open Async_kernel
module R = Openapi_async.Make (Gcloud_runtime.Api)

module Io = struct
  include R.Io

  (* Deferreds cannot be cancelled. *)
  let protect x = x

  (* Callers share the refresh in flight. *)
  type mutex = unit

  let mutex () = ()
  let with_lock () f = f ()
end

module Auth = Gcloud_auth.Make (Io)

let result f =
  Deferred.map (Monitor.try_with ~extract_exn:true f) ~f:(function
    | Ok v -> Ok v
    | Error (Openapi_runner.Error e) -> Error e
    | Error e -> raise e)

let http ?timeout ?log ?user_agent ?(now = R.now) () =
  Auth.make_http ~now ~run:(fun ~timeout:t ~retry op ->
      let timeout = match t with Some _ -> t | None -> timeout in
      result (fun () ->
          R.run ?timeout ~retry ?log ?user_agent
            ~auth:(Openapi_runner.Headers []) op))

module Client = struct
  type credentials =
    | Static of Gcloud_runtime.auth
    | Provider of Auth.credentials

  type t = {
    runner : R.Client.t;
    session : R.Client.t;
        (* Media exchanges: the same credentials, no base URL (a session
           URI is absolute). *)
    credentials : credentials;
    quota_project : string option;
    project : string option;
    location : string option;
    universe_domain : string;
    allow_http : bool;
  }

  (* The runner's client, with static credentials or a provider, and the
     session one. *)
  let runners ?base_url ?timeout ?retry ?log ?user_agent ?cache ?credentials
      auth =
    let runner =
      R.Client.make ?base_url ?timeout ?retry ?log ?user_agent ?cache
        ?credentials auth
    in
    let session =
      match base_url with
      | None -> runner
      | Some _ ->
          R.Client.of_config ?credentials
            { (R.Client.config runner) with base_url = None }
    in
    (runner, session)

  let make ?base_url ?timeout ?retry ?log ?user_agent ?cache ?quota_project
      ?project ?location ?universe_domain ?(allow_http = false) auth =
    let runner, session =
      runners ?base_url ?timeout ?retry ?log ?user_agent ?cache
        (Gcloud_runtime.runner_auth ?quota_project auth)
    in
    {
      allow_http;
      runner;
      session;
      credentials = Static auth;
      quota_project;
      project;
      location;
      universe_domain =
        Gcloud_runtime.Endpoint.check_universe
          (match universe_domain with
          | Some u -> u
          | None -> (
              match Sys.getenv_opt "GOOGLE_CLOUD_UNIVERSE_DOMAIN" with
              | Some u when u <> "" -> u
              | _ -> Gcloud_runtime.Endpoint.default_universe));
    }

  let of_credentials ?base_url ?timeout ?retry ?log ?user_agent ?cache ?project
      ?location ?(allow_http = false) c =
    let runner, session =
      match Auth.fixed_headers c with
      | Some h ->
          (* Never renewed: no provider, so that a 401 is final. *)
          runners ?base_url ?timeout ?retry ?log ?user_agent ?cache
            (Openapi_runner.Headers h)
      | None ->
          runners ?base_url ?timeout ?retry ?log ?user_agent ?cache
            ~credentials:(Auth.credentials_provider c)
            (Openapi_runner.Headers [])
    in
    {
      allow_http;
      runner;
      session;
      credentials = Provider c;
      quota_project = None;
      project;
      location;
      universe_domain = Auth.universe_domain c;
    }

  let default ?base_url ?timeout ?retry ?log ?user_agent ?cache ?allow_http
      ?trust_urls ?universe_domain ?scopes ?quota_project ?project ?location
      ?signer_of_pem ?subject () =
    Deferred.map
      (Auth.default (http ?log ?user_agent ()) ?trust_urls ?universe_domain
         ?scopes ?quota_project ?signer_of_pem ?subject ())
      ~f:(function
        | Ok c ->
            of_credentials ?base_url ?timeout ?retry ?log ?user_agent ?cache
              ?project ?location ?allow_http c
        | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.Auth e)))

  let credentials c =
    match c.credentials with Provider p -> Some p | Static _ -> None

  (* The explicit project, the credentials' (environment, key file, gcloud's
     configuration, metadata server: Gcloud_auth), else the quota
     project. *)
  let project c =
    match (c.project, c.credentials) with
    | Some p, _ -> Deferred.return (Some p)
    | None, Provider cr ->
        Deferred.map (Auth.project_id cr) ~f:(function
          | Some p -> Some p
          | None -> Auth.quota_project cr)
    | None, Static _ -> (
        match Gcloud_auth.env_project () with
        | Some p -> Deferred.return (Some p)
        | None -> Deferred.return c.quota_project)
end

(* The operation's endpoint (Gcloud_runtime.Endpoint.resolve: by its
   resource name's location, the client's location) and universe; not with
   a client's base URL (an emulator's), which replaces it anyway. *)
let locate (client : Client.t) op =
  if (R.Client.config client.runner).base_url <> None then op
  else
    Gcloud_runtime.Endpoint.universe client.universe_domain
      (Gcloud_runtime.Endpoint.resolve ?location:client.location op)

(* No credentials over plain http to another machine, unless allowed. *)
let check_http (client : Client.t) op =
  match client.credentials with
  | Static Gcloud_runtime.Anonymous -> ()
  | Static _ | Provider _ ->
      Gcloud_runtime.check_plain_http ~what:"Gcloud_async"
        ~allow:client.allow_http
        ?base_url:(R.Client.config client.runner).base_url op

(* What [run] and media requests send: located, checked (before any token
   is fetched), with the API key if any. The token and the quota project
   are the runner client's: its static credentials, or its provider's
   (Auth.credentials_provider), asked before each attempt and again after a 401. *)
let prepare (client : Client.t) op =
  let op = locate client op in
  check_http client op;
  match client.credentials with
  | Static auth -> Gcloud_runtime.authorize auth op
  | Provider _ -> op

(* The runner's errors as Gcloud_runtime's; the provider's
   (Gcloud_runtime.Error (Auth _)) pass as they are. *)
let runner_errors f =
  Deferred.map (result f) ~f:(function
    | Ok v -> v
    | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e)))

let run ?timeout ?retry ?idempotent ?headers ?on_response (client : Client.t) op
    =
  match prepare client op with
  | exception e -> Io.fail e
  | op ->
      runner_errors (fun () ->
          R.Client.run ?timeout ?retry ?idempotent ?headers ?on_response
            client.runner op)

module Runner = struct
  type 'a io = 'a Deferred.t
  type client = Client.t

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let fail = Io.fail
  let catch = Io.catch

  let run ?timeout ?retry ?idempotent c op =
    run ?timeout ?retry ?idempotent c op

  let sleep _ d = R.sleep d
  let now _ = R.now ()
end

module H = Gcloud_runtime.Helpers (Runner)

let fold_pages = H.fold_pages
let all = H.all

(* Results, so that the reader sees a failure; the next page is fetched
   once the reader has taken this one's items, and not once it closes the
   pipe. *)
let items client op =
  Pipe.create_reader ~close_on_exception:false (fun w ->
      let fail e = Pipe.write_if_open w (Error e) in
      let rec loop sent op =
        if Pipe.is_closed w then return ()
        else
          Deferred.bind
            (Monitor.try_with ~extract_exn:true (fun () ->
                 run ~idempotent:true client op))
            ~f:(function
              | Error e -> fail e
              | Ok (p : _ Gcloud_runtime.Page.t) ->
                  Deferred.bind
                    (if Pipe.is_closed w then return ()
                     else
                       Pipe.transfer_in w
                         ~from:(Core.Queue.of_list (List.map Result.ok p.items)))
                    ~f:(fun () ->
                      match Gcloud_runtime.Page.follow sent op p with
                      | Some (op, sent) -> loop sent op
                      | None -> return ()
                      | exception e -> fail e))
      in
      loop Gcloud_runtime.Page.none_sent op)

module Operation = struct
  let poll = H.poll
  let cancel = H.cancel
  let wait = H.wait

  let run_and_wait ?timeout ?deadline ?backoff ?cancel_on_timeout client op =
    Deferred.bind (run ?timeout client op) ~f:(fun o ->
        wait ?deadline ?backoff ?cancel_on_timeout client o)
end

(* Media *)

module Media = struct
  module M = Gcloud_media.Make (struct
    type 'a io = 'a Deferred.t
    type client = Client.t

    let return = Deferred.return
    let bind x f = Deferred.bind x ~f
    let fail = Io.fail
    let catch = Io.catch
    let run ?timeout ?idempotent c op = run ?timeout ?idempotent c op
    let sleep _ d = R.sleep d
    let now _ = R.now ()
    let retry_policy (c : Client.t) = (R.Client.config c.runner).retry

    (* To the session URI as given (no base URL override), without API key;
       without credentials at all unless asked (neither token nor quota
       project). One attempt: the protocol retries (after asking the server
       what it has); with a provider, a 401 renews the token and the
       request is sent once more (the runner's). *)
    let exchange ?timeout ~credentials (client : Client.t) op =
      match
        let op = locate client op in
        if credentials then
          Gcloud_runtime.check_plain_http ~what:"Gcloud_async"
            ~allow:client.allow_http op;
        op
      with
      | exception e -> Io.fail e
      | op ->
          runner_errors (fun () ->
              R.Client.exchange ?timeout ~retry:R.no_retry ~credentials
                client.session op)

    let with_body ?timeout (client : Client.t) op f =
      match prepare client op with
      | exception e -> Io.fail e
      | op ->
          Deferred.bind
            (runner_errors (fun () ->
                 R.Client.download ?timeout ~retry:R.no_retry client.runner op))
            ~f:(fun (d : R.download) ->
              let read () =
                Deferred.bind (Pipe.read d.body) ~f:(function
                  | `Ok s -> return (Some s)
                  | `Eof ->
                      Deferred.map d.transfer ~f:(function
                        | Ok () -> None
                        | Error e ->
                            raise
                              (Gcloud_runtime.Error
                                 (Gcloud_runtime.of_runner_error e))))
              in
              Monitor.protect
                ~finally:(fun () ->
                  Pipe.close_read d.body;
                  return ())
                (fun () ->
                  f d.status
                    (List.map
                       (fun (k, v) -> (String.lowercase_ascii k, v))
                       d.headers)
                    read))
  end)

  include M

  let of_pipe ?length p =
    Stream
      {
        read =
          (fun () ->
            Deferred.map (Pipe.read p) ~f:(function
              | `Ok s -> Some s
              | `Eof -> None));
        length;
      }

  let download_string ?range ?retry ?timeout client d =
    let b = Buffer.create 65536 in
    Deferred.map
      (download_to ?range ?retry ?timeout client d (fun s ->
           Buffer.add_string b s;
           return ()))
      ~f:(fun m -> (m, Buffer.contents b))

  (* Results, so that the reader sees a failure after the first
     response. *)
  let download ?range ?retry ?timeout client d =
    let head = Ivar.create () in
    let body =
      Pipe.create_reader ~close_on_exception:false (fun w ->
          Deferred.bind
            (Monitor.try_with ~extract_exn:true (fun () ->
                 download_to ?range ?retry ?timeout
                   ~on_head:(fun m ->
                     Ivar.fill_if_empty head (Ok m);
                     return ())
                   client d
                   (fun s -> Pipe.write_if_open w (Ok s))))
            ~f:(function
              | Ok _ -> return ()
              | Error e when Ivar.is_empty head ->
                  Ivar.fill_if_empty head (Error e);
                  return ()
              | Error e -> Pipe.write_if_open w (Error e)))
    in
    Deferred.map (Ivar.read head) ~f:(function
      | Ok m -> (m, body)
      | Error e -> raise e)
end

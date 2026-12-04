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
    credentials : credentials;
    quota_project : string option;
    project : string option;
    location : string option;
    universe_domain : string;
    allow_http : bool;
  }

  let make ?base_url ?timeout ?retry ?log ?user_agent ?cache ?quota_project
      ?project ?location ?universe_domain ?(allow_http = false) auth =
    {
      allow_http;
      runner =
        R.Client.make ?base_url ?timeout ?retry ?log ?user_agent ?cache
          (Gcloud_runtime.runner_auth auth);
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
    {
      allow_http;
      runner =
        R.Client.make ?base_url ?timeout ?retry ?log ?user_agent ?cache
          (Openapi_runner.Headers []);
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

(* An operation with static credentials: the API key, the quota project. *)
let static (client : Client.t) auth op =
  let op = Gcloud_runtime.authorize auth op in
  match client.quota_project with
  | Some p -> Gcloud_runtime.with_headers [ ("x-goog-user-project", p) ] op
  | None -> op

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

(* What [run] and media requests send: located, then checked. *)
let prepare client op =
  let op = locate client op in
  check_http client op;
  op

let run ?timeout ?retry ?idempotent ?headers ?on_response (client : Client.t) op
    =
  match prepare client op with
  | exception e -> Io.fail e
  | op -> (
      let send op =
        result (fun () ->
            R.Client.run ?timeout ?retry ?idempotent ?headers ?on_response
              client.runner op)
      in
      let finish = function
        | Ok v -> v
        | Error e -> raise (Gcloud_runtime.Error e)
      in
      match client.credentials with
      | Static auth ->
          Deferred.map
            (send (static client auth op))
            ~f:(fun r ->
              finish (Result.map_error Gcloud_runtime.of_runner_error r))
      | Provider c ->
          Deferred.map
            (Auth.authorize c (fun headers ->
                 send (Gcloud_runtime.with_headers headers op)))
            ~f:finish)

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

let runner_errors f =
  Deferred.map (result f) ~f:(function
    | Ok v -> v
    | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e)))

(* [send op] with the client's credentials, as [run] sends requests. *)
let authorised (client : Client.t) send op =
  match prepare client op with
  | exception e -> Io.fail e
  | op -> (
      match client.credentials with
      | Static auth -> runner_errors (fun () -> send (static client auth op))
      | Provider c ->
          Deferred.map
            (Auth.authorize c (fun headers ->
                 result (fun () ->
                     send (Gcloud_runtime.with_headers headers op))))
            ~f:(function
              | Ok v -> v | Error e -> raise (Gcloud_runtime.Error e)))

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
       without credentials at all unless asked. One attempt: the protocol
       retries (after asking the server what it has). *)
    let exchange ?timeout ~credentials (client : Client.t) op =
      let config = R.Client.config client.runner in
      let auth =
        match config.auth with
        | Openapi_runner.Token _ when not credentials ->
            Openapi_runner.Headers []
        | a -> a
      in
      let runner = R.Client.of_config { config with base_url = None; auth } in
      let send op =
        Deferred.map (R.Client.exchange ?timeout ~retry:R.no_retry runner op)
          ~f:(fun (r : Gcloud_runtime.raw) ->
            (* So that a provider renews its token. *)
            if r.status = 401 && credentials then
              raise
                (Openapi_runner.Error
                   (fst
                      (Openapi_runner.Retry.failure
                         ~rules:Gcloud_runtime.retry_rules ~now:(R.now ())
                         ~headers:r.headers ~status:r.status r.body)))
            else r)
      in
      match
        let op = locate client op in
        if credentials then
          Gcloud_runtime.check_plain_http ~what:"Gcloud_async"
            ~allow:client.allow_http op;
        op
      with
      | exception e -> Io.fail e
      | op -> (
          match client.credentials with
          | Provider _ when credentials -> authorised client send op
          | Static _ when credentials ->
              let op =
                match client.quota_project with
                | Some p ->
                    Gcloud_runtime.with_headers
                      [ ("x-goog-user-project", p) ]
                      op
                | None -> op
              in
              runner_errors (fun () -> send op)
          | Static _ | Provider _ -> runner_errors (fun () -> send op))

    let with_body ?timeout (client : Client.t) op f =
      Deferred.bind
        (authorised client
           (R.Client.download ?timeout ~retry:R.no_retry client.runner)
           op)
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

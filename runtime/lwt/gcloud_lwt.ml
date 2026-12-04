module R = Openapi_lwt.Make (Gcloud_runtime.Api)

module Io = struct
  include R.Io

  let protect = Lwt.protected

  (* Callers share the refresh in flight (Gcloud_auth's cache). *)
  type mutex = unit

  let mutex () = ()
  let with_lock () f = f ()
end

module Auth = Gcloud_auth.Make (Io)

let result p =
  Lwt.catch
    (fun () -> Lwt.map Result.ok p)
    (function
      | Openapi_runner.Error e -> Lwt.return (Error e) | e -> Lwt.fail e)

let http ?timeout ?log ?user_agent ?(now = R.now) () =
  Auth.make_http ~now ~run:(fun ~timeout:t ~retry op ->
      let timeout = match t with Some _ -> t | None -> timeout in
      result
        (R.run ?timeout ~retry ?log ?user_agent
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
      allow_http;
    }

  let of_credentials ?base_url ?timeout ?retry ?log ?user_agent ?cache ?project
      ?location ?(allow_http = false) c =
    {
      runner =
        R.Client.make ?base_url ?timeout ?retry ?log ?user_agent ?cache
          (Openapi_runner.Headers []);
      credentials = Provider c;
      quota_project = None;
      project;
      location;
      universe_domain = Auth.universe_domain c;
      allow_http;
    }

  let default ?base_url ?timeout ?retry ?log ?user_agent ?cache ?allow_http
      ?trust_urls ?universe_domain ?scopes ?quota_project ?project ?location
      ?signer_of_pem ?subject () =
    Lwt.bind
      (Auth.default (http ?log ?user_agent ()) ?trust_urls ?universe_domain
         ?scopes ?quota_project ?signer_of_pem ?subject ())
      (function
        | Ok c ->
            Lwt.return
              (of_credentials ?base_url ?timeout ?retry ?log ?user_agent ?cache
                 ?project ?location ?allow_http c)
        | Error e -> Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.Auth e)))

  let credentials c =
    match c.credentials with Provider p -> Some p | Static _ -> None

  (* The explicit project, the credentials' (environment, key file, gcloud's
     configuration, metadata server: Gcloud_auth), else the quota
     project. *)
  let project c =
    match (c.project, c.credentials) with
    | Some p, _ -> Lwt.return (Some p)
    | None, Provider cr ->
        Lwt.map
          (function Some p -> Some p | None -> Auth.quota_project cr)
          (Auth.project_id cr)
    | None, Static _ -> (
        match Gcloud_auth.env_project () with
        | Some p -> Lwt.return (Some p)
        | None -> Lwt.return c.quota_project)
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
      Gcloud_runtime.check_plain_http ~what:"Gcloud_lwt"
        ~allow:client.allow_http
        ?base_url:(R.Client.config client.runner).base_url op

(* What [run] and media requests send: located, then checked. *)
let prepare client op =
  let op = locate client op in
  check_http client op;
  op

let run ?timeout ?retry ?idempotent ?headers ?on_response (client : Client.t) op
    =
  let send op =
    R.Client.run ?timeout ?retry ?idempotent ?headers ?on_response client.runner
      op
  in
  match prepare client op with
  | exception e -> Lwt.fail e
  | op -> (
      match client.credentials with
      | Static auth ->
          let op = Gcloud_runtime.authorize auth op in
          let op =
            match client.quota_project with
            | Some p ->
                Gcloud_runtime.with_headers [ ("x-goog-user-project", p) ] op
            | None -> op
          in
          Lwt.catch
            (fun () -> send op)
            (function
              | Openapi_runner.Error e ->
                  Lwt.fail
                    (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e))
              | e -> Lwt.fail e)
      | Provider c ->
          Lwt.bind
            (Auth.authorize c (fun headers ->
                 result (send (Gcloud_runtime.with_headers headers op))))
            (function
              | Ok v -> Lwt.return v
              | Error e -> Lwt.fail (Gcloud_runtime.Error e)))

module Runner = struct
  type 'a io = 'a Lwt.t
  type client = Client.t

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch

  let run ?timeout ?retry ?idempotent c op =
    run ?timeout ?retry ?idempotent c op

  let sleep _ d = R.sleep d
  let now _ = R.now ()
end

module H = Gcloud_runtime.Helpers (Runner)

let fold_pages = H.fold_pages
let all = H.all

let items client op =
  let rec from sent op () =
    Lwt.bind (run ~idempotent:true client op)
      (fun (p : _ Gcloud_runtime.Page.t) ->
        let rest =
          match Gcloud_runtime.Page.follow sent op p with
          | Some (op, sent) -> from sent op
          | None -> Lwt_seq.empty
          | exception e -> fun () -> Lwt.fail e
        in
        Lwt_seq.append (Lwt_seq.of_list p.items) rest ())
  in
  from Gcloud_runtime.Page.none_sent op

module Operation = struct
  let poll = H.poll
  let cancel = H.cancel
  let wait = H.wait

  let run_and_wait ?timeout ?deadline ?backoff ?cancel_on_timeout client op =
    Lwt.bind (run ?timeout client op)
      (wait ?deadline ?backoff ?cancel_on_timeout client)
end

(* Media *)

let runner_errors f =
  Lwt.catch f (function
    | Openapi_runner.Error e ->
        Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e))
    | e -> Lwt.fail e)

(* [send op] with the client's credentials, as [run] sends requests. *)
let authorised (client : Client.t) send op =
  match prepare client op with
  | exception e -> Lwt.fail e
  | op -> (
      match client.credentials with
      | Static auth ->
          let op = Gcloud_runtime.authorize auth op in
          let op =
            match client.quota_project with
            | Some p ->
                Gcloud_runtime.with_headers [ ("x-goog-user-project", p) ] op
            | None -> op
          in
          runner_errors (fun () -> send op)
      | Provider c ->
          Lwt.bind
            (Auth.authorize c (fun headers ->
                 result (send (Gcloud_runtime.with_headers headers op))))
            (function
              | Ok v -> Lwt.return v
              | Error e -> Lwt.fail (Gcloud_runtime.Error e)))

let lowercase = List.map (fun (k, v) -> (String.lowercase_ascii k, v))

module Media = struct
  module M = Gcloud_media.Make (struct
    type 'a io = 'a Lwt.t
    type client = Client.t

    let return = Lwt.return
    let bind = Lwt.bind
    let fail = Lwt.fail
    let catch = Lwt.catch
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
        Lwt.bind (R.Client.exchange ?timeout ~retry:R.no_retry runner op)
          (fun (r : Gcloud_runtime.raw) ->
            (* So that a provider renews its token. *)
            if r.status = 401 && credentials then
              Lwt.fail
                (Openapi_runner.Error
                   (fst
                      (Openapi_runner.Retry.failure
                         ~rules:Gcloud_runtime.retry_rules ~now:(R.now ())
                         ~headers:r.headers ~status:r.status r.body)))
            else Lwt.return r)
      in
      match
        let op = locate client op in
        if credentials then
          Gcloud_runtime.check_plain_http ~what:"Gcloud_lwt"
            ~allow:client.allow_http op;
        op
      with
      | exception e -> Lwt.fail e
      | op -> (
          match client.credentials with
          | _ when not credentials -> runner_errors (fun () -> send op)
          | Static _ ->
              let op =
                match client.quota_project with
                | Some p ->
                    Gcloud_runtime.with_headers
                      [ ("x-goog-user-project", p) ]
                      op
                | None -> op
              in
              runner_errors (fun () -> send op)
          | Provider _ -> authorised client send op)

    let with_body ?timeout (client : Client.t) op f =
      Lwt.bind
        (authorised client
           (R.Client.download ?timeout ~retry:R.no_retry client.runner)
           op)
        (fun (d : R.download) ->
          let read () = runner_errors (fun () -> Lwt_stream.get d.body) in
          Lwt.finalize
            (fun () -> f d.status (lowercase d.headers) read)
            (fun () ->
              d.close ();
              Lwt.return ()))
  end)

  include M

  let of_stream ?length s =
    Stream { read = (fun () -> Lwt_stream.get s); length }

  let download ?range ?retry ?timeout client d =
    let chunks, push = Lwt_stream.create_bounded 4 in
    let failure = ref None in
    let head, head_w = Lwt.wait () in
    Lwt.async (fun () ->
        Lwt.catch
          (fun () ->
            Lwt.map
              (fun _ -> push#close)
              (download_to ?range ?retry ?timeout
                 ~on_head:(fun m ->
                   Lwt.wakeup_later head_w m;
                   Lwt.return ())
                 client d push#push))
          (fun e ->
            failure := Some e;
            if Lwt.is_sleeping head then Lwt.wakeup_later_exn head_w e;
            push#close;
            Lwt.return ()));
    Lwt.map
      (fun m ->
        ( m,
          Lwt_stream.from (fun () ->
              Lwt.bind (Lwt_stream.get chunks) (function
                | Some _ as c -> Lwt.return c
                | None -> (
                    match !failure with
                    | Some e -> Lwt.fail e
                    | None -> Lwt.return None))) ))
      head

  let download_string ?range ?retry ?timeout client d =
    let b = Buffer.create 65536 in
    Lwt.map
      (fun m -> (m, Buffer.contents b))
      (download_to ?range ?retry ?timeout client d (fun s ->
           Buffer.add_string b s;
           Lwt.return ()))
end

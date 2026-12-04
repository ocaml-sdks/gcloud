module R = Openapi_eio.Make (Gcloud_runtime.Api)

type conn = Openapi_eio.t

let conn = R.make

module Io = struct
  include R.Io

  let protect x = x

  (* Direct style: callers cannot share a promise, so refreshes are
     serialised (as smaws_eio does). *)
  type mutex = Eio.Mutex.t

  let mutex = Eio.Mutex.create
  let with_lock m f = Eio.Mutex.use_ro m f
end

module Auth = Gcloud_auth.Make (Io)

let result f = try Ok (f ()) with Openapi_runner.Error e -> Error e

let http ?timeout ?log ?user_agent ?now conn =
  let now = match now with Some f -> f | None -> fun () -> R.now conn in
  Auth.make_http ~now ~run:(fun ~timeout:t ~retry op ->
      let timeout = match t with Some _ -> t | None -> timeout in
      result (fun () ->
          R.run ?timeout ~retry ?log ?user_agent
            ~auth:(Openapi_runner.Headers []) conn op))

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
    conn : conn;
  }

  let make ?base_url ?timeout ?retry ?log ?user_agent ?cache ?quota_project
      ?project ?location ?universe_domain ?(allow_http = false) auth conn =
    {
      allow_http;
      runner =
        R.Client.make ?base_url ?timeout ?retry ?log ?user_agent ?cache
          (Gcloud_runtime.runner_auth auth)
          conn;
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
      conn;
    }

  let of_credentials ?base_url ?timeout ?retry ?log ?user_agent ?cache ?project
      ?location ?(allow_http = false) c conn =
    {
      allow_http;
      runner =
        R.Client.make ?base_url ?timeout ?retry ?log ?user_agent ?cache
          (Openapi_runner.Headers []) conn;
      credentials = Provider c;
      quota_project = None;
      project;
      location;
      universe_domain = Auth.universe_domain c;
      conn;
    }

  let default ?base_url ?timeout ?retry ?log ?user_agent ?cache ?allow_http
      ?trust_urls ?universe_domain ?scopes ?quota_project ?project ?location
      ?signer_of_pem ?subject conn =
    match
      Auth.default
        (http ?log ?user_agent conn)
        ?trust_urls ?universe_domain ?scopes ?quota_project ?signer_of_pem
        ?subject ()
    with
    | Ok c ->
        of_credentials ?base_url ?timeout ?retry ?log ?user_agent ?cache
          ?project ?location ?allow_http c conn
    | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.Auth e))

  let credentials c =
    match c.credentials with Provider p -> Some p | Static _ -> None

  (* The explicit project, the credentials' (environment, key file, gcloud's
     configuration, metadata server: Gcloud_auth), else the quota
     project. *)
  let project c =
    match (c.project, c.credentials) with
    | Some p, _ -> Some p
    | None, Provider cr -> (
        match Auth.project_id cr with
        | Some p -> Some p
        | None -> Auth.quota_project cr)
    | None, Static _ -> (
        match Gcloud_auth.env_project () with
        | Some p -> Some p
        | None -> c.quota_project)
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
      Gcloud_runtime.check_plain_http ~what:"Gcloud_eio"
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
  let op = prepare client op in
  match client.credentials with
  | Static auth -> (
      let op = Gcloud_runtime.authorize auth op in
      let op =
        match client.quota_project with
        | Some p ->
            Gcloud_runtime.with_headers [ ("x-goog-user-project", p) ] op
        | None -> op
      in
      try send op
      with Openapi_runner.Error e ->
        raise (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e)))
  | Provider c -> (
      match
        Auth.authorize c (fun headers ->
            result (fun () -> send (Gcloud_runtime.with_headers headers op)))
      with
      | Ok v -> v
      | Error e -> raise (Gcloud_runtime.Error e))

module Runner = struct
  type 'a io = 'a
  type client = Client.t

  let return x = x
  let bind x f = f x
  let fail = raise
  let catch = Io.catch

  let run ?timeout ?retry ?idempotent c op =
    run ?timeout ?retry ?idempotent c op

  let sleep (c : client) d = R.sleep c.conn d
  let now (c : client) = R.now c.conn
end

module H = Gcloud_runtime.Helpers (Runner)

let fold_pages = H.fold_pages
let all = H.all

let items client op =
  let rec from sent op () =
    let (p : _ Gcloud_runtime.Page.t) = run ~idempotent:true client op in
    let rest =
      match Gcloud_runtime.Page.follow sent op p with
      | Some (op, sent) -> from sent op
      | None -> Seq.empty
      | exception e -> fun () -> raise e
    in
    Seq.append (List.to_seq p.items) rest ()
  in
  from Gcloud_runtime.Page.none_sent op

module Operation = struct
  let poll = H.poll
  let cancel = H.cancel
  let wait = H.wait

  let run_and_wait ?timeout ?deadline ?backoff ?cancel_on_timeout client op =
    wait ?deadline ?backoff ?cancel_on_timeout client (run ?timeout client op)
end

(* Media *)

let runner_errors f =
  try f ()
  with Openapi_runner.Error e ->
    raise (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e))

(* [send op] with the client's credentials, as [run] sends requests. *)
let authorised (client : Client.t) send op =
  let op = prepare client op in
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
  | Provider c -> (
      match
        Auth.authorize c (fun headers ->
            result (fun () -> send (Gcloud_runtime.with_headers headers op)))
      with
      | Ok v -> v
      | Error e -> raise (Gcloud_runtime.Error e))

(* A source reading the chunks of a stream ([None]: the end). *)
module Chunk_source = struct
  type t = {
    stream : (string, exn) result option Eio.Stream.t;
    mutable chunk : string;
    mutable off : int;
    mutable ended : bool;
  }

  let read_methods = []

  let rec single_read t buf =
    if t.off < String.length t.chunk then (
      let n = min (Cstruct.length buf) (String.length t.chunk - t.off) in
      Cstruct.blit_from_string t.chunk t.off buf 0 n;
      t.off <- t.off + n;
      n)
    else if t.ended then raise End_of_file
    else
      match Eio.Stream.take t.stream with
      | None ->
          t.ended <- true;
          raise End_of_file
      | Some (Error e) ->
          t.ended <- true;
          raise e
      | Some (Ok c) ->
          t.chunk <- c;
          t.off <- 0;
          single_read t buf
end

let chunk_source =
  let ops = Eio.Flow.Pi.source (module Chunk_source) in
  fun stream ->
    (Eio.Resource.T
       ({ Chunk_source.stream; chunk = ""; off = 0; ended = false }, ops)
      :> Eio.Flow.source_ty Eio.Resource.t)

let read_flow flow =
  let buf = Cstruct.create 65536 in
  fun () ->
    match Eio.Flow.single_read flow buf with
    | n -> Some (Cstruct.to_string ~len:n buf)
    | exception End_of_file -> None

module Media = struct
  module M = Gcloud_media.Make (struct
    type 'a io = 'a
    type client = Client.t

    let return x = x
    let bind x f = f x
    let fail = raise
    let catch = Io.catch
    let run ?timeout ?idempotent c op = run ?timeout ?idempotent c op
    let sleep (c : client) d = R.sleep c.conn d
    let now (c : client) = R.now c.conn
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
      let runner =
        R.Client.of_config { config with base_url = None; auth } client.conn
      in
      let send op =
        let (r : Gcloud_runtime.raw) =
          R.Client.exchange ?timeout ~retry:R.no_retry runner op
        in
        (* So that a provider renews its token. *)
        if r.status = 401 && credentials then
          raise
            (Openapi_runner.Error
               (fst
                  (Openapi_runner.Retry.failure
                     ~rules:Gcloud_runtime.retry_rules ~now:(R.now client.conn)
                     ~headers:r.headers ~status:r.status r.body)))
        else r
      in
      let op = locate client op in
      if credentials then
        Gcloud_runtime.check_plain_http ~what:"Gcloud_eio"
          ~allow:client.allow_http op;
      match client.credentials with
      | _ when not credentials -> runner_errors (fun () -> send op)
      | Static _ ->
          let op =
            match client.quota_project with
            | Some p ->
                Gcloud_runtime.with_headers [ ("x-goog-user-project", p) ] op
            | None -> op
          in
          runner_errors (fun () -> send op)
      | Provider _ -> authorised client send op

    let with_body ?timeout (client : Client.t) op f =
      authorised client
        (fun op ->
          R.Client.download ?timeout ~retry:R.no_retry client.runner op
            (fun (d : R.download) ->
              let read = read_flow d.body in
              f d.status
                (List.map
                   (fun (k, v) -> (String.lowercase_ascii k, v))
                   d.headers)
                (fun () -> runner_errors read)))
        op
  end)

  include M

  let of_flow ?length flow =
    Stream
      { read = read_flow (flow :> Eio.Flow.source_ty Eio.Resource.t); length }

  let download ?range ?retry ?timeout client d f =
    let stream = Eio.Stream.create 4 in
    let head, set_head = Eio.Promise.create () in
    Eio.Fiber.first
      (fun () ->
        (match
           download_to ?range ?retry ?timeout
             ~on_head:(fun m -> Eio.Promise.resolve set_head (Ok m))
             client d
             (fun s -> Eio.Stream.add stream (Some (Ok s)))
         with
        | _ -> Eio.Stream.add stream None
        | exception (Eio.Cancel.Cancelled _ as e) -> raise e
        | exception e ->
            if Eio.Promise.is_resolved head then
              Eio.Stream.add stream (Some (Error e))
            else Eio.Promise.resolve set_head (Error e));
        Eio.Fiber.await_cancel ())
      (fun () ->
        match Eio.Promise.await head with
        | Error e -> raise e
        | Ok m -> f m (chunk_source stream))

  let download_into ?range ?retry ?timeout client d sink =
    download_to ?range ?retry ?timeout client d (fun s ->
        Eio.Flow.copy_string s sink)

  let download_string ?range ?retry ?timeout client d =
    let b = Buffer.create 65536 in
    let m = download_to ?range ?retry ?timeout client d (Buffer.add_string b) in
    (m, Buffer.contents b)
end

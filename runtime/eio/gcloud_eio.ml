module R = Openapi_eio.Make (Gcloud_runtime.Api)

type conn = Openapi_eio.t

let make = R.make

module Io = struct
  include R.Io

  let protected x = x

  (* Direct style: callers cannot share a promise, so refreshes are
     serialised (as smaws_eio does). *)
  type mutex = Eio.Mutex.t

  let mutex = Eio.Mutex.create
  let with_lock m f = Eio.Mutex.use_ro m f
end

module Auth = Gcloud_auth.Make (Io)

let result f = try Ok (f ()) with Openapi_runner.Error e -> Error e

(* Token endpoints and the metadata server: clients of their own, without
   credentials; plain http to any host for the requests that allow it (the
   metadata server's, Gcloud_auth's). *)
let http ?timeout ?log ?user_agent ?now conn =
  let now = match now with Some f -> f | None -> fun () -> R.now conn in
  let client allow_http =
    R.Client.make ?log ?user_agent ~allow_http (Openapi_runner.Headers []) conn
  in
  let strict = client false and plain = client true in
  Auth.make_http ~now ~run:(fun ~timeout:t ~retry ~allow_http op ->
      let timeout = match t with Some _ -> t | None -> timeout in
      let client = if allow_http then plain else strict in
      result (fun () -> R.run (R.Client.with_ ?timeout ~retry client) op))

module Token_runner = Gcloud_oauth.Token_runner (Io) (Auth)

module Oauth_lock = struct
  type t = Eio.Mutex.t

  let create = Eio.Mutex.create
  let with_lock = Eio.Mutex.use_ro
  let protect = Eio.Cancel.protect
end

module Oauth = Openapi_oauth2.Make (Token_runner) (Oauth_lock)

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
    send_credentials : bool;
        (* [false] after [with_ ~credentials:false]: no API key either,
           and no check of plain http. *)
  }

  let what = "Gcloud_eio.Client"

  let make ?base_url ?timeout ?retry ?log ?user_agent ?cache ?headers
      ?quota_project ?project ?location ?universe_domain ?(allow_http = false)
      auth conn =
    Option.iter (Gcloud_runtime.client_headers ~what) headers;
    let runner =
      R.Client.make ?base_url ?timeout ?retry ?log ?user_agent ?cache ?headers
        ~allow_http
        (Gcloud_runtime.runner_auth ?quota_project auth)
        conn
    in
    {
      allow_http;
      runner;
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
      send_credentials = true;
    }

  let of_credentials ?base_url ?timeout ?retry ?log ?user_agent ?cache ?headers
      ?project ?location ?(allow_http = false) c conn =
    Option.iter (Gcloud_runtime.client_headers ~what) headers;
    let runner =
      (* Auth.static credentials too: their provider gives the rejected
         headers back after a 401, which the runner takes as final. *)
      R.Client.make ?base_url ?timeout ?retry ?log ?user_agent ?cache ?headers
        ~allow_http
        ~credentials:(Auth.credentials_provider c)
        (Openapi_runner.Headers []) conn
    in
    {
      allow_http;
      runner;
      credentials = Provider c;
      quota_project = None;
      project;
      location;
      universe_domain = Auth.universe_domain c;
      conn;
      send_credentials = true;
    }

  (* The headers checked before the credentials are looked for; not sent
     to token endpoints (http). *)
  let default ?base_url ?timeout ?retry ?log ?user_agent ?cache ?headers
      ?allow_http ?trust_urls ?universe_domain ?scopes ?quota_project ?project
      ?location ?signer_of_pem ?subject conn =
    Option.iter (Gcloud_runtime.client_headers ~what) headers;
    match
      Auth.default
        (http ?log ?user_agent conn)
        ?trust_urls ?universe_domain ?scopes ?quota_project ?signer_of_pem
        ?subject ()
    with
    | Ok c ->
        of_credentials ?base_url ?timeout ?retry ?log ?user_agent ?cache
          ?headers ?project ?location ?allow_http c conn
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

  let retry_policy c = (R.Client.config c.runner).retry

  let with_ ?timeout ?retry ?headers ?follow_redirects ?credentials ?on_response
      ?on_retry ?verdict c =
    Option.iter (Gcloud_runtime.client_headers ~what) headers;
    {
      c with
      runner =
        R.Client.with_ ?timeout ?retry ?headers ?follow_redirects ?credentials
          ?on_response ?on_retry ?verdict c.runner;
      send_credentials = Option.value credentials ~default:c.send_credentials;
    }
end

(* The operation's endpoint (Gcloud_runtime.Endpoint.resolve: by its
   resource name's location, the client's location) and universe; not with
   a client's base URL (an emulator's), which replaces it anyway. *)
let locate (client : Client.t) op =
  if (R.Client.config client.runner).base_url <> None then op
  else
    Gcloud_runtime.Endpoint.universe client.universe_domain
      (Gcloud_runtime.Endpoint.resolve ?location:client.location op)

(* No credentials over plain http to another machine, unless allowed;
   nothing to check for a client sending none. *)
let check_http (client : Client.t) op =
  match client.credentials with
  | _ when not client.send_credentials -> ()
  | Static Gcloud_runtime.Anonymous -> ()
  | Static _ | Provider _ ->
      Gcloud_runtime.check_plain_http ~what:"Gcloud_eio"
        ~allow:client.allow_http
        ?base_url:(R.Client.config client.runner).base_url op

(* What [run] and media requests send: located, checked (before any token
   is fetched), with the API key if any. The token and the quota project
   are the runner client's: its static credentials, or its provider's
   (Auth.credentials_provider), asked before each attempt and again after a 401.
   With a client of [with_ ~credentials:false], none of them: no API key
   here, and the runner sends neither the client's auth nor its
   provider's headers. *)
let prepare (client : Client.t) op =
  let op = locate client op in
  check_http client op;
  match client.credentials with
  | Static auth when client.send_credentials -> Gcloud_runtime.authorize auth op
  | Static _ | Provider _ -> op

(* The runner's errors as Gcloud_runtime's; the provider's
   (Gcloud_runtime.Error (Auth _)) pass as they are. *)
let runner_errors f =
  try f ()
  with Openapi_runner.Error e ->
    raise (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e))

let run (client : Client.t) op =
  let op = prepare client op in
  runner_errors (fun () -> R.run client.runner op)

(* openapi-gen's poll, on the request that [run] sends; its errors as
   [run]'s (Poll_timeout: Operation_timeout). *)
let poll ?deadline ?min_timeout ?backoff ?first (client : Client.t) ready op =
  let op = prepare client op in
  runner_errors (fun () ->
      R.poll ?deadline ?min_timeout ?backoff ?first client.runner ready op)

(* openapi-gen's stream_with, on the request that [run] sends; its errors
   and the decoder's as [run]'s. *)
let stream_with ?deadline ?count_pauses ?on_item ?whole (client : Client.t) make
    op =
  let op = prepare client op in
  runner_errors (fun () ->
      R.stream_with ?deadline ?count_pauses ?on_item ?whole client.runner make
        op)

type ('i, 'r) reader = ('i, 'r) Openapi_eio.reader = {
  next : unit -> 'i option;
  result : unit -> 'r;
}

(* openapi-gen's with_stream, on the request that [run] sends; its errors
   and the decoder's as [run]'s, [next]'s included. *)
let with_stream ?deadline ?count_pauses ?whole (client : Client.t) make op f =
  let op = prepare client op in
  runner_errors (fun () ->
      R.with_stream ?deadline ?count_pauses ?whole client.runner make op
        (fun r -> f { r with next = (fun () -> runner_errors r.next) }))

let read_flow flow =
  let buf = Cstruct.create 65536 in
  fun () ->
    match Eio.Flow.single_read flow buf with
    | n -> Some (Cstruct.to_string ~len:n buf)
    | exception End_of_file -> None

(* The runner's download: one attempt (a 401 renews a provider's token),
   then the callback with a 2xx response, the transfer released when it
   returns. *)
let with_response_body ?deadline (client : Client.t) op f =
  let op = prepare client op in
  runner_errors (fun () ->
      R.download ?deadline (R.Client.with_ ~retry:R.no_retry client.runner) op
        (fun (d : R.download) ->
          let read = read_flow d.body in
          f d.status
            (List.map (fun (k, v) -> (String.lowercase_ascii k, v)) d.headers)
            (fun () -> runner_errors read)))

module Runner = struct
  type 'a io = 'a
  type client = Client.t

  module Client = Client

  let return x = x
  let bind x f = f x
  let fail = raise
  let catch = Io.catch
  let run = run
  let sleep (c : client) d = R.sleep c.conn d
  let now (c : client) = R.now c.conn

  (* Fun.protect: finally also runs when the fibre is cancelled (the
     Cancelled exception), which catch lets through. *)
  let protect ~finally f = Fun.protect ~finally f

  (* Without a deadline: the layers' requests take none. *)
  let with_response_body c op f = with_response_body c op f
end

module H = Gcloud_runtime.Helpers (Runner)

(* Pages are reads: requested as idempotent unless the operation says
   (Gcloud_runtime.Page.idempotent). *)
let fold_pages_until client f acc op =
  let rec loop sent acc op =
    let page = run client (Gcloud_runtime.Page.idempotent op) in
    match f acc page with
    | `Stop acc -> acc
    | `Continue acc -> (
        match Gcloud_runtime.Page.follow sent op page with
        | Some (op, sent) -> loop sent acc op
        | None -> acc)
  in
  loop Gcloud_runtime.Page.none_sent acc op

let fold_pages client f acc op =
  fold_pages_until client (fun acc page -> `Continue (f acc page)) acc op

let all client op =
  List.rev
    (fold_pages client
       (fun acc (p : _ Gcloud_runtime.Page.t) -> List.rev_append p.items acc)
       [] op)

let items client op =
  let rec from sent op () =
    let (p : _ Gcloud_runtime.Page.t) =
      run client (Gcloud_runtime.Page.idempotent op)
    in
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

  let run_and_wait ?deadline ?backoff ?cancel_on_timeout client op =
    wait ?deadline ?backoff ?cancel_on_timeout client (run client op)
end

(* Media *)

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

module Media = struct
  module M = Gcloud_media.Make (struct
    include Runner

    let retry_policy = Client.retry_policy

    (* To the session URI as given (the client without base URL: its
       credentials, provider, headers, pacing and cache), without API key;
       without credentials at all from a client of [with_
       ~credentials:false] (neither token nor quota project). One attempt:
       the protocol retries (after asking the server what it has); with a
       provider, a 401 renews the token and the request is sent once more
       (the runner's). *)
    let exchange (client : Client.t) op =
      let op = locate client op in
      if client.send_credentials then
        Gcloud_runtime.check_plain_http ~what:"Gcloud_eio"
          ~allow:client.allow_http op;
      runner_errors (fun () ->
          R.exchange
            (R.Client.with_ ~retry:R.no_retry
               (R.Client.with_base_url client.runner None))
            op)
  end)

  include M

  let of_flow ?length flow =
    Stream
      { read = read_flow (flow :> Eio.Flow.source_ty Eio.Resource.t); length }

  let download ?range client d f =
    let stream = Eio.Stream.create 4 in
    let head, set_head = Eio.Promise.create () in
    Eio.Fiber.first
      (fun () ->
        (match
           download_to ?range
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

  let download_into ?range client d sink =
    download_to ?range client d (fun s -> Eio.Flow.copy_string s sink)

  let download_string ?range client d =
    let b = Buffer.create 65536 in
    let m = download_to ?range client d (Buffer.add_string b) in

    (m, Buffer.contents b)
end

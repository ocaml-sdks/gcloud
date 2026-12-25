module R = Openapi_lwt.Make (Gcloud_runtime.Api)

module Io = struct
  include R.Io

  let protected = Lwt.protected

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

(* Token endpoints and the metadata server: clients of their own, without
   credentials; plain http to any host for the requests that allow it (the
   metadata server's, Gcloud_auth's). *)
let http ?timeout ?log ?user_agent ?(now = R.now) () =
  let client allow_http =
    R.Client.make ?log ?user_agent ~allow_http (Openapi_runner.Headers [])
  in
  let strict = client false and plain = client true in
  Auth.make_http ~now ~run:(fun ~timeout:t ~retry ~allow_http op ->
      let timeout = match t with Some _ -> t | None -> timeout in
      let client = if allow_http then plain else strict in
      result (R.run (R.Client.with_ ?timeout ~retry client) op))

module Token_runner = Gcloud_oauth.Token_runner (Io) (Auth)

module Oauth_lock = struct
  type t = Lwt_mutex.t

  let create = Lwt_mutex.create
  let with_lock = Lwt_mutex.with_lock
  let protect f = Lwt.no_cancel (f ())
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
    send_credentials : bool;
        (* [false] after [with_ ~credentials:false]: no API key either,
           and no check of plain http. *)
  }

  let what = "Gcloud_lwt.Client"

  let make ?base_url ?timeout ?retry ?log ?user_agent ?cache ?headers
      ?quota_project ?project ?location ?universe_domain ?(allow_http = false)
      auth =
    Option.iter (Gcloud_runtime.client_headers ~what) headers;
    let runner =
      R.Client.make ?base_url ?timeout ?retry ?log ?user_agent ?cache ?headers
        ~allow_http
        (Gcloud_runtime.runner_auth ?quota_project auth)
    in
    {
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
      allow_http;
      send_credentials = true;
    }

  let of_credentials ?base_url ?timeout ?retry ?log ?user_agent ?cache ?headers
      ?project ?location ?(allow_http = false) c =
    Option.iter (Gcloud_runtime.client_headers ~what) headers;
    let runner =
      (* Auth.static credentials too: their provider gives the rejected
         headers back after a 401, which the runner takes as final. *)
      R.Client.make ?base_url ?timeout ?retry ?log ?user_agent ?cache ?headers
        ~allow_http
        ~credentials:(Auth.credentials_provider c)
        (Openapi_runner.Headers [])
    in
    {
      runner;
      credentials = Provider c;
      quota_project = None;
      project;
      location;
      universe_domain = Auth.universe_domain c;
      allow_http;
      send_credentials = true;
    }

  (* The headers checked before the credentials are looked for; not sent
     to token endpoints (http). *)
  let default ?base_url ?timeout ?retry ?log ?user_agent ?cache ?headers
      ?allow_http ?trust_urls ?universe_domain ?scopes ?quota_project ?project
      ?location ?signer_of_pem ?subject () =
    match Option.iter (Gcloud_runtime.client_headers ~what) headers with
    | exception e -> Lwt.fail e
    | () ->
        Lwt.bind
          (Auth.default (http ?log ?user_agent ()) ?trust_urls ?universe_domain
             ?scopes ?quota_project ?signer_of_pem ?subject ())
          (function
            | Ok c ->
                Lwt.return
                  (of_credentials ?base_url ?timeout ?retry ?log ?user_agent
                     ?cache ?headers ?project ?location ?allow_http c)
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
      Gcloud_runtime.check_plain_http ~what:"Gcloud_lwt"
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
  Lwt.catch f (function
    | Openapi_runner.Error e ->
        Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e))
    | e -> Lwt.fail e)

let run (client : Client.t) op =
  match prepare client op with
  | exception e -> Lwt.fail e
  | op -> runner_errors (fun () -> R.run client.runner op)

(* openapi-gen's poll, on the request that [run] sends; its errors as
   [run]'s (Poll_timeout: Operation_timeout). *)
let poll ?deadline ?min_timeout ?backoff ?first (client : Client.t) ready op =
  match prepare client op with
  | exception e -> Lwt.fail e
  | op ->
      runner_errors (fun () ->
          R.poll ?deadline ?min_timeout ?backoff ?first client.runner ready op)

(* openapi-gen's stream_with, on the request that [run] sends; its errors
   and the decoder's as [run]'s. *)
let stream_with ?deadline ?count_pauses ?on_item ?whole (client : Client.t) make
    op =
  match prepare client op with
  | exception e -> Lwt.fail e
  | op ->
      runner_errors (fun () ->
          R.stream_with ?deadline ?count_pauses ?on_item ?whole client.runner
            make op)

type ('i, 'r) reader = ('i, 'r) Openapi_lwt.reader = {
  next : unit -> 'i option Lwt.t;
  result : unit -> 'r;
}

(* openapi-gen's with_stream, on the request that [run] sends; its errors
   and the decoder's as [run]'s, [next]'s included. *)
let with_stream ?deadline ?count_pauses ?whole (client : Client.t) make op f =
  match prepare client op with
  | exception e -> Lwt.fail e
  | op ->
      runner_errors (fun () ->
          R.with_stream ?deadline ?count_pauses ?whole client.runner make op
            (fun r -> f { r with next = (fun () -> runner_errors r.next) }))

let lowercase = List.map (fun (k, v) -> (String.lowercase_ascii k, v))

(* The runner's download: one attempt (a 401 renews a provider's token),
   then the callback with a 2xx response; the transfer closed once the
   callback's promise is determined. *)
let with_response_body ?deadline (client : Client.t) op f =
  match prepare client op with
  | exception e -> Lwt.fail e
  | op ->
      Lwt.bind
        (runner_errors (fun () ->
             R.download ?deadline
               (R.Client.with_ ~retry:R.no_retry client.runner)
               op))
        (fun (d : R.download) ->
          let read () = runner_errors (fun () -> Lwt_stream.get d.body) in
          Lwt.finalize
            (fun () -> f d.status (lowercase d.headers) read)
            (fun () ->
              d.close ();
              Lwt.return ()))

module Runner = struct
  type 'a io = 'a Lwt.t
  type client = Client.t

  module Client = Client

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch
  let run = run
  let sleep _ d = R.sleep d
  let now _ = R.now ()

  let protect ~finally f =
    Lwt.finalize f (fun () ->
        finally ();
        Lwt.return_unit)

  (* Without a deadline: the layers' requests take none. *)
  let with_response_body c op f = with_response_body c op f
end

module H = Gcloud_runtime.Helpers (Runner)

(* Pages are reads: requested as idempotent unless the operation says
   (Gcloud_runtime.Page.idempotent). *)
let fold_pages_until client f acc op =
  let rec loop sent acc op =
    Lwt.bind
      (run client (Gcloud_runtime.Page.idempotent op))
      (fun page ->
        Lwt.bind (f acc page) (function
          | `Stop acc -> Lwt.return acc
          | `Continue acc -> (
              match Gcloud_runtime.Page.follow sent op page with
              | Some (op, sent) -> loop sent acc op
              | None -> Lwt.return acc
              | exception e -> Lwt.fail e)))
  in
  loop Gcloud_runtime.Page.none_sent acc op

let fold_pages client f acc op =
  fold_pages_until client
    (fun acc page -> Lwt.map (fun acc -> `Continue acc) (f acc page))
    acc op

let all client op =
  Lwt.map List.rev
    (fold_pages client
       (fun acc (p : _ Gcloud_runtime.Page.t) ->
         Lwt.return (List.rev_append p.items acc))
       [] op)

let items client op =
  let rec from sent op () =
    Lwt.bind
      (run client (Gcloud_runtime.Page.idempotent op))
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

  let run_and_wait ?deadline ?backoff ?cancel_on_timeout client op =
    Lwt.bind (run client op) (wait ?deadline ?backoff ?cancel_on_timeout client)
end

(* Media *)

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
      match
        let op = locate client op in
        if client.send_credentials then
          Gcloud_runtime.check_plain_http ~what:"Gcloud_lwt"
            ~allow:client.allow_http op;
        op
      with
      | exception e -> Lwt.fail e
      | op ->
          runner_errors (fun () ->
              R.exchange
                (R.Client.with_ ~retry:R.no_retry
                   (R.Client.with_base_url client.runner None))
                op)
  end)

  include M

  let of_stream ?length s =
    Stream { read = (fun () -> Lwt_stream.get s); length }

  let download ?range client d =
    let chunks, push = Lwt_stream.create_bounded 4 in
    let failure = ref None in
    let head, head_w = Lwt.wait () in
    Lwt.async (fun () ->
        Lwt.catch
          (fun () ->
            Lwt.map
              (fun _ -> push#close)
              (download_to ?range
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

  let download_string ?range client d =
    let b = Buffer.create 65536 in
    Lwt.map
      (fun m -> (m, Buffer.contents b))
      (download_to ?range client d (fun s ->
           Buffer.add_string b s;
           Lwt.return ()))
end

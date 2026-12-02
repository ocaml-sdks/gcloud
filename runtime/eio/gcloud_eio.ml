type conn = Cloudflare_eio.t

let conn = Cloudflare_eio.make

module Io = struct
  include Cloudflare_eio.Io

  let protect x = x

  (* Direct style: callers cannot share a promise, so refreshes are
     serialised (as smaws_eio does). *)
  type mutex = Eio.Mutex.t

  let mutex = Eio.Mutex.create
  let with_lock m f = Eio.Mutex.use_ro m f
end

module Auth = Gcloud_auth.Make (Io)

let result f = try Ok (f ()) with Cloudflare_runtime.Error e -> Error e

let http ?timeout ?log ?user_agent ?(now = Unix.gettimeofday) conn =
  Auth.make_http ~now ~run:(fun ~timeout:t ~retry op ->
      let timeout = match t with Some _ -> t | None -> timeout in
      result (fun () ->
          Cloudflare_eio.run ?timeout ~retry ?log
            ~auth:
              (Gcloud_runtime.runner_auth ?user_agent Gcloud_runtime.Anonymous)
            conn op))

module Client = struct
  type credentials =
    | Static of Gcloud_runtime.auth
    | Provider of Auth.credentials

  type t = {
    runner : Cloudflare_eio.Client.t;
    credentials : credentials;
    quota_project : string option;
    retry : Cloudflare_runtime.Retry.t;
    conn : conn;
  }

  let make ?base_url ?timeout ?(retry = Gcloud_runtime.retry) ?log ?user_agent
      ?quota_project auth conn =
    {
      runner =
        Cloudflare_eio.Client.make ?base_url ?timeout ~retry ?log
          (Gcloud_runtime.runner_auth ?user_agent auth)
          conn;
      credentials = Static auth;
      quota_project;
      retry;
      conn;
    }

  let of_credentials ?base_url ?timeout ?(retry = Gcloud_runtime.retry) ?log
      ?user_agent c conn =
    {
      runner =
        Cloudflare_eio.Client.make ?base_url ?timeout ~retry ?log
          (Gcloud_runtime.runner_auth ?user_agent Gcloud_runtime.Anonymous)
          conn;
      credentials = Provider c;
      quota_project = None;
      retry;
      conn;
    }

  let default ?base_url ?timeout ?retry ?log ?user_agent ?scopes ?quota_project
      ?signer_of_pem conn =
    match
      Auth.default
        (http ?log ?user_agent conn)
        ?scopes ?quota_project ?signer_of_pem ()
    with
    | Ok c -> of_credentials ?base_url ?timeout ?retry ?log ?user_agent c conn
    | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.Auth e))

  let credentials c =
    match c.credentials with Provider p -> Some p | Static _ -> None
end

let run ?timeout ?idempotent (client : Client.t) op =
  let retry = Gcloud_runtime.retry_for ?idempotent client.retry op in
  let send op = Cloudflare_eio.Client.run ?timeout ~retry client.runner op in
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
      with Cloudflare_runtime.Error e ->
        raise (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e)))
  | Provider c -> (
      match
        Auth.authorize c (fun headers ->
            result (fun () -> send (Gcloud_runtime.with_headers headers op)))
      with
      | Ok v -> v
      | Error e -> raise (Gcloud_runtime.Error e))

module H = Gcloud_runtime.Helpers (struct
  type 'a io = 'a
  type client = Client.t

  let return x = x
  let bind x f = f x
  let fail = raise
  let catch = Io.catch
  let run = run
  let sleep (c : client) d = Cloudflare_eio.sleep c.conn d
  let now (c : client) = Cloudflare_eio.now c.conn
end)

let fold_pages = H.fold_pages
let all = H.all

let items client op =
  let rec from op () =
    let (p : _ Gcloud_runtime.Page.t) = run ~idempotent:true client op in
    let rest =
      match Gcloud_runtime.Page.next op p with
      | Some op -> from op
      | None -> Seq.empty
    in
    Seq.append (List.to_seq p.items) rest ()
  in
  from op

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
  with Cloudflare_runtime.Error e ->
    raise (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e))

(* [send op] with the client's credentials, as [run] sends requests. *)
let authorised (client : Client.t) send op =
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
    let run = run
    let sleep (c : client) d = Cloudflare_eio.sleep c.conn d
    let now (c : client) = Cloudflare_eio.now c.conn
    let retry_policy (c : Client.t) = c.retry

    (* To the session URI as given (no base URL override), without API key;
       without credentials at all unless asked. *)
    let exchange ?timeout ~credentials (client : Client.t) op =
      let config = Cloudflare_eio.Client.config client.runner in
      let auth =
        match config.auth with
        | Cloudflare_runtime.Headers h when not credentials ->
            Cloudflare_runtime.Headers
              (List.filter
                 (fun (k, _) -> String.lowercase_ascii k <> "authorization")
                 h)
        | a -> a
      in
      let runner =
        Cloudflare_eio.Client.of_config
          { config with base_url = None; auth }
          client.conn
      in
      let send op =
        let (r : Gcloud_runtime.raw) =
          Cloudflare_eio.Client.exchange ?timeout
            ~retry:Cloudflare_runtime.Retry.none runner op
        in
        (* So that a provider renews its token. *)
        if r.status = 401 && credentials then
          raise
            (Cloudflare_runtime.Error
               (Cloudflare_runtime.Retry.failure ~headers:r.headers
                  ~status:r.status r.body))
        else r
      in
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
          Cloudflare_eio.Client.download ?timeout
            ~retry:Cloudflare_runtime.Retry.none client.runner op
            (fun (d : Cloudflare_eio.download) ->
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

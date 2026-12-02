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

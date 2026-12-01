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

let run ?timeout (client : Client.t) op =
  let send op = Cloudflare_eio.Client.run ?timeout client.runner op in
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

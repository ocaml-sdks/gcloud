module Io = struct
  include Cloudflare_lwt.Io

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
      | Cloudflare_runtime.Error e -> Lwt.return (Error e) | e -> Lwt.fail e)

let http ?timeout ?log ?user_agent ?(now = Unix.gettimeofday) () =
  Auth.make_http ~now ~run:(fun ~timeout:t ~retry op ->
      let timeout = match t with Some _ -> t | None -> timeout in
      result
        (Cloudflare_lwt.run ?timeout ~retry ?log
           ~auth:
             (Gcloud_runtime.runner_auth ?user_agent Gcloud_runtime.Anonymous)
           op))

module Client = struct
  type credentials =
    | Static of Gcloud_runtime.auth
    | Provider of Auth.credentials

  type t = {
    runner : Cloudflare_lwt.Client.t;
    credentials : credentials;
    quota_project : string option;
  }

  let make ?base_url ?timeout ?(retry = Gcloud_runtime.retry) ?log ?user_agent
      ?quota_project auth =
    {
      runner =
        Cloudflare_lwt.Client.make ?base_url ?timeout ~retry ?log
          (Gcloud_runtime.runner_auth ?user_agent auth);
      credentials = Static auth;
      quota_project;
    }

  let of_credentials ?base_url ?timeout ?(retry = Gcloud_runtime.retry) ?log
      ?user_agent c =
    {
      runner =
        Cloudflare_lwt.Client.make ?base_url ?timeout ~retry ?log
          (Gcloud_runtime.runner_auth ?user_agent Gcloud_runtime.Anonymous);
      credentials = Provider c;
      quota_project = None;
    }

  let default ?base_url ?timeout ?retry ?log ?user_agent ?scopes ?quota_project
      ?signer_of_pem () =
    Lwt.bind
      (Auth.default (http ?log ?user_agent ()) ?scopes ?quota_project
         ?signer_of_pem ())
      (function
        | Ok c ->
            Lwt.return
              (of_credentials ?base_url ?timeout ?retry ?log ?user_agent c)
        | Error e -> Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.Auth e)))

  let credentials c =
    match c.credentials with Provider p -> Some p | Static _ -> None
end

let run ?timeout (client : Client.t) op =
  let send op = Cloudflare_lwt.Client.run ?timeout client.runner op in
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
          | Cloudflare_runtime.Error e ->
              Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e))
          | e -> Lwt.fail e)
  | Provider c ->
      Lwt.bind
        (Auth.authorize c (fun headers ->
             result (send (Gcloud_runtime.with_headers headers op))))
        (function
          | Ok v -> Lwt.return v | Error e -> Lwt.fail (Gcloud_runtime.Error e))

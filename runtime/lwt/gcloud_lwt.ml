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
    retry : Cloudflare_runtime.Retry.t;
  }

  let make ?base_url ?timeout ?(retry = Gcloud_runtime.retry) ?log ?user_agent
      ?quota_project auth =
    {
      runner =
        Cloudflare_lwt.Client.make ?base_url ?timeout ~retry ?log
          (Gcloud_runtime.runner_auth ?user_agent auth);
      credentials = Static auth;
      quota_project;
      retry;
    }

  let of_credentials ?base_url ?timeout ?(retry = Gcloud_runtime.retry) ?log
      ?user_agent c =
    {
      runner =
        Cloudflare_lwt.Client.make ?base_url ?timeout ~retry ?log
          (Gcloud_runtime.runner_auth ?user_agent Gcloud_runtime.Anonymous);
      credentials = Provider c;
      quota_project = None;
      retry;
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

let run ?timeout ?idempotent (client : Client.t) op =
  let retry = Gcloud_runtime.retry_for ?idempotent client.retry op in
  let send op = Cloudflare_lwt.Client.run ?timeout ~retry client.runner op in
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

module H = Gcloud_runtime.Helpers (struct
  type 'a io = 'a Lwt.t
  type client = Client.t

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch
  let run = run
  let sleep _ d = Cloudflare_lwt.sleep d
  let now _ = Cloudflare_lwt.now ()
end)

let fold_pages = H.fold_pages
let all = H.all

let items client op =
  let rec from op () =
    Lwt.bind (run ~idempotent:true client op)
      (fun (p : _ Gcloud_runtime.Page.t) ->
        let rest =
          match Gcloud_runtime.Page.next op p with
          | Some op -> from op
          | None -> Lwt_seq.empty
        in
        Lwt_seq.append (Lwt_seq.of_list p.items) rest ())
  in
  from op

module Operation = struct
  let poll = H.poll
  let cancel = H.cancel
  let wait = H.wait

  let run_and_wait ?timeout ?deadline ?backoff ?cancel_on_timeout client op =
    Lwt.bind (run ?timeout client op)
      (wait ?deadline ?backoff ?cancel_on_timeout client)
end

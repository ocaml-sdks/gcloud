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

(* Media *)

let runner_errors f =
  Lwt.catch f (function
    | Cloudflare_runtime.Error e ->
        Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e))
    | e -> Lwt.fail e)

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
  | Provider c ->
      Lwt.bind
        (Auth.authorize c (fun headers ->
             result (send (Gcloud_runtime.with_headers headers op))))
        (function
          | Ok v -> Lwt.return v | Error e -> Lwt.fail (Gcloud_runtime.Error e))

let lowercase = List.map (fun (k, v) -> (String.lowercase_ascii k, v))

module Media = struct
  module M = Gcloud_media.Make (struct
    type 'a io = 'a Lwt.t
    type client = Client.t

    let return = Lwt.return
    let bind = Lwt.bind
    let fail = Lwt.fail
    let catch = Lwt.catch
    let run = run
    let sleep _ d = Cloudflare_lwt.sleep d
    let now _ = Cloudflare_lwt.now ()
    let retry_policy (c : Client.t) = c.retry

    (* To the session URI as given (no base URL override), without API key;
       without credentials at all unless asked. *)
    let exchange ?timeout ~credentials (client : Client.t) op =
      let config = Cloudflare_lwt.Client.config client.runner in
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
        Cloudflare_lwt.Client.of_config { config with base_url = None; auth }
      in
      let send op =
        Lwt.bind
          (Cloudflare_lwt.Client.exchange ?timeout
             ~retry:Cloudflare_runtime.Retry.none runner op)
          (fun (r : Gcloud_runtime.raw) ->
            (* So that a provider renews its token. *)
            if r.status = 401 && credentials then
              Lwt.fail
                (Cloudflare_runtime.Error
                   (Cloudflare_runtime.Retry.failure ~headers:r.headers
                      ~status:r.status r.body))
            else Lwt.return r)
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
      Lwt.bind
        (authorised client
           (Cloudflare_lwt.Client.download ?timeout
              ~retry:Cloudflare_runtime.Retry.none client.runner)
           op)
        (fun (d : Cloudflare_lwt.download) ->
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

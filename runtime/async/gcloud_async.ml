open Async_kernel

module Io = struct
  include Cloudflare_async.Io

  (* Deferreds cannot be cancelled. *)
  let protect x = x

  (* Callers share the refresh in flight. *)
  type mutex = unit

  let mutex () = ()
  let with_lock () f = f ()
end

module Auth = Gcloud_auth.Make (Io)

let result f =
  Deferred.map (Monitor.try_with ~extract_exn:true f) ~f:(function
    | Ok v -> Ok v
    | Error (Cloudflare_runtime.Error e) -> Error e
    | Error e -> raise e)

let http ?timeout ?log ?user_agent ?(now = Unix.gettimeofday) () =
  Auth.make_http ~now ~run:(fun ~timeout:t ~retry op ->
      let timeout = match t with Some _ -> t | None -> timeout in
      result (fun () ->
          Cloudflare_async.run ?timeout ~retry ?log
            ~auth:
              (Gcloud_runtime.runner_auth ?user_agent Gcloud_runtime.Anonymous)
            op))

module Client = struct
  type credentials =
    | Static of Gcloud_runtime.auth
    | Provider of Auth.credentials

  type t = {
    runner : Cloudflare_async.Client.t;
    credentials : credentials;
    retry : Cloudflare_runtime.Retry.t;
  }

  let make ?base_url ?timeout ?(retry = Gcloud_runtime.retry) ?log ?user_agent
      auth =
    {
      runner =
        Cloudflare_async.Client.make ?base_url ?timeout ~retry ?log
          (Gcloud_runtime.runner_auth ?user_agent auth);
      credentials = Static auth;
      retry;
    }

  let of_credentials ?base_url ?timeout ?(retry = Gcloud_runtime.retry) ?log
      ?user_agent c =
    {
      runner =
        Cloudflare_async.Client.make ?base_url ?timeout ~retry ?log
          (Gcloud_runtime.runner_auth ?user_agent Gcloud_runtime.Anonymous);
      credentials = Provider c;
      retry;
    }
end

let run ?timeout ?idempotent (client : Client.t) op =
  let retry = Gcloud_runtime.retry_for ?idempotent client.retry op in
  let send op =
    result (fun () ->
        Cloudflare_async.Client.run ?timeout ~retry client.runner op)
  in
  let finish = function
    | Ok v -> v
    | Error e -> raise (Gcloud_runtime.Error e)
  in
  match client.credentials with
  | Static auth ->
      Deferred.map
        (send (Gcloud_runtime.authorize auth op))
        ~f:(fun r -> finish (Result.map_error Gcloud_runtime.of_runner_error r))
  | Provider c ->
      Deferred.map
        (Auth.authorize c (fun headers ->
             send (Gcloud_runtime.with_headers headers op)))
        ~f:finish

module H = Gcloud_runtime.Helpers (struct
  type 'a io = 'a Deferred.t
  type client = Client.t

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let fail = Io.fail
  let catch = Io.catch
  let run = run
  let sleep _ d = Clock_ns.after (Core.Time_ns.Span.of_sec d)
  let now _ = Unix.gettimeofday ()
end)

let fold_pages = H.fold_pages
let all = H.all

let items client op =
  Pipe.create_reader ~close_on_exception:false (fun w ->
      H.fold_pages client
        (fun () (p : _ Gcloud_runtime.Page.t) ->
          Pipe.transfer_in w ~from:(Core.Queue.of_list p.items))
        () op)

module Operation = struct
  let poll = H.poll
  let cancel = H.cancel
  let wait = H.wait

  let run_and_wait ?timeout ?deadline ?backoff ?cancel_on_timeout client op =
    Deferred.bind (run ?timeout client op) ~f:(fun o ->
        wait ?deadline ?backoff ?cancel_on_timeout client o)
end

(* Media *)

let runner_errors f =
  Deferred.map (result f) ~f:(function
    | Ok v -> v
    | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e)))

(* [send op] with the client's credentials, as [run] sends requests. *)
let authorised (client : Client.t) send op =
  match client.credentials with
  | Static auth ->
      runner_errors (fun () -> send (Gcloud_runtime.authorize auth op))
  | Provider c ->
      Deferred.map
        (Auth.authorize c (fun headers ->
             result (fun () -> send (Gcloud_runtime.with_headers headers op))))
        ~f:(function Ok v -> v | Error e -> raise (Gcloud_runtime.Error e))

module Media = struct
  module M = Gcloud_media.Make (struct
    type 'a io = 'a Deferred.t
    type client = Client.t

    let return = Deferred.return
    let bind x f = Deferred.bind x ~f
    let fail = Io.fail
    let catch = Io.catch
    let run = run
    let sleep _ d = Clock_ns.after (Core.Time_ns.Span.of_sec d)
    let now _ = Unix.gettimeofday ()
    let retry_policy (c : Client.t) = c.retry

    (* To the session URI as given (no base URL override), without API key;
       without credentials at all unless asked. *)
    let exchange ?timeout ~credentials (client : Client.t) op =
      let config = Cloudflare_async.Client.config client.runner in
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
        Cloudflare_async.Client.of_config { config with base_url = None; auth }
      in
      let send op =
        Deferred.map
          (Cloudflare_async.Client.exchange ?timeout
             ~retry:Cloudflare_runtime.Retry.none runner op)
          ~f:(fun (r : Gcloud_runtime.raw) ->
            (* So that a provider renews its token. *)
            if r.status = 401 && credentials then
              raise
                (Cloudflare_runtime.Error
                   (Cloudflare_runtime.Retry.failure ~headers:r.headers
                      ~status:r.status r.body))
            else r)
      in
      match client.credentials with
      | Provider _ when credentials -> authorised client send op
      | Static _ | Provider _ -> runner_errors (fun () -> send op)

    let with_body ?timeout (client : Client.t) op f =
      Deferred.bind
        (authorised client
           (Cloudflare_async.Client.download ?timeout
              ~retry:Cloudflare_runtime.Retry.none client.runner)
           op)
        ~f:(fun (d : Cloudflare_async.download) ->
          let read () =
            Deferred.bind (Pipe.read d.body) ~f:(function
              | `Ok s -> return (Some s)
              | `Eof ->
                  Deferred.map d.transfer ~f:(function
                    | Ok () -> None
                    | Error e ->
                        raise
                          (Gcloud_runtime.Error
                             (Gcloud_runtime.of_runner_error e))))
          in
          Monitor.protect
            ~finally:(fun () ->
              Pipe.close_read d.body;
              return ())
            (fun () ->
              f d.status
                (List.map
                   (fun (k, v) -> (String.lowercase_ascii k, v))
                   d.headers)
                read))
  end)

  include M

  let of_pipe ?length p =
    Stream
      {
        read =
          (fun () ->
            Deferred.map (Pipe.read p) ~f:(function
              | `Ok s -> Some s
              | `Eof -> None));
        length;
      }

  let download_string ?range ?retry ?timeout client d =
    let b = Buffer.create 65536 in
    Deferred.map
      (download_to ?range ?retry ?timeout client d (fun s ->
           Buffer.add_string b s;
           return ()))
      ~f:(fun m -> (m, Buffer.contents b))

  let download ?range ?retry ?timeout client d =
    let head = Ivar.create () in
    let body =
      Pipe.create_reader ~close_on_exception:true (fun w ->
          Deferred.bind
            (Monitor.try_with ~extract_exn:true (fun () ->
                 download_to ?range ?retry ?timeout
                   ~on_head:(fun m ->
                     Ivar.fill_if_empty head (Ok m);
                     return ())
                   client d
                   (fun s -> Pipe.write_if_open w s)))
            ~f:(function
              | Ok _ -> return ()
              | Error e when Ivar.is_empty head ->
                  Ivar.fill_if_empty head (Error e);
                  return ()
              | Error e -> raise e))
    in
    Deferred.map (Ivar.read head) ~f:(function
      | Ok m -> (m, body)
      | Error e -> raise e)
end

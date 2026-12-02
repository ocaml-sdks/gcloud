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

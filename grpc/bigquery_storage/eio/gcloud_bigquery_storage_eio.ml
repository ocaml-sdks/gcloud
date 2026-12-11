module Runner = struct
  type 'a io = 'a

  let return = Gcloud_grpc_eio.Runner.return
  let bind = Gcloud_grpc_eio.Runner.bind
  let fail = Gcloud_grpc_eio.Runner.fail
  let catch = Gcloud_grpc_eio.Runner.catch
  let wait = Gcloud_grpc_eio.Runner.wait
  let now = Gcloud_grpc_eio.Runner.now

  type scope = Eio.Switch.t

  let spawn sw f =
    Eio.Fiber.fork_daemon ~sw (fun () ->
        f ();
        `Stop_daemon)

  let timer sw d f =
    let cancelled = ref false in
    let context = ref None in
    Eio.Fiber.fork_daemon ~sw (fun () ->
        (try
           Eio.Cancel.sub (fun c ->
               context := Some c;
               if not !cancelled then (
                 Eio_unix.sleep d;
                 if not !cancelled then f ()))
         with Eio.Cancel.Cancelled _ when !cancelled -> ());
        `Stop_daemon);
    fun () ->
      if not !cancelled then (
        cancelled := true;
        Option.iter (fun c -> Eio.Cancel.cancel c Exit) !context)

  type 'a scoped = sw:Eio.Switch.t -> 'a

  let scoped f ~sw = f sw
  let with_scope f = Eio.Switch.run f
  let on_release sw f = Eio.Switch.on_release sw f
end

include Gcloud_bigquery_storage.Make (Runner) (Gcloud_grpc_eio)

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
end

include Gcloud_pubsub_grpc.Make (Runner) (Gcloud_grpc_eio)

let subscribe ?settings ?project ?on_event ?grace channel subscription handler =
  let sub = ref None in
  let ended, set_ended = Eio.Promise.create () in
  Eio.Switch.run @@ fun sw ->
  (* The subscriber's fibres (streams, timers, unary calls, handlers) run in
     a switch of their own, held by a fibre in a protected context: the
     caller's cancellation does not reach them. [start] does not block: the
     subscriber is known when [fork] returns. *)
  Eio.Fiber.fork ~sw (fun () ->
      let r =
        match
          Eio.Switch.run_protected (fun sw ->
              let t =
                Subscriber.start ~sw ?settings ?project ?on_event channel
                  subscription handler
              in
              sub := Some t;
              (* When it returns, the switch's fibres still running (handlers
                 past the grace) are cancelled. *)
              Subscriber.wait t)
        with
        | () -> Ok ()
        | exception e -> Error e
      in
      Eio.Promise.resolve set_ended r);
  let result r = match r with Ok () -> () | Error e -> raise e in
  match !sub with
  | None -> result (Eio.Promise.await ended)
  | Some t -> (
      match Eio.Promise.await ended with
      | r -> result r
      | exception (Eio.Cancel.Cancelled _ as e) ->
          let bt = Printexc.get_raw_backtrace () in
          Eio.Cancel.protect (fun () ->
              (try Subscriber.stop ?grace t with _ -> ());
              ignore (Eio.Promise.await ended : (unit, exn) result));
          Printexc.raise_with_backtrace e bt)

let emulator_channel ?getenv ?config ?on_event ~sw ~net ~clock () =
  Option.map
    (fun (host, port) ->
      Gcloud_grpc_eio.channel ?config ~port ~transport:Gcloud_grpc.Client.Plain
        ?on_event ~sw ~net ~clock host)
    (Gcloud_pubsub_grpc.emulator_host ?getenv ())

(** Pub/Sub's streaming subscriber with Eio ({!Gcloud_pubsub_grpc}), in
    direct style. Failures raise {!Gcloud_runtime.exception-Error}. The
    channel is [Gcloud_grpc_eio]'s.

    Two forms, which differ in what a cancellation does:

    - {!subscribe} runs a subscriber in the calling fibre, its fibres in a
      switch of its own. Cancelling the fibre stops the subscriber
      gracefully ({!Subscriber.stop}): the running handlers finish, the
      acks are sent, the other messages are given back at once; then the
      cancellation goes on. For a worker that runs until its program is
      told to end.
    - {!Subscriber.start} and {!Subscriber.create} take a switch ([~sw]):
      the subscriber's fibres (streams' readers and writers, timers,
      handlers) run there. {!Subscriber.stop} stops it gracefully; when
      the switch is cancelled, the subscriber ends at once with it:
      handlers are cancelled, nothing more is sent, and the messages it
      held come back after their deadline (acks not yet sent are lost:
      the messages may be delivered again). For a subscriber stopped
      explicitly, or whose end needs no grace.

    The channel's switch may be the subscriber's ([~sw]) with the second
    form; with {!subscribe}, the cancellation must not reach the
    channel's switch (cancel the fibre, as [Eio.Fiber.first] does, not the
    channel's switch), or nothing more can be sent.

    {[
      Eio.Switch.run @@ fun sw ->
      let ch =
        Gcloud_grpc_eio.default_channel ~sw ~net ~clock "pubsub.googleapis.com"
      in
      let s =
        Gcloud_pubsub_grpc_eio.Subscriber.start ~sw ch ~project
          "orders-worker" (fun m -> print_endline m.data)
      in
      Gcloud_pubsub_grpc_eio.Subscriber.wait s
    ]} *)

include
  Gcloud_pubsub_grpc.S
    with type 'a io = 'a
     and type 'a scoped = sw:Eio.Switch.t -> 'a
     and type channel = Gcloud_grpc_eio.Channel.t

val emulator_channel :
  ?getenv:(string -> string option) ->
  ?config:Gcloud_grpc.Client.config ->
  ?on_event:(Gcloud_grpc.Client.event -> unit) ->
  sw:Eio.Switch.t ->
  net:_ Eio.Net.t ->
  clock:_ Eio.Time.clock ->
  unit ->
  Gcloud_grpc_eio.Channel.t option
(** A channel to the emulator of [PUBSUB_EMULATOR_HOST], if set
    ({!Gcloud_pubsub_grpc.emulator_host}): in clear, without credentials.
    Raises [Invalid_argument] if the variable has no port. *)

val subscribe :
  ?settings:Gcloud_pubsub_grpc.settings ->
  ?project:string ->
  ?on_event:(Gcloud_pubsub_grpc.event -> unit) ->
  ?grace:float ->
  channel ->
  string ->
  (Gcloud_pubsub.message -> unit) ->
  unit
(** {!Subscriber.start}, then {!Subscriber.wait}, in the calling fibre:
    runs the subscriber until it fails (raising its error). Its fibres run
    in a switch of its own, in a context the caller's cancellation does not
    reach. Cancelling the calling fibre stops the subscriber
    ({!Subscriber.stop} with [grace]) before the cancellation goes on:
    [subscribe] raises [Eio.Cancel.Cancelled] once the stop is done.
    Meanwhile the streams are half-closed, the messages waiting are
    nacked, the running handlers are not cancelled and have [grace]
    seconds to finish (their acks are sent), the messages of those still
    running after it are nacked, and the stop waits for its last requests
    (bounded as {!Subscriber.stop} says); then the handlers still running
    are cancelled with the subscriber's switch. A cancellation reaches a
    fibre once: a second one has no effect, and [grace] is what bounds the
    handlers' time. With no stream open (reopening), the stop takes no
    longer than its last requests.

    {[
      Eio.Fiber.first
        (fun () ->
          Gcloud_pubsub_grpc_eio.subscribe ~grace:10. ch ~project
            "orders-worker" (fun m -> print_endline m.data))
        (fun () -> Eio.Time.sleep clock 30.)
    ]} *)

(** The runner this is {!Gcloud_pubsub_grpc.Make} of: [Gcloud_grpc_eio]'s
    waiting, fibres of a switch, timers on [Eio_unix.sleep]. *)
module Runner :
  Gcloud_pubsub_grpc.RUNNER
    with type 'a io = 'a
     and type scope = Eio.Switch.t
     and type 'a scoped = sw:Eio.Switch.t -> 'a

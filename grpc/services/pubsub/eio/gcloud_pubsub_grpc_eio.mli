(** Pub/Sub's streaming subscriber with Eio ({!Gcloud_pubsub_grpc}), in
    direct style.

    A subscriber belongs to a switch ([~sw]): its fibres (streams' readers
    and writers, timers, handlers) run there. {!Subscriber.stop} stops it
    gracefully; when the switch is cancelled, the subscriber ends at once
    with it: handlers are cancelled, nothing more is sent, and the
    messages it held come back after their deadline (acks not yet sent
    are lost: the messages may be delivered again). Failures raise
    {!Gcloud_runtime.exception-Error}. The channel is [Gcloud_grpc_eio]'s
    (its own switch may be the same).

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

(** The runner this is {!Gcloud_pubsub_grpc.Make} of: [Gcloud_grpc_eio]'s
    waiting, fibres of a switch, timers on [Eio_unix.sleep]. *)
module Runner :
  Gcloud_pubsub_grpc.RUNNER
    with type 'a io = 'a
     and type scope = Eio.Switch.t
     and type 'a scoped = sw:Eio.Switch.t -> 'a

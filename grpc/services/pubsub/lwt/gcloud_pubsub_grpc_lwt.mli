(** Pub/Sub's streaming subscriber with Lwt ({!Gcloud_pubsub_grpc}).

    Its tasks are Lwt promises ([Lwt.async]); failures are Lwt failures
    with {!Gcloud_runtime.exception-Error}. The channel is
    [Gcloud_grpc_lwt]'s:

    {[
      let* ch = Gcloud_grpc_lwt.default_channel "pubsub.googleapis.com" in
      Gcloud_pubsub_grpc_lwt.subscribe ch ~project "orders-worker" (fun m ->
          Lwt_io.printl m.data)
    ]} *)

include
  Gcloud_pubsub_grpc.S
    with type 'a io = 'a Lwt.t
     and type 'a scoped = 'a
     and type channel = Gcloud_grpc_lwt.Channel.t

val emulator_channel :
  ?getenv:(string -> string option) ->
  ?config:Gcloud_grpc.Client.config ->
  ?on_event:(Gcloud_grpc.Client.event -> unit) ->
  unit ->
  Gcloud_grpc_lwt.Channel.t option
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
  (Gcloud_pubsub.message -> unit Lwt.t) ->
  unit Lwt.t
(** {!Subscriber.start}, then {!Subscriber.wait}: a promise that runs the
    subscriber until it fails (rejected with its error). Cancelling it
    ([Lwt.cancel]) stops the subscriber ({!Subscriber.stop} with [grace]),
    in the background: the promise is rejected with [Lwt.Canceled] at once.
    Meanwhile the streams are half-closed, the messages waiting are
    nacked, the running handlers are not cancelled and have [grace]
    seconds to finish (their acks are sent), the messages of those still
    running after it are nacked, and the stop waits for its last requests
    (bounded as {!Subscriber.stop} says). *)

(** The runner this is {!Gcloud_pubsub_grpc.Make} of: [Gcloud_grpc_lwt]'s. *)
module Runner :
  Gcloud_pubsub_grpc.RUNNER
    with type 'a io = 'a Lwt.t
     and type scope = unit
     and type 'a scoped = 'a

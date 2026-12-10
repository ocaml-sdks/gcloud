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
    subscriber until it fails. Cancelling it ([Lwt.cancel]) stops the
    subscriber ({!Subscriber.stop} with [grace]), in the background. *)

(** The runner this is {!Gcloud_pubsub_grpc.Make} of: [Gcloud_grpc_lwt]'s. *)
module Runner :
  Gcloud_pubsub_grpc.RUNNER
    with type 'a io = 'a Lwt.t
     and type scope = unit
     and type 'a scoped = 'a

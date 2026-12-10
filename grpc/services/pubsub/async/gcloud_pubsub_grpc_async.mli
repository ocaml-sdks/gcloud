(** Pub/Sub's streaming subscriber with Async ({!Gcloud_pubsub_grpc}).

    Its tasks are Deferreds ([don't_wait_for]); failures are raised
    ({!Gcloud_runtime.exception-Error}) to the current monitor. A
    subscriber runs until {!Subscriber.stop} (Async has no cancellation of
    a Deferred), or a status that is not retried. The channel is
    [Gcloud_grpc_async]'s. *)

include
  Gcloud_pubsub_grpc.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type 'a scoped = 'a
     and type channel = Gcloud_grpc_async.Channel.t

(** The runner this is {!Gcloud_pubsub_grpc.Make} of: [Gcloud_grpc_async]'s. *)
module Runner :
  Gcloud_pubsub_grpc.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type scope = unit
     and type 'a scoped = 'a

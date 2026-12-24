(** Pub/Sub with Async ({!Gcloud_pubsub}).

    Failures raise
    {!Gcloud_runtime.exception-Error} to the current monitor; a publisher's promises
    are deferred results ([Ok id] or [Error e]); publishers and subscribers
    need no scope; pipes carry errors as their last element. *)

include
  Gcloud_pubsub.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t
     and type 'a promise = ('a, exn) result Async_kernel.Deferred.t
     and type 'a scoped = 'a

(** The runner this is {!Gcloud_pubsub.Make} of: tasks with
    [don't_wait_for]. *)
module Runner :
  Gcloud_pubsub.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t
     and type 'a promise = ('a, exn) result Async_kernel.Deferred.t
     and type 'a scoped = 'a
     and type scope = unit

val emulator_client :
  ?getenv:(string -> string option) -> unit -> Gcloud_async.Client.t option
(** An anonymous client to the emulator of [PUBSUB_EMULATOR_HOST], if set,
    which may be on another host: it allows plain http ([~allow_http:true]). *)

val topics :
  ?project:string ->
  ?page_size:int ->
  client ->
  (Gcloud_pubsub_v1.Topic.t, exn) result Async_kernel.Pipe.Reader.t
(** The project's topics: [Ok] items, then [Error e] as the last element
    if a page cannot be fetched. *)

val subscriptions :
  ?project:string ->
  ?page_size:int ->
  client ->
  (Gcloud_pubsub_v1.Subscription.t, exn) result Async_kernel.Pipe.Reader.t
(** The project's subscriptions. *)

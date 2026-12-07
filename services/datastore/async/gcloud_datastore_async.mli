(** Datastore with Async ({!Gcloud_datastore}).

    For example, [Gcloud_datastore_async.get client (Gcloud_datastore.key p ["Task", Name "t1"])].
    Failures are exceptions in the deferred ({!Gcloud_runtime.exception-Error});
    Async has no cancellation. *)

include
  Gcloud_datastore.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t

(** The runner this is {!Gcloud_datastore.Make} of. *)
module Runner :
  Gcloud_datastore.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t

val results :
  ?read:Gcloud_datastore.read ->
  client ->
  Gcloud_datastore.Query.t ->
  (Gcloud_datastore.entity_result, exn) result Async_kernel.Pipe.Reader.t
(** A query's results, as {!fold_query}, a batch requested when the previous
    one is consumed; a failure as the last element. *)

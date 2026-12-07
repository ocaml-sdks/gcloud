(** Firestore with Async ({!Gcloud_firestore}).

    For example, [Gcloud_firestore_async.get client (Gcloud_firestore.doc users "alice")].
    Failures raise {!Gcloud_runtime.exception-Error} to the current
    monitor; pipes carry them as their last element. Async has no
    cancellation: a transaction is rolled back after a failure only. *)

include
  Gcloud_firestore.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t

(** The runner this is {!Gcloud_firestore.Make} of. *)
module Runner :
  Gcloud_firestore.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t

val documents :
  ?page_size:int ->
  ?mask:Gcloud_firestore.Field_path.t list ->
  ?read_time:Ptime.t ->
  ?show_missing:bool ->
  client ->
  Gcloud_firestore.collection ->
  (Gcloud_firestore.document, exn) result Async_kernel.Pipe.Reader.t
(** The documents of a collection, as {!fold_documents}: [Ok] documents,
    then [Error e] as the last element if a page cannot be fetched. Closing
    the pipe stops the fetching. *)

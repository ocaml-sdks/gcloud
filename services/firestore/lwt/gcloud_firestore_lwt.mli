(** Firestore with Lwt ({!Gcloud_firestore}).

    For example, [Gcloud_firestore_lwt.get client (Gcloud_firestore.doc users "alice")].
    Failures are Lwt failures with {!Gcloud_runtime.exception-Error}.
    Cancelling the promise of {!Gcloud_firestore.S.run_transaction} rolls the transaction back
    (a rollback request, which the cancellation does not stop). *)

include
  Gcloud_firestore.S
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t

(** The runner this is {!Gcloud_firestore.Make} of. *)
module Runner :
  Gcloud_firestore.RUNNER
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t

val documents :
  ?page_size:int ->
  ?mask:Gcloud_firestore.Field_path.t list ->
  ?read_time:Ptime.t ->
  ?show_missing:bool ->
  client ->
  Gcloud_firestore.collection ->
  Gcloud_firestore.document Lwt_seq.t
(** The documents of a collection, as {!fold_documents}, a page fetched when
    the previous one is consumed. *)

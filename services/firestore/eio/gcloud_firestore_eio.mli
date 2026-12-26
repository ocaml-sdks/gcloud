(** Firestore with Eio ({!Gcloud_firestore}), in direct style.

    For example, [Gcloud_firestore_eio.get client (Gcloud_firestore.doc users "alice")].
    Failures raise {!Gcloud_runtime.exception-Error}. Cancelling the fiber
    running {!Gcloud_firestore.S.run_transaction} rolls the transaction back (a rollback
    request, protected from the cancellation, with a timeout of 10 s).
    It is sent too when the switch given to [Gcloud_eio.make] is
    cancelled (another of its fibres failing, for example), and the
    switch ends after it. *)

include
  Gcloud_firestore.S with type 'a io = 'a and type client = Gcloud_eio.Client.t

(** The runner this is {!Gcloud_firestore.Make} of. *)
module Runner :
  Gcloud_firestore.RUNNER
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t

val documents :
  ?page_size:int ->
  ?mask:Gcloud_firestore.Field_path.t list ->
  ?read_time:Ptime.t ->
  ?show_missing:bool ->
  client ->
  Gcloud_firestore.collection ->
  Gcloud_firestore.document Seq.t
(** The documents of a collection, as {!fold_documents}, a page fetched when
    the previous one is consumed (in the fiber consuming them, which gets
    the exceptions). *)

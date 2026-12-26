(** Datastore with Eio ({!Gcloud_datastore}).

    For example, [Gcloud_datastore_eio.get client (Gcloud_datastore.key p ["Task", Name "t1"])].
    Failures are exceptions ({!Gcloud_runtime.exception-Error}). Cancelling
    the fiber running {!Gcloud_datastore.S.run_transaction} rolls the
    transaction back (a rollback request, protected from the
    cancellation). It is sent too when the switch given to
    [Gcloud_eio.make] is cancelled (another of its fibres failing, for
    example), and the switch ends after it. *)

include
  Gcloud_datastore.S with type 'a io = 'a and type client = Gcloud_eio.Client.t

(** The runner this is {!Gcloud_datastore.Make} of. *)
module Runner :
  Gcloud_datastore.RUNNER
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t

val results :
  ?read:Gcloud_datastore.read ->
  client ->
  Gcloud_datastore.Query.t ->
  Gcloud_datastore.entity_result Seq.t
(** A query's results, as {!fold_query}, a batch requested when the previous
    one is consumed (in the fiber consuming the sequence). *)

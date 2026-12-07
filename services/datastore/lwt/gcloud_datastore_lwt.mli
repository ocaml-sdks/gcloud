(** Datastore with Lwt ({!Gcloud_datastore}).

    For example, [Gcloud_datastore_lwt.get client (Gcloud_datastore.key p ["Task", Name "t1"])].
    Failures are Lwt failures with {!Gcloud_runtime.exception-Error}.
    Cancelling the promise of {!Gcloud_datastore.S.run_transaction} rolls the
    transaction back (a rollback request, which the cancellation does not
    stop). *)

include
  Gcloud_datastore.S
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t

(** The runner this is {!Gcloud_datastore.Make} of. *)
module Runner :
  Gcloud_datastore.RUNNER
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t

val results :
  ?read:Gcloud_datastore.read ->
  client ->
  Gcloud_datastore.Query.t ->
  Gcloud_datastore.entity_result Lwt_seq.t
(** A query's results, as {!fold_query}, a batch requested when the previous
    one is consumed. *)

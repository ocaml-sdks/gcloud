(** The BigQuery Storage Read API with Lwt ({!Gcloud_bigquery_storage}).

    A reader's streams are Lwt promises ([Lwt.async]); failures are Lwt
    failures with {!Gcloud_runtime.exception-Error}. Cancelling a fold
    ([Lwt.cancel]) closes its reader: its calls are cancelled. The channel
    is [Gcloud_grpc_lwt]'s:

    {[
      let* ch = Gcloud_grpc_lwt.default_channel "bigquerystorage.googleapis.com" in
      let* session = Gcloud_bigquery_storage_lwt.create_session ch ~project ~dataset "t" in
      Gcloud_bigquery_storage_lwt.fold_rows ch session
        (fun n _row -> Lwt.return (n + 1))
        0
    ]} *)

include
  Gcloud_bigquery_storage.S
    with type 'a io = 'a Lwt.t
     and type 'a scoped = 'a
     and type channel = Gcloud_grpc_lwt.Channel.t

(** The runner this is {!Gcloud_bigquery_storage.Make} of. *)
module Runner :
  Gcloud_bigquery_storage.RUNNER
    with type 'a io = 'a Lwt.t
     and type scope = unit
     and type 'a scoped = 'a

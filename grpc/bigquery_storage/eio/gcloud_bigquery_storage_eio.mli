(** The BigQuery Storage Read API with Eio ({!Gcloud_bigquery_storage}).

    Operations block the calling fibre; failures are raised
    ({!Gcloud_runtime.exception-Error}). A reader's fibres run in the
    switch given to {!Reader.create}, and end with it; a fold runs its
    reader in a switch of its own, so that leaving it, by its end, an
    exception or the fibre's cancellation, cancels the calls. The channel
    is [Gcloud_grpc_eio]'s:

    {[
      Eio.Switch.run @@ fun sw ->
      let ch = Gcloud_grpc_eio.default_channel ~sw ~net ~clock "bigquerystorage.googleapis.com" in
      let session = Gcloud_bigquery_storage_eio.create_session ch ~project ~dataset "t" in
      Gcloud_bigquery_storage_eio.fold_rows ch session (fun n _row -> n + 1) 0
    ]} *)

include
  Gcloud_bigquery_storage.S
    with type 'a io = 'a
     and type 'a scoped = sw:Eio.Switch.t -> 'a
     and type channel = Gcloud_grpc_eio.Channel.t

(** The runner this is {!Gcloud_bigquery_storage.Make} of. *)
module Runner :
  Gcloud_bigquery_storage.RUNNER
    with type 'a io = 'a
     and type scope = Eio.Switch.t
     and type 'a scoped = sw:Eio.Switch.t -> 'a

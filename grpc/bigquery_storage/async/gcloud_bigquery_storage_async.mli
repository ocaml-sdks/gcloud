(** The BigQuery Storage Read API with Async ({!Gcloud_bigquery_storage}).

    A reader's streams are Deferreds ([don't_wait_for]); failures are
    raised ({!Gcloud_runtime.exception-Error}). Async has no cancellation
    of a Deferred: a fold ends when its function fails (its reader then
    closed), a reader with {!Reader.close}, the pipe of {!rows} when its
    reader closes it. The channel is [Gcloud_grpc_async]'s. *)

include
  Gcloud_bigquery_storage.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type 'a scoped = 'a
     and type channel = Gcloud_grpc_async.Channel.t

(** The runner this is {!Gcloud_bigquery_storage.Make} of. *)
module Runner :
  Gcloud_bigquery_storage.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type scope = unit
     and type 'a scoped = 'a

val rows :
  ?settings:Gcloud_bigquery_storage.settings ->
  ?on_event:(Gcloud_bigquery_storage.event -> unit) ->
  ?streams:int list ->
  channel ->
  Gcloud_bigquery_storage.session ->
  Gcloud_bigquery.Row.t Async_kernel.Pipe.Reader.t
  * (unit, exn) result Async_kernel.Deferred.t
(** The session's rows in a pipe ({!fold_rows}: each written once the one
    before is read), and how the read ended: [Ok ()] once every row is
    written, or once the pipe's reader closed it (the calls then
    cancelled at the next row); [Error e] if it failed. The pipe is closed
    in every case. *)

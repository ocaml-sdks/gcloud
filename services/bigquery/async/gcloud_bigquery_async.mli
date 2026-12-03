(** BigQuery with Async: {!Gcloud_bigquery.S} over [Gcloud_async]. *)

include
  Gcloud_bigquery.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t

val rows :
  t ->
  Gcloud_bigquery.page ->
  (Gcloud_bigquery.Row.t, exn) result Async_kernel.Pipe.Reader.t
(** The rows of this page and the following ones, fetching pages as the
    pipe is read (as [Gcloud_async.items]): [Ok] rows, then [Error e] as the
    last element if a page cannot be fetched. Closing the pipe stops the
    fetching. *)

(** What {!Gcloud_bigquery.Make} was given: [Gcloud_async.Runner],
    [Gcloud_async.Media], and the project of the client's credentials (else their quota project, else
    [GOOGLE_CLOUD_PROJECT]). *)
module Runner :
  Gcloud_bigquery.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t

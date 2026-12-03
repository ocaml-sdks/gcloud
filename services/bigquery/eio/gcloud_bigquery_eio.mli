(** BigQuery with Eio (direct style): {!Gcloud_bigquery.S} over
    [Gcloud_eio]; failures raise. *)

include
  Gcloud_bigquery.S with type 'a io = 'a and type client = Gcloud_eio.Client.t

val rows : t -> Gcloud_bigquery.page -> Gcloud_bigquery.Row.t Seq.t
(** The rows of this page and the following ones, each page fetched when
    the previous one is consumed, in the fiber consuming them (which gets
    the exceptions). *)

(** What {!Gcloud_bigquery.Make} was given: [Gcloud_eio.Runner],
    [Gcloud_eio.Media], and the project of the client's credentials (else their quota project, else
    [GOOGLE_CLOUD_PROJECT]). *)
module Runner :
  Gcloud_bigquery.RUNNER
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t

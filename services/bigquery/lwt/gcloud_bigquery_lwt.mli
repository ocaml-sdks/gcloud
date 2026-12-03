(** BigQuery with Lwt: {!Gcloud_bigquery.S} over [Gcloud_lwt].

    {[
      let* client = Gcloud_lwt.Client.default () in
      let bq = Gcloud_bigquery_lwt.v client in
      let* r = Gcloud_bigquery_lwt.query bq "SELECT 1 AS x" in
      Lwt_seq.iter (fun row -> ...) (Gcloud_bigquery_lwt.rows bq r.page)
    ]} *)

include
  Gcloud_bigquery.S
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t

val rows : t -> Gcloud_bigquery.page -> Gcloud_bigquery.Row.t Lwt_seq.t
(** The rows of this page and the following ones, each page fetched when
    the previous one is consumed (as [Gcloud_lwt.items]); reading fails
    with the error of a page that cannot be fetched. *)

(** What {!Gcloud_bigquery.Make} was given: [Gcloud_lwt.Runner],
    [Gcloud_lwt.Media], and the project of the client's credentials (else their quota project, else
    [GOOGLE_CLOUD_PROJECT]). *)
module Runner :
  Gcloud_bigquery.RUNNER
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t

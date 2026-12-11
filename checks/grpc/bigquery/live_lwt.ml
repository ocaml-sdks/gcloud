(* The BigQuery Storage live checks (scenarios.ml) with Lwt. *)

let () =
  let client = Lwt_main.run (Gcloud_lwt.Client.default ()) in
  let module S = Bqs_live_scenarios.Scenarios.Make (struct
    type 'a io = 'a Lwt.t

    let return = Lwt.return
    let bind = Lwt.bind
    let fail = Lwt.fail
    let catch = Lwt.catch
    let name = "lwt"

    module Bq = Gcloud_bigquery_lwt
    module Bqs = Gcloud_bigquery_storage_lwt

    let rest ~project = Bq.v ~project client

    let channel () =
      Gcloud_grpc_lwt.default_channel "bigquerystorage.googleapis.com"

    let shutdown ch = Gcloud_grpc_lwt.Channel.shutdown ~grace:2. ch
  end) in
  exit (Lwt_main.run (S.main ()))

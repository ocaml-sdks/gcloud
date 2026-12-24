(* checks/grpc/bigquery/live_lwt.ml over Gcloud_grpc_navette_lwt. *)

let () =
  let client = Lwt_main.run (Gcloud_lwt.Client.default ()) in
  let module S = Bqs_live_scenarios.Scenarios.Make (struct
    type 'a io = 'a Lwt.t

    let return = Lwt.return
    let bind = Lwt.bind
    let fail = Lwt.fail
    let catch = Lwt.catch
    let name = "navlwt"

    module Bq = Gcloud_bigquery_lwt
    module Bqs = Nav_lwt.Bqs

    let rest ~project = Bq.v ~project client

    let channel () =
      Gcloud_grpc_navette_lwt.default_channel "bigquerystorage.googleapis.com"

    let shutdown ch = Gcloud_grpc_navette_lwt.Channel.shutdown ~grace:2. ch
  end) in
  exit (Lwt_main.run (S.main ()))

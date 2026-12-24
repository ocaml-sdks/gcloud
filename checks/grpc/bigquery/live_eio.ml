(* The BigQuery Storage live checks (scenarios.ml) with Eio. *)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
      ()
  in
  let client = Gcloud_eio.Client.default conn in
  let module S = Bqs_live_scenarios.Scenarios.Make (struct
    type 'a io = 'a

    let return x = x
    let bind x f = f x
    let fail = raise
    let catch f h = try f () with e -> h e
    let name = "eio"

    module Bq = Gcloud_bigquery_eio
    module Bqs = Gcloud_bigquery_storage_eio

    let rest ~project = Bq.v ~project client

    let channel () =
      Gcloud_grpc_eio.default_channel ~sw ~net:(Eio.Stdenv.net env)
        ~clock:(Eio.Stdenv.clock env) "bigquerystorage.googleapis.com"

    let shutdown ch = Gcloud_grpc_eio.Channel.shutdown ~grace:2. ch
  end) in
  let code = S.main () in
  if code <> 0 then exit code

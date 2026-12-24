(* The BigQuery live checks (scenarios.ml) with Eio. *)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
      ()
  in
  let client = Gcloud_eio.Client.default conn in
  let clock = Eio.Stdenv.clock env in
  let module S =
    Bigquery_live_scenarios.Scenarios.Make
      (struct
        type 'a t = 'a

        let name = "eio"
        let return x = x
        let bind x f = f x
        let catch f h = try f () with e -> h e
        let fail = raise
        let sleep d = Eio.Time.sleep clock d
      end)
      (Gcloud_bigquery_eio)
      (struct
        let client = client
        let run op = Gcloud_eio.run client op
        let rows bq page = List.of_seq (Gcloud_bigquery_eio.rows bq page)
      end)
  in
  exit (S.main ())

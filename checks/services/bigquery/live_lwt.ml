(* The BigQuery live checks (scenarios.ml) with Lwt (curl backend). *)

let () =
  let client = Lwt_main.run (Gcloud_lwt.Client.default ()) in
  let module S =
    Bigquery_live_scenarios.Scenarios.Make
      (struct
        type 'a t = 'a Lwt.t

        let name = "lwt"
        let return = Lwt.return
        let bind = Lwt.bind
        let catch = Lwt.catch
        let fail = Lwt.fail
        let sleep = Lwt_unix.sleep
      end)
      (Gcloud_bigquery_lwt)
      (struct
        let client = client
        let run op = Gcloud_lwt.run client op
        let rows bq page = Lwt_seq.to_list (Gcloud_bigquery_lwt.rows bq page)
      end)
  in
  exit (Lwt_main.run (S.main ()))

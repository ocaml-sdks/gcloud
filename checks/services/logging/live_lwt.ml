(* The Logging live checks (scenarios.ml) with Lwt (curl backend). *)

let () =
  let client = Lwt_main.run (Gcloud_lwt.Client.default ()) in
  let module S =
    Logging_live_scenarios.Scenarios.Make
      (struct
        type 'a t = 'a Lwt.t
        type switch = unit

        let name = "lwt"
        let return = Lwt.return
        let bind = Lwt.bind
        let catch = Lwt.catch
        let sleep = Lwt_unix.sleep
        let now = Unix.gettimeofday
        let with_switch f = f ()
      end)
      (Gcloud_logging_lwt)
      (struct
        let client = client
        let metadata = Gcloud_logging_lwt.metadata ()

        let entries lg ~filter =
          Lwt_seq.to_list (Gcloud_logging_lwt.entries ~filter ~page_size:2 lg)
      end)
  in
  exit (Lwt_main.run (S.main ()))

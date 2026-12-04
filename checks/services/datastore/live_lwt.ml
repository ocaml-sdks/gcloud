(* The live check (scenario.ml) with Gcloud_datastore_lwt. *)

let ( let* ) = Lwt.bind

let () =
  let client = Lwt_main.run (Gcloud_lwt.Client.default ()) in
  let module S = Ds_live_scenario.Scenario.Make (struct
    include Gcloud_datastore_lwt

    let name = "lwt"
    let client = client
    let return = Lwt.return
    let bind = Lwt.bind
    let catch = Lwt.catch
    let now = Unix.gettimeofday
    let run_op op = Gcloud_lwt.run client op
    let wait op = Gcloud_lwt.Operation.wait ~deadline:600. client op
    let both f g = Lwt.both (f ()) (g ())

    let result_count q =
      Lwt_seq.fold_left (fun n _ -> n + 1) 0 (results client q)

    let cancel_in_transaction p f =
      let started, wake = Lwt.wait () in
      let t =
        run_transaction client p (fun tx ->
            let* () = f tx in
            Lwt.wakeup_later wake ();
            fst (Lwt.task ()))
      in
      let* () = started in
      let* () = Lwt.pause () in
      Lwt.cancel t;
      Lwt.pick
        [
          Lwt.catch
            (fun () -> Lwt.map (fun () -> "not cancelled") t)
            (function
              | Lwt.Canceled -> Lwt.return "Lwt.Canceled"
              | e -> Lwt.return (Printexc.to_string e));
          Lwt.map (fun () -> "not cancelled after 30 s") (Lwt_unix.sleep 30.);
        ]
  end) in
  exit (Lwt_main.run (S.main ()))

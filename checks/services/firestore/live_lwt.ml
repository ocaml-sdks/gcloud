(* The live check (scenario.ml) with Gcloud_firestore_lwt. *)

let ( let* ) = Lwt.bind

let () =
  let client = Lwt_main.run (Gcloud_lwt.Client.default ()) in
  let module S = Fs_live_scenario.Scenario.Make (struct
    include Gcloud_firestore_lwt

    let name = "lwt"
    let client = client
    let return = Lwt.return
    let bind = Lwt.bind
    let catch = Lwt.catch
    let now = Unix.gettimeofday
    let run_op op = Gcloud_lwt.run client op
    let wait op = Gcloud_lwt.Operation.wait ~deadline:600. client op

    let doc_ids coll =
      Lwt.map
        (List.map (fun (d : Gcloud_firestore.document) ->
             Gcloud_firestore.doc_id d.doc))
        (Lwt_seq.to_list (documents ~page_size:4 client coll))

    let cancel_in_transaction db f =
      let started, wake = Lwt.wait () in
      let p =
        run_transaction client db (fun tx ->
            let* () = f tx in
            Lwt.wakeup_later wake ();
            fst (Lwt.task ()))
      in
      let* () = started in
      let* () = Lwt.pause () in
      Lwt.cancel p;
      Lwt.pick
        [
          Lwt.catch
            (fun () -> Lwt.map (fun () -> "not cancelled") p)
            (function
              | Lwt.Canceled -> Lwt.return "Lwt.Canceled"
              | e -> Lwt.return (Printexc.to_string e));
          Lwt.map (fun () -> "not cancelled after 30 s") (Lwt_unix.sleep 30.);
        ]
  end) in
  exit (Lwt_main.run (S.main ()))

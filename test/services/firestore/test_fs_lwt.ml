(* Scenarios with Gcloud_firestore_lwt (curl backend). *)

module Fs = Gcloud_firestore_lwt

let ( let* ) = Lwt.bind

module S = Fs_scenarios.Scenarios.Make (struct
  include Fs

  let client ~base_url =
    Gcloud_lwt.Client.make ~base_url ~timeout:10. ~project:"p"
      ~retry:
        (Gcloud_runtime.Retry.make ~initial_delay:0.01 ~max_delay:0.01
           ~rate_limit_delay:0.01 ())
      Gcloud_runtime.Anonymous

  let run_op c op = Gcloud_lwt.run c op
  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch

  let doc_ids c coll =
    Lwt.map
      (List.map (fun (d : Gcloud_firestore.document) ->
           Gcloud_firestore.doc_id d.doc))
      (Lwt_seq.to_list (Fs.documents ~page_size:3 c coll))

  (* Lwt.cancel on the promise of the transaction, once [f] is done. *)
  let cancel_in_transaction c db f =
    let started, wake = Lwt.wait () in
    let p =
      Fs.run_transaction c db (fun tx ->
          let* () = f tx in
          Lwt.wakeup_later wake ();
          fst (Lwt.task ()))
    in
    let* () = started in
    (* Once the transaction waits on the task. *)
    let* () = Lwt.pause () in
    Lwt.cancel p;
    (* Bounded: 5 s. *)
    Lwt.pick
      [
        Lwt.catch
          (fun () -> Lwt.map (fun () -> "not cancelled") p)
          (function
            | Lwt.Canceled ->
                Lwt.return "Lwt.cancel, the promise failed with Canceled"
            | e -> Lwt.return (Printexc.to_string e));
        Lwt.map (fun () -> "not cancelled after 5 s") (Lwt_unix.sleep 5.);
      ]
end)

let () =
  let server = Fake_api.start () in
  Lwt_main.run (S.main server);
  Fake_api.stop server

(* Scenarios with Gcloud_datastore_lwt (curl backend). *)

module Ds = Gcloud_datastore_lwt

let ( let* ) = Lwt.bind

module S = Ds_scenarios.Scenarios.Make (struct
  include Ds

  let client ~base_url =
    Gcloud_lwt.Client.make ~base_url ~timeout:10. ~project:"p"
      ~retry:
        (Gcloud_runtime.Retry.make ~initial_delay:0.01 ~max_delay:0.01
           ~rate_limit_delay:0.01 ())
      Gcloud_runtime.Anonymous

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch
  let both f g = Lwt.both (f ()) (g ())
  let results c q = Lwt_seq.to_list (Ds.results c q)

  (* Lwt.cancel on the promise of the transaction, once [f] is done. *)
  let cancel_in_transaction c p f =
    let started, wake = Lwt.wait () in
    let t =
      Ds.run_transaction c p (fun tx ->
          let* () = f tx in
          Lwt.wakeup_later wake ();
          fst (Lwt.task ()))
    in
    let* () = started in
    (* Once the transaction waits on the task. *)
    let* () = Lwt.pause () in
    Lwt.cancel t;
    (* Bounded: 5 s. *)
    Lwt.pick
      [
        Lwt.catch
          (fun () -> Lwt.map (fun () -> "not cancelled") t)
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

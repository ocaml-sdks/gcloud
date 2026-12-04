include Gcloud_eio.Runner

let default_project = Gcloud_eio.Client.project

(* The cleanup runs protected from the fiber's cancellation (the rollback
   request is sent even then: it has its own timeout). *)
let on_failure f cleanup =
  match f () with
  | v -> v
  | exception e ->
      let bt = Printexc.get_raw_backtrace () in
      Eio.Cancel.protect (fun () -> try cleanup e with _ -> ());
      Printexc.raise_with_backtrace e bt

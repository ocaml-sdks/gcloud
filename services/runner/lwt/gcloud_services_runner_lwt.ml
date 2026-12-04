include Gcloud_lwt.Runner

let default_project = Gcloud_lwt.Client.project

(* The cleanup is not cancellable (a second Lwt.cancel cannot stop the
   rollback). *)
let on_failure f cleanup =
  Lwt.catch f (fun e ->
      Lwt.bind
        (Lwt.no_cancel
           (Lwt.catch (fun () -> cleanup e) (fun _ -> Lwt.return_unit)))
        (fun () -> Lwt.fail e))

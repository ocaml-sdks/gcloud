module Runner = struct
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
end

include Gcloud_firestore.Make (Runner)

let document_exn d =
  match Gcloud_firestore.document_of_raw d with
  | Ok d -> d
  | Error m -> failwith ("Gcloud_firestore: " ^ m)

let documents ?page_size ?mask ?read_time ?show_missing client c =
  let op = list_documents_op ?page_size ?mask ?read_time ?show_missing c in
  Lwt_seq.map document_exn (Gcloud_lwt.items client op)

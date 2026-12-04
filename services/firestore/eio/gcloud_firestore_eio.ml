module Runner = struct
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
end

include Gcloud_firestore.Make (Runner)

let document_exn d =
  match Gcloud_firestore.document_of_raw d with
  | Ok d -> d
  | Error m -> failwith ("Gcloud_firestore: " ^ m)

let documents ?page_size ?mask ?read_time ?show_missing client c () =
  let op = list_documents_op ?page_size ?mask ?read_time ?show_missing c in
  Seq.map document_exn (Gcloud_eio.items client op) ()

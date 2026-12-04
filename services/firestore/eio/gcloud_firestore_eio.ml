module Runner = Gcloud_services_runner_eio
include Gcloud_firestore.Make (Runner)

let document_exn d =
  match Gcloud_firestore.document_of_raw d with
  | Ok d -> d
  | Error m -> failwith ("Gcloud_firestore: " ^ m)

let documents ?page_size ?mask ?read_time ?show_missing client c () =
  let op = list_documents_op ?page_size ?mask ?read_time ?show_missing c in
  Seq.map document_exn (Gcloud_eio.items client op) ()

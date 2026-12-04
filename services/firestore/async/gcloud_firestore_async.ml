open Async_kernel
module Runner = Gcloud_services_runner_async
include Gcloud_firestore.Make (Runner)

let documents ?page_size ?mask ?read_time ?show_missing client c =
  Pipe.create_reader ~close_on_exception:false (fun w ->
      match list_documents_op ?page_size ?mask ?read_time ?show_missing c with
      | exception e -> Pipe.write_if_open w (Error e)
      | op ->
          Pipe.transfer (Gcloud_async.items client op) w ~f:(function
            | Error _ as e -> e
            | Ok d -> (
                match Gcloud_firestore.document_of_raw d with
                | Ok d -> Ok d
                | Error m -> Error (Failure ("Gcloud_firestore: " ^ m)))))

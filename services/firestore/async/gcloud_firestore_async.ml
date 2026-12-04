open Async_kernel

module Runner = struct
  include Gcloud_async.Runner

  let on_failure f cleanup =
    catch f (fun e ->
        bind
          (catch (fun () -> cleanup e) (fun _ -> return ()))
          (fun () -> fail e))

  let default_project = Gcloud_async.Client.project
end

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

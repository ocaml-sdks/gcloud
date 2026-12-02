open Async_kernel

module Runner = struct
  include Gcloud_async.Runner

  let default_project c =
    match Gcloud_async.Client.credentials c with
    | None -> return None
    | Some cr ->
        Deferred.map (Gcloud_async.Auth.project_id cr) ~f:(function
          | Some p -> Some p
          | None -> Gcloud_async.Auth.quota_project cr)
end

include Gcloud_secretmanager.Make (Runner)

(* The pipe of the first page's request, resolved first (the default
   project). *)
let pipe op client =
  Pipe.create_reader ~close_on_exception:false (fun w ->
      Deferred.bind (Monitor.try_with ~extract_exn:true op) ~f:(function
        | Error e -> Pipe.write_if_open w (Error e)
        | Ok op -> Pipe.transfer_id (Gcloud_async.items client op) w))

let secrets ?project ?location ?filter ?page_size client =
  pipe
    (fun () -> list_secrets_op ?project ?location ?filter ?page_size client)
    client

let versions ?project ?location ?filter ?page_size client id =
  pipe
    (fun () -> list_versions_op ?project ?location ?filter ?page_size client id)
    client

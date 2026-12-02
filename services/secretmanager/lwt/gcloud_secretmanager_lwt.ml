module Runner = struct
  include Gcloud_lwt.Runner

  let default_project c =
    match Gcloud_lwt.Client.credentials c with
    | None -> Lwt.return None
    | Some cr ->
        Lwt.map
          (function
            | Some p -> Some p | None -> Gcloud_lwt.Auth.quota_project cr)
          (Gcloud_lwt.Auth.project_id cr)
end

include Gcloud_secretmanager.Make (Runner)

let seq op client () =
  Lwt.bind (op ()) (fun op -> Gcloud_lwt.items client op ())

let secrets ?project ?location ?filter ?page_size client =
  seq
    (fun () -> list_secrets_op ?project ?location ?filter ?page_size client)
    client

let versions ?project ?location ?filter ?page_size client id =
  seq
    (fun () -> list_versions_op ?project ?location ?filter ?page_size client id)
    client

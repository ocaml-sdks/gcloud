module Runner = struct
  include Gcloud_eio.Runner

  let default_project c =
    match Gcloud_eio.Client.credentials c with
    | None -> None
    | Some cr -> (
        match Gcloud_eio.Auth.project_id cr with
        | Some p -> Some p
        | None -> Gcloud_eio.Auth.quota_project cr)
end

include Gcloud_secretmanager.Make (Runner)

let seq op client () = Gcloud_eio.items client (op ()) ()

let secrets ?project ?location ?filter ?page_size client =
  seq
    (fun () -> list_secrets_op ?project ?location ?filter ?page_size client)
    client

let versions ?project ?location ?filter ?page_size client id =
  seq
    (fun () -> list_versions_op ?project ?location ?filter ?page_size client id)
    client

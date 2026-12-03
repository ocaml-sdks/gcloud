module Runner = struct
  include Gcloud_eio.Runner

  let default_project = Gcloud_eio.Client.project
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

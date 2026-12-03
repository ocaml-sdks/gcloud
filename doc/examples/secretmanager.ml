(* Examples of doc/services/secretmanager.md. *)

module Lwt_example = struct
  let ( let* ) = Lwt.bind

  let main () =
    (* BEGIN lwt *)
    let* client = Gcloud_lwt.Client.default () in
    let* password = Gcloud_secretmanager_lwt.get client "db-password" in
    let* token =
      Gcloud_secretmanager_lwt.get_opt ~version:"3" client "api-token"
    in
    (* END lwt *)
    Lwt.return (password, token)

  let generated client =
    (* BEGIN generated *)
    let* name =
      Gcloud_secretmanager_lwt.resolve ~location:"europe-west1" client "s"
    in
    Gcloud_lwt.run client
      (Gcloud_secretmanager_v1.Projects.Locations.Secrets.get_iam_policy
         ~resource:name ())
  (* END generated *)
end

module Eio_example = struct
  let main conn =
    (* BEGIN eio *)
    let client = Gcloud_eio.Client.default conn in
    let password = Gcloud_secretmanager_eio.get client "db-password" in
    let _ =
      Gcloud_secretmanager_eio.create ~location:"europe-west1" client "regional"
    in
    let _ =
      Gcloud_secretmanager_eio.add_version ~location:"europe-west1" client
        "regional" "s3cr3t"
    in
    (* END eio *)
    password
end

module Async_example = struct
  open Async

  let main client =
    (* BEGIN async *)
    Gcloud_secretmanager_async.get client "db-password" >>| fun password ->
    (* END async *)
    String.length password
end

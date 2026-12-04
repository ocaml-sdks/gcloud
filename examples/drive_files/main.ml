(* Drive files, with the credentials workspace_login saved (scope
   https://www.googleapis.com/auth/drive.file: the files this program
   created or the user opened with it; drive.readonly to list them all):

     main.exe CREDENTIALS_FILE ls [QUERY]          id, type and name
     main.exe CREDENTIALS_FILE put FILE [TYPE]     upload (multipart)
     main.exe CREDENTIALS_FILE get ID FILE         download (alt=media)
     main.exe CREDENTIALS_FILE export ID TYPE FILE a Google document, converted

   QUERY: Drive's search syntax, e.g. "name contains 'report' and trashed = false". *)

module Drive = Gcloud_drive_v3

let ( let* ) = Lwt.bind

let client file =
  match Gcloud_auth_consent.load file with
  | Error m -> failwith m
  | Ok user -> (
      match
        Gcloud_lwt.Auth.of_file (Gcloud_lwt.http ())
          (Gcloud_auth.File.Authorized_user user)
      with
      | Ok c -> Gcloud_lwt.Client.of_credentials c
      | Error e -> failwith (Format.asprintf "%a" Gcloud_auth.pp_error e))

let ls c q =
  let op = Drive.Files.list ?q ~page_size:100 ~order_by:"name" () in
  (* Drive answers few members unless [fields] (a standard parameter, set
     on the operation) asks for more; with [nextPageToken], or the list
     stops after the first page. *)
  let op =
    {
      op with
      query = ("fields", "nextPageToken,files(id,name,mimeType)") :: op.query;
    }
  in
  let* files = Gcloud_lwt.all c op in
  Lwt_list.iter_s
    (fun (f : Drive.File.t) ->
      Lwt_io.printlf "%s\t%s\t%s" (Option.get f.id)
        (Option.value ~default:"" f.mime_type)
        (Option.value ~default:"" f.name))
    files

let put c path content_type =
  let data = In_channel.with_open_bin path In_channel.input_all in
  let* f =
    Gcloud_lwt.Media.upload ~content_type c
      (Drive.Files.create_media
         ~body:(Drive.File.make ~name:(Filename.basename path) ())
         ())
      (String data)
  in
  Lwt_io.printlf "%s %s" (Option.get f.id) (Option.value ~default:"" f.name)

let save c download path =
  Lwt_io.with_file ~mode:Output path (fun oc ->
      let* m = Gcloud_lwt.Media.download_to c download (Lwt_io.write oc) in
      Lwt_io.printlf "%s: %s" path (Option.value ~default:"?" m.content_type))

let () =
  try
    match List.tl (Array.to_list Sys.argv) with
    | [ file; "ls" ] -> Lwt_main.run (ls (client file) None)
    | [ file; "ls"; q ] -> Lwt_main.run (ls (client file) (Some q))
    | [ file; "put"; path ] ->
        Lwt_main.run (put (client file) path "application/octet-stream")
    | [ file; "put"; path; t ] -> Lwt_main.run (put (client file) path t)
    | [ file; "get"; id; path ] ->
        let c = client file in
        Lwt_main.run (save c (Drive.Files.get_media ~file_id:id ()) path)
    | [ file; "export"; id; mime_type; path ] ->
        let c = client file in
        Lwt_main.run
          (save c (Drive.Files.export_media ~file_id:id ~mime_type ()) path)
    | _ ->
        prerr_endline
          "usage: main.exe CREDENTIALS_FILE ls [QUERY] | put FILE [TYPE] | get \
           ID FILE | export ID TYPE FILE";
        exit 2
  with Gcloud_runtime.Error e ->
    Format.eprintf "%a@." Gcloud_runtime.pp_error e;
    exit 1

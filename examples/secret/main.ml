(* Secrets, with application default credentials:

     main.exe put NAME VALUE   a new version (the secret created if absent)
     main.exe get NAME         the latest version's data
     main.exe delete NAME      the secret and its versions *)

let ( let* ) = Lwt.bind

module Sm = Gcloud_secretmanager_lwt

let main = function
  | [ "put"; name; value ] ->
      let* client = Gcloud_lwt.Client.default () in
      let* exists = Sm.exists client name in
      let* () =
        if exists then Lwt.return ()
        else
          let* _ = Sm.create client name in
          Lwt.return ()
      in
      let* v = Sm.add_version client name value in
      Lwt_io.printl v.name
  | [ "get"; name ] -> (
      let* client = Gcloud_lwt.Client.default () in
      let* data = Sm.get_opt client name in
      match data with
      | Some data -> Lwt_io.printl data
      | None -> Lwt_io.eprintl (name ^ ": no such secret or version"))
  | [ "delete"; name ] ->
      let* client = Gcloud_lwt.Client.default () in
      let* () = Sm.delete client name in
      Lwt_io.printl ("deleted " ^ name)
  | _ ->
      prerr_endline "usage: main.exe put NAME VALUE | get NAME | delete NAME";
      exit 2

let () =
  try Lwt_main.run (main (List.tl (Array.to_list Sys.argv)))
  with Gcloud_runtime.Error e ->
    Format.eprintf "%a@." Gcloud_runtime.pp_error e;
    exit 1

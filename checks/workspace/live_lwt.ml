(* Live checks of the consent flow, Gmail, Sheets and Drive, with Lwt
   (curl), for a user's credentials:

   GCLOUD_CHECK_WORKSPACE_CREDENTIALS=FILE (required): an authorized_user
     file. If it does not exist and GCLOUD_CHECK_WORKSPACE_CLIENT names a
     Desktop app OAuth client's file, the consent flow runs first (the
     URL printed, the redirect to a listener on 127.0.0.1) for the scopes
     gmail.readonly, drive.file and spreadsheets, and the credentials are
     saved there (mode 0600).
   GCLOUD_CHECK_WORKSPACE_WRITE=1: also Sheets and Drive, on files the
     check creates (named gcloud-ocaml-check-HEX) and deletes at the end,
     also on failure. Without it, Gmail only.

   Gmail is read only: the profile (counts only, not the address) and one
   message id; no content is printed. Exit status 0 if every step passed. *)

module Gmail = Gcloud_gmail_v1
module Sheets = Gcloud_sheets_v4
module Drive = Gcloud_drive_v3

let ( let* ) = Lwt.bind
let failures = ref 0

let step name f =
  Lwt.catch
    (fun () ->
      let* detail = f () in
      Printf.printf "ok   %s%s\n%!" name
        (if detail = "" then "" else ": " ^ detail);
      Lwt.return ())
    (fun e ->
      incr failures;
      Printf.printf "FAIL %s: %s\n%!" name
        (match e with
        | Gcloud_runtime.Error e ->
            Format.asprintf "%a" Gcloud_runtime.pp_error e
        | e -> Printexc.to_string e);
      Lwt.return ())

let pp_auth e = Format.asprintf "%a" Gcloud_auth.pp_error e

let scopes =
  [
    "https://www.googleapis.com/auth/gmail.readonly";
    "https://www.googleapis.com/auth/drive.file";
    "https://www.googleapis.com/auth/spreadsheets";
  ]

let env name = match Sys.getenv_opt name with Some "" | None -> None | v -> v

(* The consent flow, live: a real browser, Google's consent screen. *)
let login ~client_file ~credentials =
  let app =
    match
      Gcloud_oauth.client_of_string
        (In_channel.with_open_bin client_file In_channel.input_all)
    with
    | Ok c -> c
    | Error e -> failwith (pp_auth e)
  in
  let show url =
    print_endline "Open this URL in a browser on this machine:";
    print_endline url
  in
  let* r =
    Lwt_preemptive.detach
      (fun () ->
        Openapi_oauth2_loopback.authorize ~show ~scope:scopes
          ~params:(Gcloud_oauth.params ())
          (Gcloud_oauth.oauth_client app))
      ()
  in
  let* g =
    match r with
    | Error e -> Lwt.return (Error (Gcloud_oauth.error e))
    | Ok (session, code) ->
        let* t = Gcloud_lwt.Oauth.exchange (Gcloud_lwt.http ()) session code in
        Lwt.return
          (match t with
          | Error e -> Error (Gcloud_oauth.error e)
          | Ok t -> Gcloud_oauth.grant app t)
  in
  match g with
  | Error e -> failwith (pp_auth e)
  | Ok g -> (
      Printf.printf "ok   consent: scopes granted: %s\n"
        (String.concat " " g.granted_scopes);
      match Gcloud_auth_consent.save credentials g.user with
      | Ok () ->
          Printf.printf "ok   saved, mode %o\n" (Unix.stat credentials).st_perm;
          Lwt.return ()
      | Error m -> failwith m)

let client credentials =
  match Gcloud_auth_consent.load credentials with
  | Error m -> failwith m
  | Ok user -> (
      match
        Gcloud_lwt.Auth.of_file (Gcloud_lwt.http ())
          (Gcloud_auth.File.Authorized_user user)
      with
      | Ok c -> Gcloud_lwt.Client.of_credentials c
      | Error e -> failwith (pp_auth e))

let gmail c =
  let* () =
    step "gmail users.getProfile" (fun () ->
        let* p = Gcloud_lwt.run c (Gmail.Users.get_profile ()) in
        Lwt.return
          (Printf.sprintf "address present: %b, %d messages, %d threads"
             (p.email_address <> None)
             (Option.value ~default:(-1) p.messages_total)
             (Option.value ~default:(-1) p.threads_total)))
  in
  step "gmail users.messages.list and get (minimal)" (fun () ->
      let* page =
        Gcloud_lwt.run c (Gmail.Users.Messages.list ~max_results:1 ())
      in
      match page.items with
      | [] -> Lwt.return "no message"
      | m :: _ ->
          let id = Option.get m.id in
          let* m =
            Gcloud_lwt.run c (Gmail.Users.Messages.get ~id ~format:Minimal ())
          in
          Lwt.return
            (Printf.sprintf "a message id of %d characters, same id back: %b"
               (String.length id) (m.id = Some id)))

let suffix () =
  Printf.sprintf "%08x" (Random.State.bits (Random.State.make_self_init ()))

let rows v =
  String.concat " / "
    (List.map
       (fun row ->
         String.concat ","
           (List.map
              (function
                | Jsont.String (s, _) -> s
                | Jsont.Number (f, _) -> Printf.sprintf "%g" f
                | Jsont.Bool (b, _) -> string_of_bool b
                | _ -> "?")
              row))
       v)

(* Sheets and Drive on their own files, deleted at the end. *)
let write c =
  let name = "gcloud-ocaml-check-" ^ suffix () in
  let created = ref [] in
  let finally () =
    Lwt_list.iter_s
      (fun id ->
        step ("drive files.delete " ^ id) (fun () ->
            let* () = Gcloud_lwt.run c (Drive.Files.delete ~file_id:id ()) in
            Lwt.return ""))
      !created
  in
  Lwt.finalize
    (fun () ->
      let sheet = ref None in
      let* () =
        step "sheets spreadsheets.create" (fun () ->
            let* s =
              Gcloud_lwt.run c
                (Sheets.Spreadsheets.create
                   ~body:
                     (Sheets.Spreadsheet.make
                        ~properties:
                          (Sheets.Spreadsheet_properties.make ~title:name ())
                        ())
                   ())
            in
            let id = Option.get s.spreadsheet_id in
            created := id :: !created;
            sheet := Some id;
            Lwt.return name)
      in
      let* () =
        match !sheet with
        | None -> Lwt.return ()
        | Some id ->
            let range = "'Sheet 1'!A1:C2" in
            let* () =
              step "sheets batchUpdate (rename the first sheet to 'Sheet 1')"
                (fun () ->
                  let* r =
                    Gcloud_lwt.run c
                      (Sheets.Spreadsheets.batch_update ~spreadsheet_id:id
                         ~body:
                           (Sheets.Batch_update_spreadsheet_request.make
                              ~requests:
                                [
                                  Sheets.Request.make
                                    ~update_sheet_properties:
                                      (Sheets.Update_sheet_properties_request
                                       .make
                                         ~properties:
                                           (Sheets.Sheet_properties.make
                                              ~sheet_id:0 ~title:"Sheet 1" ())
                                         ~fields:[ "title" ] ())
                                    ();
                                  Sheets.Request.make
                                    ~add_sheet:
                                      (Sheets.Add_sheet_request.make
                                         ~properties:
                                           (Sheets.Sheet_properties.make
                                              ~title:"Totals" ())
                                         ())
                                    ();
                                ]
                              ())
                         ())
                  in
                  Lwt.return
                    (Printf.sprintf "%d replies"
                       (List.length (Option.value ~default:[] r.replies))))
            in
            let* () =
              step "sheets values.update" (fun () ->
                  let* r =
                    Gcloud_lwt.run c
                      (Sheets.Spreadsheets.Values.update ~spreadsheet_id:id
                         ~range ~value_input_option:USER_ENTERED
                         ~body:
                           (Sheets.Value_range.make
                              ~values:
                                Jsont.Json.
                                  [
                                    [
                                      string "name"; string "count"; string "ok";
                                    ];
                                    [ string "a"; number 1.5; bool true ];
                                  ]
                              ())
                         ())
                  in
                  Lwt.return
                    (Printf.sprintf "%d cells"
                       (Option.value ~default:0 r.updated_cells)))
            in
            let* () =
              step "sheets values.append" (fun () ->
                  let* r =
                    Gcloud_lwt.run c
                      (Sheets.Spreadsheets.Values.append ~spreadsheet_id:id
                         ~range:"'Sheet 1'" ~value_input_option:USER_ENTERED
                         ~insert_data_option:INSERT_ROWS
                         ~body:
                           (Sheets.Value_range.make
                              ~values:
                                Jsont.Json.
                                  [ [ string "b"; string "=2*2"; bool false ] ]
                              ())
                         ())
                  in
                  Lwt.return
                    (match r.updates with
                    | Some { updated_range = Some r; _ } -> r
                    | _ -> "-"))
            in
            let* () =
              step "sheets values.get" (fun () ->
                  let* v =
                    Gcloud_lwt.run c
                      (Sheets.Spreadsheets.Values.get ~spreadsheet_id:id
                         ~range:"'Sheet 1'!A1:C3"
                         ~value_render_option:UNFORMATTED_VALUE ())
                  in
                  Lwt.return (rows (Option.value ~default:[] v.values)))
            in
            step "drive files.export (the spreadsheet as CSV)" (fun () ->
                let* _, csv =
                  Gcloud_lwt.Media.download_string c
                    (Drive.Files.export_media ~file_id:id ~mime_type:"text/csv"
                       ())
                in
                Lwt.return (String.escaped csv))
      in
      let content = "gcloud-ocaml check\n" ^ String.make 1000 'x' ^ "\n" in
      let file = ref None in
      let* () =
        step "drive files.create (multipart)" (fun () ->
            let* f =
              Gcloud_lwt.Media.upload ~content_type:"text/plain" c
                (Drive.Files.create_media
                   ~body:(Drive.File.make ~name:(name ^ ".txt") ())
                   ())
                (String content)
            in
            let id = Option.get f.id in
            created := id :: !created;
            file := Some id;
            Lwt.return (Option.value ~default:"-" f.name))
      in
      let* () =
        step "drive files.list (q, fields, pages of 1)" (fun () ->
            let op =
              Drive.Files.list
                ~q:
                  (Printf.sprintf "name contains '%s' and trashed = false" name)
                ~page_size:1 ()
            in
            let op =
              Gcloud_runtime.Page.with_fields "files(id,name,mimeType)" op
            in
            let* files = Gcloud_lwt.all c op in
            Lwt.return
              (String.concat ", "
                 (List.sort compare
                    (List.map
                       (fun (f : Drive.File.t) ->
                         Option.value ~default:"-" f.name
                         ^ " "
                         ^ Option.value ~default:"-" f.mime_type)
                       files))))
      in
      match !file with
      | None -> Lwt.return ()
      | Some id ->
          step "drive files.get (alt=media)" (fun () ->
              let* m, s =
                Gcloud_lwt.Media.download_string c
                  (Drive.Files.get_media ~file_id:id ())
              in
              Lwt.return
                (Printf.sprintf "%d bytes, same: %b, %s" (String.length s)
                   (s = content)
                   (Option.value ~default:"-" m.content_type))))
    finally

let () =
  match env "GCLOUD_CHECK_WORKSPACE_CREDENTIALS" with
  | None ->
      prerr_endline
        "Set GCLOUD_CHECK_WORKSPACE_CREDENTIALS to an authorized_user file \
         (and GCLOUD_CHECK_WORKSPACE_CLIENT to a Desktop app client's file to \
         create it; GCLOUD_CHECK_WORKSPACE_WRITE=1 for Sheets and Drive).";
      exit 2
  | Some credentials ->
      Lwt_main.run
        (let* () =
           match env "GCLOUD_CHECK_WORKSPACE_CLIENT" with
           | Some client_file when not (Sys.file_exists credentials) ->
               login ~client_file ~credentials
           | _ -> Lwt.return ()
         in
         let c = client credentials in
         let* () = gmail c in
         if env "GCLOUD_CHECK_WORKSPACE_WRITE" = Some "1" then write c
         else Lwt.return ());
      Printf.printf "%s\n" (if !failures = 0 then "all passed" else "FAILURES");
      exit (if !failures = 0 then 0 else 1)

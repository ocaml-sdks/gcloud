(* A spreadsheet's values, with the credentials ../workspace_login saved
   (scope https://www.googleapis.com/auth/spreadsheets):

     sheets_values.exe CREDENTIALS_FILE get ID RANGE           the cells, a row per line
     sheets_values.exe CREDENTIALS_FILE append ID RANGE V...   a row (as typed by a user)
     sheets_values.exe CREDENTIALS_FILE add-sheet ID TITLE     a sheet (batchUpdate)

   ID: from the spreadsheet's URL; RANGE: A1 notation, e.g. "Sheet1!A1:C10". *)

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

(* Cells are JSON values: strings, numbers, booleans. *)
let cell = function
  | Jsont.String (s, _) -> s
  | Jsont.Number (f, _) -> Printf.sprintf "%g" f
  | Jsont.Bool (b, _) -> string_of_bool b
  | _ -> ""

let get c id range =
  let* v =
    Gcloud_lwt.run c
      (Sheets.Spreadsheets.Values.get ~spreadsheet_id:id ~range
         ~value_render_option:UNFORMATTED_VALUE ())
  in
  Lwt_list.iter_s
    (fun row -> Lwt_io.printl (String.concat "\t" (List.map cell row)))
    (Option.value ~default:[] v.values)

let append c id range values =
  let* r =
    Gcloud_lwt.run c
      (Sheets.Spreadsheets.Values.append ~spreadsheet_id:id ~range
         ~value_input_option:USER_ENTERED ~insert_data_option:INSERT_ROWS
         ~body:
           (Sheets.Value_range.make
              ~values:[ List.map Jsont.Json.string values ]
              ())
         ())
  in
  Lwt_io.printl
    (match r.updates with
    | Some { updated_range = Some r; _ } -> "appended " ^ r
    | _ -> "appended")

let add_sheet c id title =
  (* A Request sets one of its many fields: the kind of update. *)
  let* r =
    Gcloud_lwt.run c
      (Sheets.Spreadsheets.batch_update ~spreadsheet_id:id
         ~body:
           (Sheets.Batch_update_spreadsheet_request.make
              ~requests:
                [
                  Sheets.Request.make
                    ~add_sheet:
                      (Sheets.Add_sheet_request.make
                         ~properties:(Sheets.Sheet_properties.make ~title ())
                         ())
                    ();
                ]
              ())
         ())
  in
  match r.replies with
  | Some
      ({ add_sheet = Some { properties = Some { sheet_id = Some n; _ } }; _ }
      :: _) ->
      Lwt_io.printlf "sheet %d" n
  | _ -> Lwt_io.printl "added"

let () =
  try
    match List.tl (Array.to_list Sys.argv) with
    | [ file; "get"; id; range ] -> Lwt_main.run (get (client file) id range)
    | file :: "append" :: id :: range :: (_ :: _ as values) ->
        Lwt_main.run (append (client file) id range values)
    | [ file; "add-sheet"; id; title ] ->
        Lwt_main.run (add_sheet (client file) id title)
    | _ ->
        prerr_endline
          "usage: sheets_values.exe CREDENTIALS_FILE get ID RANGE | append ID \
           RANGE V... | add-sheet ID TITLE";
        exit 2
  with Gcloud_runtime.Error e ->
    Format.eprintf "%a@." Gcloud_runtime.pp_error e;
    exit 1

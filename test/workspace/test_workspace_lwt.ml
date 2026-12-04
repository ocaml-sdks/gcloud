(* Gmail, Sheets and Drive's generated bindings against a local fake of
   their APIs, with Gcloud_lwt (curl): the requests as sent (paths and
   queries percent-encoded, bodies, multipart parts) and the responses as
   decoded. Offline; what Google answers is from its reference pages. *)

module Gmail = Gcloud_gmail_v1
module Sheets = Gcloud_sheets_v4
module Drive = Gcloud_drive_v3

let replace_all ~sub ~by s =
  if sub = "" then s
  else
    let b = Buffer.create (String.length s) in
    let n = String.length sub in
    let rec go i =
      if i > String.length s - n then
        Buffer.add_string b (String.sub s i (String.length s - i))
      else if String.sub s i n = sub then (
        Buffer.add_string b by;
        go (i + n))
      else (
        Buffer.add_char b s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents b

let boundary_of ct =
  match String.split_on_char '=' ct with
  | [ _; b ] -> Some (String.trim b)
  | _ -> None

let print_request (r : Fake_api.request) =
  Printf.printf "  > %s %s\n" r.meth r.target;
  let ct = List.assoc_opt "content-type" r.headers in
  let body =
    match Option.bind ct boundary_of with
    | Some b -> replace_all ~sub:b ~by:"BOUNDARY" r.body
    | None -> r.body
  in
  (match ct with
  | Some c ->
      Printf.printf "    content-type: %s\n"
        (match boundary_of c with
        | Some b -> replace_all ~sub:b ~by:"BOUNDARY" c
        | None -> c)
  | None -> ());
  if body <> "" then
    List.iter
      (fun l -> Printf.printf "    | %s\n" l)
      (String.split_on_char '\n' (replace_all ~sub:"\r\n" ~by:"\n" body))

let server = Fake_api.start ()

let requests () =
  List.iter print_request (Fake_api.requests server);
  Fake_api.clear server

let client =
  Gcloud_lwt.Client.make ~base_url:(Fake_api.base_url server) ~timeout:10.
    ~retry:Openapi_runner.Retry.none Gcloud_runtime.Anonymous

let run op = Gcloud_lwt.run client op
let ( let* ) = Lwt.bind
let path (r : Fake_api.request) = List.hd (String.split_on_char '?' r.target)

let query (r : Fake_api.request) =
  match String.split_on_char '?' r.target with
  | [ _; q ] -> String.split_on_char '&' q
  | _ -> []

let page_token r =
  List.find_map
    (fun kv ->
      match String.split_on_char '=' kv with
      | [ "pageToken"; v ] -> Some v
      | _ -> None)
    (query r)

let json = Fake_api.json
let raw ?(headers = []) body = { Fake_api.status = 200; headers; body }

(* Gmail *)

(* An RFC 5322 message whose base64 has '+' and '/' in the standard
   alphabet: "?>" encodes as Pz4, "??" as Pz8; the bytes 0xfb 0xff as +/8. *)
let rfc822 =
  "From: me@example.com\r\n\
   To: you@example.com\r\n\
   Subject: =?utf-8?B?w6l0w6k=?=\r\n\
   Content-Type: text/plain; charset=utf-8\r\n\
   \r\n\
   Hello??>\r\n"

let gmail () =
  print_endline "== Gmail";
  Fake_api.set_handler server (fun r ->
      match (r.meth, path r) with
      | "GET", "/gmail/v1/users/me/messages" -> (
          match page_token r with
          | None ->
              json
                {|{"messages":[{"id":"m1","threadId":"t1"},{"id":"m2","threadId":"t1"}],"nextPageToken":"p2","resultSizeEstimate":3}|}
          | Some _ ->
              json
                {|{"messages":[{"id":"m3","threadId":"t3"}],"resultSizeEstimate":3}|}
          )
      | "GET", "/gmail/v1/users/me/messages/m1" ->
          if List.mem "format=raw" (query r) then
            json
              {|{"id":"m1","threadId":"t1","raw":"SGVsbG8_Pz4-_w==","sizeEstimate":12}|}
          else
            json
              {|{"id":"m1","threadId":"t1","labelIds":["INBOX","UNREAD"],"snippet":"Hello","payload":{"mimeType":"text/plain","headers":[{"name":"From","value":"alice@example.com"},{"name":"Subject","value":"Hi"}],"body":{"size":5,"data":"SGVsbG8_"}},"internalDate":"1767225600000"}|}
      | "POST", "/gmail/v1/users/me/messages/send"
      | "POST", "/upload/gmail/v1/users/me/messages/send" ->
          json {|{"id":"sent1","threadId":"t9","labelIds":["SENT"]}|}
      | _ -> json ~status:404 {|{"error":{"code":404,"message":"no"}}|});
  let* ids =
    Gcloud_lwt.all client
      (Gmail.Users.Messages.list ~user_id:"me" ~q:"from:alice is:unread"
         ~max_results:2 ())
  in
  Printf.printf "list: %s\n"
    (String.concat " "
       (List.map (fun (m : Gmail.Message.t) -> Option.get m.id) ids));
  requests ();
  let* m =
    run
      (Gmail.Users.Messages.get ~user_id:"me" ~id:"m1"
         ~format:Gmail.Users.Messages.Format.Metadata
         ~metadata_headers:[ "From"; "Subject" ] ())
  in
  let headers =
    match m.payload with
    | Some { headers = Some hs; _ } ->
        List.map
          (fun (h : Gmail.Message_part_header.t) ->
            Option.value ~default:"" h.name
            ^ ": "
            ^ Option.value ~default:"" h.value)
          hs
    | _ -> []
  in
  Printf.printf "get (metadata): %s; labels %s; body data %S; internalDate %s\n"
    (String.concat ", " headers)
    (String.concat "," (Option.value ~default:[] m.label_ids))
    (match m.payload with
    | Some { body = Some { data = Some d; _ }; _ } -> d
    | _ -> "-")
    (match m.internal_date with Some d -> Int64.to_string d | None -> "-");
  requests ();
  let* m =
    run (Gmail.Users.Messages.get ~user_id:"me" ~id:"m1" ~format:Raw ())
  in
  Printf.printf "get (raw): %S\n" (Option.value ~default:"-" m.raw);
  requests ();
  print_endline "-- send, the message in JSON (raw, base64url)";
  let* sent =
    run
      (Gmail.Users.Messages.send ~user_id:"me"
         ~body:(Gmail.Message.make ~raw:rfc822 ())
         ())
  in
  Printf.printf "sent: %s\n" (Option.get sent.id);
  (match Fake_api.requests server with
  | [ r ] -> (
      match
        Jsont_bytesrw.decode_string
          (Jsont.Object.map Fun.id
          |> Jsont.Object.mem "raw" Jsont.string
          |> Jsont.Object.skip_unknown |> Jsont.Object.finish)
          r.body
      with
      | Ok s ->
          Printf.printf
            "  raw: URL-safe alphabet: %b, decodes to the message: %b\n"
            (not (String.exists (fun c -> c = '+' || c = '/') s))
            (Gcloud_auth.Jwt.base64url_decode
               (String.concat "" (String.split_on_char '=' s))
            = Some rfc822)
      | Error e -> print_endline e)
  | _ -> print_endline "  not one request");
  requests ();
  print_endline "-- send, the message as media (message/rfc822)";
  let* sent =
    Gcloud_lwt.Media.upload ~content_type:"message/rfc822" client
      (Gmail.Users.Messages.send_media ~user_id:"me" ())
      (String rfc822)
  in
  Printf.printf "sent: %s\n" (Option.get sent.id);
  requests ();
  let* sent =
    Gcloud_lwt.Media.upload ~content_type:"message/rfc822" client
      (Gmail.Users.Messages.send_media ~user_id:"me"
         ~body:(Gmail.Message.make ~thread_id:"t9" ())
         ())
      (String rfc822)
  in
  Printf.printf "sent in a thread: %s\n" (Option.get sent.id);
  requests ();
  Lwt.return ()

(* Sheets *)

let cell = function
  | Jsont.String (s, _) -> Printf.sprintf "%S" s
  | Jsont.Number (f, _) -> Printf.sprintf "%g" f
  | Jsont.Bool (b, _) -> string_of_bool b
  | Jsont.Null _ -> "null"
  | _ -> "?"

let sheets () =
  print_endline "== Sheets";
  let id = "1AbC-sheet_id" in
  Fake_api.set_handler server (fun r ->
      let base = "/v4/spreadsheets/" ^ id in
      match (r.meth, path r) with
      | "GET", p when String.starts_with ~prefix:(base ^ "/values/") p ->
          json
            {|{"range":"'Sheet 1'!A1:B2","majorDimension":"ROWS","values":[["name","count"],["a",1.5]]}|}
      | "PUT", p when String.starts_with ~prefix:(base ^ "/values/") p ->
          json
            (Printf.sprintf
               {|{"spreadsheetId":"%s","updatedRange":"'Sheet 1'!A1:B2","updatedRows":2,"updatedColumns":2,"updatedCells":4}|}
               id)
      | "POST", p when String.ends_with ~suffix:":append" p ->
          json
            (Printf.sprintf
               {|{"spreadsheetId":"%s","tableRange":"'Sheet 1'!A1:B2","updates":{"updatedRange":"'Sheet 1'!A3:B3","updatedRows":1,"updatedCells":2}}|}
               id)
      | "POST", p when p = base ^ ":batchUpdate" ->
          json
            (Printf.sprintf
               {|{"spreadsheetId":"%s","replies":[{"addSheet":{"properties":{"sheetId":42,"title":"Totals","index":1}}},{}]}|}
               id)
      | _ -> json ~status:404 {|{"error":{"code":404,"message":"no"}}|});
  let range = "'Sheet 1'!A1:B2" in
  let* v =
    run
      (Sheets.Spreadsheets.Values.get ~spreadsheet_id:id ~range
         ~value_render_option:UNFORMATTED_VALUE ())
  in
  Printf.printf "get: %s %s\n"
    (Option.value ~default:"-" v.range)
    (String.concat " / "
       (List.map
          (fun row -> String.concat ", " (List.map cell row))
          (Option.value ~default:[] v.values)));
  requests ();
  let values =
    Jsont.Json.[ [ string "name"; string "count" ]; [ string "a"; number 1.5 ] ]
  in
  let* u =
    run
      (Sheets.Spreadsheets.Values.update ~spreadsheet_id:id ~range
         ~value_input_option:USER_ENTERED
         ~body:(Sheets.Value_range.make ~values ())
         ())
  in
  Printf.printf "update: %d cells\n" (Option.value ~default:0 u.updated_cells);
  requests ();
  let* a =
    run
      (Sheets.Spreadsheets.Values.append ~spreadsheet_id:id ~range:"Sheet 1"
         ~value_input_option:RAW ~insert_data_option:INSERT_ROWS
         ~body:
           (Sheets.Value_range.make
              ~values:Jsont.Json.[ [ string "b"; number 2.; bool true ] ]
              ())
         ())
  in
  Printf.printf "append: %s\n"
    (match a.updates with Some { updated_range = Some r; _ } -> r | _ -> "-");
  requests ();
  let* b =
    run
      (Sheets.Spreadsheets.batch_update ~spreadsheet_id:id
         ~body:
           (Sheets.Batch_update_spreadsheet_request.make
              ~requests:
                [
                  Sheets.Request.make
                    ~add_sheet:
                      (Sheets.Add_sheet_request.make
                         ~properties:
                           (Sheets.Sheet_properties.make ~title:"Totals" ())
                         ())
                    ();
                  Sheets.Request.make
                    ~update_spreadsheet_properties:
                      (Sheets.Update_spreadsheet_properties_request.make
                         ~properties:
                           (Sheets.Spreadsheet_properties.make ~title:"Report"
                              ())
                         ~fields:[ "title" ] ())
                    ();
                ]
              ())
         ())
  in
  Printf.printf "batchUpdate: %d replies; new sheet %s\n"
    (List.length (Option.value ~default:[] b.replies))
    (match b.replies with
    | Some ({ add_sheet = Some { properties = Some p }; _ } :: _) ->
        Printf.sprintf "%d %s"
          (Option.value ~default:(-1) p.sheet_id)
          (Option.value ~default:"-" p.title)
    | _ -> "-");
  requests ();
  Lwt.return ()

(* Drive *)

let drive () =
  print_endline "== Drive";
  let content = "line 1\nline 2\n" in
  Fake_api.set_handler server (fun r ->
      match (r.meth, path r) with
      | "GET", "/drive/v3/files" -> (
          match page_token r with
          | None ->
              json
                {|{"nextPageToken":"tok/2+","files":[{"id":"f1","name":"gcloud-a","mimeType":"text/plain","size":"14"},{"id":"f2","name":"gcloud-b","mimeType":"application/vnd.google-apps.document"}]}|}
          | Some _ ->
              json
                {|{"files":[{"id":"f3","name":"gcloud-c","mimeType":"text/plain"}]}|}
          )
      | "GET", "/drive/v3/files/f1" when List.mem "alt=media" (query r) ->
          raw ~headers:[ ("content-type", "text/plain") ] content
      | "GET", "/drive/v3/files/f2/export" ->
          raw ~headers:[ ("content-type", "text/csv") ] "a,b\n1,2\n"
      | "POST", "/upload/drive/v3/files" ->
          json
            {|{"kind":"drive#file","id":"new1","name":"gcloud-new.txt","mimeType":"text/plain"}|}
      | _ -> json ~status:404 {|{"error":{"code":404,"message":"no"}}|});
  let list =
    Drive.Files.list ~q:"name contains 'gcloud' and trashed = false"
      ~page_size:2 ~order_by:"name" ()
  in
  (* Drive answers few fields unless asked: [fields] is a standard
     parameter, not an argument; the next page token must be among them. *)
  let list =
    {
      list with
      query =
        ("fields", "nextPageToken,files(id,name,mimeType,size)") :: list.query;
    }
  in
  let* files = Gcloud_lwt.all client list in
  List.iter
    (fun (f : Drive.File.t) ->
      Printf.printf "list: %s %s %s %s\n" (Option.get f.id) (Option.get f.name)
        (Option.value ~default:"-" f.mime_type)
        (match f.size with Some s -> Int64.to_string s | None -> "-"))
    files;
  requests ();
  let* m, s =
    Gcloud_lwt.Media.download_string client
      (Drive.Files.get_media ~file_id:"f1" ())
  in
  Printf.printf "get_media: %S (%s)\n" s
    (Option.value ~default:"-" m.content_type);
  requests ();
  let* m, s =
    Gcloud_lwt.Media.download_string client
      (Drive.Files.export_media ~file_id:"f2" ~mime_type:"text/csv" ())
  in
  Printf.printf "export_media: %S (%s)\n" s
    (Option.value ~default:"-" m.content_type);
  requests ();
  let* f =
    Gcloud_lwt.Media.upload ~content_type:"text/plain" client
      (Drive.Files.create_media
         ~body:(Drive.File.make ~name:"gcloud-new.txt" ~parents:[ "root" ] ())
         ())
      (String content)
  in
  Printf.printf "create_media: %s %s\n" (Option.get f.id) (Option.get f.name);
  requests ();
  Lwt.return ()

let () =
  Lwt_main.run
    (let* () = gmail () in
     let* () = sheets () in
     drive ());
  Fake_api.stop server

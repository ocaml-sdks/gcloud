(* Gmail, with the credentials workspace_login saved:

     main.exe CREDENTIALS_FILE list [QUERY]       ids and subjects (gmail.readonly)
     main.exe CREDENTIALS_FILE send TO SUBJECT    the text on stdin (gmail.send)

   QUERY: Gmail's search syntax, e.g. "from:alice is:unread". *)

module Gmail = Gcloud_gmail_v1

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

let subject (m : Gmail.Message.t) =
  match m.payload with
  | Some { headers = Some hs; _ } ->
      List.find_map
        (fun (h : Gmail.Message_part_header.t) ->
          match h.name with
          | Some n when String.lowercase_ascii n = "subject" -> h.value
          | _ -> None)
        hs
  | _ -> None

let list c q =
  (* The first page, 20 messages at most (Gcloud_lwt.all or items would
     follow the next pages): ids only, so a get each. *)
  let* page =
    Gcloud_lwt.run c
      (Gmail.Users.Messages.list ~user_id:"me" ?q ~max_results:20 ())
  in
  let ids = page.items in
  Lwt_list.iter_s
    (fun (m : Gmail.Message.t) ->
      let id = Option.get m.id in
      let* m =
        Gcloud_lwt.run c
          (Gmail.Users.Messages.get ~user_id:"me" ~id ~format:Metadata
             ~metadata_headers:[ "Subject" ] ())
      in
      Lwt_io.printlf "%s %s" id (Option.value ~default:"" (subject m)))
    ids

let send c ~to_ ~subject text =
  let message =
    String.concat "\r\n"
      [
        "To: " ^ to_;
        "Subject: " ^ subject;
        "Content-Type: text/plain; charset=utf-8";
        "";
        text;
      ]
  in
  (* As JSON: raw is the whole message, sent in base64url. For messages of
     more than a few MiB: Gcloud_lwt.Media.upload ~content_type:"message/rfc822"
     c (Gmail.Users.Messages.send_media ~user_id:"me" ()) (String message). *)
  let* m =
    Gcloud_lwt.run c
      (Gmail.Users.Messages.send ~user_id:"me"
         ~body:(Gmail.Message.make ~raw:message ())
         ())
  in
  Lwt_io.printl ("sent " ^ Option.value ~default:"?" m.id)

let () =
  try
    match List.tl (Array.to_list Sys.argv) with
    | [ file; "list" ] -> Lwt_main.run (list (client file) None)
    | [ file; "list"; q ] -> Lwt_main.run (list (client file) (Some q))
    | [ file; "send"; to_; subject ] ->
        Lwt_main.run
          (send (client file) ~to_ ~subject (In_channel.input_all stdin))
    | _ ->
        prerr_endline
          "usage: main.exe CREDENTIALS_FILE list [QUERY] | send TO SUBJECT";
        exit 2
  with Gcloud_runtime.Error e ->
    Format.eprintf "%a@." Gcloud_runtime.pp_error e;
    exit 1

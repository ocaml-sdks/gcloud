(* A user's consent, with a Desktop app OAuth client (its JSON file from
   the Cloud console), saved as an authorized_user file (mode 0600):

     main.exe CLIENT_FILE CREDENTIALS_FILE SCOPE...

   e.g. SCOPE https://www.googleapis.com/auth/gmail.readonly. The
   authorization URL is printed: open it in a browser on this machine
   (--open: with xdg-open or open). The redirect comes back to a listener
   on 127.0.0.1, for 5 minutes at most. *)

let ( let* ) = Lwt.bind

let fail fmt =
  Printf.ksprintf
    (fun m ->
      prerr_endline m;
      exit 1)
    fmt

let pp_error e = Format.asprintf "%a" Gcloud_auth.pp_error e

let login ~open_browser client_file credentials_file scope =
  let app =
    match
      Gcloud_oauth.client_of_string
        (In_channel.with_open_bin client_file In_channel.input_all)
    with
    | Ok c -> c
    | Error e -> fail "%s: %s" client_file (pp_error e)
  in
  let show url =
    prerr_endline "Open this URL in a browser on this machine:";
    print_endline url;
    if open_browser then
      match Gcloud_auth_consent.open_browser url with
      | Ok () -> ()
      | Error m -> prerr_endline m
  in
  (* The listener blocks: in a thread of its own. *)
  let* r =
    Lwt_preemptive.detach
      (fun () ->
        Openapi_oauth2_loopback.authorize ~show ~scope
          ~params:(Gcloud_oauth.params ())
          (Gcloud_oauth.oauth_client app))
      ()
  in
  let* token =
    match r with
    | Error e -> Lwt.return (Error e)
    | Ok (session, code) ->
        Gcloud_lwt.Oauth.exchange (Gcloud_lwt.http ()) session code
  in
  match Result.map_error Gcloud_oauth.error token with
  | Error e -> fail "%s" (pp_error e)
  | Ok token -> (
      match Gcloud_oauth.grant app token with
      | Error e -> fail "%s" (pp_error e)
      | Ok g -> (
          match Gcloud_auth_consent.save credentials_file g.user with
          | Error m -> fail "%s" m
          | Ok () ->
              Printf.printf "saved %s; scopes granted: %s\n" credentials_file
                (String.concat " " g.granted_scopes);
              Lwt.return ()))

let () =
  match List.tl (Array.to_list Sys.argv) with
  | "--open" :: client :: creds :: (_ :: _ as scopes) ->
      Lwt_main.run (login ~open_browser:true client creds scopes)
  | client :: creds :: (_ :: _ as scopes) ->
      Lwt_main.run (login ~open_browser:false client creds scopes)
  | _ ->
      prerr_endline
        "usage: main.exe [--open] CLIENT_FILE CREDENTIALS_FILE SCOPE...";
      exit 2

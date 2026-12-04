(* Logs at Debug with Gcloud_lwt (the backend linked: curl, or cohttp for
   test_logs_cohttp): no message carries a token or a body. *)

let name = Sys.argv.(1)

let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.handler;
  let c =
    Gcloud_lwt.Client.make ~base_url:(Fake_api.base_url server)
      (Gcloud_runtime.Bearer Logs_check.token)
  in
  Logs_check.record ();
  Lwt_main.run
    (Lwt.bind (Gcloud_lwt.run c Logs_check.get) (fun _ ->
         Lwt.map ignore (Gcloud_lwt.run c Logs_check.post)));
  Logs_check.report name;
  Fake_api.stop server

(* The consent flow's code exchange, a refresh and a call with the
   credentials, Logs at Debug: none of its secrets in any message. *)
let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.consent_handler;
  let base = Fake_api.base_url server in
  let google = "https://oauth2.googleapis.com" in
  let h = Gcloud_lwt.http ~timeout:10. () in
  let h =
    {
      h with
      Gcloud_lwt.Auth.send =
        (fun ?timeout ?attempts (r : Openapi_runner.http_request) ->
          let url =
            if String.starts_with ~prefix:google r.url then
              base
              ^ String.sub r.url (String.length google)
                  (String.length r.url - String.length google)
            else r.url
          in
          h.send ?timeout ?attempts { r with url });
    }
  in
  Logs_check.record ~markers:Logs_check.consent_markers ();
  let s = Logs_check.consent_session () in
  Lwt_main.run
    (Lwt.bind
       (Gcloud_lwt.Auth.exchange_code h s (Logs_check.consent_code_of s))
       (function
         | Error e ->
             Format.printf "exchange: %a@." Gcloud_auth.pp_error e;
             Lwt.return ()
         | Ok g ->
             let c =
               Gcloud_lwt.Client.of_credentials ~base_url:base
                 (Gcloud_lwt.Auth.of_grant h g)
             in
             let refreshed =
               Gcloud_lwt.Auth.credentials ~now:h.now ~describe:"refresh"
                 (Gcloud_lwt.Auth.authorized_user h g.user)
             in
             Lwt.bind (Gcloud_lwt.run c Logs_check.get) (fun _ ->
                 Lwt.map ignore (Gcloud_lwt.Auth.token refreshed))));
  Logs_check.report ~labels:Logs_check.consent_labels (name ^ ", consent");
  List.iter
    (fun (r : Fake_api.request) ->
      let grant =
        List.find_opt
          (fun f -> String.starts_with ~prefix:"grant_type=" f)
          (String.split_on_char '&' r.body)
      in
      Printf.printf "  request: %s %s%s\n" r.meth
        (List.hd (String.split_on_char '?' r.target))
        (match grant with Some g -> " " ^ g | None -> ""))
    (Fake_api.requests server);
  Fake_api.stop server

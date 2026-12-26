(* Logs at Debug with Gcloud_lwt (httpc, openapi-lwt's default backend):
   no message carries a token or a body. *)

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

(* The consent flow's code exchange, a call with of_grant's credentials and
   a refresh, Logs at Debug and the runner's log events recorded: none of
   its secrets in any message or event. *)
let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.consent_handler;
  let base = Fake_api.base_url server in
  let h = Gcloud_lwt.http ~timeout:10. ~log:Logs_check.event () in
  let h =
    {
      h with
      Gcloud_lwt.Auth.send =
        (fun ?timeout
          ?attempts
          ?idempotent
          ?allow_http
          (r : Openapi_runner.http_request)
        ->
          h.send ?timeout ?attempts ?idempotent ?allow_http
            { r with url = Logs_check.rewrite ~base r.url });
    }
  in
  Logs_check.record ~markers:Logs_check.consent_markers ();
  let s = Logs_check.consent_session () in
  Lwt_main.run
    (Lwt.bind
       (Lwt.map Logs_check.consent_grant
          (Gcloud_lwt.Oauth.exchange h s (Logs_check.consent_code_of s)))
       (function
         | Error e ->
             Format.printf "exchange: %a@." Gcloud_auth.pp_error e;
             Lwt.return ()
         | Ok g ->
             let c =
               Gcloud_lwt.Client.of_credentials ~base_url:base
                 ~log:Logs_check.event
                 (Gcloud_lwt.Auth.of_grant h g)
             in
             let refreshed =
               Gcloud_lwt.Auth.credentials ~now:h.now ~describe:"refresh"
                 (Gcloud_lwt.Auth.authorized_user h g.user)
             in
             Lwt.bind (Gcloud_lwt.run c Logs_check.get) (fun _ ->
                 Lwt.map ignore (Gcloud_lwt.Auth.token refreshed))));
  Logs_check.report ~labels:Logs_check.consent_labels (name ^ ", consent");
  Logs_check.print_requests server;
  Fake_api.stop server

(* A client with a credentials provider, its first token refused with
   401: neither token in any message or event. *)
let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.provider_handler;
  let tokens = Logs_check.provider_token () in
  let c =
    Gcloud_lwt.Client.of_credentials ~base_url:(Fake_api.base_url server)
      ~log:Logs_check.event
      (Gcloud_lwt.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
         (fun () -> Lwt.return (tokens ())))
  in
  Logs_check.record ~markers:Logs_check.provider_markers ();
  Lwt_main.run
    (Lwt.bind (Gcloud_lwt.run c Logs_check.get) (fun _ ->
         Lwt.map ignore (Gcloud_lwt.run c Logs_check.post)));
  Logs_check.report ~labels:Logs_check.provider_labels (name ^ ", provider");
  Logs_check.print_provider_requests server;
  Fake_api.stop server

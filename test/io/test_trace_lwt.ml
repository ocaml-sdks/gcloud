(* GCLOUD_LOG=trace with Gcloud_lwt (Trace_check): the token endpoints'
   bodies on no line of stderr, the API calls' on some. *)

let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.consent_handler;
  let base = Fake_api.base_url server in
  let h = Gcloud_lwt.http ~timeout:10. () in
  let h =
    {
      h with
      Gcloud_lwt.Auth.send =
        (fun ?timeout ?attempts (r : Openapi_runner.http_request) ->
          h.send ?timeout ?attempts
            { r with url = Logs_check.rewrite ~base r.url });
    }
  in
  let s = Logs_check.consent_session () in
  let err =
    Trace_check.capture (fun () ->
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
                       (Gcloud_lwt.Auth.of_grant h g)
                   in
                   let refreshed =
                     Gcloud_lwt.Auth.credentials ~now:h.now ~describe:"refresh"
                       (Gcloud_lwt.Auth.authorized_user h g.user)
                   in
                   Lwt.bind (Gcloud_lwt.run c Logs_check.get) (fun _ ->
                       Lwt.bind (Gcloud_lwt.run c Logs_check.post) (fun _ ->
                           Lwt.map ignore (Gcloud_lwt.Auth.token refreshed))))))
  in
  Trace_check.report "lwt" ~base err;
  Fake_api.stop server

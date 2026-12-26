(* The token endpoints' bodies on no line of stderr, the API calls' on
   some, with Gcloud_lwt (Trace_check): GCLOUD_LOG=trace, then a ~log
   printing every body; the secrets, the Authorization header and the
   bodies in no Logs message at Debug; with openapi-lwt's default backend,
   whose client is made at the first request, and whether httpc sent the
   requests. *)

let requests () =
  (Httpc_lwt.stats (Openapi_lwt_navette.client ())).Httpc.Client.requests

let scenario name ?log () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.consent_handler;
  let base = Fake_api.base_url server in
  let h = Gcloud_lwt.http ~timeout:10. ?log () in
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
  let s = Logs_check.consent_session () in
  let (err, httpc), logs =
    Trace_check.with_logs @@ fun () ->
    Trace_check.httpc_sent requests @@ fun () ->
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
                     Gcloud_lwt.Client.of_credentials ~base_url:base ?log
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
  Trace_check.report name ~base err;
  httpc ();
  logs ();
  Fake_api.stop server

let () =
  scenario (Trace_check.from_env "lwt") ();
  scenario (Trace_check.own "lwt") ?log:Trace_check.own_log ()

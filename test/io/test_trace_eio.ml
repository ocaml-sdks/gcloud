(* The token endpoints' bodies on no line of stderr, the API calls' on
   some, with Gcloud_eio (Trace_check): GCLOUD_LOG=trace, then a ~log
   printing every body; the secrets, the Authorization header and the
   bodies in no Logs message at Debug. httpc sends the requests: the
   test says so from its client's counts. *)

let scenario name ?log () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.consent_handler;
  let base = Fake_api.base_url server in
  let requests = ref (fun () -> 0) in
  let (err, httpc), logs =
    Trace_check.with_logs @@ fun () ->
    Trace_check.httpc_sent (fun () -> !requests ()) @@ fun () ->
    Trace_check.capture (fun () ->
        Eio_main.run (fun env ->
            Eio.Switch.run @@ fun sw ->
            let conn =
              Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
                ~clock:(Eio.Stdenv.clock env) ()
            in
            (requests :=
               fun () ->
                 (Httpc_eio.stats (Openapi_eio.http conn)).Httpc.Client.requests);
            let h = Gcloud_eio.http ~timeout:10. ?log conn in
            let h =
              {
                h with
                Gcloud_eio.Auth.send =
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
            match
              Logs_check.consent_grant
                (Gcloud_eio.Oauth.exchange h s (Logs_check.consent_code_of s))
            with
            | Error e -> Format.printf "exchange: %a@." Gcloud_auth.pp_error e
            | Ok g ->
                let c =
                  Gcloud_eio.Client.of_credentials ~base_url:base ?log
                    (Gcloud_eio.Auth.of_grant h g)
                    conn
                in
                ignore (Gcloud_eio.run c Logs_check.get);
                ignore (Gcloud_eio.run c Logs_check.post);
                ignore
                  (Gcloud_eio.Auth.token
                     (Gcloud_eio.Auth.credentials ~now:h.now ~describe:"refresh"
                        (Gcloud_eio.Auth.authorized_user h g.user)))))
  in
  Trace_check.report name ~base err;
  httpc ();
  logs ();
  Fake_api.stop server

let () =
  scenario (Trace_check.from_env "eio") ();
  scenario (Trace_check.own "eio") ?log:Trace_check.own_log ()

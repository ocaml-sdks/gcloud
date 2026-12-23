(* GCLOUD_LOG=trace with Gcloud_eio (Trace_check): the token endpoints'
   bodies on no line of stderr, the API calls' on some. *)

let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.consent_handler;
  let base = Fake_api.base_url server in
  let err =
    Trace_check.capture (fun () ->
        Eio_main.run (fun env ->
            let conn =
              Gcloud_eio.make ~net:(Eio.Stdenv.net env)
                ~clock:(Eio.Stdenv.clock env) ()
            in
            let h = Gcloud_eio.http ~timeout:10. conn in
            let h =
              {
                h with
                Gcloud_eio.Auth.send =
                  (fun ?timeout ?attempts (r : Openapi_runner.http_request) ->
                    h.send ?timeout ?attempts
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
                  Gcloud_eio.Client.of_credentials ~base_url:base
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
  Trace_check.report "eio" ~base err;
  Fake_api.stop server

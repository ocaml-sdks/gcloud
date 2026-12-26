(* Logs at Debug with Gcloud_eio: no message carries a token or a body. *)

let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.handler;
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let conn =
        Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
          ~clock:(Eio.Stdenv.clock env) ()
      in
      let c =
        Gcloud_eio.Client.make ~base_url:(Fake_api.base_url server)
          (Gcloud_runtime.Bearer Logs_check.token) conn
      in
      Logs_check.record ();
      ignore (Gcloud_eio.run c Logs_check.get);
      ignore (Gcloud_eio.run c Logs_check.post));
  Logs_check.report "eio";
  Fake_api.stop server

(* The consent flow's code exchange, a call with of_grant's credentials and
   a refresh, Logs at Debug and the runner's log events recorded: none of
   its secrets in any message or event. *)
let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.consent_handler;
  let base = Fake_api.base_url server in
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let conn =
        Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
          ~clock:(Eio.Stdenv.clock env) ()
      in
      let h = Gcloud_eio.http ~timeout:10. ~log:Logs_check.event conn in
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
      Logs_check.record ~markers:Logs_check.consent_markers ();
      let s = Logs_check.consent_session () in
      match
        Logs_check.consent_grant
          (Gcloud_eio.Oauth.exchange h s (Logs_check.consent_code_of s))
      with
      | Error e -> Format.printf "exchange: %a@." Gcloud_auth.pp_error e
      | Ok g ->
          let c =
            Gcloud_eio.Client.of_credentials ~base_url:base
              ~log:Logs_check.event
              (Gcloud_eio.Auth.of_grant h g)
              conn
          in
          ignore (Gcloud_eio.run c Logs_check.get);
          ignore
            (Gcloud_eio.Auth.token
               (Gcloud_eio.Auth.credentials ~now:h.now ~describe:"refresh"
                  (Gcloud_eio.Auth.authorized_user h g.user))));
  Logs_check.report ~labels:Logs_check.consent_labels "eio, consent";
  Logs_check.print_requests server;
  Fake_api.stop server

(* A client with a credentials provider, its first token refused with
   401: neither token in any message or event. *)
let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.provider_handler;
  let tokens = Logs_check.provider_token () in
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let conn =
        Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
          ~clock:(Eio.Stdenv.clock env) ()
      in
      let c =
        Gcloud_eio.Client.of_credentials ~base_url:(Fake_api.base_url server)
          ~log:Logs_check.event
          (Gcloud_eio.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
             tokens)
          conn
      in
      Logs_check.record ~markers:Logs_check.provider_markers ();
      ignore (Gcloud_eio.run c Logs_check.get);
      ignore (Gcloud_eio.run c Logs_check.post));
  Logs_check.report ~labels:Logs_check.provider_labels "eio, provider";
  Logs_check.print_provider_requests server;
  Fake_api.stop server

(* Logs at Debug with Gcloud_async: no message carries a token or a body. *)

open Async_kernel

let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.handler;
  let c =
    Gcloud_async.Client.make ~base_url:(Fake_api.base_url server)
      (Gcloud_runtime.Bearer Logs_check.token)
  in
  Logs_check.record ();
  Async_unix.Thread_safe.block_on_async_exn (fun () ->
      Deferred.bind (Gcloud_async.run c Logs_check.get) ~f:(fun _ ->
          Deferred.ignore_m (Gcloud_async.run c Logs_check.post)));
  Logs_check.report "async";
  Fake_api.stop server

(* The consent flow's code exchange, a call with of_grant's credentials and
   a refresh, Logs at Debug and the runner's log events recorded: none of
   its secrets in any message or event. *)
let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.consent_handler;
  let base = Fake_api.base_url server in
  let h = Gcloud_async.http ~timeout:10. ~log:Logs_check.event () in
  let h =
    {
      h with
      Gcloud_async.Auth.send =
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
  Async_unix.Thread_safe.block_on_async_exn (fun () ->
      Deferred.bind
        (Deferred.map
           (Gcloud_async.Oauth.exchange h s (Logs_check.consent_code_of s))
           ~f:Logs_check.consent_grant)
        ~f:(function
          | Error e ->
              Format.printf "exchange: %a@." Gcloud_auth.pp_error e;
              Deferred.unit
          | Ok g ->
              let c =
                Gcloud_async.Client.of_credentials ~base_url:base
                  ~log:Logs_check.event
                  (Gcloud_async.Auth.of_grant h g)
              in
              Deferred.bind (Gcloud_async.run c Logs_check.get) ~f:(fun _ ->
                  Deferred.ignore_m
                    (Gcloud_async.Auth.token
                       (Gcloud_async.Auth.credentials ~now:h.now
                          ~describe:"refresh"
                          (Gcloud_async.Auth.authorized_user h g.user))))));
  Logs_check.report ~labels:Logs_check.consent_labels "async, consent";
  Logs_check.print_requests server;
  Fake_api.stop server

(* A client with a credentials provider, its first token refused with
   401: neither token in any message or event. *)
let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.provider_handler;
  let tokens = Logs_check.provider_token () in
  let c =
    Gcloud_async.Client.of_credentials ~base_url:(Fake_api.base_url server)
      ~log:Logs_check.event
      (Gcloud_async.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
         (fun () -> Deferred.return (tokens ())))
  in
  Logs_check.record ~markers:Logs_check.provider_markers ();
  Async_unix.Thread_safe.block_on_async_exn (fun () ->
      Deferred.bind (Gcloud_async.run c Logs_check.get) ~f:(fun _ ->
          Deferred.ignore_m (Gcloud_async.run c Logs_check.post)));
  Logs_check.report ~labels:Logs_check.provider_labels "async, provider";
  Logs_check.print_provider_requests server;
  Fake_api.stop server

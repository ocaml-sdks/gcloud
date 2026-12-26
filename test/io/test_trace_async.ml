(* The token endpoints' bodies on no line of stderr, the API calls' on
   some, with Gcloud_async (Trace_check): GCLOUD_LOG=trace, then a ~log
   printing every body; the secrets, the Authorization header and the
   bodies in no Logs message at Debug; with openapi-async's default
   backend, whose client is made at the first request, and whether httpc
   sent the requests. *)

open Async_kernel

let requests () =
  (Httpc_async.stats (Openapi_async_navette.client ())).Httpc.Client.requests

let scenario name ?log () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.consent_handler;
  let base = Fake_api.base_url server in
  let h = Gcloud_async.http ~timeout:10. ?log () in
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
  let s = Logs_check.consent_session () in
  let (err, httpc), logs =
    Trace_check.with_logs @@ fun () ->
    Trace_check.httpc_sent requests @@ fun () ->
    Trace_check.capture (fun () ->
        Async_unix.Thread_safe.block_on_async_exn (fun () ->
            Deferred.bind
              (Deferred.map
                 (Gcloud_async.Oauth.exchange h s
                    (Logs_check.consent_code_of s))
                 ~f:Logs_check.consent_grant)
              ~f:(function
                | Error e ->
                    Format.printf "exchange: %a@." Gcloud_auth.pp_error e;
                    Deferred.unit
                | Ok g ->
                    let c =
                      Gcloud_async.Client.of_credentials ~base_url:base ?log
                        (Gcloud_async.Auth.of_grant h g)
                    in
                    let refreshed =
                      Gcloud_async.Auth.credentials ~now:h.now
                        ~describe:"refresh"
                        (Gcloud_async.Auth.authorized_user h g.user)
                    in
                    Deferred.bind (Gcloud_async.run c Logs_check.get)
                      ~f:(fun _ ->
                        Deferred.bind (Gcloud_async.run c Logs_check.post)
                          ~f:(fun _ ->
                            Deferred.ignore_m
                              (Gcloud_async.Auth.token refreshed))))))
  in
  Trace_check.report name ~base err;
  httpc ();
  logs ();
  Fake_api.stop server

let () =
  scenario (Trace_check.from_env "async") ();
  scenario (Trace_check.own "async") ?log:Trace_check.own_log ()

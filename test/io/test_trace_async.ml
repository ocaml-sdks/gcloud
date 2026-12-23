(* GCLOUD_LOG=trace with Gcloud_async (Trace_check): the token endpoints'
   bodies on no line of stderr, the API calls' on some. *)

open Async_kernel

let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.consent_handler;
  let base = Fake_api.base_url server in
  let h = Gcloud_async.http ~timeout:10. () in
  let h =
    {
      h with
      Gcloud_async.Auth.send =
        (fun ?timeout ?attempts (r : Openapi_runner.http_request) ->
          h.send ?timeout ?attempts
            { r with url = Logs_check.rewrite ~base r.url });
    }
  in
  let s = Logs_check.consent_session () in
  let err =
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
                      Gcloud_async.Client.of_credentials ~base_url:base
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
  Trace_check.report "async" ~base err;
  Fake_api.stop server

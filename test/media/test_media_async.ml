(* Scenarios with Gcloud_async. *)

open Async_kernel

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

module S = Scenarios.Make (struct
  type 'a io = 'a Deferred.t
  type client = Gcloud_async.Client.t

  let client ?(auth = Gcloud_runtime.Anonymous) ?quota_project ?base_url ?log
      ?headers () =
    Gcloud_async.Client.make ?base_url ?quota_project ?log ?headers ~timeout:10.
      ~retry auth

  let provided ?base_url () =
    Gcloud_async.Client.of_credentials ?base_url ~timeout:10. ~retry
      (Gcloud_async.Auth.credentials ~quota_project:"quota-p"
         ~now:Unix.gettimeofday ~describe:"test" (fun () ->
           Deferred.return
             (Ok { Gcloud_auth.token = "provided-token"; expiry = None })))

  let with_retry retry c = Gcloud_async.Client.with_ ~retry c
  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let catch = Gcloud_async.Io.catch

  module Media = Gcloud_async.Media

  let stream l = Gcloud_async.Media.of_pipe (Pipe.of_list l)

  let download_stream c d =
    Deferred.bind (Gcloud_async.Media.download c d) ~f:(fun (m, body) ->
        Deferred.map (Pipe.to_list body) ~f:(fun l ->
            ( m,
              String.concat ""
                (List.map (function Ok s -> s | Error e -> raise e) l) )))
end)

let () =
  Scenarios.pure ();
  let server = Fake_gcs.start () in
  Fun.protect
    ~finally:(fun () -> Fake_gcs.stop server)
    (fun () ->
      Async_unix.Thread_safe.block_on_async_exn (fun () -> S.main server))

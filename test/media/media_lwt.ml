(* Scenarios with Gcloud_lwt, whichever backend the test links. *)

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

module S = Scenarios.Make (struct
  type 'a io = 'a Lwt.t
  type client = Gcloud_lwt.Client.t

  let client ?(auth = Gcloud_runtime.Anonymous) ?quota_project ?base_url ?log
      ?headers () =
    Gcloud_lwt.Client.make ?base_url ?quota_project ?log ?headers ~timeout:10.
      ~retry auth

  let provided ?base_url () =
    Gcloud_lwt.Client.of_credentials ?base_url ~timeout:10. ~retry
      (Gcloud_lwt.Auth.credentials ~quota_project:"quota-p"
         ~now:Unix.gettimeofday ~describe:"test" (fun () ->
           Lwt.return
             (Ok { Gcloud_auth.token = "provided-token"; expiry = None })))

  let with_retry retry c = Gcloud_lwt.Client.with_ ~retry c
  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch

  module Media = Gcloud_lwt.Media

  let stream l = Gcloud_lwt.Media.of_stream (Lwt_stream.of_list l)

  let download_stream c d =
    Lwt.bind (Gcloud_lwt.Media.download c d) (fun (m, body) ->
        Lwt.map (fun l -> (m, String.concat "" l)) (Lwt_stream.to_list body))
end)

let main () =
  Scenarios.pure ();
  let server = Fake_gcs.start () in
  Fun.protect
    ~finally:(fun () -> Fake_gcs.stop server)
    (fun () -> Lwt_main.run (S.main server))

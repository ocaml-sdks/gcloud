(* Scenarios with Gcloud_eio. *)

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

let () =
  Scenarios.pure ();
  let server = Fake_gcs.start () in
  Fun.protect
    ~finally:(fun () -> Fake_gcs.stop server)
    (fun () ->
      Eio_main.run (fun env ->
          Eio.Switch.run @@ fun sw ->
          let conn =
            Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
              ~clock:(Eio.Stdenv.clock env) ()
          in
          let module S = Scenarios.Make (struct
            type 'a io = 'a
            type client = Gcloud_eio.Client.t

            let client ?(auth = Gcloud_runtime.Anonymous) ?quota_project
                ?base_url ?log ?headers () =
              Gcloud_eio.Client.make ?base_url ?quota_project ?log ?headers
                ~timeout:10. ~retry auth conn

            let provided ?base_url () =
              Gcloud_eio.Client.of_credentials ?base_url ~timeout:10. ~retry
                (Gcloud_eio.Auth.credentials ~quota_project:"quota-p"
                   ~now:Unix.gettimeofday ~describe:"test" (fun () ->
                     Ok { Gcloud_auth.token = "provided-token"; expiry = None }))
                conn

            let with_retry retry c = Gcloud_eio.Client.with_ ~retry c
            let return x = x
            let bind x f = f x
            let catch = Gcloud_eio.Io.catch

            module Media = Gcloud_eio.Media

            let stream l =
              let q = ref l in
              Gcloud_eio.Media.Stream
                {
                  read =
                    (fun () ->
                      match !q with
                      | [] -> None
                      | x :: r ->
                          q := r;
                          Some x);
                  length = None;
                }

            let download_stream c d =
              Gcloud_eio.Media.download c d (fun m src ->
                  let b = Buffer.create 65536 in
                  Eio.Flow.copy src (Eio.Flow.buffer_sink b);
                  (m, Buffer.contents b))
          end) in
          S.main server))

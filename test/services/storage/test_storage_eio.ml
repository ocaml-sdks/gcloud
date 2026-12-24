(* The storage scenarios with Gcloud_storage_eio. *)

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

let () =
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
          let module S = Storage_scenarios.Make (struct
            type 'a io = 'a
            type client = Gcloud_eio.Client.t

            let client ?base_url () =
              Gcloud_eio.Client.make ?base_url ~timeout:10. ~retry
                Gcloud_runtime.Anonymous conn

            let return x = x
            let bind x f = f x
            let catch = Gcloud_eio.Io.catch

            module St = Gcloud_storage_eio

            let stream l =
              Gcloud_storage_eio.of_flow
                (Eio.Flow.string_source (String.concat "" l))

            let get_stream c ~bucket ~name =
              Gcloud_storage_eio.get_flow c ~bucket ~name (fun _ src ->
                  let b = Buffer.create 65536 in
                  Eio.Flow.copy src (Eio.Flow.buffer_sink b);
                  Buffer.contents b)

            let names s =
              List.of_seq
                (Seq.map Storage_scenarios.entry_name
                   (Gcloud_storage_eio.to_seq s))
          end) in
          S.main server))

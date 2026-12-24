(* Names with dot segments, with Eio (raw segments sent otherwise). *)

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let conn =
        Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
          ~clock:(Eio.Stdenv.clock env) ()
      in
      let c =
        Gcloud_eio.Client.make ~base_url:(Fake_api.base_url server)
          ~retry:Gcloud_runtime.Retry.none Gcloud_runtime.Anonymous conn
      in
      let module S = Names_scenarios.Make (struct
        type 'a io = 'a
        type client = Gcloud_eio.Client.t

        let name = "Eio"
        let attempt f = match f () with () -> Ok () | exception e -> Error e

        let secret_get ?version ~project c id =
          ignore (Gcloud_secretmanager_eio.get ?version ~project c id)

        let publish_one ~project c t =
          ignore (Gcloud_pubsub_eio.publish_one ~project c t "x")

        let list_topics ~project c =
          Gcloud_pubsub_eio.fold_topics ~project c (fun () _ -> ()) ()

        let object_delete c ~bucket ~name =
          Gcloud_storage_eio.Objects.delete c ~bucket ~name

        let object_stat c ~bucket ~name =
          ignore (Gcloud_storage_eio.Objects.stat c ~bucket ~name)

        let delete_log ~project c id =
          Gcloud_logging_eio.delete_log (Gcloud_logging_eio.v ~project c) id

        let run c op = ignore (Gcloud_eio.run c op)
      end) in
      S.main server c);
  Fake_api.stop server

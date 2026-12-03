(* Names with dot segments, with Lwt (curl). *)

let () =
  let server = Fake_api.start () in
  let c =
    Gcloud_lwt.Client.make ~base_url:(Fake_api.base_url server)
      ~retry:Gcloud_runtime.Retry.none Gcloud_runtime.Anonymous
  in
  let module S = Names_scenarios.Make (struct
    type 'a io = 'a Lwt.t
    type client = Gcloud_lwt.Client.t

    let name = "Lwt"

    let attempt f =
      match Lwt_main.run (Lwt.apply f ()) with
      | () -> Ok ()
      | exception e -> Error e

    let secret_get ?version ~project c id =
      Lwt.map ignore (Gcloud_secretmanager_lwt.get ?version ~project c id)

    let publish_one ~project c t =
      Lwt.map ignore (Gcloud_pubsub_lwt.publish_one ~project c t "x")

    let list_topics ~project c =
      Gcloud_pubsub_lwt.fold_topics ~project c (fun () _ -> Lwt.return ()) ()

    let object_delete c ~bucket ~name =
      Gcloud_storage_lwt.Objects.delete c ~bucket ~name

    let object_stat c ~bucket ~name =
      Lwt.map ignore (Gcloud_storage_lwt.Objects.stat c ~bucket ~name)

    let delete_log ~project c id =
      Gcloud_logging_lwt.delete_log (Gcloud_logging_lwt.v ~project c) id

    let run c op = Lwt.map ignore (Gcloud_lwt.run c op)
  end) in
  S.main server c;
  Fake_api.stop server

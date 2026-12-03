(* Logs at Debug with Gcloud_lwt (the backend linked: curl, or cohttp for
   test_logs_cohttp): no message carries a token or a body. *)

let name = Sys.argv.(1)

let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.handler;
  let c =
    Gcloud_lwt.Client.make ~base_url:(Fake_api.base_url server)
      (Gcloud_runtime.Bearer Logs_check.token)
  in
  Logs_check.record ();
  Lwt_main.run
    (Lwt.bind (Gcloud_lwt.run c Logs_check.get) (fun _ ->
         Lwt.map ignore (Gcloud_lwt.run c Logs_check.post)));
  let known =
    match name with
    | "cohttp" ->
        Some
          "cohttp-lwt-unix's IO (openapi-lwt-cohttp) logs every line written \
           and read (source cohttp.lwt.io)"
    | _ -> None
  in
  Logs_check.report ?known name;
  Fake_api.stop server

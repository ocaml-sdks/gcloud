(* Logs at Debug with Gcloud_eio: no message carries a token or a body. *)

let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.handler;
  Eio_main.run (fun env ->
      let conn =
        Gcloud_eio.conn ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
          ()
      in
      let c =
        Gcloud_eio.Client.make ~base_url:(Fake_api.base_url server)
          (Gcloud_runtime.Bearer Logs_check.token) conn
      in
      Logs_check.record ();
      ignore (Gcloud_eio.run c Logs_check.get);
      ignore (Gcloud_eio.run c Logs_check.post));
  Logs_check.report
    ~known:
      "openapi-eio writes and reads through cohttp-eio's IO, which logs every \
       line (source cohttp.eio.io; openapi-gen ec58257 has its own IO)"
    "eio";
  Fake_api.stop server

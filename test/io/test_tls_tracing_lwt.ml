(* Logs at Debug, every source, while Gcloud_lwt sends a GET and a PATCH
   with a bearer token over TLS (HTTP/1.1, to Tls_fake, whose engine logs
   at Debug whatever the client does): httpc keeps tls.tracing above
   debug, so that no message has the token, the Authorization header, the
   bodies or the session's secrets. With the client's tls_tracing, all of
   them are found: the check sees them when they are there. *)

let ( let* ) = Lwt.bind

let scenario server name ~tls_tracing =
  let http =
    Httpc_lwt.create
      ~tls:(Ocaml_tls (Tls_fake.authenticator server))
      ~config:
        {
          Httpc.Client.default_config with
          protocols = [ `Http1 ];
          proxy = No_proxy;
          tls_tracing;
        }
      ()
  in
  Openapi_lwt_navette.set_client http;
  let c =
    Gcloud_lwt.Client.make
      ~base_url:(Printf.sprintf "https://localhost:%d/" (Tls_fake.port server))
      ~timeout:10. ~retry:Gcloud_runtime.Retry.none
      (Gcloud_runtime.Bearer Logs_check.token)
  in
  Tls_check.start ();
  let r =
    Lwt_main.run
      (Lwt.catch
         (fun () ->
           let* _ = Gcloud_lwt.run c Logs_check.get in
           let* _ = Gcloud_lwt.run c Logs_check.post in
           Lwt.return "both requests answered")
         (fun e -> Lwt.return ("failed: " ^ Printexc.to_string e)))
  in
  let all = Tls_check.stop () in
  Httpc_lwt.close http;
  print_endline (name ^ ": " ^ r);
  Tls_check.report name all Logs_check.secrets

let () =
  ignore (Unix.alarm 60);
  let server = Tls_fake.create ~body:Logs_check.response_json () in
  scenario server "Logs at Debug" ~tls_tracing:false;
  scenario server "Logs at Debug, the client's tls_tracing" ~tls_tracing:true;
  Tls_fake.stop server

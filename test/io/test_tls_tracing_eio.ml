(* As test_tls_tracing_lwt, with Gcloud_eio's connection context. *)

let scenario env server name ~tls_tracing =
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make
      ~authenticator:(Tls_fake.authenticator server)
      ~config:
        {
          Httpc.Client.default_config with
          protocols = [ `Http1 ];
          proxy = No_proxy;
          tls_tracing;
        }
      ~sw ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env) ()
  in
  let c =
    Gcloud_eio.Client.make
      ~base_url:(Printf.sprintf "https://localhost:%d/" (Tls_fake.port server))
      ~timeout:10. ~retry:Gcloud_runtime.Retry.none
      (Gcloud_runtime.Bearer Logs_check.token) conn
  in
  Tls_check.start ();
  let r =
    try
      ignore (Gcloud_eio.run c Logs_check.get);
      ignore (Gcloud_eio.run c Logs_check.post);
      "both requests answered"
    with e -> "failed: " ^ Printexc.to_string e
  in
  let all = Tls_check.stop () in
  print_endline (name ^ ": " ^ r);
  Tls_check.report name all Logs_check.secrets

let () =
  ignore (Unix.alarm 60);
  let server = Tls_fake.create ~body:Logs_check.response_json () in
  Eio_main.run (fun env ->
      scenario env server "Logs at Debug" ~tls_tracing:false;
      scenario env server "Logs at Debug, the client's tls_tracing"
        ~tls_tracing:true);
  Tls_fake.stop server

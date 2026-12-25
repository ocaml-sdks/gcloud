(* Logs at Debug, every source, while Gcloud_lwt with the cohttp backend
   sends a GET and a PATCH with a bearer token over TLS (HTTP/1.1, to
   Tls_fake, whose CA the program trusts through SSL_CERT_FILE). TLS is
   then conduit-lwt-unix's, with ocaml-tls (tls-lwt), which httpc does
   not drive: tls.tracing logs the token, the Authorization header, the
   bodies and the session's secrets, unless
   Gcloud_runtime.quiet_tls_tracing follows Logs.set_level. *)

let ( let* ) = Lwt.bind

let scenario server name ~quiet =
  let c =
    Gcloud_lwt.Client.make
      ~base_url:(Printf.sprintf "https://localhost:%d/" (Tls_fake.port server))
      ~timeout:10. ~retry:Gcloud_runtime.Retry.none
      (Gcloud_runtime.Bearer Logs_check.token)
  in
  Tls_check.start ();
  if quiet then Gcloud_runtime.quiet_tls_tracing ();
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
  print_endline (name ^ ": " ^ r);
  Tls_check.report name all Logs_check.secrets

let () =
  ignore (Unix.alarm 60);
  if not Conduit_lwt_tls.available then (
    prerr_endline "conduit-lwt-unix was built without tls-lwt";
    exit 1);
  Conduit_lwt_unix.tls_library := Native;
  let server = Tls_fake.create ~body:Logs_check.response_json () in
  let ca = Filename.concat (Sys.getcwd ()) "tls_tracing_ca.pem" in
  Out_channel.with_open_bin ca (fun oc ->
      output_string oc (Tls_fake.ca_pem server));
  Unix.putenv "SSL_CERT_FILE" ca;
  scenario server "Logs at Debug" ~quiet:false;
  scenario server "Logs at Debug, then Gcloud_runtime.quiet_tls_tracing"
    ~quiet:true;
  Tls_fake.stop server;
  (* Idempotent; and a level above Debug is left as it is. *)
  Gcloud_runtime.quiet_tls_tracing ();
  Logs.set_level (Some Logs.Warning);
  Gcloud_runtime.quiet_tls_tracing ();
  List.iter
    (fun src ->
      if Logs.Src.name src = "tls.tracing" then
        Printf.printf "tls.tracing at Warning, then quiet_tls_tracing: %s\n"
          (Logs.level_to_string (Logs.Src.level src)))
    (Logs.Src.list ())

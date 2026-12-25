(* As test_tls_tracing_lwt, with Gcloud_async. *)

open Async_kernel

let scenario server name ~tls_tracing =
  let http =
    Httpc_async.create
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
  Openapi_async_navette.set_client http;
  let c =
    Gcloud_async.Client.make
      ~base_url:(Printf.sprintf "https://localhost:%d/" (Tls_fake.port server))
      ~timeout:10. ~retry:Gcloud_runtime.Retry.none
      (Gcloud_runtime.Bearer Logs_check.token)
  in
  Tls_check.start ();
  let r =
    Async_unix.Thread_safe.block_on_async_exn (fun () ->
        Deferred.map
          (Monitor.try_with (fun () ->
               Deferred.bind (Gcloud_async.run c Logs_check.get) ~f:(fun _ ->
                   Deferred.ignore_m (Gcloud_async.run c Logs_check.post))))
          ~f:(function
            | Ok () -> "both requests answered"
            | Error e -> "failed: " ^ Printexc.to_string (Monitor.extract_exn e)))
  in
  let all = Tls_check.stop () in
  print_endline (name ^ ": " ^ r);
  Tls_check.report name all Logs_check.secrets

let () =
  ignore (Unix.alarm 60);
  let server = Tls_fake.create ~body:Logs_check.response_json () in
  scenario server "Logs at Debug" ~tls_tracing:false;
  scenario server "Logs at Debug, the client's tls_tracing" ~tls_tracing:true;
  Tls_fake.stop server

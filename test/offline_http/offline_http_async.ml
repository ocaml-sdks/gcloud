(* openapi-async's default backend with httpc, no TLS, no proxy, plain http
   to any host (as the backend's own client). *)

let config =
  {
    Httpc.Client.default_config with
    proxy = No_proxy;
    cleartext = Cleartext_anywhere;
  }

let () =
  Openapi_async_navette.set_client (Httpc_async.create ~tls:No_tls ~config ())

(* [with_h2c f] is [f ()] with a backend client of the same settings that
   speaks only HTTP/2 without TLS, whose connections open within 10 s: a
   connection is ready once the server's settings come. The previous
   client is given back afterwards. *)
let with_h2c f =
  let previous = Openapi_async_navette.client () in
  let h2c =
    Httpc_async.create ~tls:No_tls
      ~config:
        { config with protocols = [ `Http2_cleartext ]; connect_timeout = 10. }
      ()
  in
  Openapi_async_navette.set_client h2c;
  Async_kernel.Monitor.protect f ~finally:(fun () ->
      Openapi_async_navette.set_client previous;
      Httpc_async.close h2c;
      Async_kernel.return ())

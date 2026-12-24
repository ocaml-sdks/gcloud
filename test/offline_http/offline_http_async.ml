(* openapi-async's default backend with httpc, no TLS, no proxy. *)

let () =
  Openapi_async_navette.set_client
    (Httpc_async.create ~tls:No_tls
       ~config:{ Httpc.Client.default_config with proxy = No_proxy }
       ())

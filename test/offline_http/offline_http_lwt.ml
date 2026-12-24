(* openapi-lwt's default backend with httpc, no TLS, no proxy. *)

let () =
  Openapi_lwt_navette.set_client
    (Httpc_lwt.create ~tls:No_tls
       ~config:{ Httpc.Client.default_config with proxy = No_proxy }
       ())

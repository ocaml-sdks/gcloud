type t = { authenticator : X509.Authenticator.t }

let of_authenticator authenticator = { authenticator }
let authenticator t = t.authenticator

let system_anchors =
  lazy
    (match Ca_certs.authenticator () with
    | Ok a -> Ok { authenticator = a }
    | Error (`Msg m) -> Error ("the system's CA certificates: " ^ m))

let system () = Lazy.force system_anchors

(* Tls.Engine draws from mirage-crypto-rng's default generator, which
   raises when none is set. *)
let ensure_rng () =
  match Mirage_crypto_rng.generate 1 with
  | _ -> ()
  | exception _ -> Mirage_crypto_rng_unix.use_default ()

let client t ~host =
  ensure_rng ();
  match Domain_name.of_string host with
  | Error (`Msg m) ->
      Error (Printf.sprintf "TLS: %S is not a host name: %s" host m)
  | Ok name -> (
      match Domain_name.host name with
      | Error (`Msg m) ->
          Error (Printf.sprintf "TLS: %S is not a host name: %s" host m)
      | Ok peer_name -> (
          match
            Tls.Config.client ~authenticator:t.authenticator ~peer_name
              ~alpn_protocols:[ "h2" ] ()
          with
          | Ok c -> Ok c
          | Error (`Msg m) -> Error ("TLS configuration: " ^ m)))

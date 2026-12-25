type t = { authenticator : X509.Authenticator.t }

let of_authenticator authenticator = { authenticator }
let authenticator t = t.authenticator

let system_anchors =
  lazy
    (match Ca_certs.authenticator () with
    | Ok a -> Ok { authenticator = a }
    | Error (`Msg m) -> Error ("the system's CA certificates: " ^ m))

let system () = Lazy.force system_anchors

(* mirage-crypto-rng's default generator raises when none is set. *)
let ensure_rng () =
  match Mirage_crypto_rng.generate 1 with
  | _ -> ()
  | exception _ -> Mirage_crypto_rng_unix.use_default ()

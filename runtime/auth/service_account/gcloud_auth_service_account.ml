let rng_mutex = Mutex.create ()

(* Mirage_crypto_rng.generate raises when no generator is set. *)
let seed_rng () =
  Mutex.protect rng_mutex (fun () ->
      match Mirage_crypto_rng.generate 1 with
      | _ -> ()
      | exception _ -> Mirage_crypto_rng_unix.use_default ())

let signer pem =
  match X509.Private_key.decode_pem pem with
  | Error (`Msg m) -> Error m
  | Ok (`RSA key) ->
      seed_rng ();
      Ok
        (fun data ->
          match
            Mirage_crypto_pk.Rsa.PKCS1.sign ~hash:`SHA256 ~key (`Message data)
          with
          | s -> Ok s
          | exception e -> Error (Printexc.to_string e))
  | Ok _ -> Error "not an RSA key"

(* Live_scenarios with Gcloud_eio. *)

let conn = ref None

module S = Live_scenarios.Make (struct
  module Io = Gcloud_eio.Io
  module Auth = Gcloud_eio.Auth

  let name = "Eio"
  let http ~log ~now = Gcloud_eio.http ~log ~now (Option.get !conn)

  let call ~log c op =
    let client = Gcloud_eio.Client.of_credentials ~log c (Option.get !conn) in
    try Ok (Gcloud_eio.run client op) with Gcloud_runtime.Error e -> Error e

  let all l = Eio.Fiber.List.map (fun f -> f ()) l
end)

let () =
  exit
    (Eio_main.run (fun env ->
         Eio.Switch.run @@ fun sw ->
         conn :=
           Some
             (Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
                ~clock:(Eio.Stdenv.clock env) ());
         S.main ~signer_of_pem:Gcloud_auth_service_account.signer ()))

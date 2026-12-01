(* Live_scenarios with Gcloud_lwt (curl backend). *)

module S = Live_scenarios.Make (struct
  module Io = Gcloud_lwt.Io
  module Auth = Gcloud_lwt.Auth

  let name = "Lwt"
  let http ~log ~now = Gcloud_lwt.http ~log ~now ()

  let call ~log c op =
    let client = Gcloud_lwt.Client.of_credentials ~log c in
    Lwt.catch
      (fun () -> Lwt.map Result.ok (Gcloud_lwt.run client op))
      (function
        | Gcloud_runtime.Error e -> Lwt.return (Error e) | e -> Lwt.fail e)

  let all l = Lwt.all (List.map (fun f -> f ()) l)
end)

let () =
  exit
    (Lwt_main.run (S.main ~signer_of_pem:Gcloud_auth_service_account.signer ()))

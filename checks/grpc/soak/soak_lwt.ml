(* The soak check (scenario.ml) with Lwt. *)

module S = Soak_scenario.Scenario.Make (struct
  include Gcloud_grpc_lwt

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch
  let name = "lwt"

  type auth = Gcloud_lwt.Auth.credentials

  let auth () =
    Lwt.bind
      (Gcloud_lwt.Auth.default (Gcloud_lwt.http ()) ())
      (function
        | Ok c -> Lwt.return c
        | Error e -> Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.Auth e)))

  let credentials_of c = Gcloud_grpc_lwt.credentials_of c

  let token_expiry c =
    Lwt.map
      (function Ok (t : Gcloud_auth.token) -> t.expiry | Error _ -> None)
      (Gcloud_lwt.Auth.token c)

  let channel ~on_event ~credentials host =
    Gcloud_grpc_lwt.Channel.create ~on_event ~credentials () host

  let sleep = Lwt_unix.sleep
  let all l = Lwt.join (List.map (fun f -> f ()) l)
  let with_scope f = f ()

  module Sub = Gcloud_pubsub_grpc_lwt

  let sub x = x

  module Bqs = Gcloud_bigquery_storage_lwt

  let bqs x = x
end)

let () =
  Lwt.async_exception_hook := S.uncaught;
  exit (Lwt_main.run (S.main ()))

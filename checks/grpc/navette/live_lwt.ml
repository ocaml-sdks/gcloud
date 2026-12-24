(* checks/grpc/live_lwt.ml over Gcloud_grpc_navette_lwt. *)

module S = Grpc_live_scenarios.Scenarios.Make (struct
  include Gcloud_grpc_navette_lwt

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch
  let name = "navlwt"

  let channel () =
    Gcloud_grpc_navette_lwt.default_channel "pubsub.googleapis.com"

  let sleep = Lwt_unix.sleep
end)

let () = exit (Lwt_main.run (S.main ()))

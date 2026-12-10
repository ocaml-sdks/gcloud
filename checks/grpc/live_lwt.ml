(* The gRPC live checks (scenarios.ml) with gcloud-grpc-lwt. *)

module S = Grpc_live_scenarios.Scenarios.Make (struct
  include Gcloud_grpc_lwt

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch
  let name = "lwt"
  let channel () = Gcloud_grpc_lwt.default_channel "pubsub.googleapis.com"
  let sleep = Lwt_unix.sleep
end)

let () = exit (Lwt_main.run (S.main ()))

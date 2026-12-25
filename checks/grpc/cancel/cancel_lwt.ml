(* The cancel check (scenario.ml) with gcloud-grpc-lwt. *)

module S = Cancel_scenario.Scenario.Make (struct
  include Gcloud_grpc_lwt

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch
  let name = "cancel-lwt"
  let channel () = Gcloud_grpc_lwt.default_channel "pubsub.googleapis.com"

  let channel_with_events on_event =
    Gcloud_grpc_lwt.default_channel ~on_event "pubsub.googleapis.com"

  let sleep = Lwt_unix.sleep
end)

let () = exit (Lwt_main.run (S.main ()))

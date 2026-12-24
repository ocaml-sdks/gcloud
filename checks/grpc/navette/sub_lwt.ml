(* checks/grpc/subscriber/live_lwt.ml over Gcloud_grpc_navette_lwt. *)

module S = Subscriber_live_scenarios.Scenarios.Make (struct
  include Gcloud_grpc_navette_lwt

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch
  let name = "navlwt"

  let channel () =
    Gcloud_grpc_navette_lwt.default_channel "pubsub.googleapis.com"

  let sleep = Lwt_unix.sleep
  let all l = Lwt.join (List.map (fun f -> f ()) l)

  module Sub = Nav_lwt.Sub

  let unscope x = x
  let subscribe_until = None
end)

let () = exit (Lwt_main.run (S.main ()))

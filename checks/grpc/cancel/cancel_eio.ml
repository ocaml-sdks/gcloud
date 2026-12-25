(* The cancel check (scenario.ml) with gcloud-grpc-eio. *)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let net = Eio.Stdenv.net env and clock = Eio.Stdenv.clock env in
  let module S = Cancel_scenario.Scenario.Make (struct
    include Gcloud_grpc_eio

    let return x = x
    let bind x f = f x
    let catch f h = try f () with e -> h e
    let name = "cancel-eio"

    let channel () =
      Gcloud_grpc_eio.default_channel ~sw ~net ~clock "pubsub.googleapis.com"

    let channel_with_events on_event =
      Gcloud_grpc_eio.default_channel ~on_event ~sw ~net ~clock
        "pubsub.googleapis.com"

    let sleep d = Eio.Time.sleep clock d
  end) in
  let code = S.main () in
  if code <> 0 then exit code

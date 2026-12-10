(* The gRPC live checks (scenarios.ml) with gcloud-grpc-eio. *)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let module S = Grpc_live_scenarios.Scenarios.Make (struct
    include Gcloud_grpc_eio

    let return x = x
    let bind x f = f x
    let catch f h = try f () with e -> h e
    let name = "eio"

    let channel () =
      Gcloud_grpc_eio.default_channel ~sw ~net:(Eio.Stdenv.net env)
        ~clock:(Eio.Stdenv.clock env) "pubsub.googleapis.com"

    let sleep d = Eio.Time.sleep (Eio.Stdenv.clock env) d
  end) in
  let code = S.main () in
  if code <> 0 then exit code

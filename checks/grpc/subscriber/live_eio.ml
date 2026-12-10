(* The subscriber's live checks (scenarios.ml) with Eio. *)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let module S = Subscriber_live_scenarios.Scenarios.Make (struct
    include Gcloud_grpc_eio

    let return x = x
    let bind x f = f x
    let fail = raise
    let catch f h = try f () with e -> h e
    let name = "eio"

    let channel () =
      Gcloud_grpc_eio.default_channel ~sw ~net:(Eio.Stdenv.net env)
        ~clock:(Eio.Stdenv.clock env) "pubsub.googleapis.com"

    let sleep d = Eio.Time.sleep (Eio.Stdenv.clock env) d
    let all l = Eio.Fiber.all l

    module Sub = Gcloud_pubsub_grpc_eio

    let unscope f = f ~sw

    let subscribe_until =
      Some
        (fun ~settings ~grace ch sub handler ~until ->
          Eio.Fiber.first
            (fun () ->
              Gcloud_pubsub_grpc_eio.subscribe ~settings ~grace ch sub handler)
            until)
  end) in
  let code = S.main () in
  if code <> 0 then exit code

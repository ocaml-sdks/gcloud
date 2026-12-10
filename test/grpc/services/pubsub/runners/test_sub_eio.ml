(* Gcloud_pubsub_grpc_eio over localhost TLS (Sub_scenarios), and Eio's
   cancellation: a subscriber whose switch is cancelled ends at once, its
   stream reset. *)

module Fake = Gcloud_grpc_fake
module Fps = Fake_pubsub_grpc

let env = ref None
let switch = ref None
let get r = Option.get !r

module R = struct
  include Gcloud_grpc_eio

  let return x = x
  let bind x f = f x
  let fail = raise
  let catch f h = try f () with e -> h e
  let name = "eio"

  let channel ?config ~transport ~port host =
    let env = get env in
    Gcloud_grpc_eio.channel ?config ~transport ~port ~sw:(get switch)
      ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env) host

  let run f = f ()
  let sleep d = Eio.Time.sleep (Eio.Stdenv.clock (get env)) d

  module Sub = Gcloud_pubsub_grpc_eio

  let unscope f = f ~sw:(get switch)
end

module S = Sub_scenarios.Make (R)

let cancellation () =
  let srv, ps = Sub_scenarios.start_pubsub () in
  let locked f = Sub_scenarios.locked srv f in
  let ch = S.channel srv in
  let running = ref false in
  let t = ref 0. in
  (try
     Eio.Switch.run (fun sw ->
         let _s =
           Gcloud_pubsub_grpc_eio.Subscriber.start ~sw ~settings:S.settings ch
             Sub_scenarios.sub_name (fun _ ->
               running := true;
               R.sleep 30.)
         in
         locked (fun () -> Fps.publish ps "slow");
         Sub_scenarios.check "eio: running" (S.poll (fun () -> !running));
         t := Unix.gettimeofday ();
         Eio.Switch.fail sw Exit)
   with Exit -> ());
  Sub_scenarios.check "eio: ended at once" (Unix.gettimeofday () -. !t < 1.);
  R.sleep 0.3;
  locked (fun () ->
      Sub_scenarios.check "eio: not acked" (Fps.acked ps = []);
      Sub_scenarios.check "eio: stream reset"
        (List.exists
           (fun (p : Fps.pull) ->
             List.exists
               (fun (id, _) -> id = Fake.Stream.id p.fs)
               (Fake.resets p.server))
           (Fps.pulls ps)));
  R.Channel.shutdown ~grace:1. ch;
  Fake_tcp.stop srv

let () =
  ignore (Unix.alarm 120);
  Eio_main.run (fun e ->
      env := Some e;
      Eio.Switch.run (fun sw ->
          switch := Some sw;
          S.all ();
          cancellation ()));
  Printf.printf "subscriber eio: %d checks passed\n" !Sub_scenarios.checks

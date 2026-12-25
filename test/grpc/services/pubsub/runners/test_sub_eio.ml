(* Gcloud_pubsub_grpc_eio over localhost TLS (Sub_scenarios), and Eio's
   cancellation: a subscriber whose switch is cancelled ends at once, its
   stream reset; [subscribe] cancelled stops gracefully (a handler running
   finishes and its ack is sent; one stuck past the grace is cancelled;
   with no stream open, at once). *)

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

  let emulator_channel ~getenv =
    let env = get env in
    Gcloud_pubsub_grpc_eio.emulator_channel ~getenv ~config:Sub_scenarios.config
      ~sw:(get switch) ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
      ()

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
  Sub_scenarios.check "eio: stream reset"
    (S.poll (fun () ->
         locked (fun () ->
             List.exists
               (fun (p : Fps.pull) ->
                 List.exists
                   (fun (id, _) -> id = Fake.Stream.id p.fs)
                   (Fake.resets p.server))
               (Fps.pulls ps))));
  locked (fun () -> Sub_scenarios.check "eio: not acked" (Fps.acked ps = []));
  R.Channel.shutdown ~grace:1. ch;
  Fake_tcp.stop srv

let check = Sub_scenarios.check

(* [subscribe] in a fibre cancelled once [until ()] returns: how it ended,
   and the seconds from the cancellation to its end. *)
let subscribe_until ?(settings = S.settings) ~grace ch handler ~until =
  let outcome = ref `Running and t0 = ref 0. in
  Eio.Fiber.first
    (fun () ->
      match
        Gcloud_pubsub_grpc_eio.subscribe ~settings ~grace ch
          Sub_scenarios.sub_name handler
      with
      | () -> outcome := `Returned
      | exception (Eio.Cancel.Cancelled _ as e) ->
          outcome := `Cancelled;
          raise e
      | exception e -> outcome := `Failed e)
    (fun () ->
      until ();
      t0 := Unix.gettimeofday ());
  (!outcome, Unix.gettimeofday () -. !t0)

let all_half_closed ps =
  List.for_all
    (fun (p : Fps.pull) -> Fake.Stream.half_closed p.fs)
    (Fps.pulls ps)

(* Cancelled with a handler running: it finishes, its ack is sent, the
   messages waiting are given back, the stream half-closed, all within
   the grace. *)
let graceful () =
  let srv, ps = Sub_scenarios.start_pubsub () in
  let locked f = Sub_scenarios.locked srv f in
  let ch = S.channel srv in
  let started = ref false and finished = ref false in
  let outcome, took =
    subscribe_until
      ~settings:{ S.settings with max_concurrency = 1 }
      ~grace:5. ch
      (fun m ->
        if m.data = "slow" then (
          started := true;
          R.sleep 0.5;
          finished := true))
      ~until:(fun () ->
        locked (fun () -> List.iter (Fps.publish ps) [ "slow"; "w1"; "w2" ]);
        check "eio graceful: running" (S.poll (fun () -> !started)))
  in
  check "eio graceful: raises Cancelled" (outcome = `Cancelled);
  check "eio graceful: the handler finished" !finished;
  check "eio graceful: after the handler, within the grace"
    (took >= 0.3 && took < 5.);
  locked (fun () ->
      check "eio graceful: its ack sent" (Fps.acked ps = [ "slow" ]);
      check "eio graceful: by unary"
        (List.for_all (fun (_, _, via) -> via = `Unary) ps.acks);
      check "eio graceful: waiting ones nacked"
        (List.sort compare (Fps.nacked ps) = [ "w1"; "w2" ]);
      check "eio graceful: half-closed" (all_half_closed ps));
  R.Channel.shutdown ~grace:1. ch;
  Fake_tcp.stop srv

(* A handler stuck past the grace: its message nacked, the handler
   cancelled, the call ended soon after the grace. *)
let grace_expiry () =
  let srv, ps = Sub_scenarios.start_pubsub () in
  let locked f = Sub_scenarios.locked srv f in
  let ch = S.channel srv in
  let started = ref false and cancelled = ref false in
  let outcome, took =
    subscribe_until ~grace:0.5 ch
      (fun _ ->
        started := true;
        try R.sleep 30.
        with Eio.Cancel.Cancelled _ as e ->
          cancelled := true;
          raise e)
      ~until:(fun () ->
        locked (fun () -> Fps.publish ps "stuck");
        check "eio expiry: running" (S.poll (fun () -> !started)))
  in
  check "eio expiry: raises Cancelled" (outcome = `Cancelled);
  check "eio expiry: after the grace" (took >= 0.5 && took < 5.);
  check "eio expiry: the handler cancelled" !cancelled;
  locked (fun () ->
      check "eio expiry: not acked" (Fps.acked ps = []);
      check "eio expiry: nacked" (Fps.nacked ps = [ "stuck" ]);
      check "eio expiry: half-closed" (all_half_closed ps));
  R.Channel.shutdown ~grace:1. ch;
  Fake_tcp.stop srv

(* Cancelled while no stream is open (each opening fails UNAVAILABLE, the
   subscriber waits to reopen): ends at once, opens nothing more. *)
let reconnecting () =
  let srv, ps = Sub_scenarios.start_pubsub () in
  let locked f = Sub_scenarios.locked srv f in
  let ch = S.channel srv in
  locked (fun () ->
      ps.fail_opens <-
        List.init 100 (fun _ -> (Gcloud_grpc.Code.Unavailable, "down")));
  let opened () = locked (fun () -> List.length (Fps.pulls ps)) in
  let outcome, took =
    subscribe_until ~grace:5. ch ignore ~until:(fun () ->
        check "eio reconnecting: openings failed"
          (S.poll (fun () ->
               opened () >= 3
               && locked (fun () ->
                   List.for_all (fun (p : Fps.pull) -> p.closed) (Fps.pulls ps)))))
  in
  let n = opened () in
  check "eio reconnecting: raises Cancelled" (outcome = `Cancelled);
  check "eio reconnecting: at once" (took < 1.);
  R.sleep 1.;
  check "eio reconnecting: no stream opened since" (opened () = n);
  R.Channel.shutdown ~grace:1. ch;
  Fake_tcp.stop srv

let () =
  ignore (Unix.alarm 120);
  Eio_main.run (fun e ->
      env := Some e;
      Eio.Switch.run (fun sw ->
          switch := Some sw;
          S.all ();
          cancellation ();
          graceful ();
          grace_expiry ();
          reconnecting ()));
  Printf.printf "subscriber eio: %d checks passed\n" !Sub_scenarios.checks

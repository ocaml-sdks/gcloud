(* gcloud-grpc-eio over localhost TLS (Runner_scenarios), and Eio's
   cancellation: a cancelled fibre cancels its call, and a switch that
   ends ends its channel. *)

open Gcloud_grpc
module Fake = Gcloud_grpc_fake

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
end

module S = Runner_scenarios.Make (R)

let on_server_streams srv =
  let l = ref [] in
  ignore
    (Fake_tcp.with_servers srv (fun ss ->
         l := List.concat_map Fake.streams ss;
         true));
  !l

let cancellation () =
  let srv = S.start_server () in
  let ch = S.channel srv in
  let on_server f =
    Fake_tcp.with_servers srv (function s :: _ -> f s | [] -> false)
  in
  let c = R.Call.start ch "/test.Echo/Slow" in
  (* The call waits for a message; the other fibre ends once the server
     has the call, which cancels the first. *)
  let r =
    Eio.Fiber.first
      (fun () -> R.Call.recv c)
      (fun () ->
        Runner_scenarios.check "started"
          (S.poll (fun () -> on_server (fun s -> Fake.streams s <> [])));
        Some "started")
  in
  Runner_scenarios.check "first" (r = Some "started");
  let st = R.Call.status c in
  Runner_scenarios.check "cancelled" (st.code = Code.Cancelled);
  Runner_scenarios.check "RST CANCEL"
    (S.poll (fun () -> on_server (fun s -> Fake.resets s = [ (1, 8) ])));
  R.Channel.shutdown ~grace:1. ch;
  (* A switch that ends takes its channel with it, call and all. *)
  let t = Unix.gettimeofday () in
  Eio.Switch.run (fun sw ->
      let env = get env in
      let ch =
        Gcloud_grpc_eio.channel ~config:Runner_scenarios.config
          ~transport:(S.transport ()) ~port:(Fake_tcp.port srv) ~sw
          ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env) "localhost"
      in
      let c = R.Call.start ch "/test.Echo/Slow" in
      ignore c);
  Runner_scenarios.check "switch ends at once" (Unix.gettimeofday () -. t < 2.);
  (* A switch failed by another of its fibres while a call waits for a
     message: the call is cancelled, and the switch ends at once with the
     failure. *)
  let calls = List.length (on_server_streams srv) in
  let t = Unix.gettimeofday () in
  let ended =
    match
      Eio.Switch.run (fun sw ->
          let env = get env in
          let ch =
            Gcloud_grpc_eio.channel ~config:Runner_scenarios.config
              ~transport:(S.transport ()) ~port:(Fake_tcp.port srv) ~sw
              ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
              "localhost"
          in
          let c = R.Call.start ch "/test.Echo/Slow" in
          Eio.Fiber.fork ~sw (fun () -> ignore (R.Call.recv c));
          Runner_scenarios.check "failed switch: started"
            (S.poll (fun () -> List.length (on_server_streams srv) > calls));
          Eio.Fiber.fork ~sw (fun () -> failwith "boom"))
    with
    | () -> "ended"
    | exception Failure m -> m
  in
  Runner_scenarios.check "failed switch: the failure" (ended = "boom");
  Runner_scenarios.check "failed switch: at once"
    (Unix.gettimeofday () -. t < 2.);
  (* The same with the call protected from the cancellation: it goes on to
     its deadline, and the switch ends after it, with the failure (the
     runner's fibres, as httpc's, are kept for protected work once the
     switch is cancelled). *)
  let calls = List.length (on_server_streams srv) in
  let t = Unix.gettimeofday () in
  let status = ref "-" in
  let ended =
    match
      Eio.Switch.run (fun sw ->
          let env = get env in
          let ch =
            Gcloud_grpc_eio.channel ~config:Runner_scenarios.config
              ~transport:(S.transport ()) ~port:(Fake_tcp.port srv) ~sw
              ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
              "localhost"
          in
          Eio.Fiber.fork ~sw (fun () ->
              Eio.Cancel.protect (fun () ->
                  let c = R.Call.start ~timeout:0.5 ch "/test.Echo/Slow" in
                  (try ignore (R.Call.recv c) with _ -> ());
                  status := Code.to_string (R.Call.status c).code));
          Runner_scenarios.check "protected call: started"
            (S.poll (fun () -> List.length (on_server_streams srv) > calls));
          Eio.Fiber.fork ~sw (fun () -> failwith "boom"))
    with
    | () -> "ended"
    | exception Failure m -> m
  in
  let took = Unix.gettimeofday () -. t in
  Runner_scenarios.check "protected call: the failure" (ended = "boom");
  Runner_scenarios.check "protected call: its deadline"
    (!status = Code.to_string Code.Deadline_exceeded);
  Runner_scenarios.check "protected call: ended after its deadline"
    (took >= 0.4 && took < 5.);
  (* A call on a channel whose switch has ended fails at once: the runner
     cannot start its fibres in that switch. *)
  let ch =
    Eio.Switch.run (fun sw ->
        let env = get env in
        Gcloud_grpc_eio.channel ~config:Runner_scenarios.config
          ~transport:(S.transport ()) ~port:(Fake_tcp.port srv) ~sw
          ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env) "localhost")
  in
  let t = Unix.gettimeofday () in
  let r =
    match
      let c = R.Call.start ~timeout:5. ch "/test.Echo/Slow" in
      R.Call.recv c
    with
    | _ -> "returned"
    | exception Invalid_argument _ -> "Invalid_argument"
    | exception e -> Printexc.to_string e
  in
  Runner_scenarios.check "ended switch: Invalid_argument"
    (r = "Invalid_argument");
  Runner_scenarios.check "ended switch: at once" (Unix.gettimeofday () -. t < 2.);
  Fake_tcp.stop srv

let () =
  ignore (Unix.alarm 120);
  Eio_main.run (fun e ->
      env := Some e;
      Eio.Switch.run (fun sw ->
          switch := Some sw;
          S.all ();
          cancellation ()));
  Printf.printf "gRPC eio: %d checks passed\n" !Runner_scenarios.checks

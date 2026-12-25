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

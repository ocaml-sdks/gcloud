(* Gcloud_bigquery_storage_eio over localhost TLS (Bqs_scenarios), and Eio's
   cancellation: a fold in a fibre that is cancelled closes its reader,
   its calls cancelled. *)

module Fake = Gcloud_grpc_fake
module F = Fake_bigquery_storage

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

  module Bqs = Gcloud_bigquery_storage_eio
end

module S = Bqs_scenarios.Make (R)

let cancellation () =
  let srv, st = Bqs_scenarios.start ~stall:true ~streams:[ 95 ] () in
  let ch = S.channel srv in
  let s = S.session ch in
  let seen = ref 0 in
  Eio.Fiber.first
    (fun () ->
      Gcloud_bigquery_storage_eio.fold_blocks ~settings:Bqs_scenarios.settings
        ch s
        (fun () _ ->
          incr seen;
          R.sleep 30.)
        ())
    (fun () ->
      Bqs_scenarios.check "eio: a block" (S.poll (fun () -> !seen = 1)));
  Bqs_scenarios.check "eio: call cancelled"
    (S.poll (fun () ->
         Bqs_scenarios.locked srv (fun () ->
             List.for_all Bqs_scenarios.reset_cancel (F.reads st))));
  R.Channel.shutdown ~grace:1. ch;
  Fake_tcp.stop srv

let () =
  ignore (Unix.alarm 120);
  Eio_main.run @@ fun e ->
  env := Some e;
  Eio.Switch.run @@ fun sw ->
  switch := Some sw;
  S.all ();
  cancellation ();
  Printf.printf "bigquery storage eio: %d checks passed\n" !Bqs_scenarios.checks

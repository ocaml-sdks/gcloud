(* gcloud-grpc-lwt over localhost TLS (Runner_scenarios), and Lwt's
   cancellation: a cancelled promise cancels its call. *)

open Gcloud_grpc
module Fake = Gcloud_grpc_fake

module R = struct
  include Gcloud_grpc_lwt

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch
  let name = "lwt"

  let channel ?config ~transport ~port host =
    Gcloud_grpc_lwt.channel ?config ~transport ~port host

  let run f = Lwt_main.run (f ())
  let sleep = Lwt_unix.sleep
end

module S = Runner_scenarios.Make (R)

let cancellation () =
  let srv = S.start_server () in
  let ch = S.channel srv in
  let open Lwt.Syntax in
  R.run (fun () ->
      let* c = R.Call.start ch "/test.Echo/Slow" in
      let p = R.Call.recv c in
      let* () = Lwt_unix.sleep 0.1 in
      Lwt.cancel p;
      let* st = R.Call.status c in
      Runner_scenarios.check "cancelled" (st.code = Code.Cancelled);
      let* () = Lwt_unix.sleep 0.2 in
      let resets =
        Fake_tcp.with_servers srv (fun l -> Fake.resets (List.hd l))
      in
      Runner_scenarios.check "RST CANCEL" (resets = [ (1, 8) ]);
      R.Channel.shutdown ~grace:1. ch);
  Fake_tcp.stop srv

let () =
  ignore (Unix.alarm 120);
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  S.all ();
  cancellation ();
  Printf.printf "gRPC lwt: %d checks passed\n" !Runner_scenarios.checks

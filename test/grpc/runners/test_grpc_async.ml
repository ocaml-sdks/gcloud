(* gcloud-grpc-async over localhost TLS (Runner_scenarios), and an
   explicit cancellation. *)

open Gcloud_grpc
open Async_kernel
module Fake = Gcloud_grpc_fake

module R = struct
  include Gcloud_grpc_async

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let fail = raise

  let catch f h =
    Deferred.bind (Monitor.try_with ~extract_exn:true f) ~f:(function
      | Ok v -> Deferred.return v
      | Error e -> h e)

  let name = "async"

  let channel ?config ~transport ~port host =
    Gcloud_grpc_async.channel ?config ~transport ~port host

  let run f = Async_unix.Thread_safe.block_on_async_exn f
  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)
end

module S = Runner_scenarios.Make (R)

let cancellation () =
  let srv = S.start_server () in
  let ch = S.channel srv in
  R.run (fun () ->
      let open Deferred.Let_syntax in
      let%bind c = R.Call.start ch "/test.Echo/Slow" in
      let%bind r = R.Call.next ~timeout:0.1 c in
      Runner_scenarios.check "timeout" (r = `Timeout);
      R.Call.cancel c;
      let%bind st = R.Call.status c in
      Runner_scenarios.check "cancelled" (st.code = Code.Cancelled);
      let%bind () = R.sleep 0.2 in
      let resets =
        Fake_tcp.with_servers srv (fun l -> Fake.resets (List.hd l))
      in
      Runner_scenarios.check "RST CANCEL" (resets = [ (1, 8) ]);
      R.Channel.shutdown ~grace:1. ch);
  Fake_tcp.stop srv

let () =
  ignore (Unix.alarm 120);
  S.all ();
  cancellation ();
  Printf.printf "gRPC async: %d checks passed\n" !Runner_scenarios.checks;
  exit 0

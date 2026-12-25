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
      let ( let* ) x f = Deferred.bind x ~f in
      let* c = R.Call.start ch "/test.Echo/Slow" in
      let* r = R.Call.next ~timeout:0.1 c in
      Runner_scenarios.check "timeout" (r = `Timeout);
      R.Call.cancel c;
      let* st = R.Call.status c in
      Runner_scenarios.check "cancelled" (st.code = Code.Cancelled);
      let* reset =
        S.poll (fun () ->
            Fake_tcp.with_servers srv (function
              | s :: _ -> Fake.resets s = [ (1, 8) ]
              | [] -> false))
      in
      Runner_scenarios.check "RST CANCEL" reset;
      R.Channel.shutdown ~grace:1. ch);
  Fake_tcp.stop srv

let () =
  ignore (Unix.alarm 120);
  S.all ();
  cancellation ();
  Printf.printf "gRPC async: %d checks passed\n" !Runner_scenarios.checks;
  exit 0

(* Gcloud_bigquery_storage_async over localhost TLS (Bqs_scenarios), and its
   pipe of rows closed early by its reader: the calls cancelled. *)

open Async_kernel
module F = Fake_bigquery_storage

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

  module Bqs = Gcloud_bigquery_storage_async
end

module S = Bqs_scenarios.Make (R)

let pipe () =
  let srv, st = Bqs_scenarios.start ~streams:[ 95; 95 ] () in
  let ch = S.channel srv in
  R.run (fun () ->
      let ( let* ) x f = Deferred.bind x ~f in
      let* s = S.session ch in
      let rows, ended =
        Gcloud_bigquery_storage_async.rows ~settings:Bqs_scenarios.settings
          ~streams:[ 0 ] ch s
      in
      let* all = Pipe.to_list rows in
      Bqs_scenarios.check "async: pipe" (List.length all = 95);
      let* r = ended in
      Bqs_scenarios.check "async: ended" (r = Ok ());
      (* The reader closes the pipe after 3 rows. *)
      Bqs_scenarios.locked srv (fun () ->
          st.faults <- [ (List.nth s.streams 1, 3, F.Stall) ]);
      let rows, ended =
        Gcloud_bigquery_storage_async.rows ~settings:Bqs_scenarios.settings
          ~streams:[ 1 ] ch s
      in
      let* _ = Pipe.read_exactly rows ~num_values:3 in
      Pipe.close_read rows;
      let* r = ended in
      Bqs_scenarios.check "async: closed early" (r = Ok ());
      let* ok =
        S.poll (fun () ->
            Bqs_scenarios.locked srv (fun () ->
                List.exists
                  (fun (r : F.read) ->
                    r.stream = List.nth s.streams 1
                    && Bqs_scenarios.reset_cancel r)
                  (F.reads st)))
      in
      Bqs_scenarios.check "async: call cancelled" ok;
      R.Channel.shutdown ~grace:1. ch);
  Fake_tcp.stop srv

let () =
  ignore (Unix.alarm 120);
  S.all ();
  pipe ();
  Printf.printf "bigquery storage async: %d checks passed\n"
    !Bqs_scenarios.checks

(* Gcloud_bigquery_storage_lwt over localhost TLS (Bqs_scenarios), and Lwt's
   cancellation: a fold whose promise is cancelled closes its reader, its
   calls cancelled. *)

module Fake = Gcloud_grpc_fake
module F = Fake_bigquery_storage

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

  module Bqs = Gcloud_bigquery_storage_lwt
end

module S = Bqs_scenarios.Make (R)

let cancellation () =
  let srv, st = Bqs_scenarios.start ~stall:true ~streams:[ 95 ] () in
  let ch = S.channel srv in
  let open Lwt.Syntax in
  R.run (fun () ->
      let* s = S.session ch in
      let seen = ref 0 in
      let p =
        Gcloud_bigquery_storage_lwt.fold_blocks ~settings:Bqs_scenarios.settings
          ch s
          (fun () _ ->
            incr seen;
            (* Waits: the next block is not taken. *)
            Lwt_unix.sleep 30.)
          ()
      in
      let* ok = S.poll (fun () -> !seen = 1) in
      Bqs_scenarios.check "lwt: a block" ok;
      Lwt.cancel p;
      Bqs_scenarios.check "lwt: cancelled"
        (match Lwt.state p with Lwt.Fail Lwt.Canceled -> true | _ -> false);
      let* ok =
        S.poll (fun () ->
            Bqs_scenarios.locked srv (fun () ->
                List.for_all Bqs_scenarios.reset_cancel (F.reads st)))
      in
      Bqs_scenarios.check "lwt: call cancelled" ok;
      R.Channel.shutdown ~grace:1. ch);
  Fake_tcp.stop srv

let () =
  ignore (Unix.alarm 120);
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  S.all ();
  cancellation ();
  Printf.printf "bigquery storage lwt: %d checks passed\n" !Bqs_scenarios.checks

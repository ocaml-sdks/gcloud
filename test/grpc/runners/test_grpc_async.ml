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
      let* () = R.sleep 0.2 in
      let resets =
        Fake_tcp.with_servers srv (fun l -> Fake.resets (List.hd l))
      in
      Runner_scenarios.check "RST CANCEL" (resets = [ (1, 8) ]);
      R.Channel.shutdown ~grace:1. ch);
  Fake_tcp.stop srv

(* Writes add nothing that lasts as long as the connection: a write waits
   for the flush or the connection's end, and the waiting on the end goes
   once the flush is there. Against a local socket that reads and
   discards, the live heap after 20,000 writes is the heap before them. *)
let writes_hold_nothing () =
  let listen = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listen Unix.SO_REUSEADDR true;
  Unix.bind listen (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listen 1;
  let port =
    match Unix.getsockname listen with
    | Unix.ADDR_INET (_, p) -> p
    | _ -> assert false
  in
  let sink =
    Thread.create
      (fun () ->
        let fd, _ = Unix.accept listen in
        let buf = Bytes.create 65536 in
        let rec loop () =
          match Unix.read fd buf 0 65536 with
          | 0 -> ()
          | _ -> loop ()
          | exception Unix.Unix_error _ -> ()
        in
        loop ();
        Unix.close fd)
      ()
  in
  R.run (fun () ->
      let ( let* ) x f = Deferred.bind x ~f in
      let* s = Gcloud_grpc_async.Runner.connect () ~host:"127.0.0.1" ~port in
      let rec writes n =
        if n = 0 then Deferred.return ()
        else
          let* () = Gcloud_grpc_async.Runner.write s [ "x" ] in
          writes (n - 1)
      in
      let live () =
        Gc.full_major ();
        (Gc.stat ()).live_words
      in
      let* () = writes 1_000 in
      let before = live () in
      let* () = writes 20_000 in
      let grown = live () - before in
      Runner_scenarios.check
        (Printf.sprintf "20,000 writes hold nothing (%d words more)" grown)
        (grown < 20_000);
      Gcloud_grpc_async.Runner.close s;
      Deferred.return ());
  Thread.join sink;
  Unix.close listen

let () =
  ignore (Unix.alarm 120);
  S.all ();
  cancellation ();
  writes_hold_nothing ();
  Printf.printf "gRPC async: %d checks passed\n" !Runner_scenarios.checks;
  exit 0

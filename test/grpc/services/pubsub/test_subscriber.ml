(* Gcloud_pubsub_grpc's subscriber over a deterministic runner (Vrun:
   virtual clock, sockets in memory, httpc over them) and the gRPC client, against Pub/Sub
   in memory (Fake_pubsub_grpc) served by the fake gRPC server: delivery
   and acks, nacks, batching, leases and their deadline, flow control,
   ordering keys, reopening (statuses, GOAWAY, connection loss) with its
   backoff, heartbeats, exactly-once delivery, stopping, several streams.
   Every wait is bounded in virtual time. *)

open Gcloud_grpc
module Fake = Gcloud_grpc_fake
module Fps = Fake_pubsub_grpc
module P = Gcloud_pubsub_grpc

module R = struct
  include Vrun

  type 'a scoped = 'a

  let scoped f = f ()
end

module C = Client.Make (Vrun) (Vrun.Http)
module Sub = P.Make (R) (C)
module S = Sub.Subscriber

let checks = ref 0

let check name b =
  incr checks;
  if not b then failwith ("check failed: " ^ name)

let ( let* ) = Vrun.bind
let sub_name = "projects/p/subscriptions/s"

let settings =
  {
    P.default with
    client_id = Some "test-client";
    reopen_backoff = { P.default.reopen_backoff with jitter = 0. };
  }

let channel_config =
  {
    Client.default_config with
    keepalive = None;
    backoff = { Backoff.default_config with jitter = 0. };
  }

let servers : Fake.t list ref = ref []

let setup ?exactly_once ?ordering ?batch () =
  Vrun.reset ();
  servers := [];
  let clock =
    {
      Fps.now = Vrun.now;
      after = (fun d f -> ignore (Vrun.timer () d f : unit -> unit));
    }
  in
  let ps =
    Fps.create ?exactly_once ?ordering ?batch clock ~subscription:sub_name
  in
  (Vrun.connector :=
     fun () ->
       let rec srv =
         lazy (Fake.create (fun s -> Fps.handle ps (Lazy.force srv) s))
       in
       let s = Lazy.force srv in
       servers := !servers @ [ s ];
       s);
  ps

let channel ?(config = channel_config) () =
  C.Channel.create ~config ~port:443 ~transport:Client.Plain () "pubsub.test"

let sleep d = Vrun.wait (fun k -> Vrun.timer () d k)

(* Runs until [pred] holds, polling every [step] virtual seconds, at most
   [limit] seconds. *)
let run_until ?(limit = 600.) ?(step = 0.05) what pred =
  let until = Vrun.now () +. limit in
  let rec loop () =
    if pred () then Vrun.return ()
    else if Vrun.now () > until then Vrun.fail (Failure ("run_until: " ^ what))
    else Vrun.bind (sleep step) loop
  in
  Vrun.run ~limit:(limit +. 60.) (loop ())

let advance d = Vrun.settle ~until:(Vrun.now () +. d) ()
let run ?(limit = 600.) p = Vrun.run ~limit p
let events = ref []
let on_event e = events := (Vrun.now (), e) :: !events

let ended_events () =
  List.rev
    (List.filter_map
       (function
         | t, P.Stream_ended { status; reopen_in; _ } ->
             Some (t, status.code, reopen_in)
         | _ -> None)
       !events)

let start ?(settings = settings) ch handler =
  events := [];
  S.start ~settings ~on_event ch sub_name handler

let create ?(settings = settings) ch =
  events := [];
  S.create ~settings ~on_event ch sub_name

let stop ?grace s = run (S.stop ?grace s)
let ok_handler _ = Vrun.return ()

(* Requests with acks, on streams. *)
let ack_requests ps =
  List.filter_map
    (fun (t, pid, (r : Gcloud_proto_pubsub.V1.StreamingPullRequest.t)) ->
      if r.ack_ids <> [] then Some (t, pid, r.ack_ids) else None)
    (Fps.requests ps)

let approx a b = Float.abs (a -. b) < 0.011

let take s =
  match run (S.next s) with Some m -> m | None -> failwith "no message"

(* {1 Delivery} *)

let test_delivery () =
  let ps = setup () in
  let ch = channel () in
  let seen = ref [] in
  let s =
    start ch (fun m ->
        seen := m :: !seen;
        Vrun.return ())
  in
  List.iter (Fps.publish ps) [ "a"; "b"; "c"; "d"; "e" ];
  run_until "acked" (fun () -> List.length (Fps.acked ps) = 5);
  let seen = List.rev !seen in
  check "handled in order"
    (List.map (fun (m : Gcloud_pubsub.message) -> m.data) seen
    = [ "a"; "b"; "c"; "d"; "e" ]);
  let m = List.hd seen in
  check "id" (m.id = "1");
  check "attempt" (m.delivery_attempt = Some 1);
  check "publish time"
    (Ptime.to_float_s m.publish_time = 1_700_000_000.000_000_005
    || Ptime.Span.to_int_s (Ptime.to_span m.publish_time) = Some 1_700_000_000);
  check "raw ack id" (m.raw.ack_id = m.ack_id);
  check "acked on the stream"
    (List.for_all (fun (_, _, via) -> via = `Stream) ps.acks);
  (match Fps.requests ps with
  | (_, 0, first) :: _ ->
      check "subscription" (first.subscription = sub_name);
      check "client id" (first.client_id = "test-client");
      check "max messages" (first.max_outstanding_messages = 1000);
      check "max bytes" (first.max_outstanding_bytes = 100 * 1024 * 1024);
      check "deadline" (first.stream_ack_deadline_seconds = 10)
  | _ -> check "first request" false);
  (* The five acks within ack_delay: one request. *)
  check "one ack request" (List.length (ack_requests ps) = 1);
  (match ack_requests ps with
  | [ (t, _, ids) ] ->
      check "five ids" (List.length ids = 5);
      check "after ack_delay" (t <= 0.2)
  | _ -> ());
  let st = S.stats s in
  check "stats" (st.received = 5 && st.acked = 5 && st.handled = 5);
  check "one stream" (st.streams_opened = 1);
  check "held" (S.held s = (0, 0));
  check "properties" (S.properties s = Some (false, false));
  check "routing header"
    (match Fake.streams (List.hd !servers) with
    | f :: _ ->
        Fake.Stream.header f "x-goog-request-params"
        = Some "subscription=projects%2Fp%2Fsubscriptions%2Fs"
    | [] -> false);
  stop s;
  check "half-closed"
    (List.for_all
       (fun (p : Fps.pull) -> Fake.Stream.half_closed p.fs)
       (Fps.pulls ps));
  check "stopped: nothing held" (Fps.unacked ps = [])

let test_nack () =
  let ps = setup () in
  let ch = channel () in
  let attempts = Hashtbl.create 7 in
  let s =
    start ch (fun m ->
        let n =
          1 + Option.value ~default:0 (Hashtbl.find_opt attempts m.data)
        in
        Hashtbl.replace attempts m.data n;
        if m.data = "bad" && n = 1 then Vrun.fail (Failure "first time")
        else Vrun.return ())
  in
  Fps.publish ps "good";
  Fps.publish ps "bad";
  run_until "both acked" (fun () -> List.length (Fps.acked ps) = 2);
  check "nacked once" (Fps.nacked ps = [ "bad" ]);
  check "delivered again"
    (List.filter (fun d -> d = "bad") (Fps.delivered ps) = [ "bad"; "bad" ]);
  check "second attempt"
    (List.exists (fun (_, _, d, a) -> d = "bad" && a = 2) ps.deliveries);
  check "handler failed event"
    (List.exists
       (function _, P.Handler_failed (m, _) -> m.data = "bad" | _ -> false)
       !events);
  let st = S.stats s in
  check "stats" (st.failed = 1 && st.nacked = 1 && st.acked = 2);
  stop s;
  (* Without nack_on_error: the lease is let go, the message comes back
     after its deadline. *)
  let ps = setup () in
  let ch = channel () in
  let n = ref 0 in
  let s =
    start ~settings:{ settings with nack_on_error = false } ch (fun _ ->
        incr n;
        if !n = 1 then Vrun.fail (Failure "once") else Vrun.return ())
  in
  Fps.publish ps "x";
  run_until "acked after expiry" (fun () -> Fps.acked ps = [ "x" ]);
  check "not nacked" (Fps.nacked ps = []);
  check "expired on the server" (List.map snd ps.expiries = [ "x" ]);
  check "after the deadline"
    (match ps.deliveries with (t, _, _, 2) :: _ -> t >= 10. | _ -> false);
  stop s

let test_batching () =
  let ps = setup () in
  let ch = channel () in
  let s = start ~settings:{ settings with max_ack_batch = 3 } ch ok_handler in
  for i = 1 to 7 do
    Fps.publish ps (string_of_int i)
  done;
  run_until "acked" (fun () -> List.length (Fps.acked ps) = 7);
  let sizes = List.map (fun (_, _, ids) -> List.length ids) (ack_requests ps) in
  check "at most 3 per request" (List.for_all (fun n -> n <= 3) sizes);
  check "3 requests" (sizes = [ 3; 3; 1 ]);
  stop s;
  (* Requests of at most 512 KiB of ids. *)
  let ps = setup () in
  ps.ack_id_size <- 100_000;
  let ch = channel () in
  let s = start ch ok_handler in
  for i = 1 to 12 do
    Fps.publish ps (string_of_int i)
  done;
  run_until "acked" (fun () -> List.length (Fps.acked ps) = 12);
  let sizes = List.map (fun (_, _, ids) -> List.length ids) (ack_requests ps) in
  check "cut at 512 KiB" (sizes = [ 5; 5; 2 ]);
  stop s;
  (* Acks spread over time: one request per ack_delay. *)
  let ps = setup () in
  let ch = channel () in
  let s =
    start ch (fun m ->
        let* () = sleep (0.03 *. float_of_string m.data) in
        Vrun.return ())
  in
  for i = 1 to 6 do
    Fps.publish ps (string_of_int i)
  done;
  run_until "acked" (fun () -> List.length (Fps.acked ps) = 6);
  let times = List.map (fun (t, _, _) -> t) (ack_requests ps) in
  check "two requests" (List.length times = 2);
  (* the first ack at 0.03 s, flushed 0.1 s later *)
  check "first after ack_delay"
    (match times with t :: _ -> approx t 0.13 | [] -> false);
  stop s

(* {1 Leases} *)

let extension_times ps data =
  List.rev
    (List.filter_map
       (fun (t, d, secs, _) -> if d = data then Some (t, secs) else None)
       ps.Fps.extensions)

let test_leases () =
  let ps = setup () in
  let ch = channel () in
  let s =
    start ch (fun _ ->
        let* () = sleep 25. in
        Vrun.return ())
  in
  Fps.publish ps "slow";
  run_until "acked" (fun () -> Fps.acked ps = [ "slow" ]);
  let ext = extension_times ps "slow" in
  check "extended every 5 s by 10 s"
    (List.map snd ext = [ 10; 10; 10; 10 ]
    && List.for_all2 (fun (t, _) e -> approx t e) ext [ 5.; 10.; 15.; 20. ]);
  check "never expired" (ps.expiries = []);
  check "delivered once" (Fps.delivered ps = [ "slow" ]);
  check "acked at 25 s"
    (match ps.acks with (t, _, _) :: _ -> approx t 25.1 | [] -> false);
  check "stats" ((S.stats s).extensions = 4);
  stop s;
  (* The 99th percentile: messages that take 20 s make the lease 20 s. *)
  let ps = setup () in
  let ch = channel () in
  let s =
    start ~settings:{ settings with max_concurrency = 100 } ch (fun m ->
        let* () = sleep (if m.data = "last" then 30. else 20.) in
        Vrun.return ())
  in
  for i = 1 to 50 do
    Fps.publish ps (string_of_int i)
  done;
  run_until "first acked" (fun () -> List.length (Fps.acked ps) = 50);
  Fps.publish ps "last";
  run_until ~limit:100. "last acked" (fun () -> List.length (Fps.acked ps) = 51);
  let ext = extension_times ps "last" in
  (* The acks carried the stream's new deadline, 20 s: "last" came with
     it, and is extended 15 s later. *)
  check "last: received with a 20 s stream deadline, extended at 15 s"
    (match ext with
    | (t, 20) :: _ ->
        approx
          (t
          -. List.assoc "last"
               (List.map (fun (t, _, d, _) -> (d, t)) ps.deliveries))
          15.
    | _ -> false);
  check "then every 15 s by 20 s" (List.for_all (fun (_, s) -> s = 20) ext);
  (* The next heartbeat carries the stream's new deadline: 30 s, the 99th
     percentile of 50 times 20 s and once 30 s. *)
  run_until ~limit:60. "heartbeat with the deadline" (fun () ->
      List.exists
        (fun (_, _, (r : Gcloud_proto_pubsub.V1.StreamingPullRequest.t)) ->
          r.stream_ack_deadline_seconds = 30 && r.subscription = "")
        (Fps.requests ps));
  check "stream deadline 30" ((List.hd (Fps.pulls ps)).deadline = 30);
  stop s

(* A busy stream, written to more often than every heartbeat (acks every
   2 s): the stream's new deadline goes with the next request written, and
   the messages received afterwards need no extension of their own. *)
let test_busy_deadline () =
  let ps = setup () in
  let ch = channel () in
  let s =
    start ch (fun m ->
        let* () = if m.data = "slow" then sleep 20. else Vrun.return () in
        Vrun.return ())
  in
  Fps.publish ps "slow";
  let rec publish i =
    if i > 30 then Vrun.return ()
    else
      let* () = sleep 2. in
      Fps.publish ps (string_of_int i);
      publish (i + 1)
  in
  run (publish 1);
  run_until "acked" (fun () -> List.length (Fps.acked ps) = 31);
  let sent =
    List.filter_map
      (fun (t, _, (r : Gcloud_proto_pubsub.V1.StreamingPullRequest.t)) ->
        if r.subscription = "" && r.stream_ack_deadline_seconds = 20 then Some t
        else None)
      (Fps.requests ps)
  in
  check "busy: the new deadline written with the next request"
    (match sent with t :: _ -> t > 20. && t < 23. | [] -> false);
  check "busy: stream deadline 20" ((List.hd (Fps.pulls ps)).deadline = 20);
  check "busy: later messages not extended"
    (List.for_all
       (fun i -> extension_times ps (string_of_int i) = [])
       (List.init 18 (fun i -> i + 13)));
  check "busy: no heartbeat"
    (not
       (List.exists
          (fun (_, _, (r : Gcloud_proto_pubsub.V1.StreamingPullRequest.t)) ->
            r.subscription = "" && r.ack_ids = []
            && r.modify_deadline_ack_ids = [])
          (Fps.requests ps)));
  stop s

let test_distribution () =
  let d = P.Distribution.create () in
  check "empty" (P.Distribution.percentile d 0.99 = None);
  check "lower bound" (P.deadline P.default ~exactly_once:false d = 10);
  check "exactly-once" (P.deadline P.default ~exactly_once:true d = 60);
  for _ = 1 to 98 do
    P.Distribution.record d 3.2
  done;
  P.Distribution.record d 45.;
  (* The smallest value that at least ceil (0.99 n) records do not
     exceed. *)
  check "p99 of 99" (P.Distribution.percentile d 0.99 = Some 45);
  P.Distribution.record d 3.;
  check "p99 of 100" (P.Distribution.percentile d 0.99 = Some 4);
  P.Distribution.record d 700.;
  check "p99 of 101" (P.Distribution.percentile d 0.99 = Some 45);
  check "p50" (P.Distribution.percentile d 0.5 = Some 4);
  check "bounded" (P.deadline P.default ~exactly_once:false d = 45);
  let d = P.Distribution.create () in
  P.Distribution.record d 1000.;
  check "at most 600" (P.deadline P.default ~exactly_once:false d = 600);
  check "max_deadline"
    (P.deadline { P.default with max_deadline = 120 } ~exactly_once:false d
    = 120)

let test_max_extension () =
  let ps = setup () in
  let ch = channel () in
  let results = ref [] in
  let s = create ~settings:{ settings with max_extension = 30. } ch in
  let first = ref true in
  let rec consume () =
    let* m = S.next s in
    match m with
    | None -> Vrun.return ()
    | Some m ->
        Vrun.spawn () (fun () ->
            let* () =
              if !first then (
                first := false;
                sleep 60.)
              else Vrun.return ()
            in
            let* r = S.ack s m in
            results := (Vrun.now (), m.delivery_attempt, r) :: !results;
            Vrun.return ());
        consume ()
  in
  Vrun.spawn () consume;
  Fps.publish ps "long";
  run_until ~limit:200. "two results" (fun () -> List.length !results = 2);
  check "lease expired event"
    (List.exists
       (function
         | t, P.Lease_expired m -> m.data = "long" && approx t 30. | _ -> false)
       !events);
  check "extended until 30 s"
    (List.for_all (fun (t, _) -> t < 30.) (extension_times ps "long"));
  check "expired on the server" (List.map snd ps.expiries = [ "long" ]);
  (* The second delivery is acked at once; the first's ack, late, is
     reported as expired. *)
  (match List.rev !results with
  | [ (_, Some 2, P.Acked); (t, Some 1, P.Expired) ] ->
      check "late ack at 60 s" (t >= 60.)
  | _ -> check "results" false);
  check "stats" ((S.stats s).expired = 1);
  stop s

(* {1 Flow control} *)

let test_flow_control () =
  let ps = setup ~batch:1 () in
  let ch = channel () in
  let running = ref 0 and max_running = ref 0 in
  let s =
    start ~settings:{ settings with max_outstanding = 2 } ch (fun _ ->
        incr running;
        max_running := max !max_running !running;
        let* () = sleep 5. in
        decr running;
        Vrun.return ())
  in
  for i = 1 to 10 do
    Fps.publish ps (string_of_int i)
  done;
  run_until ~limit:120. "all acked" (fun () -> List.length (Fps.acked ps) = 10);
  let p = List.hd (Fps.pulls ps) in
  check "server asked for 2" (p.max_messages = 2);
  check "server never more than 2" (p.max_seen <= 2);
  check "at most 2 handlers" (!max_running <= 2);
  check "held at most 2" ((S.stats s).max_held <= 2);
  stop s;
  (* A server that does not keep to the limit: the subscriber stops
     reading; the call's queue and its stream's window hold the rest, and
     HTTP/2 holds the server back. *)
  let ps = setup ~batch:1 () in
  let config = { channel_config with window = 65535; max_queued = 30_000 } in
  let ch = channel ~config () in
  let release = ref false in
  let s =
    start ~settings:{ settings with max_outstanding = 2 } ch (fun _ ->
        let rec hold () =
          if !release then Vrun.return ()
          else
            let* () = sleep 1. in
            hold ()
        in
        hold ())
  in
  (* Unlimited on the server's side. *)
  ps.ignore_limits <- true;
  run_until "stream open" (fun () -> Fps.pulls ps <> []);
  let p = List.hd (Fps.pulls ps) in
  let big i = Printf.sprintf "%02d" i ^ String.make 9_998 'x' in
  for i = 1 to 20 do
    Fps.publish ps (big i)
  done;
  advance 5.;
  check "held 2" (fst (S.held s) = 2);
  check "server held back by HTTP/2" (Fake.Stream.unsent p.fs > 0);
  check "the server sent less than all" (Fake.Stream.written p.fs < 20 * 10_000);
  (* What the client holds unread: at most its queue (30,000 bytes), the
     stream's window and a frame. *)
  check "unread bytes bounded"
    (Fake.Stream.written p.fs - (2 * 10_000) <= 30_000 + 65_535 + 16_384 + 200);
  release := true;
  run_until ~limit:120. "all acked" (fun () -> List.length (Fps.acked ps) = 20);
  check "held at most 2 at once" ((S.stats s).max_held <= 2);
  stop s

(* {1 Ordering keys} *)

let test_ordering () =
  let ps = setup ~ordering:true () in
  let ch = channel () in
  let log = ref [] in
  let s =
    start ch (fun m ->
        log := (`Start, m.data, Vrun.now ()) :: !log;
        let* () = sleep 1. in
        log := (`End, m.data, Vrun.now ()) :: !log;
        Vrun.return ())
  in
  List.iter
    (fun (k, d) -> Fps.publish ps ~key:k d)
    [
      ("a", "a1"); ("b", "b1"); ("a", "a2"); ("", "c"); ("a", "a3"); ("b", "b2");
    ];
  run_until "acked" (fun () -> List.length (Fps.acked ps) = 6);
  let log = List.rev !log in
  let starts k =
    List.filter_map
      (fun (e, d, _) -> if e = `Start && d.[0] = k then Some d else None)
      log
  in
  check "a in order" (starts 'a' = [ "a1"; "a2"; "a3" ]);
  check "b in order" (starts 'b' = [ "b1"; "b2" ]);
  let time e d =
    List.find_map
      (fun (e', d', t) -> if e = e' && d = d' then Some t else None)
      log
    |> Option.get
  in
  check "a one at a time"
    (time `Start "a2" >= time `End "a1" && time `Start "a3" >= time `End "a2");
  check "keys in parallel" (time `Start "b1" < time `End "a1");
  check "no key in parallel" (time `Start "c" < time `End "a1");
  check "ordering told" (S.properties s = Some (false, true));
  stop s;
  (* A failure nacks the messages of its key after it: they come again in
     order. *)
  let ps = setup ~ordering:true () in
  let ch = channel () in
  let handled = ref [] and failed = ref false in
  let s =
    start ch (fun m ->
        if m.data = "a1" && not !failed then (
          failed := true;
          Vrun.fail (Failure "a1 fails once"))
        else (
          handled := m.data :: !handled;
          Vrun.return ()))
  in
  List.iter (fun d -> Fps.publish ps ~key:"a" d) [ "a1"; "a2"; "a3" ];
  run_until "acked" (fun () -> List.length (Fps.acked ps) = 3);
  check "handled in order after the failure"
    (List.rev !handled = [ "a1"; "a2"; "a3" ]);
  check "the others nacked with it" ((S.stats s).nacked = 3);
  stop s

(* {1 Reopening} *)

let opened_at ps =
  List.map
    (fun (p : Fps.pull) ->
      List.find_map
        (fun (t, pid, _) -> if pid = p.pid then Some t else None)
        (Fps.requests ps)
      |> Option.get)
    (Fps.pulls ps)

let test_reopen_statuses () =
  List.iter
    (fun code ->
      let ps = setup () in
      let ch = channel () in
      let s = start ch ok_handler in
      Fps.publish ps "1";
      run_until "acked" (fun () -> Fps.acked ps = [ "1" ]);
      advance 1.;
      Fps.end_streams ps code "ended";
      Fps.publish ps "2";
      run_until ~limit:30. "acked after reopening" (fun () ->
          Fps.acked ps = [ "1"; "2" ]);
      let name = Code.to_string code in
      check (name ^ ": reopened") (List.length (Fps.pulls ps) = 2);
      check
        (name ^ ": same client id")
        (List.for_all
           (fun (p : Fps.pull) -> p.client_id = "test-client")
           (Fps.pulls ps));
      (match ended_events () with
      | [ (t, c, Some d) ] ->
          check (name ^ ": event") (c = code);
          let expected = if code = Code.Ok then 0. else 0.1 in
          check (name ^ ": delay") (d = expected);
          check
            (name ^ ": opened after the delay")
            (match opened_at ps with
            | [ _; t2 ] ->
                t2 >= t +. expected -. 1e-9 && t2 < t +. expected +. 0.01
            | _ -> false)
      | _ -> check (name ^ ": one end") false);
      stop s)
    Code.
      [
        Ok;
        Unavailable;
        Deadline_exceeded;
        Internal;
        Resource_exhausted;
        Aborted;
        Cancelled;
      ];
  (* Ended without a status (an HTTP response): UNKNOWN, reopened. *)
  let ps = setup () in
  let ch = channel () in
  let s = start ch ok_handler in
  run_until "open" (fun () -> Fps.pulls ps <> []);
  let p = List.hd (Fps.pulls ps) in
  p.closed <- true;
  Fake.Stream.respond_http p.fs 200;
  run_until ~limit:30. "reopened" (fun () -> List.length (Fps.pulls ps) = 2);
  check "unknown without status"
    (match ended_events () with
    | [ (_, Code.Unknown, Some _) ] -> true
    | _ -> false);
  stop s;
  (* UNAUTHENTICATED: reopened after a stream that had responded. *)
  let ps = setup () in
  let ch = channel () in
  let s = start ch ok_handler in
  Fps.publish ps "1";
  run_until "acked" (fun () -> Fps.acked ps = [ "1" ]);
  Fps.end_streams ps Code.Unauthenticated "token expired";
  run_until ~limit:30. "reopened" (fun () -> List.length (Fps.pulls ps) = 2);
  stop s

let test_backoff () =
  let ps = setup () in
  ps.fail_opens <- List.init 5 (fun _ -> (Code.Unavailable, "try later"));
  let ch = channel () in
  let s = start ch ok_handler in
  run_until ~limit:30. "sixth stream" (fun () -> List.length (Fps.pulls ps) = 6);
  let delays = List.filter_map (fun (_, _, d) -> d) (ended_events ()) in
  check "delays" (delays = [ 0.1; 0.2; 0.4; 0.8; 1.6 ]);
  let t = opened_at ps in
  let gaps =
    List.map2 (fun a b -> b -. a) (List.rev (List.tl (List.rev t))) (List.tl t)
  in
  check "opened after each delay"
    (List.for_all2 (fun g d -> g >= d -. 1e-9 && g < d +. 0.01) gaps delays);
  (* A stream that delivers resets the delay. *)
  Fps.publish ps "1";
  run_until "acked" (fun () -> Fps.acked ps = [ "1" ]);
  ps.fail_opens <- [ (Code.Unavailable, "again") ];
  Fps.end_streams ps Code.Unavailable "ended";
  run_until ~limit:30. "eighth" (fun () -> List.length (Fps.pulls ps) = 8);
  let delays = List.filter_map (fun (_, _, d) -> d) (ended_events ()) in
  check "reset"
    (List.rev delays |> fun l -> List.nth l 1 = 0.1 && List.nth l 0 = 0.2);
  (* Without wait_for_ready, a channel that cannot connect fails the opening
     at once (UNAVAILABLE): the subscriber's delays apply. *)
  stop s;
  let _ps = setup () in
  (Vrun.connector := fun () -> failwith "connection refused");
  let ch = channel () in
  let s = start ch ok_handler in
  advance 5.;
  let delays = List.filter_map (fun (_, _, d) -> d) (ended_events ()) in
  check "no connection: reopened with delays"
    (List.length delays >= 4 && List.for_all (fun d -> d <= 10.) delays);
  check "connection attempts spaced by the channel"
    (List.length !Vrun.connects <= List.length delays + 1);
  stop ~grace:0. s

let test_pending_acks_by_unary () =
  let ps = setup () in
  let ch = channel () in
  let s = start ch ok_handler in
  Fps.publish ps "1";
  (* The stream ends just after the ack is written: sent again by unary. *)
  run_until "ack written" (fun () -> ack_requests ps <> []);
  Fps.end_streams ps Code.Unavailable "gone";
  run_until "unary ack" (fun () ->
      List.exists (fun (_, _, via) -> via = `Unary) ps.acks
      || List.exists (fun (_, n) -> n = "Acknowledge") ps.unary_calls);
  check "acknowledge called"
    (List.exists (fun (_, n) -> n = "Acknowledge") ps.unary_calls);
  stop s;
  (* A nack written just before the stream ends: not sent again (with
     Pub/Sub, a nack of an earlier delivery's ack id reaches the next
     delivery). *)
  let ps = setup () in
  let ch = channel () in
  let s = create ch in
  Fps.publish ps "n";
  let m = take s in
  S.nack s m;
  run_until "nack written" (fun () -> Fps.nacked ps = [ "n" ]);
  Fps.end_streams ps Code.Unavailable "gone";
  run_until "reopened" (fun () -> List.length (Fps.pulls ps) = 2);
  advance 1.;
  check "nack not sent again"
    (not (List.exists (fun (_, n) -> n = "ModifyAckDeadline") ps.unary_calls));
  check "nacked once" (Fps.nacked ps = [ "n" ]);
  stop ~grace:0. s;
  (* Acks while no stream is open: by unary calls. *)
  let ps = setup () in
  let ch = channel () in
  let gate = ref false in
  let s =
    start ch (fun _ ->
        let rec w () =
          if !gate then Vrun.return () else Vrun.bind (sleep 0.1) w
        in
        w ())
  in
  Fps.publish ps "1";
  run_until "handed" (fun () -> S.running s = 1);
  (* Streams down for 0.1 + 0.2 + ... + 6.4 = 12.7 s. *)
  ps.fail_opens <- List.init 7 (fun _ -> (Code.Unavailable, "down"));
  Fps.end_streams ps Code.Unavailable "down";
  advance 8.;
  (* Its lease extended meanwhile, by unary ModifyAckDeadline. *)
  check "extended by unary"
    (List.exists (fun (_, d, _, via) -> d = "1" && via = `Unary) ps.extensions);
  check "no stream open"
    (List.for_all (fun (p : Fps.pull) -> p.closed) (Fps.pulls ps));
  gate := true;
  run_until "acked" (fun () -> Fps.acked ps = [ "1" ]);
  check "by unary"
    (match ps.acks with [ (_, _, `Unary) ] -> true | _ -> false);
  check "not expired" (ps.expiries = []);
  stop s

let test_goaway_and_loss () =
  let ps = setup () in
  let ch = channel () in
  let s = start ch ok_handler in
  Fps.publish ps "1";
  run_until "acked" (fun () -> Fps.acked ps = [ "1" ]);
  Fps.goaway ps;
  Fps.publish ps "2";
  run_until ~limit:30. "acked after GOAWAY" (fun () ->
      Fps.acked ps = [ "1"; "2" ]);
  check "new connection" (List.length !servers = 2);
  check "unavailable, reopened"
    (match ended_events () with
    | [ (_, Code.Unavailable, Some _) ] -> true
    | _ -> false);
  (* The connection is lost. *)
  Fps.close_connections ps;
  Fps.publish ps "3";
  run_until ~limit:30. "acked after loss" (fun () ->
      Fps.acked ps = [ "1"; "2"; "3" ]);
  check "third connection" (List.length !servers = 3);
  check "lost: unavailable, reopened"
    (match ended_events () with
    | [ _; (_, Code.Unavailable, Some _) ] -> true
    | _ -> false);
  stop s

let test_fatal () =
  List.iter
    (fun code ->
      let ps = setup () in
      ps.fail_opens <- [ (code, "no") ];
      let ch = channel () in
      let s = start ch ok_handler in
      let r =
        run
          (Vrun.catch
             (fun () -> Vrun.bind (S.wait s) (fun () -> Vrun.return None))
             (fun e -> Vrun.return (Some e)))
      in
      let name = Code.to_string code in
      check (name ^ ": fails")
        (match r with
        | Some (Gcloud_runtime.Error e) -> Status.code_of_error e = Some code
        | _ -> false);
      check (name ^ ": not reopened") (List.length (Fps.pulls ps) = 1);
      check (name ^ ": event")
        (match ended_events () with [ (_, c, None) ] -> c = code | _ -> false))
    Code.
      [
        Not_found;
        Permission_denied;
        Invalid_argument;
        Failed_precondition;
        Unauthenticated;
        Unknown;
      ];
  (* A missing subscription. *)
  let _ps = setup () in
  let ch = channel () in
  let s = S.start ~settings ch "projects/p/subscriptions/missing" ok_handler in
  check "not found"
    (match
       run
         (Vrun.catch
            (fun () -> Vrun.bind (S.wait s) (fun () -> Vrun.return false))
            (fun e -> Vrun.return (Gcloud_pubsub.is_not_found e)))
     with
    | b -> b);
  (* next fails with it too. *)
  check "next fails"
    (match
       run
         (Vrun.catch
            (fun () -> Vrun.bind (S.next s) (fun _ -> Vrun.return false))
            (fun _ -> Vrun.return true))
     with
    | b -> b);
  check "id without project"
    (match S.start ch "s" ok_handler with
    | _ -> false
    | exception Invalid_argument _ -> true)

(* {1 Heartbeats} *)

let test_heartbeat () =
  let ps = setup () in
  let ch = channel () in
  let s = start ch ok_handler in
  advance 95.;
  let empty =
    List.filter_map
      (fun (t, _, (r : Gcloud_proto_pubsub.V1.StreamingPullRequest.t)) ->
        if
          r.subscription = "" && r.ack_ids = []
          && r.modify_deadline_ack_ids = []
        then Some t
        else None)
      (Fps.requests ps)
  in
  check "every 30 s"
    (List.length empty = 3 && List.for_all2 approx empty [ 30.; 60.; 90. ]);
  (* A request in between postpones the next one. *)
  Fps.publish ps "1";
  run_until "acked" (fun () -> Fps.acked ps = [ "1" ]);
  let acked_at = match ack_requests ps with [ (t, _, _) ] -> t | _ -> 0. in
  advance 40.;
  let after =
    List.filter_map
      (fun (t, _, (r : Gcloud_proto_pubsub.V1.StreamingPullRequest.t)) ->
        if t > acked_at && r.ack_ids = [] && r.modify_deadline_ack_ids = [] then
          Some t
        else None)
      (Fps.requests ps)
  in
  check "30 s after the last request"
    (match after with t :: _ -> approx t (acked_at +. 30.) | [] -> false);
  check "still one stream" (List.length (Fps.pulls ps) = 1);
  stop s

(* {1 Exactly-once delivery} *)

module V1 = Gcloud_proto_pubsub.V1

(* Nothing but openings and heartbeats written on the streams. *)
let nothing_on_streams ps =
  List.for_all
    (fun (_, _, (r : V1.StreamingPullRequest.t)) ->
      r.ack_ids = [] && r.modify_deadline_ack_ids = [])
    (Fps.requests ps)

(* The number of ids of each unary call of this method, in order. *)
let unary_sizes ps name =
  List.rev
    (List.filter_map
       (fun (_, n, k) -> if n = name then Some k else None)
       ps.Fps.unary_ids)

let acknowledge_calls ps =
  List.length (List.filter (fun (_, n) -> n = "Acknowledge") ps.Fps.unary_calls)

(* [S.ack] in the background: its result, once known. *)
let ack_later s m =
  let r = ref None in
  Vrun.spawn () (fun () ->
      let* x = S.ack s m in
      r := Some (Vrun.now (), x);
      Vrun.return ());
  r

let test_exactly_once_acks () =
  let ps = setup ~exactly_once:true () in
  let ch = channel () in
  let s = create ch in
  Fps.publish ps "1";
  let m = take s in
  check "told" (S.properties s = Some (true, false));
  advance 0.5;
  (* The lease is 60 s at least: the first message's deadline was set to 60
     at once, by a unary call. *)
  check "60 s"
    (match extension_times ps "1" with (_, 60) :: _ -> true | _ -> false);
  check "extended by unary"
    (List.for_all (fun (_, _, _, via) -> via = `Unary) ps.extensions);
  (* The first ack: by unary Acknowledge, after ack_delay. *)
  let t0 = Vrun.now () in
  let r = run (S.ack s m) in
  check "acked" (r = P.Acked);
  check "at once" (Vrun.now () -. t0 < 0.5);
  check "by unary"
    (match ps.acks with [ (_, _, `Unary) ] -> true | _ -> false);
  check "one Acknowledge" (unary_sizes ps "Acknowledge" = [ 1 ]);
  (* A nack: by unary ModifyAckDeadline. *)
  Fps.publish ps "2";
  let m2 = take s in
  S.nack s m2;
  run_until "nacked" (fun () -> Fps.nacked ps = [ "2" ]);
  check "nacked by unary"
    (match ps.nacks with [ (_, _, `Unary) ] -> true | _ -> false);
  (* An ack the server refuses. *)
  let m2 = take s in
  check "delivered again" (m2.data = "2" && m2.delivery_attempt = Some 2);
  (* the lease ends on the server *)
  (match Fps.leased_with ps m2.ack_id with
  | Some (m, _) -> Fps.release ps m
  | None -> ());
  let r = run (S.ack s m2) in
  check "invalid" (r = P.Failed Gcloud_pubsub.Invalid_ack_id);
  check "event"
    (List.exists
       (function
         | _, P.Ack_failed (m, Gcloud_pubsub.Invalid_ack_id) -> m.data = "2"
         | _ -> false)
       !events);
  check "nothing on the streams" (nothing_on_streams ps);
  stop ~grace:0. s

let test_exactly_once_batching () =
  (* Acks within ack_delay: one Acknowledge per max_ack_batch ids. *)
  let ps = setup ~exactly_once:true () in
  let ch = channel () in
  let s = start ~settings:{ settings with max_ack_batch = 3 } ch ok_handler in
  for i = 1 to 7 do
    Fps.publish ps (string_of_int i)
  done;
  run_until "acked" (fun () -> List.length (Fps.acked ps) = 7);
  check "3, 3, 1" (unary_sizes ps "Acknowledge" = [ 3; 3; 1 ]);
  check "within ack_delay"
    (List.for_all
       (fun (t, n, _) -> n <> "Acknowledge" || t <= 0.2)
       ps.unary_ids);
  check "acked by unary"
    (List.for_all (fun (_, _, via) -> via = `Unary) ps.acks);
  check "nothing on the streams" (nothing_on_streams ps);
  stop s;
  (* Requests of at most 512 KiB of ids. *)
  let ps = setup ~exactly_once:true () in
  ps.ack_id_size <- 100_000;
  let ch = channel () in
  let s = start ch ok_handler in
  for i = 1 to 12 do
    Fps.publish ps (string_of_int i)
  done;
  run_until "acked" (fun () -> List.length (Fps.acked ps) = 12);
  check "cut at 512 KiB" (unary_sizes ps "Acknowledge" = [ 5; 5; 2 ]);
  check "nothing on the streams (512 KiB)" (nothing_on_streams ps);
  stop s

let test_exactly_once_lease () =
  (* An Acknowledge answered after 58 s: the lease (60 s) is extended
     meanwhile. *)
  let ps = setup ~exactly_once:true () in
  ps.ack_delay <- 58.;
  let ch = channel () in
  let s = create ch in
  Fps.publish ps "1";
  let m = take s in
  let t0 = Vrun.now () in
  let r = run ~limit:120. (S.ack s m) in
  check "acked" (r = P.Acked);
  check "answered after 58 s" (Vrun.now () -. t0 >= 58.);
  check "extended while unanswered"
    (List.exists
       (fun (t, d, secs, via) ->
         d = "1" && via = `Unary && secs = 60 && t > t0 +. 50. && t < t0 +. 58.)
       ps.extensions);
  check "not expired" (ps.expiries = []);
  check "delivered once" (Fps.delivered ps = [ "1" ]);
  check "one Acknowledge" (acknowledge_calls ps = 1);
  stop s;
  (* An extension the server refuses (the lease ended on its side): the
     lease is let go; a message not handed out is dropped; the ack is
     refused. *)
  let ps = setup ~exactly_once:true () in
  let ch = channel () in
  let s = create ch in
  Fps.publish ps "1";
  Fps.publish ps "2";
  let m = take s in
  run_until "both held" (fun () -> fst (S.held s) = 2);
  (* after the first extension (to 60 s) *)
  advance 1.;
  ps.hold <- true;
  List.iter (Fps.release ps) ps.msgs;
  advance 60.;
  check "leases let go"
    (List.length
       (List.filter
          (function _, P.Lease_expired _ -> true | _ -> false)
          !events)
    = 2);
  check "at the extension (55 s)"
    (List.for_all
       (function t, P.Lease_expired _ -> t >= 54. && t < 56. | _ -> true)
       !events);
  check "the waiting one dropped" (fst (S.held s) = 1);
  check "refused ack" (run (S.ack s m) = P.Failed Gcloud_pubsub.Invalid_ack_id);
  check "nothing on the streams" (nothing_on_streams ps);
  stop ~grace:0. s

let test_exactly_once_enabled () =
  (* A subscription without exactly-once delivery: acks on the stream. *)
  let ps = setup () in
  let ch = channel () in
  let s = create ch in
  Fps.publish ps "1";
  let m = take s in
  check "acked" (run (S.ack s m) = P.Acked);
  check "on the stream"
    (match ps.acks with [ (_, _, `Stream) ] -> true | _ -> false);
  (* Exactly-once delivery enabled; the stream reopened tells it. *)
  ps.exactly_once <- true;
  Fps.end_streams ps Code.Unavailable "reopen";
  run_until "reopened" (fun () -> List.length (Fps.pulls ps) = 2);
  Fps.publish ps "2";
  let m = take s in
  advance 0.5;
  check "told" (S.properties s = Some (true, false));
  check "event"
    (List.exists
       (function
         | _, P.Properties { exactly_once = true; _ } -> true | _ -> false)
       !events);
  check "extended to 60 s by unary"
    (List.exists
       (fun (_, d, secs, via) -> d = "2" && secs = 60 && via = `Unary)
       ps.extensions);
  let t0 = Vrun.now () in
  check "acked by unary" (run (S.ack s m) = P.Acked);
  check "at once" (Vrun.now () -. t0 < 0.5);
  check "by unary"
    (List.exists (fun (_, d, via) -> d = "2" && via = `Unary) ps.acks);
  check "nothing on the second stream"
    (List.for_all
       (fun (_, pid, (r : V1.StreamingPullRequest.t)) ->
         pid = 0 || (r.ack_ids = [] && r.modify_deadline_ack_ids = []))
       (Fps.requests ps));
  stop s;
  (* Told on the open stream while an ack waits to be sent: it goes by
     unary Acknowledge. *)
  let ps = setup () in
  let ch = channel () in
  let s = create ch in
  Fps.publish ps "1";
  let m = take s in
  let r = ack_later s m in
  ps.exactly_once <- true;
  Fps.respond_open ps
    (V1.StreamingPullResponse.make
       ~subscription_properties:
         (V1.StreamingPullResponse.SubscriptionProperties.make
            ~exactly_once_delivery_enabled:true ())
       ());
  run_until "answered" (fun () -> !r <> None);
  check "told first" (S.properties s = Some (true, false));
  check "pending ack: acked" (Option.map snd !r = Some P.Acked);
  check "pending ack: by unary"
    (match ps.acks with [ (_, _, `Unary) ] -> true | _ -> false);
  check "pending ack: nothing on the stream" (nothing_on_streams ps);
  stop s

(* Confirmations on a stream: ignored (nothing is written there). *)
let test_exactly_once_confirmations () =
  let ps = setup ~exactly_once:true () in
  ps.ack_delay <- 2.;
  let ch = channel () in
  let s = create ch in
  Fps.publish ps "1";
  let m = take s in
  let r = ack_later s m in
  advance 0.5;
  check "unanswered" (!r = None);
  Fps.respond_open ps
    (V1.StreamingPullResponse.make
       ~acknowledge_confirmation:
         (V1.StreamingPullResponse.AcknowledgeConfirmation.make
            ~invalid_ack_ids:[ m.ack_id ] ())
       ~modify_ack_deadline_confirmation:
         (V1.StreamingPullResponse.ModifyAckDeadlineConfirmation.make
            ~invalid_ack_ids:[ m.ack_id ] ())
       ());
  advance 0.5;
  check "still unanswered" (!r = None);
  run_until "answered" (fun () -> !r <> None);
  check "acked: the Acknowledge's answer"
    (match !r with Some (t, P.Acked) -> t >= 2. | _ -> false);
  check "no failure, no lease let go"
    (not
       (List.exists
          (function
            | _, (P.Ack_failed _ | P.Lease_expired _) -> true | _ -> false)
          !events));
  stop s

(* Refusals and failures of the unary Acknowledge. *)
let test_exactly_once_failures () =
  let scenario refusal =
    let ps = setup ~exactly_once:true () in
    ps.ack_refusal <- refusal;
    let ch = channel () in
    let s = create ch in
    Fps.publish ps "1";
    let m = take s in
    let r = run (S.ack s m) in
    let calls = acknowledge_calls ps in
    check "failures: nothing on the streams" (nothing_on_streams ps);
    stop ~grace:0. s;
    (r, calls, Fps.acked ps)
  in
  (match scenario (fun _ -> Some "PERMANENT_FAILURE_INVALID_ACK_ID") with
  | P.Failed Gcloud_pubsub.Invalid_ack_id, 1, [] -> check "permanent" true
  | _ -> check "permanent" false);
  check "permanent: event"
    (List.exists
       (function
         | _, P.Ack_failed (_, Gcloud_pubsub.Invalid_ack_id) -> true
         | _ -> false)
       !events);
  let n = ref 2 in
  (match
     scenario (fun _ ->
         if !n > 0 then (
           decr n;
           Some "TRANSIENT_FAILURE_UNORDERED_ACK_ID")
         else None)
   with
  | P.Acked, 3, [ "1" ] -> check "transient, retried" true
  | _ -> check "transient, retried" false);
  (match scenario (fun _ -> Some "TRANSIENT_FAILURE_UNORDERED_ACK_ID") with
  | P.Failed (Gcloud_pubsub.Transient _), 5, [] ->
      check "transient, given up" true
  | _ -> check "transient, given up" false);
  check "given up: event"
    (List.exists
       (function
         | _, P.Ack_failed (_, Gcloud_pubsub.Transient _) -> true | _ -> false)
       !events);
  (* A unary call failing UNAVAILABLE is retried. *)
  let ps = setup ~exactly_once:true () in
  let ch = channel () in
  let s = create ch in
  Fps.publish ps "1";
  let m = take s in
  (* after the first extension's call *)
  advance 1.;
  ps.unary_failures <- [ (Code.Unavailable, "busy") ];
  check "retried after UNAVAILABLE" (run (S.ack s m) = P.Acked);
  check "two calls" (acknowledge_calls ps = 2);
  stop s

(* {1 Stopping} *)

let test_stop () =
  let ps = setup () in
  let ch = channel () in
  let s =
    start ~settings:{ settings with max_concurrency = 2 } ch (fun m ->
        let* () = sleep (if m.data = "fast" then 3. else 100.) in
        Vrun.return ())
  in
  List.iter (Fps.publish ps) [ "fast"; "slow"; "w1"; "w2" ];
  run_until "two running" (fun () -> S.running s = 2);
  let t0 = Vrun.now () in
  run (S.stop ~grace:10. s);
  let took = Vrun.now () -. t0 in
  check "grace respected" (took >= 10. && took < 12.);
  check "fast acked" (Fps.acked ps = [ "fast" ]);
  (* The stream half-closed when the stop began: nothing received since,
     the ack sent by a unary call. *)
  check "nothing received while stopping" ((S.stats s).received = 4);
  check "acked by unary"
    (match ps.acks with [ (_, _, `Unary) ] -> true | _ -> false);
  (* (Pub/Sub delivers them again at once: the stream's reader, waiting
     for a response when the stop began, reads them, and nacks them
     again.) *)
  check "waiting nacked at once"
    (List.for_all
       (fun d ->
         List.exists (fun (t, d', _) -> d = d' && t -. t0 < 0.2) ps.nacks)
       [ "w1"; "w2" ]);
  check "slow nacked after grace"
    (List.exists (fun (t, d, _) -> d = "slow" && t -. t0 >= 10.) ps.nacks);
  check "all given back" (Fps.unacked ps = [ "slow"; "w1"; "w2" ]);
  check "stream half-closed"
    (Fake.Stream.half_closed (List.hd (Fps.pulls ps)).fs);
  check "next: none" (run (S.next s) = None);
  run (S.wait s);
  (* The slow handler returning later: its ack is not sent. *)
  advance 100.;
  check "no late ack" (Fps.acked ps = [ "fast" ]);
  (* Messages taken with next and not settled: nacked after the grace. *)
  let ps = setup () in
  let ch = channel () in
  let s = create ch in
  Fps.publish ps "kept";
  let _m = take s in
  run (S.stop ~grace:2. s);
  check "pull form: nacked"
    (List.mem "kept" (Fps.nacked ps) && Fps.acked ps = []);
  check "after stop: expired" (run (S.ack s _m) = P.Expired)

(* {1 Several streams} *)

let test_streams () =
  let ps = setup () in
  let ch = channel () in
  let s =
    start ~settings:{ settings with streams = 3; max_outstanding = 10 } ch
      (fun _ ->
        let* () = sleep 1. in
        Vrun.return ())
  in
  run_until "three streams" (fun () -> List.length (Fps.pulls ps) = 3);
  check "same client id"
    (List.for_all
       (fun (p : Fps.pull) -> p.client_id = "test-client")
       (Fps.pulls ps));
  check "limits shared"
    (List.for_all (fun (p : Fps.pull) -> p.max_messages = 4) (Fps.pulls ps));
  for i = 1 to 30 do
    Fps.publish ps (string_of_int i)
  done;
  run_until ~limit:60. "acked" (fun () -> List.length (Fps.acked ps) = 30);
  check "spread"
    (List.for_all (fun (p : Fps.pull) -> p.delivered > 0) (Fps.pulls ps));
  check "one connection" (List.length !servers = 1);
  check "held at most 12" ((S.stats s).max_held <= 12);
  stop s

(* PUBSUB_EMULATOR_HOST, as the official clients read it. *)
let test_emulator_host () =
  let host v = P.emulator_host ~getenv:(fun _ -> v) () in
  check "unset" (host None = None);
  check "empty" (host (Some " ") = None);
  check "host:port" (host (Some "localhost:8085") = Some ("localhost", 8085));
  check "ipv6" (host (Some "[::1]:8085") = Some ("::1", 8085));
  List.iter
    (fun v ->
      check ("bad " ^ v)
        (match host (Some v) with
        | _ -> false
        | exception Invalid_argument _ -> true))
    [ "localhost"; "localhost:"; ":8085"; "localhost:x"; "localhost:70000" ]

let () =
  let tests =
    [
      ("delivery", test_delivery);
      ("nack", test_nack);
      ("batching", test_batching);
      ("leases", test_leases);
      ("distribution", test_distribution);
      ("max extension", test_max_extension);
      ("flow control", test_flow_control);
      ("ordering", test_ordering);
      ("reopen statuses", test_reopen_statuses);
      ("backoff", test_backoff);
      ("pending acks by unary", test_pending_acks_by_unary);
      ("goaway and loss", test_goaway_and_loss);
      ("fatal", test_fatal);
      ("heartbeat", test_heartbeat);
      ("busy deadline", test_busy_deadline);
      ("exactly-once, acks", test_exactly_once_acks);
      ("exactly-once, batching", test_exactly_once_batching);
      ("exactly-once, lease", test_exactly_once_lease);
      ("exactly-once, enabled", test_exactly_once_enabled);
      ("exactly-once, confirmations", test_exactly_once_confirmations);
      ("exactly-once, failures", test_exactly_once_failures);
      ("stop", test_stop);
      ("streams", test_streams);
      ("emulator host", test_emulator_host);
    ]
  in
  let only = Sys.getenv_opt "ONLY" in
  List.iter
    (fun (name, f) ->
      match only with
      | Some o when o <> name -> ()
      | _ -> (
          try f ()
          with e ->
            Printf.printf "FAILED %s: %s\n%!" name (Printexc.to_string e);
            exit 1))
    tests;
  Printf.printf "subscriber: %d checks passed\n" !checks

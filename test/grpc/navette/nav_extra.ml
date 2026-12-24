(* Gcloud_grpc_navette against the fake server, on the virtual clock: what
   the tests of test/grpc check through Gcloud_grpc.Connection, checked on
   what the fake server sees and on httpc's view of the connections; and
   what is httpc's own (PINGs after cancels, data before a reset, dead
   connections, httpc's sent, its stream window). NAV_ONLY=name runs one
   test. *)

open Gcloud_grpc
module Fake = Gcloud_grpc_fake
module C = Gcloud_grpc_navette.Make (Vrun) (Vrun.Http)

let checks = ref 0
let failed = ref false

let check name b =
  incr checks;
  if not b then failwith ("check failed: " ^ name)

let run = Vrun.run

let config =
  {
    Client.default_config with
    keepalive = None;
    backoff = { Backoff.default_config with jitter = 0. };
  }

let servers : Fake.t list ref = ref []

let setup ?(make = fun handler -> Fake.create handler) handler =
  Vrun.reset ();
  servers := [];
  Vrun.connector :=
    fun () ->
      let s = make handler in
      servers := !servers @ [ s ];
      s

let channel ?(config = config) () =
  C.Channel.create ~config ~port:443 ~transport:Client.Plain ()
    "test.example.com"

let only_server () =
  match !servers with [ s ] -> s | _ -> failwith "one server expected"

let echo_m kind name =
  Method.make ~service:"test.Echo" ~name ~kind ~encode:Fun.id ~decode:Result.ok

let unary_m = echo_m Method.Unary "Unary"
let bidi_m = echo_m Method.Bidi_streaming "Bidi"

(* Each call's window with the default configuration: 4 MiB. *)
let window = 4 * 1024 * 1024

let frames typ s =
  List.filter (fun (f : Fake.frame) -> f.typ = typ) (Fake.frames s)

(* test_back_pressure, with a flood larger than the default window. *)
let test_back_pressure () =
  let size = 16 * 1024 and count = 400 in
  let max_queued = 64 * 1024 in
  setup (fun s ->
      for i = 1 to count do
        Fake.Stream.send s (String.make size (Char.chr (i land 0xff)))
      done;
      Fake.Stream.finish s Code.Ok);
  let cfg =
    { config with connection = { config.connection with max_queued } }
  in
  let ch = channel ~config:cfg () in
  let c = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send c);
  Vrun.settle ~until:10. ();
  let s = List.hd (Fake.streams (only_server ())) in
  check "server held back"
    (Fake.Stream.written s <= max_queued + 16384 + window + size + 5);
  check "server has more" (Fake.Stream.unsent s > 0);
  let rec take n =
    match run (C.Call.recv c) with
    | Some m ->
        check "size" (String.length m = size);
        take (n + 1)
    | None -> n
  in
  check "all" (take 0 = count);
  check "drained" (Fake.Stream.unsent s = 0)

(* test_stalled_call, with a flood larger than the default window. *)
let test_stalled_call () =
  let size = 16384 and n = 400 in
  setup (fun s ->
      if Fake.Stream.path s = "/test.Echo/Flood" then
        for _ = 1 to n do
          Fake.Stream.send s (String.make size 'a')
        done
      else Fake.echo s);
  let max_queued = 16384 in
  let cfg =
    { config with connection = { config.connection with max_queued } }
  in
  let ch = channel ~config:cfg () in
  let a = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send a);
  Vrun.settle ~until:1. ();
  let b = run (C.Call.start ch "/test.Echo/Unary") in
  run (C.Call.send b "small");
  run (C.Call.close_send b);
  check "b goes on" (run (C.Call.next ~timeout:5. b) = `Message "small");
  check "b ends" (match run (C.Call.next b) with `End _ -> true | _ -> false);
  let s = List.hd (Fake.streams (only_server ())) in
  check "a's server held back"
    (Fake.Stream.written s <= max_queued + 16384 + window + size + 5);
  check "a's server has more" (Fake.Stream.unsent s > 0);
  for _ = 1 to n do
    ignore (run (C.Call.next a))
  done;
  check "a drained" (Fake.Stream.unsent s = 0);
  check "one connection" (C.Channel.connections_opened ch = 1)

(* A cancel before the response's head resets the stream, and httpc then
   sends a PING: the connection takes no new call until its answer. A
   cancel after the head resets the stream without a PING. *)
let test_cancel_ping () =
  setup (fun s ->
      if Fake.Stream.path s = "/test.Echo/Head" then Fake.Stream.send s "head"
      else ());
  let ch = channel () in
  let c = run (C.Call.start ch "/test.Echo/Slow") in
  Vrun.settle ();
  C.Call.cancel c;
  Vrun.settle ();
  let srv = only_server () in
  check "RST CANCEL" (Fake.resets srv = [ (1, 8) ]);
  let pings () =
    List.length
      (List.filter (fun (f : Fake.frame) -> f.flags land 1 = 0) (frames 6 srv))
  in
  check "a PING after the cancel" (pings () = 1);
  let c = run (C.Call.start ch "/test.Echo/Head") in
  check "head" (run (C.Call.next c) = `Message "head");
  C.Call.cancel c;
  Vrun.settle ();
  check "RST CANCEL after the head" (List.mem (3, 8) (Fake.resets srv));
  check "no PING after the head" (pings () = 1)

(* The PING after a cancel before the head is not a channel event; a
   keepalive PING is, with its answer. *)
let test_cancel_ping_events () =
  setup ignore;
  let events = ref [] in
  let cfg =
    {
      config with
      keepalive = Some { interval = 10.; timeout = 5.; without_calls = false };
    }
  in
  let ch =
    C.Channel.create ~config:cfg ~port:443 ~transport:Client.Plain
      ~on_event:(fun e -> events := e :: !events)
      () "test.example.com"
  in
  let pings () =
    List.length
      (List.filter
         (fun (f : Fake.frame) -> f.flags land 1 = 0)
         (frames 6 (only_server ())))
  in
  let c = run (C.Call.start ch "/test.Echo/Slow") in
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  C.Call.cancel c;
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  check "cancel: a PING on the wire" (pings () = 1);
  check "cancel: no PING event"
    (List.rev !events = [ Client.Connected { connection = 1 } ]);
  events := [];
  let c = run (C.Call.start ch "/test.Echo/Slow") in
  check "keepalive: call open"
    (run ~limit:100. (C.Call.next ~timeout:25. c) = `Timeout);
  check "keepalive: PINGs on the wire" (pings () = 3);
  check "keepalive: PING events"
    (List.rev !events
    = [
        Ping_sent { connection = 1 };
        Ping_acked { connection = 1; rtt = 0. };
        Ping_sent { connection = 1 };
        Ping_acked { connection = 1; rtt = 0. };
      ])

(* Messages that come before a RST_STREAM, in the same read: they come
   first, then the call's end. *)
let test_reset_after_message () =
  setup (fun s ->
      Fake.Stream.send s "partial";
      Fake.Stream.reset s 7);
  let ch = channel () in
  let c = run (C.bidi_streaming ch bidi_m) in
  run (C.Stream.send c "x");
  check "the message" (run (C.Stream.next c) = `Message "partial");
  (match run (C.Stream.next c) with
  | `End st -> check "then the reset" (st.code <> Code.Ok)
  | _ -> check "then the end" false);
  check "not sent again" (List.length (Fake.streams (only_server ())) = 1)

(* A call that ends with data unread frees its stream: with one stream
   allowed by the server, the next call starts. *)
let flood ?(size = 16384) ?(n = 400) s =
  for _ = 1 to n do
    Fake.Stream.send s (String.make size 'f')
  done

let slot_setup handler =
  setup
    ~make:(fun h -> Fake.create ~max_concurrent:1 h)
    (fun s ->
      if Fake.Stream.path s = "/test.Echo/Unary" then Fake.echo s else handler s);
  let cfg =
    { config with connection = { config.connection with max_queued = 16384 } }
  in
  channel ~config:cfg ()

let next_call_runs name ch =
  Printf.printf "slot: %s\n%!" name;
  let p = C.unary ch unary_m "next" in
  Vrun.settle ~until:(Vrun.now () +. 30.) ();
  check (name ^ ": next call runs") (Vrun.is_done p && run p = "next")

let test_slot_freed () =
  (* Cancelled. *)
  let ch = slot_setup flood in
  let a = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send a);
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  check "cancel: data unread"
    (Fake.Stream.unsent (List.hd (Fake.streams (only_server ()))) > 0);
  C.Call.cancel a;
  next_call_runs "cancel" ch;
  (* Past its deadline. *)
  let ch = slot_setup flood in
  let a = run (C.Call.start ~timeout:2. ch "/test.Echo/Flood") in
  run (C.Call.close_send a);
  Vrun.settle ~until:(Vrun.now () +. 5.) ();
  check "deadline: ended"
    (match C.Call.final a with
    | Some st -> st.code = Code.Deadline_exceeded
    | None -> false);
  next_call_runs "deadline" ch;
  (* A message above max_receive, more data after it. *)
  let ch = slot_setup (fun s -> flood ~size:(1024 * 1024) ~n:3 s) in
  let a = run (C.Call.start ~max_receive:(64 * 1024) ch "/test.Echo/Flood") in
  run (C.Call.close_send a);
  (match run (C.Call.next a) with
  | `End st -> check "max_receive: too large" (st.code = Code.Resource_exhausted)
  | _ -> check "max_receive: end" false);
  next_call_runs "max_receive" ch;
  (* A response that does not decode, more data after it. *)
  let ch = slot_setup flood in
  let bad =
    Method.make ~service:"test.Echo" ~name:"Flood" ~kind:Method.Server_streaming
      ~encode:Fun.id ~decode:(fun _ -> Error "bad")
  in
  let s = run (C.server_streaming ch bad "x") in
  let r =
    run
      (Vrun.catch
         (fun () -> Vrun.bind (C.Stream.next s) (fun _ -> Vrun.return None))
         (function
           | Gcloud_runtime.Error e -> Vrun.return (Status.code_of_error e)
           | _ -> Vrun.return None))
  in
  check "decode error" (r = Some Code.Internal);
  next_call_runs "decode error" ch;
  (* The channel shut down with a call holding unread data. *)
  let ch = slot_setup flood in
  let a = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send a);
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  let p = C.Channel.shutdown ~grace:1. ch in
  Vrun.settle ~until:(Vrun.now () +. 10.) ();
  check "shutdown: done" (Vrun.is_done p);
  check "shutdown: call ended"
    (match C.Call.final a with
    | Some st -> st.code = Code.Unavailable
    | None -> false);
  (* Reset by the server while the call holds unread data: the data come
     first, then the reset. Whether the next call's HEADERS went out
     before the read is printed: the fake server refuses a stream after
     resetting one of its own with max_concurrent 1, over either
     transport, so the next call's result is not checked. *)
  let ch =
    slot_setup (fun s ->
        flood ~n:300 s;
        Fake.Stream.reset s 2)
  in
  let a = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send a);
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  let p = C.unary ch unary_m "next" in
  Vrun.settle ~until:(Vrun.now () +. 30.) ();
  let headers_3 () =
    List.exists
      (fun (f : Fake.frame) -> f.typ = 1 && f.stream = 3)
      (Fake.frames (only_server ()))
  in
  let before = headers_3 () in
  check "reset: final not known before the read" (C.Call.final a = None);
  let rec drain n =
    match run (C.Call.next a) with
    | `Message _ -> drain (n + 1)
    | `End st -> (n, st)
    | `Timeout -> (n, Status.make ~message:"timeout" Code.Unknown)
  in
  let n, st = drain 0 in
  check "reset: data first" (n > 0);
  check "reset: then the error" (st.code = Code.Internal);
  Vrun.settle ~until:(Vrun.now () +. 30.) ();
  check "reset: next call sent after the read" (headers_3 ());
  ignore p;
  Printf.printf
    "reset with unread data: %d messages, then %s; next call's HEADERS before \
     the read: %b\n"
    n (Code.to_string st.code) before

(* A dead connection, found by the busy PING (keepalive 10 s + 5 s). *)
let ka_config =
  {
    config with
    keepalive = Some { interval = 10.; timeout = 5.; without_calls = false };
    connection = { config.connection with max_queued = 16384 };
  }

let test_dead_connection () =
  (* A stream that waits for messages, as StreamingPull's: found. *)
  setup ignore;
  let ch = channel ~config:ka_config () in
  let c = run (C.Call.start ch "/test.Echo/Pull") in
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  List.iter (fun (s : Vrun.socket) -> s.stalled <- true) !Vrun.sockets;
  let t = Vrun.now () in
  (match run ~limit:100. (C.Call.next c) with
  | `End st ->
      check "waiting stream: unavailable" (st.code = Code.Unavailable);
      Printf.printf "waiting stream: dead connection found in %.1f s\n"
        (Vrun.now () -. t)
  | _ -> check "waiting stream: found" false);
  (* A stream whose reader is slow, its queue full, as a ReadRows read
     slowly: nothing waits for the server. *)
  setup flood;
  let ch = channel ~config:ka_config () in
  let c = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send c);
  Vrun.settle ~until:(Vrun.now () +. 2.) ();
  List.iter (fun (s : Vrun.socket) -> s.stalled <- true) !Vrun.sockets;
  let t = Vrun.now () in
  Vrun.settle ~until:(t +. 120.) ();
  let found_unread = C.Call.final c <> None in
  Printf.printf "slow reader: found within 120 s without a read: %b\n"
    found_unread;
  let r = Vrun.now () in
  let rec drain n =
    match run ~limit:(Vrun.now () +. 200.) (C.Call.next c) with
    | `Message _ -> drain (n + 1)
    | `End st -> (n, Some st)
    | `Timeout -> (n, None)
  in
  let n, st = drain 0 in
  (match st with
  | Some st ->
      check "slow reader: unavailable once read" (st.code = Code.Unavailable);
      Printf.printf
        "slow reader: found %.1f s after reading again (%d messages first)\n"
        (Vrun.now () -. r)
        n
  | None -> check "slow reader: found once read" false);
  (* The same, but a new call on the connection waits for the server. *)
  setup (fun s ->
      if Fake.Stream.path s = "/test.Echo/Unary" then Fake.echo s else flood s);
  let ch = channel ~config:ka_config () in
  let c = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send c);
  Vrun.settle ~until:(Vrun.now () +. 2.) ();
  List.iter (fun (s : Vrun.socket) -> s.stalled <- true) !Vrun.sockets;
  let t = Vrun.now () in
  let p =
    Vrun.catch
      (fun () -> Vrun.bind (C.unary ch unary_m "x") (fun _ -> Vrun.return None))
      (function
        | Gcloud_runtime.Error e -> Vrun.return (Status.code_of_error e)
        | _ -> Vrun.return None)
  in
  Vrun.settle ~until:(t +. 60.) ();
  let found = Vrun.is_done p && run p = Some Code.Unavailable in
  check "slow reader and a new call: the new call fails" found;
  Printf.printf
    "slow reader and a new call: the new call failed UNAVAILABLE after %s; the \
     slow call's status known before its read: %b\n"
    (if found then "<= 60 s" else "-")
    (C.Call.final c <> None)

(* The channel's events and httpc's connections, as test_events of
   test/grpc checks them with Gcloud_grpc.Connection: a GOAWAY in two
   frames, as Google's front ends send it, then a connection whose PINGs
   go unanswered. *)
let http_conns ch =
  List.map
    (fun (i : Httpc.Client.connection_info) ->
      (i.connection, i.requests, i.leaving))
    (C.http_connections ch)

(* Calls cancelled one after the other before their heads, on a silent
   server, with a long call open: httpc sends at most three PINGs without
   a response frame in between, then the connection leaves the pool; the
   long call carries on there and the next call opens a second one. *)
let test_cancel_burst () =
  setup ignore;
  let events = ref [] in
  let ch =
    C.Channel.create ~config ~port:443 ~transport:Client.Plain
      ~on_event:(fun e -> events := e :: !events)
      () "test.example.com"
  in
  let pings s =
    List.length
      (List.filter (fun (f : Fake.frame) -> f.flags land 1 = 0) (frames 6 s))
  in
  let long = run (C.Call.start ch "/test.Echo/Long") in
  for _ = 1 to 5 do
    let c = run (C.Call.start ch "/test.Echo/Slow") in
    Vrun.settle ~until:(Vrun.now () +. 2.) ();
    C.Call.cancel c;
    Vrun.settle ~until:(Vrun.now () +. 2.) ()
  done;
  let first = List.hd !servers in
  Printf.printf "cancel burst: PINGs %d, servers %d\n" (pings first)
    (List.length !servers);
  check "burst: three PINGs" (pings first = 3);
  check "burst: no PING event"
    (not
       (List.exists
          (function Client.Ping_sent _ | Ping_acked _ -> true | _ -> false)
          !events));
  let c = run (C.Call.start ch "/test.Echo/Slow") in
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  check "burst: a second connection" (List.length !servers = 2);
  check "burst: the first one leaving with the long call"
    (match http_conns ch with
    | [ (1, 1, true); (2, 1, false) ] -> true
    | _ -> false);
  check "burst: long call open"
    (run ~limit:100. (C.Call.next ~timeout:5. long) = `Timeout);
  C.Call.cancel c;
  C.Call.cancel long;
  Vrun.settle ()

let contains s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  go 0

let test_goaway () =
  let events = ref [] in
  let take () =
    let l = List.rev !events in
    events := [];
    l
  in
  setup Fake.echo;
  let cfg =
    {
      config with
      keepalive = Some { interval = 10.; timeout = 5.; without_calls = false };
    }
  in
  let ch =
    C.Channel.create ~config:cfg ~port:443 ~transport:Client.Plain
      ~on_event:(fun e -> events := e :: !events)
      () "test.example.com"
  in
  let c = run (C.bidi_streaming ch bidi_m) in
  run (C.Stream.send c "one");
  check "first" (run (C.Stream.recv c) = Some "one");
  check "events: connected" (take () = [ Client.Connected { connection = 1 } ]);
  let first = List.hd !servers in
  Fake.goaway ~debug:"max_age" first ~last_stream:0x7FFF_FFFF ~code:0;
  Vrun.settle ();
  Fake.goaway first ~last_stream:1 ~code:0;
  Vrun.settle ();
  check "events: goaways"
    (take ()
    = [
        Goaway
          {
            connection = 1;
            last_stream = 0x7FFF_FFFF;
            code = 0;
            debug = "max_age";
          };
        Goaway { connection = 1; last_stream = 1; code = 0; debug = "" };
      ]);
  run (C.Stream.send c "still");
  check "call goes on" (run (C.Stream.recv c) = Some "still");
  check "new call" (run (C.unary ch unary_m "y") = "y");
  check "two connections" (C.Channel.connections_opened ch = 2);
  check "events: connected again" (take () = [ Connected { connection = 2 } ]);
  check "http connections: one leaving with the call"
    (http_conns ch = [ (1, 1, true); (2, 0, false) ]);
  run (C.Stream.close_send c);
  check "end" (run (C.Stream.recv c) = None);
  Vrun.settle ();
  check "events: closed" (take () = [ Closed { connection = 1; error = None } ]);
  check "http connections: one" (http_conns ch = [ (2, 0, false) ]);
  (* PINGs unanswered: the connection is closed with the reason. *)
  let c = run (C.bidi_streaming ch bidi_m) in
  List.iter (fun (s : Vrun.socket) -> s.stalled <- true) !Vrun.sockets;
  (match run ~limit:100. (C.Stream.next c) with
  | `End s -> check "events: unavailable" (s.code = Code.Unavailable)
  | _ -> check "events: dead" false);
  Vrun.settle ();
  (match take () with
  | [ Ping_sent { connection = 2 }; Closed { connection = 2; error = Some e } ]
    ->
      Printf.printf "events: keepalive: closed with %S\n" e;
      check "events: keepalive" (contains e "PING")
  | _ -> check "events: keepalive" false);
  check "http connections: none" (http_conns ch = [])

(* A message larger than the stream's window; the request's authority and
   headers as the server sees them. *)
let test_large_message () =
  let size = 6 * 1024 * 1024 in
  setup (fun s ->
      Fake.Stream.send s (String.make size 'L');
      Fake.Stream.finish s Code.Ok);
  let ch = channel () in
  let c =
    run (C.Call.start ~max_receive:(8 * 1024 * 1024) ch "/test.Echo/Large")
  in
  run (C.Call.close_send c);
  (match run (C.Call.recv c) with
  | Some m -> check "6 MiB" (String.length m = size)
  | None -> check "message" false);
  check "end" (run (C.Call.recv c) = None);
  let s = List.hd (Fake.streams (only_server ())) in
  check ":authority"
    (Fake.Stream.header s ":authority" = Some "test.example.com");
  check "no host" (Fake.Stream.header s "host" = None);
  check "te" (Fake.Stream.header s "te" = Some "trailers");
  check "content-type"
    (Fake.Stream.header s "content-type" = Some "application/grpc");
  (* Above max_receive: RESOURCE_EXHAUSTED. *)
  setup (fun s ->
      Fake.Stream.send s (String.make size 'L');
      Fake.Stream.finish s Code.Ok);
  let ch = channel () in
  let c =
    run (C.Call.start ~max_receive:(4 * 1024 * 1024) ch "/test.Echo/Large")
  in
  run (C.Call.close_send c);
  match run (C.Call.next c) with
  | `End st -> check "too large" (st.code = Code.Resource_exhausted)
  | _ -> check "too large: end" false

(* httpc's [sent], not whether it asked for the body, says whether a call
   may go again. A stream that the server refuses after the call's message
   arrived (body asked for, [sent] false) goes again, whether the call
   waits for ready or not. *)
let test_unsent_goes_again () =
  List.iter
    (fun wait_for_ready ->
      let n = ref 0 in
      setup (fun s ->
          incr n;
          if !n = 1 then
            Fake.Stream.on_message s (fun _ -> Fake.Stream.reset s 7)
          else Fake.echo s);
      let ch = channel () in
      let c = run (C.Call.start ~wait_for_ready ch "/test.Echo/Unary") in
      run (C.Call.send c "x");
      run (C.Call.close_send c);
      check "unsent: answer" (run (C.Call.recv c) = Some "x");
      check "unsent: status" ((run (C.Call.status c)).code = Code.Ok);
      check "unsent: one retry" (C.Call.retries c = 1);
      match Fake.streams (only_server ()) with
      | [ a; b ] ->
          check "unsent: the first had the message"
            (Fake.Stream.messages a = [ "x" ]);
          check "unsent: the second too" (Fake.Stream.messages b = [ "x" ])
      | _ -> check "unsent: two streams" false)
    [ false; true ]

(* A connection lost once the call's message went ([sent] true): the call
   ends UNAVAILABLE and does not go again, even if it waits for ready. *)
let test_sent_not_again () =
  List.iter
    (fun wait_for_ready ->
      setup (fun s ->
          Fake.Stream.on_message s (fun _ -> Fake.close (List.hd !servers)));
      let ch = channel () in
      let c = run (C.Call.start ~wait_for_ready ch "/test.Echo/Unary") in
      run (C.Call.send c "x");
      run (C.Call.close_send c);
      let st = run (C.Call.status c) in
      check "sent: unavailable" (st.code = Code.Unavailable);
      check "sent: not refused" (not st.refused);
      check "sent: no retry" (C.Call.retries c = 0);
      Vrun.settle ~until:(Vrun.now () +. 10.) ();
      check "sent: no second connection" (List.length !servers = 1);
      check "sent: one stream"
        (match Fake.streams (only_server ()) with
        | [ a ] -> Fake.Stream.messages a = [ "x" ]
        | _ -> false))
    [ false; true ]

(* A connection that cannot be made: the call was not sent, so it is
   refused and goes again, which the channel's backoff stops at once: the
   call ends UNAVAILABLE, naming the next connection attempt. *)
let test_connect_unsent () =
  setup Fake.echo;
  (Vrun.connector := fun () -> failwith "connection refused");
  let ch = channel () in
  let r =
    Vrun.run
      (Vrun.catch
         (fun () ->
           Vrun.bind (C.Call.start ch "/test.Echo/Unary") (fun c ->
               Vrun.bind (C.Call.status c) (fun st -> Vrun.return (Ok st))))
         (fun e -> Vrun.return (Error e)))
  in
  let code, message =
    match r with
    | Ok st -> (Some st.code, st.message)
    | Error (Gcloud_runtime.Error e) ->
        (Status.code_of_error e, Format.asprintf "%a" Gcloud_runtime.pp_error e)
    | Error e -> (None, Printexc.to_string e)
  in
  check "connect: unavailable" (code = Some Code.Unavailable);
  check "connect: gone again, stopped by the backoff"
    (contains message "next attempt")

(* Each call's window goes to httpc, which refuses one out of bounds when
   the channel is created; the connection's window is not used. *)
let test_window_bounds () =
  setup Fake.echo;
  let with_windows window connection_window =
    {
      config with
      connection = { config.connection with window; connection_window };
    }
  in
  check "window too small"
    (match channel ~config:(with_windows 1000 65535) () with
    | _ -> false
    | exception Invalid_argument _ -> true);
  let ch = channel ~config:(with_windows 65535 1000) () in
  check "connection window ignored" (run (C.unary ch unary_m "x") = "x")

(* TLS that cannot start: a certificate of another authority, or trust
   anchors that cannot be read (httpc's deferred authenticator failing).
   httpc fails each connection with [`Connect], not sent: the call goes
   again under the refused rule, which the channel's backoff ends at once;
   a call that waits for ready waits until its deadline, each new attempt
   failing the same way, and its status names the last connection error. *)
module No_anchors = struct
  include Vrun.Http

  let create () ~tls:_ ~on_event config =
    H.create
      ~tls:
        (Httpc.Client.Ocaml_tls_deferred
           (fun () -> Error (`Msg "no trust anchors")))
      ~config ~on_event ()
end

module C_no_anchors = Gcloud_grpc_navette.Make (Vrun) (No_anchors)

let test_tls_fails () =
  let ca = Fake.Test_ca.create () and other = Fake.Test_ca.create () in
  let tls_server h =
    Fake.create ~tls:(Fake.Test_ca.server ~alpn:[ "h2" ] ca) h
  in
  let transport ca =
    Client.Tls (Tls_config.of_authenticator (Fake.Test_ca.authenticator ca))
  in
  let outcome name p =
    let t = Vrun.now () in
    let r =
      Vrun.run ~limit:200.
        (Vrun.catch
           (fun () -> Vrun.bind p (fun _ -> Vrun.return None))
           (fun e ->
             Vrun.return
               (Some
                  (match e with
                  | Gcloud_runtime.Error e ->
                      ( Status.code_of_error e,
                        Format.asprintf "%a" Gcloud_runtime.pp_error e )
                  | e -> (None, Printexc.to_string e)))))
    in
    let took = Vrun.now () -. t in
    Printf.printf "tls fails, %s: %s after %g s, %d connection attempts\n" name
      (match r with None -> "ok" | Some (_, m) -> m)
      took (List.length !servers);
    (r, took)
  in
  (* The right authority: the call goes through. *)
  setup ~make:tls_server Fake.echo;
  let ch =
    C.Channel.create ~config ~transport:(transport ca) () "test.example.com"
  in
  check "tls: echo" (run (C.unary ch unary_m "x") = "x");
  List.iter
    (fun (name, start) ->
      setup ~make:tls_server Fake.echo;
      let r, took = outcome name (start ~wait_for_ready:false) in
      check
        (name ^ ": unavailable at once")
        (match r with
        | Some (Some Code.Unavailable, _) -> took < 1.
        | _ -> false);
      setup ~make:tls_server Fake.echo;
      let r, took =
        outcome (name ^ ", wait for ready") (start ~wait_for_ready:true)
      in
      check
        (name ^ ", wait for ready: until the deadline, saying why")
        (match r with
        | Some (Some Code.Deadline_exceeded, m) ->
            took = 30. && contains m "TLS"
        | _ -> false))
    [
      ( "untrusted",
        fun ~wait_for_ready ->
          let ch =
            C.Channel.create ~config ~transport:(transport other) ()
              "test.example.com"
          in
          C.unary ~timeout:30. ~wait_for_ready ch unary_m "x" );
      ( "no trust anchors",
        fun ~wait_for_ready ->
          let ch =
            C_no_anchors.Channel.create ~config ~transport:(transport ca) ()
              "test.example.com"
          in
          C_no_anchors.unary ~timeout:30. ~wait_for_ready ch unary_m "x" );
    ]

let only = Sys.getenv_opt "NAV_ONLY"

let () =
  List.iter
    (fun (name, f) ->
      if only = None || only = Some name then (
        try f ()
        with e ->
          Printf.printf "FAILED %s: %s\n%!" name (Printexc.to_string e);
          failed := true))
    [
      ("back-pressure, 4 MiB window", test_back_pressure);
      ("stalled call, 4 MiB window", test_stalled_call);
      ("cancel and PING", test_cancel_ping);
      ("cancel PING and events", test_cancel_ping_events);
      ("cancel burst", test_cancel_burst);
      ("unsent goes again", test_unsent_goes_again);
      ("sent does not go again", test_sent_not_again);
      ("connect failure unsent", test_connect_unsent);
      ("window bounds", test_window_bounds);
      ("tls fails", test_tls_fails);
      ("reset after a message", test_reset_after_message);
      ("goaway", test_goaway);
      ("large message, headers", test_large_message);
      ("stream slot freed", test_slot_freed);
      ("dead connection", test_dead_connection);
    ];
  Printf.printf "gRPC over httpc: %d checks passed\n" !checks;
  if !failed then exit 1

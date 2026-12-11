(* Gcloud_grpc.Client over a deterministic runner (Vrun: virtual clock,
   sockets in memory) against the fake server: calls of each kind,
   statuses and details, metadata, deadlines, cancellation, GOAWAY and
   REFUSED_STREAM retried, reconnection with backoff, keepalive,
   back-pressure, flow control of sends, MAX_CONCURRENT_STREAMS,
   credentials, shutdown, TLS, the channel's events. *)

open Gcloud_grpc
module Fake = Gcloud_grpc_fake
module C = Client.Make (Vrun)

let checks = ref 0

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

(* A fresh world whose connections reach servers made by [make]. *)
let setup ?(make = fun handler -> Fake.create handler) handler =
  Vrun.reset ();
  servers := [];
  Vrun.connector :=
    fun () ->
      let s = make handler in
      servers := !servers @ [ s ];
      s

let channel ?(config = config) ?credentials ?transport () =
  C.Channel.create ~config ~port:443
    ~transport:(Option.value transport ~default:Client.Plain)
    ?credentials () "test.example.com"

let echo_m kind name =
  Method.make ~service:"test.Echo" ~name ~kind ~encode:Fun.id ~decode:Result.ok

let unary_m = echo_m Method.Unary "Unary"
let server_m = echo_m Method.Server_streaming "Server"
let bidi_m = echo_m Method.Bidi_streaming "Bidi"

let status_of_exn = function
  | Gcloud_runtime.Error e -> Status.code_of_error e
  | _ -> None

let fails_with code p =
  match
    Vrun.run
      (Vrun.catch
         (fun () -> Vrun.bind p (fun _ -> Vrun.return None))
         (fun e -> Vrun.return (Some e)))
  with
  | Some e -> status_of_exn e = Some code
  | None -> false

let error_message = function
  | Gcloud_runtime.Error (Other (Openapi_runner.Transport m)) -> m
  | e -> Printexc.to_string e

let catch_run p =
  Vrun.run
    (Vrun.catch
       (fun () -> Vrun.bind p (fun v -> Vrun.return (Ok v)))
       (fun e -> Vrun.return (Error e)))

let contains s sub =
  let n = String.length sub in
  let rec go i =
    i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
  in
  go 0

let only_server () =
  match !servers with [ s ] -> s | _ -> failwith "one server expected"

(* {1 Calls} *)

let test_unary () =
  setup Fake.echo;
  let creds ?rejected:_ () =
    Vrun.return
      [ ("authorization", "Bearer token-1"); ("x-goog-user-project", "quota") ]
  in
  let ch = channel ~credentials:creds () in
  let r =
    run
      (C.unary ~timeout:30.
         ~metadata:
           (Metadata.of_list [ ("x-custom", "v"); ("b-bin", "\000\255") ])
         ~request_params:[ ("topic", "projects/p/topics/a b") ]
         ch unary_m "hello")
  in
  check "echo" (r = "hello");
  let s = List.hd (Fake.streams (only_server ())) in
  let h n = Fake.Stream.header s n in
  check "path" (Fake.Stream.path s = "/test.Echo/Unary");
  check "content-type" (h "content-type" = Some "application/grpc");
  check "te" (h "te" = Some "trailers");
  check "timeout"
    (match h "grpc-timeout" with
    | Some v -> Timeout.of_header v = Some 30.
    | None -> false);
  check "authority" (h ":authority" = Some "test.example.com");
  check "user-agent" (h "user-agent" = Some Google.user_agent);
  check "api client" (h "x-goog-api-client" <> None);
  check "params"
    (h "x-goog-request-params" = Some "topic=projects%2Fp%2Ftopics%2Fa%20b");
  check "authorization" (h "authorization" = Some "Bearer token-1");
  check "quota" (h "x-goog-user-project" = Some "quota");
  check "custom" (h "x-custom" = Some "v");
  check "bin" (h "b-bin" = Some "AP8");
  (* A second call reuses the connection. *)
  check "second" (run (C.unary ch unary_m "again") = "again");
  check "one connection" (C.Channel.connections_opened ch = 1)

let test_status_details () =
  let module D = Gcloud_runtime.Details in
  let details =
    [
      D.Error_info
        { reason = "GONE"; domain = "test.example.com"; metadata = [] };
      D.Retry_info 2.;
    ]
  in
  setup (fun s ->
      Fake.Stream.on_end s (fun () ->
          Fake.Stream.finish ~message:"no such topic" ~details s Code.Not_found));
  let ch = channel () in
  (match catch_run (C.unary ch unary_m "x") with
  | Error (Gcloud_runtime.Error (Api e)) ->
      check "404" (e.code = 404);
      check "status" (e.status = Some "NOT_FOUND");
      check "message" (e.message = "no such topic");
      check "details" (D.of_error e = details)
  | _ -> check "api error" false);
  (* After messages, the status is in the trailers. *)
  setup (fun s ->
      Fake.Stream.on_end s (fun () ->
          Fake.Stream.send s "a";
          Fake.Stream.send s "b";
          Fake.Stream.finish ~message:"late"
            ~trailers:[ ("x-t", "1") ]
            s Code.Aborted));
  let ch = channel () in
  let c = run (C.server_streaming ch server_m "x") in
  check "a" (run (C.Stream.recv c) = Some "a");
  check "b" (run (C.Stream.recv c) = Some "b");
  check "aborted" (fails_with Code.Aborted (C.Stream.recv c));
  let st = run (C.Stream.status c) in
  check "status message" (st.message = "late" && st.origin = Status.Server);
  check "trailing metadata"
    (Option.bind
       (C.Call.trailing_metadata (C.Stream.call c))
       (Metadata.find "x-t")
    = Some "1");
  (* An HTTP error without gRPC status. *)
  setup (fun s -> Fake.Stream.respond_http s 503);
  let ch = channel () in
  check "503" (fails_with Code.Unavailable (C.unary ch unary_m "x"))

let test_streaming () =
  setup (fun s ->
      Fake.Stream.on_end s (fun () ->
          for i = 1 to 5 do
            Fake.Stream.send ~headers:[ ("x-h", "1") ] s (string_of_int i)
          done;
          Fake.Stream.finish s Code.Ok));
  let ch = channel () in
  let c = run (C.server_streaming ch server_m "go") in
  let rec all acc =
    match run (C.Stream.recv c) with
    | Some m -> all (m :: acc)
    | None -> List.rev acc
  in
  check "five" (all [] = [ "1"; "2"; "3"; "4"; "5" ]);
  check "headers"
    (Metadata.find "x-h" (run (C.Stream.response_metadata c)) = Some "1");
  check "ok" (Status.is_ok (run (C.Stream.status c)));
  (* Bidi: messages go both ways, then the half-close ends the call. *)
  setup Fake.echo;
  let ch = channel () in
  let c = run (C.bidi_streaming ch bidi_m) in
  for i = 1 to 3 do
    run (C.Stream.send c (string_of_int i));
    check "bidi echo" (run (C.Stream.recv c) = Some (string_of_int i))
  done;
  run (C.Stream.close_send c);
  check "bidi end" (run (C.Stream.recv c) = None);
  (* Client streaming: several requests, one response. *)
  setup (fun s ->
      Fake.Stream.on_end s (fun () ->
          Fake.Stream.send s (String.concat "+" (Fake.Stream.messages s));
          Fake.Stream.finish s Code.Ok));
  let ch = channel () in
  let c =
    run (C.client_streaming ch (echo_m Method.Client_streaming "Client"))
  in
  List.iter (fun m -> run (C.Stream.send c m)) [ "a"; "b"; "c" ];
  check "client streaming" (run (C.Stream.finish c) = "a+b+c")

let test_deadline_cancel () =
  setup ignore;
  let ch = channel () in
  let c = run (C.Call.start ~timeout:2. ch "/test.Echo/Slow") in
  run (C.Call.send c "x");
  (match run (C.Call.next c) with
  | `End s ->
      check "deadline"
        (s.code = Code.Deadline_exceeded && s.origin = Status.Client);
      check "at 2 s" (Vrun.now () = 2.)
  | _ -> check "deadline" false);
  Vrun.settle ();
  check "RST CANCEL" (Fake.resets (only_server ()) = [ (1, 8) ]);
  check "deadline as an error"
    (match catch_run (C.Call.recv c) with
    | Error e -> error_message e = "gRPC DEADLINE_EXCEEDED: deadline exceeded"
    | Ok _ -> false);
  (* [next ~timeout] gives up waiting, the call goes on. *)
  let c = run (C.Call.start ch "/test.Echo/Slow") in
  check "timeout" (run (C.Call.next ~timeout:1. c) = `Timeout);
  C.Call.cancel c;
  (match run (C.Call.next c) with
  | `End s -> check "cancelled" (s.code = Code.Cancelled)
  | _ -> check "cancelled" false);
  Vrun.settle ();
  check "RST CANCEL again" (List.mem (3, 8) (Fake.resets (only_server ())));
  check "nothing active"
    (Connection.active (Option.get (C.Channel.connection ch)) = 0)

(* {1 Refused calls, reconnection} *)

let test_refused () =
  (* GOAWAY: the call goes on a new connection. *)
  let first = ref true in
  setup (fun s ->
      if !first then (
        first := false;
        Fake.goaway (List.hd !servers) ~last_stream:0 ~code:0)
      else Fake.echo s);
  let ch = channel () in
  let s = run (C.bidi_streaming ch bidi_m) in
  run (C.Stream.send s "one");
  run (C.Stream.close_send s);
  check "goaway: answer" (run (C.Stream.recv s) = Some "one");
  check "goaway: retried" (C.Call.retries (C.Stream.call s) = 1);
  check "goaway: two connections" (C.Channel.connections_opened ch = 2);
  check "goaway: server 2 got it"
    (List.length (Fake.streams (List.nth !servers 1)) = 1);
  (* REFUSED_STREAM: again, on the same connection. *)
  let n = ref 0 in
  setup (fun s ->
      incr n;
      if !n = 1 then Fake.Stream.reset s 7 else Fake.echo s);
  let ch = channel () in
  check "refused: answer" (run (C.unary ch unary_m "two") = "two");
  check "refused: one connection" (C.Channel.connections_opened ch = 1);
  check "refused: two streams" (List.length (Fake.streams (only_server ())) = 2);
  (* Always refused: given up after two retries. *)
  setup (fun s -> Fake.Stream.reset s 7);
  let ch = channel () in
  check "refused thrice" (fails_with Code.Unavailable (C.unary ch unary_m "x"));
  check "three streams" (List.length (Fake.streams (only_server ())) = 3);
  (* Refused once a message arrived: not sent again. *)
  setup (fun s ->
      Fake.Stream.send s "partial";
      Fake.Stream.reset s 7);
  let ch = channel () in
  let c = run (C.bidi_streaming ch bidi_m) in
  run (C.Stream.send c "x");
  check "partial" (run (C.Stream.recv c) = Some "partial");
  check "not retried" (fails_with Code.Unavailable (C.Stream.recv c));
  check "one stream" (List.length (Fake.streams (only_server ())) = 1)

let test_reconnect () =
  (* Three failed connections, then a server: attempts 1, 2, 4 s apart. *)
  let attempts = ref 0 in
  Vrun.reset ();
  servers := [];
  (Vrun.connector :=
     fun () ->
       incr attempts;
       if !attempts <= 3 then failwith "connection refused"
       else
         let s = Fake.create Fake.echo in
         servers := [ s ];
         s);
  let cfg =
    {
      config with
      backoff = { initial = 1.; multiplier = 2.; jitter = 0.; max = 10. };
    }
  in
  let ch = channel ~config:cfg () in
  (* Without wait_for_ready, a call fails at once. *)
  check "fail fast" (fails_with Code.Unavailable (C.unary ch unary_m "x"));
  check "last error" (C.Channel.last_error ch = Some "connection refused");
  check "wait for ready"
    (run (C.unary ~wait_for_ready:true ch unary_m "y") = "y");
  check "times" (List.rev !Vrun.connects = [ 0.; 1.; 3.; 7. ]);
  (* The server closes the connection: the next call opens another, at
     once (the backoff was reset). *)
  Fake.close (List.hd !servers);
  Vrun.settle ();
  attempts := 10;
  let t = Vrun.now () in
  check "after close" (run (C.unary ch unary_m "z") = "z");
  check "reconnected at once" (List.hd !Vrun.connects = t);
  check "connections" (C.Channel.connections_opened ch = 5);
  (* A deadline while waiting for a connection. *)
  Vrun.reset ();
  (Vrun.connector := fun () -> failwith "down");
  let ch = channel ~config:cfg () in
  check "deadline waiting"
    (fails_with Code.Deadline_exceeded
       (C.unary ~timeout:5. ~wait_for_ready:true ch unary_m "x"))

let test_connect_timeout () =
  (* The server never answers: the attempt fails after connect_timeout,
     and its socket is closed. *)
  setup Fake.echo;
  Vrun.stall_new := true;
  let cfg = { config with connect_timeout = 5. } in
  let ch = channel ~config:cfg () in
  check "timed out" (fails_with Code.Unavailable (C.unary ch unary_m "x"));
  check "after 5 s" (Vrun.now () = 5.);
  check "message" (C.Channel.last_error ch = Some "no connection within 5 s");
  Vrun.settle ();
  check "socket closed"
    (List.for_all (fun (s : Vrun.socket) -> s.closed) !Vrun.sockets)

let test_keepalive () =
  let cfg =
    {
      config with
      keepalive = Some { interval = 10.; timeout = 5.; without_calls = false };
    }
  in
  setup ignore;
  let ch = channel ~config:cfg () in
  let c = run (C.Call.start ch "/test.Echo/Slow") in
  (* PINGs are answered: the call goes on. *)
  check "alive" (run ~limit:100. (C.Call.next ~timeout:60. c) = `Timeout);
  let pings =
    List.filter
      (fun (f : Fake.frame) -> f.typ = 6 && f.flags land 1 = 0)
      (Fake.frames (only_server ()))
  in
  check "pings" (List.length pings >= 5 && List.length pings <= 6);
  (* The server stops answering: the connection is taken as dead. *)
  List.iter (fun (s : Vrun.socket) -> s.stalled <- true) !Vrun.sockets;
  let t = Vrun.now () in
  (match run ~limit:100. (C.Call.next c) with
  | `End s ->
      check "unavailable" (s.code = Code.Unavailable);
      check "within interval + timeout" (Vrun.now () -. t <= 15.)
  | _ -> check "dead" false);
  (* Without calls, no PING. *)
  setup Fake.echo;
  let ch = channel ~config:cfg () in
  check "idle call" (run (C.unary ch unary_m "x") = "x");
  Vrun.settle ~until:(Vrun.now () +. 100.) ();
  check "no ping when idle"
    (not
       (List.exists
          (fun (f : Fake.frame) -> f.typ = 6)
          (Fake.frames (only_server ()))))

(* {1 Flow control} *)

let test_back_pressure () =
  let size = 16 * 1024 and count = 200 in
  let max_queued = 64 * 1024 in
  setup (fun s ->
      for i = 1 to count do
        Fake.Stream.send s (String.make size (Char.chr (i land 0xff)))
      done;
      Fake.Stream.finish s Code.Ok);
  let cfg =
    {
      config with
      connection = { config.connection with window = 65535; max_queued };
    }
  in
  let ch = channel ~config:cfg () in
  let c = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send c);
  Vrun.settle ~until:10. ();
  let x = C.Call.current c in
  let s = List.hd (Fake.streams (only_server ())) in
  check "queue bounded" (Connection.queued_bytes x <= max_queued + 16384 + 5);
  check "queue used" (Connection.queued_bytes x >= max_queued);
  check "not reading" (not (Connection.is_reading x));
  check "server held back"
    (Fake.Stream.written s <= max_queued + 16384 + 65535 + size + 5);
  check "server has more" (Fake.Stream.unsent s > count / 2 * size);
  (* Taking the messages lets the rest come. *)
  let rec take n =
    match run (C.Call.recv c) with
    | Some m ->
        check "size" (String.length m = size);
        take (n + 1)
    | None -> n
  in
  check "all" (take 0 = count);
  check "drained" (Fake.Stream.unsent s = 0)

(* A server that floods "/test.Echo/Flood" and echoes the other calls. *)
let flood_or_echo s =
  if Fake.Stream.path s = "/test.Echo/Flood" then
    for _ = 1 to 64 do
      Fake.Stream.send s (String.make 16384 'a')
    done
  else Fake.echo s

let test_stalled_call () =
  (* A call whose messages are not taken holds its own window only: the
     connection's is larger, and another call of the connection goes on.
     The stalled call's server is still held back. *)
  setup flood_or_echo;
  let size = 16384 and max_queued = 16384 and window = 65535 in
  let cfg =
    { config with connection = { config.connection with window; max_queued } }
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
  let x = C.Call.current a in
  check "a's queue bounded" (Connection.queued_bytes x <= max_queued + 16384 + 5);
  check "a's server held back"
    (Fake.Stream.written s <= max_queued + 16384 + window + size + 5);
  check "a's server has more" (Fake.Stream.unsent s > 0);
  for _ = 1 to 64 do
    ignore (run (C.Call.next a))
  done;
  check "a drained" (Fake.Stream.unsent s = 0);
  check "one connection" (C.Channel.connections_opened ch = 1)

let test_starvation () =
  (* A connection window as large as each call's: a call whose messages
     are not taken holds it, and another call of the connection waits. *)
  setup flood_or_echo;
  let cfg =
    {
      config with
      connection =
        {
          config.connection with
          window = 65535;
          connection_window = 65535;
          max_queued = 16384;
        };
    }
  in
  let ch = channel ~config:cfg () in
  let a = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send a);
  Vrun.settle ~until:1. ();
  let b = run (C.Call.start ch "/test.Echo/Unary") in
  run (C.Call.send b "small");
  run (C.Call.close_send b);
  check "b starved" (run (C.Call.next ~timeout:5. b) = `Timeout);
  (* Taking a's messages frees the connection's window. *)
  for _ = 1 to 64 do
    ignore (run (C.Call.next a))
  done;
  check "b goes on" (run (C.Call.next ~timeout:5. b) = `Message "small");
  C.Call.cancel a

let test_blocked_send () =
  (* The server does not read the call's messages: h2 gives the client no
     flow-control credit, and a send waits once the stream's window (65535
     bytes, the server's connection window too) is used. *)
  let size = 16 * 1024 in
  setup Fake.Stream.pause_reading;
  let cfg =
    { config with connection = { config.connection with window = 65535 } }
  in
  let ch = channel ~config:cfg () in
  let c = run (C.Call.start ch "/test.Echo/Upload") in
  let server = only_server () in
  let sent = ref 0 in
  let rec loop () =
    let p = C.Call.send c (String.make size 'u') in
    Vrun.settle ~until:(Vrun.now () +. 1.) ();
    if Vrun.is_done p then (
      incr sent;
      if !sent < 100 then loop () else None)
    else Some p
  in
  match loop () with
  | None -> check "send blocked" false
  | Some p ->
      let s = List.hd (Fake.streams server) in
      let data =
        List.fold_left
          (fun n (f : Fake.frame) ->
            if f.typ = 0 && f.stream = Fake.Stream.id s then n + f.length else n)
          0 (Fake.frames server)
      in
      check "window used" (!sent * (size + 5) <= 65535);
      check "some sent" (!sent >= 3);
      check "the window's bytes" (data = 65535);
      check "not reset" (Fake.resets server = []);
      check "still blocked" (not (Vrun.is_done p));
      Fake.Stream.resume_reading s;
      run p;
      check "server got them" (List.length (Fake.Stream.messages s) = !sent + 1)

let test_max_concurrent () =
  setup ~make:(fun h -> Fake.create ~max_concurrent:1 h) Fake.echo;
  let ch = channel () in
  let a = run (C.Call.start ch "/test.Echo/A") in
  let pb = C.Call.start ch "/test.Echo/B" in
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  check "b waits" (not (Vrun.is_done pb));
  check "one stream" (List.length (Fake.streams (only_server ())) = 1);
  (* a's response has no message: it ends with its headers. *)
  run (C.Call.close_send a);
  check "a ends" (run (C.Call.recv a) = None);
  let b = run pb in
  run (C.Call.send b "b");
  run (C.Call.close_send b);
  check "b runs" (run (C.Call.recv b) = Some "b");
  check "same connection" (C.Channel.connections_opened ch = 1)

(* {1 Credentials, shutdown, limits} *)

let test_credentials () =
  setup (fun s ->
      if Fake.Stream.header s "authorization" = Some "Bearer old" then
        Fake.Stream.on_end s (fun () ->
            Fake.Stream.finish ~message:"expired" s Code.Unauthenticated)
      else Fake.echo s);
  let calls = ref [] in
  let creds ?rejected () =
    calls := rejected :: !calls;
    Vrun.return
      [
        ("authorization", if rejected = None then "Bearer old" else "Bearer new");
      ]
  in
  let ch = channel ~credentials:creds () in
  check "renewed" (run (C.unary ch unary_m "x") = "x");
  check "asked twice" (List.length !calls = 2);
  check "rejected given"
    (List.hd !calls = Some [ ("authorization", "Bearer old") ]);
  (* Always refused: once retried only. *)
  setup (fun s ->
      Fake.Stream.on_end s (fun () -> Fake.Stream.finish s Code.Unauthenticated));
  let creds ?rejected:_ () = Vrun.return [ ("authorization", "Bearer x") ] in
  let ch = channel ~credentials:creds () in
  check "unauthenticated"
    (fails_with Code.Unauthenticated (C.unary ch unary_m "x"));
  check "two attempts" (List.length (Fake.streams (only_server ())) = 2)

let test_shutdown () =
  setup (fun s -> Fake.Stream.on_end s (fun () -> ()));
  let ch = channel () in
  let c = run (C.Call.start ch "/test.Echo/Long") in
  run (C.Call.close_send c);
  Vrun.settle ();
  let server = only_server () in
  let stream = List.hd (Fake.streams server) in
  let p = C.Channel.shutdown ~grace:10. ch in
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  check "draining" (not (Vrun.is_done p));
  check "no new call" (fails_with Code.Unavailable (C.unary ch unary_m "x"));
  Fake.Stream.finish stream Code.Ok;
  run p;
  check "call ended ok" (Status.is_ok (run (C.Call.status c)));
  check "GOAWAY sent"
    (List.exists (fun (f : Fake.frame) -> f.typ = 7) (Fake.frames server));
  check "closed"
    (List.for_all (fun (s : Vrun.socket) -> s.closed) !Vrun.sockets);
  (* The grace period ends: calls still open are ended. *)
  setup ignore;
  let ch = channel () in
  let c = run (C.Call.start ch "/test.Echo/Long") in
  let t = Vrun.now () in
  run (C.Channel.shutdown ~grace:3. ch);
  check "grace" (Vrun.now () -. t >= 3. && Vrun.now () -. t <= 6.);
  match run (C.Call.next c) with
  | `End s -> check "ended" (not (Status.is_ok s))
  | _ -> check "ended" false

let test_limits () =
  setup (fun s ->
      Fake.Stream.on_end s (fun () -> Fake.Stream.send s (String.make 200 'x')));
  let ch = channel () in
  check "too large received"
    (fails_with Code.Resource_exhausted
       (C.unary ~max_receive:100 ch unary_m "x"));
  Vrun.settle ();
  check "RST after too large" (Fake.resets (only_server ()) <> []);
  setup (fun s -> Fake.Stream.on_end s (fun () -> Fake.Stream.finish s Code.Ok));
  let ch = channel () in
  check "no response message"
    (fails_with Code.Unimplemented (C.unary ch unary_m "x"))

(* {1 TLS} *)

let test_tls () =
  let ca = Fake.Test_ca.create () in
  let tls_server alpn h = Fake.create ~tls:(Fake.Test_ca.server ~alpn ca) h in
  let transport =
    Client.Tls (Tls_config.of_authenticator (Fake.Test_ca.authenticator ca))
  in
  setup ~make:(tls_server [ "h2" ]) Fake.echo;
  let ch = channel ~transport () in
  check "tls echo" (run (C.unary ch unary_m "secret") = "secret");
  check "tls headers"
    (Fake.Stream.path (List.hd (Fake.streams (only_server ())))
    = "/test.Echo/Unary");
  (* The server does not choose h2. *)
  setup ~make:(tls_server [ "http/1.1" ]) Fake.echo;
  let ch = channel ~transport () in
  check "no h2" (fails_with Code.Unavailable (C.unary ch unary_m "x"));
  check "alpn message"
    (match C.Channel.last_error ch with
    | Some m -> contains m "application protocol"
    | None -> false);
  (* Another authority's certificate. *)
  let other = Fake.Test_ca.create () in
  setup ~make:(tls_server [ "h2" ]) Fake.echo;
  let ch =
    channel
      ~transport:
        (Client.Tls
           (Tls_config.of_authenticator (Fake.Test_ca.authenticator other)))
      ()
  in
  check "untrusted" (fails_with Code.Unavailable (C.unary ch unary_m "x"));
  (* A name the certificate does not cover. *)
  setup ~make:(tls_server [ "h2" ]) Fake.echo;
  let ch = C.Channel.create ~config ~transport () "other.example.com" in
  check "wrong name" (fails_with Code.Unavailable (C.unary ch unary_m "x"))

(* {1 Events} *)

let test_events () =
  let events = ref [] in
  let on_event e = events := e :: !events in
  let take () =
    let l = List.rev !events in
    events := [];
    l
  in
  let attempts = ref 0 in
  Vrun.reset ();
  servers := [];
  (Vrun.connector :=
     fun () ->
       incr attempts;
       if !attempts <= 2 then failwith "connection refused"
       else
         let s = Fake.create Fake.echo in
         servers := !servers @ [ s ];
         s);
  let cfg =
    {
      config with
      backoff = { initial = 1.; multiplier = 2.; jitter = 0.; max = 10. };
      keepalive = Some { interval = 10.; timeout = 5.; without_calls = false };
    }
  in
  let ch =
    C.Channel.create ~config:cfg ~port:443 ~transport:Client.Plain ~on_event ()
      "test.example.com"
  in
  (* Two failed attempts, then a connection. *)
  check "events: call" (run (C.unary ~wait_for_ready:true ch unary_m "x") = "x");
  check "events: attempts"
    (take ()
    = [
        Client.Connect_failed
          { connection = 1; error = "connection refused"; retry_in = 1. };
        Connect_failed
          { connection = 2; error = "connection refused"; retry_in = 2. };
        Connected { connection = 3 };
      ]);
  (* Keepalive PINGs while a call is open. *)
  let c = run (C.bidi_streaming ch bidi_m) in
  check "events: idle"
    (run ~limit:100. (C.Stream.next ~timeout:25. c) = `Timeout);
  check "events: pings"
    (take ()
    = [
        Ping_sent { connection = 3 };
        Ping_acked { connection = 3; rtt = 0. };
        Ping_sent { connection = 3 };
        Ping_acked { connection = 3; rtt = 0. };
      ]);
  (* A graceful GOAWAY in two frames: each is reported, with its debug
     data; the call open goes on, a new call opens another connection. *)
  let first = List.hd !servers in
  Fake.goaway ~debug:"max_age" first ~last_stream:0x7FFF_FFFF ~code:0;
  Vrun.settle ();
  Fake.goaway first ~last_stream:3 ~code:0;
  Vrun.settle ();
  check "events: goaways"
    (take ()
    = [
        Goaway
          {
            connection = 3;
            last_stream = 0x7FFF_FFFF;
            code = 0;
            debug = "max_age";
          };
        Goaway { connection = 3; last_stream = 3; code = 0; debug = "" };
      ]);
  run (C.Stream.send c "still");
  check "events: call goes on" (run (C.Stream.recv c) = Some "still");
  check "events: new call" (run (C.unary ch unary_m "y") = "y");
  check "events: two connections"
    (List.map Connection.active (C.Channel.connections ch) = [ 1; 0 ]);
  check "events: connected again" (take () = [ Connected { connection = 4 } ]);
  (* The call ends: the connection that went away closes. *)
  run (C.Stream.close_send c);
  check "events: end" (run (C.Stream.recv c) = None);
  Vrun.settle ();
  check "events: closed" (take () = [ Closed { connection = 3; error = None } ]);
  check "events: one connection" (List.length (C.Channel.connections ch) = 1);
  (* PINGs unanswered: the connection is closed with the reason. *)
  let c = run (C.bidi_streaming ch bidi_m) in
  List.iter (fun (s : Vrun.socket) -> s.stalled <- true) !Vrun.sockets;
  (match run ~limit:100. (C.Stream.next c) with
  | `End s -> check "events: unavailable" (s.code = Code.Unavailable)
  | _ -> check "events: dead" false);
  Vrun.settle ();
  check "events: keepalive"
    (match take () with
    | [
     Ping_sent { connection = 4 }; Closed { connection = 4; error = Some e };
    ] ->
        contains e "keepalive"
    | _ -> false);
  check "events: none left" (C.Channel.connections ch = [])

let () =
  List.iter
    (fun (name, f) ->
      try f ()
      with e ->
        Printf.printf "%s: %s\n%!" name (Printexc.to_string e);
        exit 1)
    [
      ("unary", test_unary);
      ("status", test_status_details);
      ("streaming", test_streaming);
      ("deadline", test_deadline_cancel);
      ("refused", test_refused);
      ("reconnect", test_reconnect);
      ("connect timeout", test_connect_timeout);
      ("keepalive", test_keepalive);
      ("back-pressure", test_back_pressure);
      ("stalled call", test_stalled_call);
      ("starvation", test_starvation);
      ("blocked send", test_blocked_send);
      ("max concurrent", test_max_concurrent);
      ("credentials", test_credentials);
      ("shutdown", test_shutdown);
      ("limits", test_limits);
      ("tls", test_tls);
      ("events", test_events);
    ];
  Printf.printf "gRPC client: %d checks passed\n" !checks

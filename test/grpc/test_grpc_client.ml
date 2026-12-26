(* Gcloud_grpc.Client over a deterministic runner (Vrun: virtual clock,
   sockets in memory, httpc over them) against the fake server: calls of
   each kind, statuses and details, metadata, deadlines, cancellation,
   GOAWAY and REFUSED_STREAM retried, reconnection with backoff, keepalive,
   back-pressure, flow control of sends, MAX_CONCURRENT_STREAMS,
   credentials and the rule on credentials in clear, shutdown, TLS, the
   channel's events; then what comes from httpc: PINGs after cancels, data
   before a reset, dead connections, whether a call was sent, the stream
   window, TLS that cannot start. GRPC_ONLY=name runs one test. *)

open Gcloud_grpc
module Fake = Gcloud_grpc_fake
module C = Client.Make (Vrun) (Vrun.Http)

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
    ?credentials ~allow_http:true () "test.example.com"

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

(* The channel's connections: number, calls, leaving. *)
let conns ch =
  List.map
    (fun (i : Client.connection_info) -> (i.number, i.calls, i.leaving))
    (C.Channel.connections ch)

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
    (List.for_all
       (fun (i : Client.connection_info) -> i.calls = 0)
       (C.Channel.connections ch))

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
     and its socket is closed. The channel's event, its last error and
     the call's status say what the connection was waiting for. *)
  setup Fake.echo;
  Vrun.stall_new := true;
  let events = ref [] in
  let on_event e = events := e :: !events in
  let cfg = { config with connect_timeout = 5. } in
  let ch =
    C.Channel.create ~config:cfg ~port:443 ~transport:Client.Plain
      ~allow_http:true ~on_event () "test.example.com"
  in
  let within =
    "no connection within 5 s, waiting for the server's HTTP/2 settings"
  in
  (match catch_run (C.unary ch unary_m "x") with
  | Error e ->
      check "timed out" (status_of_exn e = Some Code.Unavailable);
      (* The attempt was not sent: the call would go again, but the
         channel now waits for its backoff. *)
      check "status"
        (error_message e
        = "gRPC UNAVAILABLE: " ^ within ^ " (next attempt in 1.0 s)")
  | Ok _ -> check "timed out" false);
  check "after 5 s" (Vrun.now () = 5.);
  check "message" (C.Channel.last_error ch = Some within);
  check "event"
    (!events
    = [
        Client.Connect_failed { connection = 1; error = within; retry_in = 1. };
      ]);
  Vrun.settle ();
  check "socket closed"
    (List.for_all (fun (s : Vrun.socket) -> s.closed) !Vrun.sockets);
  (* Within the backoff, a call fails at once; one that waits for ready
     waits for the next attempt, within its deadline. *)
  check "backoff" (fails_with Code.Unavailable (C.unary ch unary_m "x"));
  check "at once" (Vrun.now () = 5.);
  check "deadline in the backoff"
    (fails_with Code.Deadline_exceeded
       (C.unary ~timeout:0.5 ~wait_for_ready:true ch unary_m "x"));
  Vrun.stall_new := false;
  check "next attempt" (run (C.unary ~wait_for_ready:true ch unary_m "y") = "y");
  check "after the backoff" (Vrun.now () = 6.);
  (* A call whose deadline passes while its connection opens ends with
     DEADLINE_EXCEEDED, at its deadline. *)
  setup Fake.echo;
  Vrun.stall_new := true;
  let ch = channel ~config:cfg () in
  (match catch_run (C.unary ~timeout:2. ch unary_m "x") with
  | Error e ->
      check "deadline while connecting"
        (status_of_exn e = Some Code.Deadline_exceeded)
  | Ok _ -> check "deadline while connecting" false);
  check "at the deadline" (Vrun.now () = 2.);
  (* Over TLS through a proxy (https_proxy) that does not answer: the
     timeout is the proxy's. *)
  setup Fake.echo;
  Vrun.stall_new := true;
  let env = [ "https_proxy"; "HTTPS_PROXY"; "all_proxy"; "ALL_PROXY" ] in
  let saved =
    List.map (fun v -> (v, Sys.getenv_opt v)) ("no_proxy" :: "NO_PROXY" :: env)
  in
  List.iter (fun v -> Unix.putenv v "") ("no_proxy" :: "NO_PROXY" :: env);
  Unix.putenv "https_proxy" "http://proxy.example:3128";
  let ca = Fake.Test_ca.create () in
  let transport =
    Client.Tls (Tls_config.of_authenticator (Fake.Test_ca.authenticator ca))
  in
  let ch = channel ~config:cfg ~transport () in
  List.iter (fun (v, x) -> Unix.putenv v (Option.value x ~default:"")) saved;
  check "proxy: timed out"
    (fails_with Code.Unavailable (C.unary ch unary_m "x"));
  check "proxy: message"
    (C.Channel.last_error ch = Some "no connection within 5 s, at the proxy")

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
  let cfg = { config with window = 65535; max_queued } in
  let ch = channel ~config:cfg () in
  let c = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send c);
  Vrun.settle ~until:10. ();
  let x = C.Call.stats c in
  let s = List.hd (Fake.streams (only_server ())) in
  check "queue bounded" (x.queued_bytes <= max_queued + 16384 + 5);
  check "queue used" (x.queued_bytes >= max_queued);
  check "not reading" (not x.reading);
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
  let cfg = { config with window; max_queued } in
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
  let x = C.Call.stats a in
  check "a's queue bounded" (x.queued_bytes <= max_queued + 16384 + 5);
  check "a's server held back"
    (Fake.Stream.written s <= max_queued + 16384 + window + size + 5);
  check "a's server has more" (Fake.Stream.unsent s > 0);
  for _ = 1 to 64 do
    ignore (run (C.Call.next a))
  done;
  check "a drained" (Fake.Stream.unsent s = 0);
  check "one connection" (C.Channel.connections_opened ch = 1)

let test_blocked_send () =
  (* The server does not read the call's messages: the fake's h2 gives the
     client no flow-control credit, and a send waits once the stream's window (65535
     bytes, the server's connection window too) is used. *)
  let size = 16 * 1024 in
  setup Fake.Stream.pause_reading;
  let cfg = { config with window = 65535 } in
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

(* The runner refusing to start anything more (Eio, on a switch that has
   ended): the call fails with its exception, and what was set up for it
   is taken back. *)
let test_refused_forks () =
  let refused p =
    Vrun.refuse_forks := true;
    let r =
      Fun.protect
        ~finally:(fun () -> Vrun.refuse_forks := false)
        (fun () ->
          Vrun.run
            (Vrun.catch
               (fun () -> Vrun.bind (p ()) (fun _ -> Vrun.return false))
               (function
                 | Invalid_argument _ -> Vrun.return true | e -> raise e)))
    in
    r
  in
  setup (fun s -> Fake.Stream.on_end s (fun () -> ()));
  let ch = channel () in
  check "start: refused" (refused (fun () -> C.Call.start ch "/test.Echo/Long"));
  (* No attempt is left: the shutdown does not wait for its grace period. *)
  let t = Vrun.now () in
  run (C.Channel.shutdown ~grace:3. ch);
  check "start: nothing left" (Vrun.now () -. t < 1.);
  (* A call's timeout that cannot start: [next] fails, and the call goes
     on. *)
  setup (fun s -> Fake.Stream.on_end s (fun () -> ()));
  let ch = channel () in
  let c = run (C.Call.start ch "/test.Echo/Long") in
  Vrun.settle ();
  check "next: refused" (refused (fun () -> C.Call.next ~timeout:1. c));
  Fake.Stream.send (List.hd (Fake.streams (only_server ()))) "m";
  check "next: then the message" (run (C.Call.next c) = `Message "m")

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

(* Credentials in clear go to this machine only, unless allowed. *)
let test_plain_credentials () =
  setup Fake.echo;
  let creds ?rejected:_ () = Vrun.return [ ("authorization", "Bearer t") ] in
  let create ?allow_http host =
    C.Channel.create ~config ~transport:Client.Plain ~credentials:creds
      ?allow_http () host
  in
  let refused ?allow_http host =
    match create ?allow_http host with
    | _ -> false
    | exception Invalid_argument m -> contains m "~allow_http:true"
  in
  check "plain: another host" (refused "test.example.com");
  check "plain: allowed" (not (refused ~allow_http:true "test.example.com"));
  List.iter
    (fun h -> check ("plain: " ^ h) (not (refused h)))
    [ "localhost"; "127.0.0.1"; "::1"; "emulator.localhost" ];
  let ch = create "localhost" in
  check "plain: call" (run (C.unary ch unary_m "x") = "x");
  check "plain: credentials sent"
    (Fake.Stream.header
       (List.hd (Fake.streams (only_server ())))
       "authorization"
    = Some "Bearer t");
  (* Without credentials, or over TLS: no rule. *)
  check "plain: no credentials"
    (match
       C.Channel.create ~config ~transport:Client.Plain () "test.example.com"
     with
    | _ -> true
    | exception Invalid_argument _ -> false)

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
  check "events: two connections, one leaving with the call"
    (conns ch = [ (3, 1, true); (4, 0, false) ]);
  check "events: connected again" (take () = [ Connected { connection = 4 } ]);
  (* The call ends: the connection that went away closes. *)
  run (C.Stream.close_send c);
  check "events: end" (run (C.Stream.recv c) = None);
  Vrun.settle ();
  check "events: closed" (take () = [ Closed { connection = 3; error = None } ]);
  check "events: one connection" (conns ch = [ (4, 0, false) ]);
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
        contains e "PING"
    | _ -> false);
  check "events: none left" (C.Channel.connections ch = [])

(* Each call's window with the default configuration: 4 MiB. *)
let default_window = 4 * 1024 * 1024

let frames typ s =
  List.filter (fun (f : Fake.frame) -> f.typ = typ) (Fake.frames s)

(* {1 httpc's own}

   test_back_pressure, with a flood larger than the default window. *)
let test_back_pressure_default () =
  let size = 16 * 1024 and count = 400 in
  let max_queued = 64 * 1024 in
  setup (fun s ->
      for i = 1 to count do
        Fake.Stream.send s (String.make size (Char.chr (i land 0xff)))
      done;
      Fake.Stream.finish s Code.Ok);
  let cfg = { config with max_queued } in
  let ch = channel ~config:cfg () in
  let c = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send c);
  Vrun.settle ~until:10. ();
  let s = List.hd (Fake.streams (only_server ())) in
  check "server held back"
    (Fake.Stream.written s <= max_queued + 16384 + default_window + size + 5);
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
let test_stalled_call_default () =
  let size = 16384 and n = 400 in
  setup (fun s ->
      if Fake.Stream.path s = "/test.Echo/Flood" then
        for _ = 1 to n do
          Fake.Stream.send s (String.make size 'a')
        done
      else Fake.echo s);
  let max_queued = 16384 in
  let cfg = { config with max_queued } in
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
    (Fake.Stream.written s <= max_queued + 16384 + default_window + size + 5);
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
  let cfg = { config with max_queued = 16384 } in
  channel ~config:cfg ()

let next_call_runs name ch =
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
     first, then the reset; until they are read, the stream keeps its
     place, and the next call waits (the fake server refuses a stream
     after resetting one of its own with max_concurrent 1, so the next
     call's result is not checked). *)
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
  check "reset: next call waits for the read" (not (headers_3 ()));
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
  ignore p

(* A dead connection, found by the busy PING (keepalive 10 s + 5 s). *)
let ka_config =
  {
    config with
    keepalive = Some { interval = 10.; timeout = 5.; without_calls = false };
    max_queued = 16384;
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
      check "waiting stream: within interval + timeout" (Vrun.now () -. t <= 15.)
  | _ -> check "waiting stream: found" false);
  (* A stream whose reader is slow, its queue full, as a ReadRows read
     slowly: nothing waits for the server, and the connection's death is
     not noticed until the call reads again. *)
  setup flood;
  let ch = channel ~config:ka_config () in
  let c = run (C.Call.start ch "/test.Echo/Flood") in
  run (C.Call.close_send c);
  Vrun.settle ~until:(Vrun.now () +. 2.) ();
  List.iter (fun (s : Vrun.socket) -> s.stalled <- true) !Vrun.sockets;
  let t = Vrun.now () in
  Vrun.settle ~until:(t +. 120.) ();
  check "slow reader: not noticed without a read" (C.Call.final c = None);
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
      check "slow reader: messages first" (n > 0);
      check "slow reader: within interval + timeout of the read"
        (Vrun.now () -. r <= 15.)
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
  check "slow reader and a new call: the new call fails" found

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
  check "burst: three PINGs" (pings first = 3);
  check "burst: counted"
    ((C.Channel.stats ch).check_pings
    = List.fold_left (fun n s -> n + pings s) 0 !servers);
  check "burst: no PING event"
    (not
       (List.exists
          (function Client.Ping_sent _ | Ping_acked _ -> true | _ -> false)
          !events));
  let c = run (C.Call.start ch "/test.Echo/Slow") in
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  check "burst: a second connection" (List.length !servers = 2);
  check "burst: the first one leaving with the long call"
    (match conns ch with [ (1, 1, true); (2, 1, false) ] -> true | _ -> false);
  check "burst: long call open"
    (run ~limit:100. (C.Call.next ~timeout:5. long) = `Timeout);
  C.Call.cancel c;
  C.Call.cancel long;
  Vrun.settle ()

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
   the channel is created. *)
let test_window_bounds () =
  setup Fake.echo;
  let refused window =
    match channel ~config:{ config with window } () with
    | _ -> false
    | exception Invalid_argument _ -> true
  in
  check "window too small" (refused 1000);
  check "window too large" (refused 0x8000_0000);
  let ch = channel ~config:{ config with window = 65535 } () in
  check "smallest window" (run (C.unary ch unary_m "x") = "x")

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

module C_no_anchors = Client.Make (Vrun) (No_anchors)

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
    ignore name;
    (r, Vrun.now () -. t)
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

let only = Sys.getenv_opt "GRPC_ONLY"

let () =
  List.iter
    (fun (name, f) ->
      if only = None || only = Some name then (
        try f ()
        with e ->
          Printf.printf "%s: %s\n%!" name (Printexc.to_string e);
          exit 1))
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
      ("blocked send", test_blocked_send);
      ("max concurrent", test_max_concurrent);
      ("credentials", test_credentials);
      ("shutdown", test_shutdown);
      ("refused forks", test_refused_forks);
      ("limits", test_limits);
      ("plain credentials", test_plain_credentials);
      ("tls", test_tls);
      ("events", test_events);
      ("back-pressure, default window", test_back_pressure_default);
      ("stalled call, default window", test_stalled_call_default);
      ("cancel and PING", test_cancel_ping);
      ("cancel PING and events", test_cancel_ping_events);
      ("cancel burst", test_cancel_burst);
      ("unsent goes again", test_unsent_goes_again);
      ("sent does not go again", test_sent_not_again);
      ("connect failure unsent", test_connect_unsent);
      ("window bounds", test_window_bounds);
      ("tls fails", test_tls_fails);
      ("reset after a message", test_reset_after_message);
      ("large message, headers", test_large_message);
      ("stream slot freed", test_slot_freed);
      ("dead connection", test_dead_connection);
    ];
  Printf.printf "gRPC client: %d checks passed\n" !checks

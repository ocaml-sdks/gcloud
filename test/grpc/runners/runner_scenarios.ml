(* The same scenarios for each runner, over localhost TCP and TLS with a
   test CA, against the fake server in a thread (Fake_tcp): calls of each
   kind, statuses, deadlines, GOAWAY and reconnection, back-pressure,
   shutdown. Each runner's test adds its own way of cancelling. *)

open Gcloud_grpc
module Fake = Gcloud_grpc_fake

module type RUNNER = sig
  include Client.S

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val name : string

  val channel :
    ?config:Client.config ->
    transport:Client.transport ->
    port:int ->
    string ->
    Channel.t

  val run : (unit -> 'a io) -> 'a
  val sleep : float -> unit io
end

let checks = ref 0

let check name b =
  incr checks;
  if not b then failwith ("check failed: " ^ name)

let echo_m kind name =
  Method.make ~service:"test.Echo" ~name ~kind ~encode:Fun.id ~decode:Result.ok

let unary_m = echo_m Method.Unary "Unary"
let server_m = echo_m Method.Server_streaming "Server"
let bidi_m = echo_m Method.Bidi_streaming "Bidi"
let client_m = echo_m Method.Client_streaming "Unary"
let missing_m = echo_m Method.Server_streaming "Missing"
let slow_m = echo_m Method.Bidi_streaming "Slow"
let ca = lazy (Fake.Test_ca.create ())

let config =
  {
    Client.default_config with
    keepalive = None;
    backoff = { Backoff.default_config with initial = 0.05; jitter = 0. };
  }

(* The handler of the scenarios' servers, by path. *)
let handler s =
  match Fake.Stream.path s with
  | "/test.Echo/Server" ->
      Fake.Stream.on_end s (fun () ->
          List.iter (Fake.Stream.send s) [ "1"; "2"; "3" ];
          Fake.Stream.finish s Code.Ok)
  | "/test.Echo/Missing" ->
      Fake.Stream.on_end s (fun () ->
          Fake.Stream.finish ~message:"missing"
            ~details:[ Gcloud_runtime.Details.Retry_info 1. ]
            s Code.Not_found)
  | "/test.Echo/Slow" -> ()
  | "/test.Echo/Flood" ->
      for _ = 1 to 256 do
        Fake.Stream.send s (String.make 16384 'f')
      done;
      Fake.Stream.finish s Code.Ok
  | _ -> Fake.echo s

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind

  let start_server ?(alpn = [ "h2" ]) ?(handler = handler) () =
    Fake_tcp.start
      ~tls:(Fake.Test_ca.server ~alpn (Lazy.force ca))
      ~lifetime:60. handler

  let transport () =
    Client.Tls
      (Tls_config.of_authenticator (Fake.Test_ca.authenticator (Lazy.force ca)))

  let channel ?(config = config) srv =
    R.channel ~config ~transport:(transport ()) ~port:(Fake_tcp.port srv)
      "localhost"

  (* Polls [pred] every 10 ms, for at most [within] seconds. *)
  let poll ?(within = 10.) pred =
    let until = Unix.gettimeofday () +. within in
    let rec go () =
      if pred () then R.return true
      else if Unix.gettimeofday () > until then R.return false
      else R.bind (R.sleep 0.01) go
    in
    go ()

  let catch_code f =
    R.catch
      (fun () -> R.bind (f ()) (fun _ -> R.return None))
      (function
        | Gcloud_runtime.Error e -> R.return (Status.code_of_error e)
        | e -> R.fail e)

  let calls () =
    let srv = start_server () in
    let ch = channel srv in
    R.run (fun () ->
        let* r = R.unary ~timeout:10. ch unary_m "hello" in
        check "unary" (r = "hello");
        let* s = R.server_streaming ch server_m "go" in
        let rec all acc =
          R.bind (R.Stream.recv s) (function
            | Some m -> all (m :: acc)
            | None -> R.return (List.rev acc))
        in
        let* l = all [] in
        check "server streaming" (l = [ "1"; "2"; "3" ]);
        let* b = R.bidi_streaming ch bidi_m in
        let* () = R.Stream.send b "x" in
        let* m = R.Stream.recv b in
        check "bidi" (m = Some "x");
        let* () = R.Stream.close_send b in
        let* m = R.Stream.recv b in
        check "bidi end" (m = None);
        let* code =
          catch_code (fun () -> R.unary ch (echo_m Method.Unary "Missing") "x")
        in
        check "not found" (code = Some Code.Not_found);
        let* code =
          catch_code (fun () ->
              R.unary ~timeout:0.3 ch (echo_m Method.Unary "Slow") "x")
        in
        check "deadline" (code = Some Code.Deadline_exceeded);
        check "one connection" (R.Channel.connections_opened ch = 1);
        R.Channel.shutdown ~grace:1. ch);
    Fake_tcp.stop srv

  let reconnect () =
    (* The server's first connection answers its first call with GOAWAY:
       the call goes on a second connection. Then the server closes all
       connections: the next call opens another. *)
    let first = ref true in
    let handler s =
      if !first then (
        first := false;
        Fake.Stream.goaway s ~last_stream:0 ~code:0)
      else handler s
    in
    let server = start_server ~handler () in
    let ch = channel server in
    R.run (fun () ->
        let* r = R.unary ~timeout:10. ch unary_m "a" in
        check "after goaway" (r = "a");
        check "two connections" (R.Channel.connections_opened ch = 2);
        R.return ());
    Fake_tcp.with_servers server (List.iter Fake.close);
    R.run (fun () ->
        let* closed = poll (fun () -> R.Channel.connections ch = []) in
        check "closed seen" closed;
        let* r = R.unary ~timeout:10. ch unary_m "b" in
        check "after close" (r = "b");
        check "three connections" (R.Channel.connections_opened ch = 3);
        R.Channel.shutdown ~grace:1. ch);
    Fake_tcp.stop server;
    (* No server: the call fails, and waits for one with wait_for_ready. *)
    let ch = R.channel ~config ~transport:(transport ()) ~port:1 "localhost" in
    R.run (fun () ->
        let* code = catch_code (fun () -> R.unary ~timeout:5. ch unary_m "x") in
        check "refused" (code = Some Code.Unavailable);
        let* code =
          catch_code (fun () ->
              R.unary ~timeout:0.5 ~wait_for_ready:true ch unary_m "x")
        in
        check "wait for ready" (code = Some Code.Deadline_exceeded);
        R.return ());
    (* A server without ALPN h2. *)
    let srv = start_server ~alpn:[ "http/1.1" ] () in
    let ch = channel srv in
    R.run (fun () ->
        let* code = catch_code (fun () -> R.unary ~timeout:5. ch unary_m "x") in
        check "no h2" (code = Some Code.Unavailable);
        R.return ());
    Fake_tcp.stop srv

  let back_pressure () =
    let srv = start_server () in
    let max_queued = 64 * 1024 in
    let cfg = { config with window = 65535; max_queued } in
    let ch = channel ~config:cfg srv in
    R.run (fun () ->
        let* c = R.Call.start ~timeout:20. ch "/test.Echo/Flood" in
        let* () = R.Call.close_send c in
        (* Until the queue is full (15 s at most), when the reading stops,
           however long the flood takes to arrive. *)
        let rec filled n =
          if n = 0 || (R.Call.stats c).queued_bytes >= max_queued then
            R.return ()
          else R.bind (R.sleep 0.01) (fun () -> filled (n - 1))
        in
        let* () = filled 1500 in
        let x = R.Call.stats c in
        check "queue bounded" (x.queued_bytes <= max_queued + 16384 + 5);
        check "not reading" (not x.reading);
        let unsent =
          Fake_tcp.with_servers srv (fun l ->
              Fake.Stream.unsent (List.hd (Fake.streams (List.hd l))))
        in
        check "server held back" (unsent > 2 * 1024 * 1024);
        let rec take n =
          R.bind (R.Call.recv c) (function
            | Some _ -> take (n + 1)
            | None -> R.return n)
        in
        let* n = take 0 in
        check "all" (n = 256);
        R.Channel.shutdown ~grace:1. ch);
    Fake_tcp.stop srv

  (* HTTP/2 in clear (an emulator's), to the fake server without TLS. *)
  let plain () =
    let srv = Fake_tcp.start ~lifetime:60. handler in
    let ch =
      R.channel ~config ~transport:Client.Plain ~port:(Fake_tcp.port srv)
        "127.0.0.1"
    in
    R.run (fun () ->
        let* r = R.unary ~timeout:10. ch unary_m "clear" in
        check "plain" (r = "clear");
        R.Channel.shutdown ~grace:1. ch);
    Fake_tcp.stop srv

  (* Calls with a distant deadline that end every way (a single response
     as [unary] takes it, a stream read to its end, an error, a
     cancellation) are not kept until their deadline: once the calls have
     ended, a full major collection reclaims them. *)
  let released () =
    let srv = start_server () in
    let ch = channel srv in
    let rounds = 50 in
    let calls = Weak.create (4 * rounds) in
    let keep i s = Weak.set calls i (Some (R.Stream.call s)) in
    let timeout = 600. in
    R.run (fun () ->
        let rec round i =
          if i = rounds then R.return ()
          else
            let* s = R.client_streaming ~timeout ch client_m in
            let* () = R.Stream.send s "u" in
            let* r = R.Stream.finish s in
            check "unary-like" (r = "u");
            keep (4 * i) s;
            let* s = R.server_streaming ~timeout ch server_m "s" in
            let rec drain n =
              R.bind (R.Stream.recv s) (function
                | Some _ -> drain (n + 1)
                | None -> R.return n)
            in
            let* n = drain 0 in
            check "streamed" (n = 3);
            keep ((4 * i) + 1) s;
            let* s = R.server_streaming ~timeout ch missing_m "m" in
            let* code = catch_code (fun () -> R.Stream.recv s) in
            check "error" (code = Some Code.Not_found);
            keep ((4 * i) + 2) s;
            let* s = R.bidi_streaming ~timeout ch slow_m in
            R.Stream.cancel s;
            let* st = R.Stream.status s in
            check "cancel" (st.code = Code.Cancelled);
            keep ((4 * i) + 3) s;
            round (i + 1)
        in
        round 0);
    Gc.full_major ();
    let alive = ref 0 in
    for i = 0 to Weak.length calls - 1 do
      if Weak.check calls i then incr alive
    done;
    if !alive > 4 then
      Printf.printf "%s: %d of %d ended calls still reachable\n%!" R.name !alive
        (Weak.length calls);
    check "ended calls released" (!alive <= 4);
    R.run (fun () -> R.Channel.shutdown ~grace:1. ch);
    Fake_tcp.stop srv

  (* Logs at Debug, every source, during a call over TLS: httpc, which
     makes the channel's connections, keeps tls.tracing above debug, so
     that no message comes from it, although the fake server's engine logs
     whenever the source is at Debug; nor has any message the call's
     message or the TLS secrets. Then ocaml-tls alone, with Logs at Debug
     again, does log: the check sees its messages. *)
  let tls_tracing () =
    let marker = "GRPC-TRACING-MARKER" in
    let srv = start_server () in
    let ch = channel srv in
    Tls_check.start ();
    let r, all =
      R.run (fun () ->
          let* r = R.unary ~timeout:10. ch unary_m marker in
          let all = Tls_check.stop () in
          let* () = R.Channel.shutdown ~grace:1. ch in
          R.return (r, all))
    in
    Fake_tcp.stop srv;
    check "tracing: the call" (r = marker);
    check "tracing: no tls.tracing message" (Tls_check.tracing all = []);
    check "tracing: the call's message in no message"
      (not (List.exists (fun (_, s) -> Tls_check.found s marker) all));
    check "tracing: no TLS secret"
      (not (List.exists (fun (_, s) -> Tls_check.is_secret_dump s) all));
    Tls_check.start ();
    (match
       Tls.Config.client
         ~authenticator:(Fake.Test_ca.authenticator (Lazy.force ca))
         ()
     with
    | Ok config -> ignore (Tls.Engine.client config)
    | Error _ -> ());
    check "tracing: ocaml-tls alone logs"
      (Tls_check.tracing (Tls_check.stop ()) <> [])

  (* A long stream's reads do not pile up: what its call reaches keeps its
     size as the messages go, one body slice each. *)
  let long_stream () =
    let srv = start_server () in
    let ch = channel srv in
    R.run (fun () ->
        let* s = R.bidi_streaming ch bidi_m in
        let rec go n =
          if n = 0 then R.return ()
          else
            let* () = R.Stream.send s "x" in
            let* r = R.Stream.recv s in
            check "echoed" (r = Some "x");
            go (n - 1)
        in
        let size () =
          Gc.full_major ();
          Obj.reachable_words (Obj.repr (R.Stream.call s))
        in
        let* () = go 100 in
        let a = size () in
        let* () = go 1000 in
        let b = size () in
        if b - a > 2048 then
          Printf.printf "%s: a long stream's call grew by %d words\n%!" R.name
            (b - a);
        check "a long stream's call keeps its size" (b - a <= 2048);
        let* () = R.Stream.close_send s in
        let* r = R.Stream.recv s in
        check "ended" (r = None);
        R.Channel.shutdown ~grace:1. ch);
    Fake_tcp.stop srv

  let all () =
    calls ();
    released ();
    long_stream ();
    plain ();
    reconnect ();
    back_pressure ();
    tls_tracing ()
end

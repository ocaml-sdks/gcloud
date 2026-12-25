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

  let all () =
    calls ();
    plain ();
    reconnect ();
    back_pressure ()
end

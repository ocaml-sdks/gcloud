(* The subscriber with each runner over localhost TLS (a test CA),
   against Pub/Sub in memory (Fake_pubsub_grpc) served by the fake gRPC
   server in a thread (Fake_tcp): messages acknowledged, a handler that
   fails and its message delivered again, a stop with a handler running;
   and the emulator's channel, in clear, from PUBSUB_EMULATOR_HOST.
   Waits are bounded in real time. *)

open Gcloud_grpc
module Fake = Gcloud_grpc_fake
module Fps = Fake_pubsub_grpc
module P = Gcloud_pubsub_grpc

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

  val emulator_channel : getenv:(string -> string option) -> Channel.t option
  (** The runner's [Sub.emulator_channel]. *)

  val run : (unit -> 'a io) -> 'a
  val sleep : float -> unit io

  module Sub : P.S with type 'a io = 'a io and type channel = Channel.t

  val unscope : 'a Sub.scoped -> 'a
end

let checks = ref 0

let check name b =
  incr checks;
  if not b then failwith ("check failed: " ^ name)

let ca = lazy (Fake.Test_ca.create ())
let sub_name = "projects/p/subscriptions/s"

let config =
  {
    Client.default_config with
    keepalive = None;
    backoff = { Backoff.default_config with initial = 0.05; jitter = 0. };
  }

(* Pub/Sub in memory on a localhost port; its timers are threads, which
   take the server's lock. *)
let start_pubsub ?(tls = true) () =
  let srv = ref None in
  let locked f =
    match !srv with
    | Some s -> Fake_tcp.with_servers s (fun _ -> f ())
    | None -> f ()
  in
  let clock =
    {
      Fps.now = Unix.gettimeofday;
      after =
        (fun d f ->
          ignore
            (Thread.create
               (fun () ->
                 Thread.delay d;
                 locked f)
               ()
              : Thread.t));
    }
  in
  let ps = Fps.create clock ~subscription:sub_name in
  let s =
    Fake_tcp.start
      ?tls:
        (if tls then Some (Fake.Test_ca.server ~alpn:[ "h2" ] (Lazy.force ca))
         else None)
      ~lifetime:60.
      (fun fs ->
        (* Called by the server's thread, its lock held: the newest
           connection's server is the stream's (one connection here). *)
        match !srv with
        | Some s -> Fps.handle ps (List.hd s.Fake_tcp.servers) fs
        | None -> ())
  in
  srv := Some s;
  (s, ps)

(* [f ()] with the server's lock held. *)
let locked srv f = Fake_tcp.with_servers srv (fun _ -> f ())

module Make (R : RUNNER) = struct
  module S = R.Sub.Subscriber

  let ( let* ) = R.bind

  let channel srv =
    R.channel ~config
      ~transport:
        (Client.Tls
           (Tls_config.of_authenticator
              (Fake.Test_ca.authenticator (Lazy.force ca))))
      ~port:(Fake_tcp.port srv) "localhost"

  let settings = { P.default with client_id = Some "runner-test" }

  (* Polls [pred] every 20 ms, for at most [within] seconds. *)
  let poll ?(within = 10.) pred =
    let until = Unix.gettimeofday () +. within in
    let rec go () =
      if pred () then R.return true
      else if Unix.gettimeofday () > until then R.return false
      else
        let* () = R.sleep 0.02 in
        go ()
    in
    go ()

  let delivery () =
    let srv, ps = start_pubsub () in
    let locked f = locked srv f in
    let ch = channel srv in
    R.run (fun () ->
        let failed = ref false and running = ref 0 in
        let s =
          R.unscope
            (S.start ~settings ch sub_name (fun m ->
                 if m.data = "fails" && not !failed then (
                   failed := true;
                   R.fail (Failure "once"))
                 else if m.data = "slow" then (
                   incr running;
                   R.sleep 30.)
                 else R.return ()))
        in
        locked (fun () ->
            List.iter (Fps.publish ps) [ "a"; "b"; "fails"; "c"; "d" ]);
        let* ok =
          poll (fun () -> locked (fun () -> List.length (Fps.acked ps) = 5))
        in
        check (R.name ^ ": acked") ok;
        locked (fun () ->
            check (R.name ^ ": nacked once") (Fps.nacked ps = [ "fails" ]);
            check
              (R.name ^ ": delivered again")
              (List.length (Fps.delivered ps) = 6);
            check (R.name ^ ": client id")
              (List.for_all
                 (fun (p : Fps.pull) -> p.client_id = "runner-test")
                 (Fps.pulls ps)));
        let st = S.stats s in
        check (R.name ^ ": stats") (st.acked = 5 && st.failed = 1);
        check (R.name ^ ": properties") (S.properties s = Some (false, false));
        (* A stop with a handler running: the grace, then its message
           nacked, the stream half-closed. *)
        locked (fun () -> Fps.publish ps "slow");
        let* ok = poll (fun () -> !running = 1) in
        check (R.name ^ ": slow running") ok;
        let t0 = Unix.gettimeofday () in
        let* () = S.stop ~grace:0.5 s in
        let took = Unix.gettimeofday () -. t0 in
        check (R.name ^ ": grace") (took >= 0.5 && took < 5.);
        locked (fun () ->
            check (R.name ^ ": slow nacked") (List.mem "slow" (Fps.nacked ps));
            check (R.name ^ ": half-closed")
              (List.for_all
                 (fun (p : Fps.pull) -> Fake.Stream.half_closed p.fs)
                 (Fps.pulls ps)));
        let* () = S.wait s in
        R.Channel.shutdown ~grace:1. ch);
    Fake_tcp.stop srv

  (* The emulator's channel: in clear, to PUBSUB_EMULATOR_HOST. *)
  let emulator () =
    let srv, ps = start_pubsub ~tls:false () in
    let locked f = locked srv f in
    let host = Printf.sprintf "127.0.0.1:%d" (Fake_tcp.port srv) in
    let ch =
      R.emulator_channel ~getenv:(function
        | "PUBSUB_EMULATOR_HOST" -> Some host
        | _ -> None)
    in
    check (R.name ^ ": emulator channel") (Option.is_some ch);
    let ch = Option.get ch in
    R.run (fun () ->
        let s =
          R.unscope (S.start ~settings ch sub_name (fun _ -> R.return ()))
        in
        locked (fun () -> Fps.publish ps "e");
        let* ok = poll (fun () -> locked (fun () -> Fps.acked ps = [ "e" ])) in
        check (R.name ^ ": emulator: acked") ok;
        let* () = S.stop ~grace:0.5 s in
        let* () = S.wait s in
        R.Channel.shutdown ~grace:1. ch);
    Fake_tcp.stop srv

  let all () =
    delivery ();
    emulator ()
end

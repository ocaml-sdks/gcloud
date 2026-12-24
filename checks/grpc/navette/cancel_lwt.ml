(* Calls cancelled before their response head, on Pub/Sub, with a
   StreamingPull open on the same connection:

   - the latency of a GetTopic sent right after such a cancel, against a
     GetTopic sent without one (CANCEL_SAMPLES pairs, 40 by default), over
     httpc and over h2 (over IPv4);
   - over httpc, bursts of 5, 20 and 100 cancels in quick succession, each
     followed by the channel's events, httpc's connections and the PINGs
     sent after the cancels, a GetTopic, and whether the StreamingPull
     lives on. The bursts stop at the first GOAWAY, closed connection,
     failed GetTopic or ended StreamingPull.

   A topic and a subscription named gcloud-ocaml-check-grpc-cancel-*, in
   the project GCLOUD_CHECK_PROJECT, deleted at the end, also on failure.
   The output names the project PROJECT, and shows no token. *)

module Client = Gcloud_grpc.Client
module Code = Gcloud_grpc.Code
module Method = Gcloud_grpc.Method
module V1 = Gcloud_proto_pubsub.V1
module Rpc = Gcloud_proto_pubsub.Rpc
module Nav = Gcloud_grpc_navette_lwt

let ( let* ) = Lwt.bind

module S = Grpc_live_scenarios.Scenarios.Make (struct
  include Nav

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch
  let name = "cancel"
  let channel () = Nav.default_channel "pubsub.googleapis.com"
  let sleep = Lwt_unix.sleep
end)

let pr = S.pr
let topic = S.topic
let subscription = S.subscription

let samples =
  match Option.bind (Sys.getenv_opt "CANCEL_SAMPLES") int_of_string_opt with
  | Some n when n > 0 && n <= 200 -> n
  | _ -> 40

let show_event : Client.event -> string = function
  | Connected { connection } -> Printf.sprintf "connected #%d" connection
  | Connect_failed { connection; error; _ } ->
      Printf.sprintf "connect failed #%d: %s" connection error
  | Goaway { connection; last_stream; code; debug } ->
      Printf.sprintf "GOAWAY #%d code %d last stream %d debug %S" connection
        code last_stream debug
  | Closed { connection; error } ->
      Printf.sprintf "closed #%d%s" connection
        (match error with Some e -> ": " ^ e | None -> "")
  | Ping_sent { connection } -> Printf.sprintf "keepalive PING #%d" connection
  | Ping_acked { connection; rtt } ->
      Printf.sprintf "keepalive PING answered #%d (%.0f ms)" connection
        (rtt *. 1000.)

module type TRANSPORT = sig
  include Client.S with type 'a io = 'a Lwt.t

  val name : string
  val channel : on_event:(Client.event -> unit) -> string -> Channel.t Lwt.t
  val connections : Channel.t -> string
  val check_pings : Channel.t -> int

  val requests : Channel.t -> int option
  (** Requests handed to a connection, if the transport counts them. *)
end

module Over_httpc = struct
  include Nav

  let name = "httpc"
  let channel ~on_event host = Nav.default_channel ~on_event host

  let connections ch =
    String.concat "; "
      (List.map
         (fun (i : Httpc.Client.connection_info) ->
           Printf.sprintf "#%d %d calls%s" i.connection i.requests
             (if i.leaving then ", leaving" else ""))
         (Nav.http_connections ch))

  let check_pings = Nav.http_check_pings
  let requests ch = Some (Nav.http_stats ch).requests
end

(* h2 over IPv4: Gcloud_grpc_lwt's runner tries the addresses in order,
   and an IPv6 route that drops packets takes all of its connect timeout.
   TLS checks the channel's host all the same. *)
module Runner_v4 = struct
  include Gcloud_grpc_lwt.Runner

  let connect scope ~host ~port =
    let* addrs =
      Lwt_unix.getaddrinfo host (string_of_int port)
        [ Unix.AI_FAMILY Unix.PF_INET; Unix.AI_SOCKTYPE Unix.SOCK_STREAM ]
    in
    match addrs with
    | { ai_addr = ADDR_INET (a, _); _ } :: _ ->
        Gcloud_grpc_lwt.Runner.connect scope
          ~host:(Unix.string_of_inet_addr a)
          ~port
    | _ -> Gcloud_grpc_lwt.Runner.connect scope ~host ~port
end

module H2_v4 = Gcloud_grpc.Client.Make (Runner_v4)

module Over_h2 = struct
  include H2_v4

  let name = "h2"

  let channel ~on_event host =
    let* r = Gcloud_lwt.Auth.default (Gcloud_lwt.http ()) () in
    match r with
    | Ok c ->
        Lwt.return
          (H2_v4.Channel.create ~on_event
             ~credentials:(Gcloud_grpc_lwt.credentials_of c)
             () host)
    | Error e -> Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.Auth e))

  let connections ch =
    Printf.sprintf "%d open" (List.length (Channel.connections ch))

  let check_pings _ = 0
  let requests _ = None
end

let median l =
  let a = Array.of_list (List.sort compare l) in
  let n = Array.length a in
  if n = 0 then nan
  else if n mod 2 = 1 then a.(n / 2)
  else (a.((n / 2) - 1) +. a.(n / 2)) /. 2.

let ms x = x *. 1000.

module Run (T : TRANSPORT) = struct
  let events = ref []

  let take_events () =
    let l = List.rev !events in
    events := [];
    l

  let get_topic ch =
    T.unary ~timeout:30.
      ~request_params:[ ("topic", topic) ]
      ch Rpc.Publisher.get_topic
      (V1.GetTopicRequest.make ~topic ())

  (* [Ok seconds] or the error. *)
  let timed f =
    let t = Unix.gettimeofday () in
    let* r = S.attempt f in
    Lwt.return (Result.map (fun _ -> Unix.gettimeofday () -. t) r)

  (* A GetTopic started, sent, half-closed and cancelled at once: whether
     its head had not come by then, and its status. *)
  let cancelled ch =
    let* c =
      T.Call.start ~timeout:30.
        ~request_params:[ ("topic", topic) ]
        ch
        (Method.path Rpc.Publisher.get_topic)
    in
    let* () =
      T.Call.send c
        (Method.encode Rpc.Publisher.get_topic
           (V1.GetTopicRequest.make ~topic ()))
    in
    let* () = T.Call.close_send c in
    let head = T.Call.response_metadata c in
    let before_head = Lwt.is_sleeping head in
    T.Call.cancel c;
    let* st = T.Call.status c in
    Lwt.return (before_head, st)

  let open_pull ch =
    let* s =
      T.bidi_streaming
        ~request_params:[ ("subscription", subscription) ]
        ch Rpc.Subscriber.streaming_pull
    in
    let* () = T.Stream.send s (S.pull_request ()) in
    Lwt.return s

  let pull_state s =
    let* r = T.Stream.next ~timeout:0.5 s in
    Lwt.return
      (match r with
      | `Timeout -> Ok "open"
      | `Message _ -> Ok "open (a message)"
      | `End st -> Error ("ended: " ^ S.show_status st))

  let summary evs =
    if evs = [] then "none" else String.concat ", " (List.map show_event evs)

  (* [samples] pairs: a GetTopic alone, then a cancel and a GetTopic. *)
  let latency ch s =
    let base = ref [] and after = ref [] and heads = ref 0 in
    let others = ref [] in
    let pings = T.check_pings ch in
    let rec go i =
      if i > samples then Lwt.return ()
      else
        let* r = timed (fun () -> get_topic ch) in
        (match r with
        | Ok d -> base := d :: !base
        | Error e -> S.fail "GetTopic alone" (S.error_to_string e));
        let* () = Lwt_unix.sleep 0.2 in
        let* r = S.attempt (fun () -> cancelled ch) in
        (match r with
        | Ok (b, st) ->
            if b then incr heads;
            if st.code <> Code.Cancelled then
              others := S.show_status st :: !others
        | Error e -> S.fail "cancel" (S.error_to_string e));
        let* r = timed (fun () -> get_topic ch) in
        (match r with
        | Ok d -> after := d :: !after
        | Error e -> S.fail "GetTopic after a cancel" (S.error_to_string e));
        let* () = Lwt_unix.sleep 0.2 in
        go (i + 1)
    in
    let* () = go 1 in
    let show l =
      Printf.sprintf "median %.1f ms, max %.1f ms (%d samples)"
        (ms (median l))
        (ms (List.fold_left max 0. l))
        (List.length l)
    in
    pr "  %s: GetTopic alone: %s" T.name (show !base);
    pr "  %s: GetTopic right after a cancel: %s" T.name (show !after);
    pr
      "  %s: cancels before their heads: %d of %d; PINGs after cancels: %d; \
       other statuses: [%s]"
      T.name !heads samples
      (T.check_pings ch - pings)
      (String.concat "; " !others);
    let* st = pull_state s in
    pr "  %s: events: %s; connections: %s; StreamingPull %s" T.name
      (summary (take_events ()))
      (T.connections ch)
      (match st with Ok m -> m | Error m -> m);
    (match st with Error m -> S.fail "StreamingPull" m | Ok _ -> ());
    Lwt.return ()

  (* [n] cancels one after the other, then 3 s of quiet, a GetTopic and
     the StreamingPull's state. [Ok ()] to go on. The requests handed to a
     connection, the GetTopic left out, are those sent before their
     cancel: HEADERS, then RST_STREAM. *)
  let burst ch s n =
    let pings = T.check_pings ch in
    let requests = T.requests ch in
    let t = Unix.gettimeofday () in
    let others = ref [] in
    let rec go i heads =
      if i = n then Lwt.return (Ok heads)
      else
        let* r = S.attempt (fun () -> cancelled ch) in
        match r with
        | Ok (b, st) ->
            if st.code <> Code.Cancelled then
              others := S.show_status st :: !others;
            go (i + 1) (if b then heads + 1 else heads)
        | Error e -> Lwt.return (Error (S.error_to_string e))
    in
    let* r = go 0 0 in
    let took = Unix.gettimeofday () -. t in
    let* () = Lwt_unix.sleep 3. in
    let* g = timed (fun () -> get_topic ch) in
    let* st = pull_state s in
    let evs = take_events () in
    pr
      "  burst of %d cancels in %.2f s: %s; requests handed to a connection: \
       %s; PINGs after cancels: %d; other statuses: [%s]"
      n took
      (match r with
      | Ok h -> Printf.sprintf "%d before their heads" h
      | Error m -> "stopped: " ^ m)
      (match (requests, T.requests ch) with
      | Some a, Some b -> string_of_int (b - a - 1)
      | _ -> "-")
      (T.check_pings ch - pings)
      (String.concat "; " (List.rev !others));
    pr "    events: %s; connections: %s; GetTopic after: %s; StreamingPull %s"
      (summary evs) (T.connections ch)
      (match g with
      | Ok d -> Printf.sprintf "%.1f ms" (ms d)
      | Error e -> S.error_to_string e)
      (match st with Ok m -> m | Error m -> m);
    let alarm =
      List.exists
        (function Client.Goaway _ | Closed _ -> true | _ -> false)
        evs
      || Result.is_error r || Result.is_error g || Result.is_error st
    in
    Lwt.return (if alarm then Error () else Ok ())

  let main ~bursts =
    let* ch =
      T.channel
        ~on_event:(fun e -> events := e :: !events)
        "pubsub.googleapis.com"
    in
    let* r =
      S.attempt (fun () ->
          (* A first call opens the connection. *)
          let* _ = get_topic ch in
          let* s = open_pull ch in
          let* () = Lwt_unix.sleep 2. in
          let* () = latency ch s in
          let* () =
            if not bursts then Lwt.return ()
            else
              let rec go = function
                | [] -> Lwt.return ()
                | n :: rest -> (
                    let* r = burst ch s n in
                    match r with
                    | Ok () -> go rest
                    | Error () ->
                        pr "  bursts stopped after %d cancels" n;
                        Lwt.return ())
              in
              go [ 5; 20; 100 ]
          in
          T.Stream.cancel s;
          Lwt.return ())
    in
    (match r with
    | Ok () -> ()
    | Error e -> S.fail T.name (S.error_to_string e));
    let* () = T.Channel.shutdown ~grace:2. ch in
    pr "  %s: connections opened: %d; events at the end: %s" T.name
      (T.Channel.connections_opened ch)
      (summary (take_events ()));
    Lwt.return ()
end

module On_httpc = Run (Over_httpc)
module On_h2 = Run (Over_h2)

let main () =
  pr "gRPC cancel check: topic and subscription %s" S.prefix;
  let* admin = Nav.default_channel "pubsub.googleapis.com" in
  let created_topic = ref false and created_sub = ref false in
  let* r =
    S.attempt @@ fun () ->
    let* r =
      S.step "CreateTopic" (fun () ->
          S.unary admin Rpc.Publisher.create_topic
            ~params:[ ("name", topic) ]
            (V1.Topic.make ~name:topic ()))
    in
    created_topic := r <> None;
    let* r =
      S.step "CreateSubscription" (fun () ->
          S.unary admin Rpc.Subscriber.create_subscription
            ~params:[ ("name", subscription) ]
            (V1.Subscription.make ~name:subscription ~topic
               ~ack_deadline_seconds:10 ()))
    in
    created_sub := r <> None;
    if !created_topic && !created_sub then (
      pr "latency of a GetTopic, alone or right after a cancel (httpc):";
      let* () = On_httpc.main ~bursts:true in
      pr "the same over h2:";
      On_h2.main ~bursts:false)
    else Lwt.return ()
  in
  (match r with
  | Ok () -> ()
  | Error e -> S.fail "unexpected" (S.error_to_string e));
  let* () =
    S.cleanup admin ~created_sub:!created_sub ~created_topic:!created_topic
  in
  let* () = S.list_leftovers admin in
  let* () = Nav.Channel.shutdown ~grace:2. admin in
  pr "%s"
    (if !S.failures = 0 then "all passed"
     else Printf.sprintf "%d FAILED" !S.failures);
  Lwt.return (if !S.failures = 0 then 0 else 1)

let () = exit (Lwt_main.run (main ()))

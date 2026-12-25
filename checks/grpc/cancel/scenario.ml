(* Calls cancelled before their response, on Pub/Sub, with a
   StreamingPull open on the same connection, the same for each runner:

   - the latency of a GetTopic sent right after such a cancel, against a
     GetTopic sent without one (CANCEL_SAMPLES pairs, 40 by default);
   - bursts of 5, 20 and 100 cancels in quick succession, each followed by
     the channel's events, its connections and the PINGs sent after the
     cancels, a GetTopic, and whether the StreamingPull lives on. The
     bursts stop at the first GOAWAY, closed connection, failed GetTopic
     or ended StreamingPull.

   A topic and a subscription named gcloud-ocaml-check-grpc-cancel-*, in
   the project GCLOUD_CHECK_PROJECT, deleted at the end, also on failure.
   The output names the project PROJECT, and shows no token. *)

module Client = Gcloud_grpc.Client
module Code = Gcloud_grpc.Code
module Method = Gcloud_grpc.Method
module V1 = Gcloud_proto_pubsub.V1
module Rpc = Gcloud_proto_pubsub.Rpc

module type RUNNER = sig
  include Grpc_live_scenarios.Scenarios.RUNNER

  val channel_with_events : (Client.event -> unit) -> Channel.t io
  (** As [channel], with [on_event]. *)
end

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

let median l =
  let a = Array.of_list (List.sort compare l) in
  let n = Array.length a in
  if n = 0 then nan
  else if n mod 2 = 1 then a.(n / 2)
  else (a.((n / 2) - 1) +. a.(n / 2)) /. 2.

let ms x = x *. 1000.

module Make (R : RUNNER) = struct
  module S = Grpc_live_scenarios.Scenarios.Make (R)

  let ( let* ) = R.bind
  let pr = S.pr
  let topic = S.topic
  let subscription = S.subscription
  let check_pings ch = (R.Channel.stats ch).check_pings
  let requests ch = (R.Channel.stats ch).requests

  let connections ch =
    String.concat "; "
      (List.map
         (fun (c : Client.connection_info) ->
           Printf.sprintf "#%d %d calls%s" c.number c.calls
             (if c.leaving then ", leaving" else ""))
         (R.Channel.connections ch))

  let events = ref []

  let take_events () =
    let l = List.rev !events in
    events := [];
    l

  let get_topic ch =
    R.unary ~timeout:30.
      ~request_params:[ ("topic", topic) ]
      ch Rpc.Publisher.get_topic
      (V1.GetTopicRequest.make ~topic ())

  (* [Ok seconds] or the error. *)
  let timed f =
    let t = Unix.gettimeofday () in
    let* r = S.attempt f in
    R.return (Result.map (fun _ -> Unix.gettimeofday () -. t) r)

  (* A GetTopic started, sent, half-closed and cancelled at once: whether
     its response had not come by then, and its status. *)
  let cancelled ch =
    let* c =
      R.Call.start ~timeout:30.
        ~request_params:[ ("topic", topic) ]
        ch
        (Method.path Rpc.Publisher.get_topic)
    in
    let* () =
      R.Call.send c
        (Method.encode Rpc.Publisher.get_topic
           (V1.GetTopicRequest.make ~topic ()))
    in
    let* () = R.Call.close_send c in
    let before_head = R.Call.final c = None && (R.Call.stats c).received = 0 in
    R.Call.cancel c;
    let* st = R.Call.status c in
    R.return (before_head, st)

  let open_pull ch =
    let* s =
      R.bidi_streaming
        ~request_params:[ ("subscription", subscription) ]
        ch Rpc.Subscriber.streaming_pull
    in
    let* () = R.Stream.send s (S.pull_request ()) in
    R.return s

  let pull_state s =
    let* r = R.Stream.next ~timeout:0.5 s in
    R.return
      (match r with
      | `Timeout -> Ok "open"
      | `Message _ -> Ok "open (a message)"
      | `End st -> Error ("ended: " ^ S.show_status st))

  let summary evs =
    if evs = [] then "none" else String.concat ", " (List.map show_event evs)

  (* [samples] pairs: a GetTopic alone, then a cancel and a GetTopic. *)
  let latency ch s =
    let name = R.name in
    let base = ref [] and after = ref [] and heads = ref 0 in
    let others = ref [] in
    let pings = check_pings ch in
    let rec go i =
      if i > samples then R.return ()
      else
        let* r = timed (fun () -> get_topic ch) in
        (match r with
        | Ok d -> base := d :: !base
        | Error e -> S.fail "GetTopic alone" (S.error_to_string e));
        let* () = R.sleep 0.2 in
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
        let* () = R.sleep 0.2 in
        go (i + 1)
    in
    let* () = go 1 in
    let show l =
      Printf.sprintf "median %.1f ms, max %.1f ms (%d samples)"
        (ms (median l))
        (ms (List.fold_left max 0. l))
        (List.length l)
    in
    pr "  %s: GetTopic alone: %s" name (show !base);
    pr "  %s: GetTopic right after a cancel: %s" name (show !after);
    pr
      "  %s: cancels before their responses: %d of %d; PINGs after cancels: \
       %d; other statuses: [%s]"
      name !heads samples
      (check_pings ch - pings)
      (String.concat "; " !others);
    let* st = pull_state s in
    pr "  %s: events: %s; connections: %s; StreamingPull %s" name
      (summary (take_events ()))
      (connections ch)
      (match st with Ok m -> m | Error m -> m);
    (match st with Error m -> S.fail "StreamingPull" m | Ok _ -> ());
    R.return ()

  (* [n] cancels one after the other, then 3 s of quiet, a GetTopic and
     the StreamingPull's state. [Ok ()] to go on. The requests handed to a
     connection, the GetTopic left out, are those sent before their
     cancel: HEADERS, then RST_STREAM. *)
  let burst ch s n =
    let pings = check_pings ch in
    let requests_before = requests ch in
    let t = Unix.gettimeofday () in
    let others = ref [] in
    let rec go i heads =
      if i = n then R.return (Ok heads)
      else
        let* r = S.attempt (fun () -> cancelled ch) in
        match r with
        | Ok (b, st) ->
            if st.code <> Code.Cancelled then
              others := S.show_status st :: !others;
            go (i + 1) (if b then heads + 1 else heads)
        | Error e -> R.return (Error (S.error_to_string e))
    in
    let* r = go 0 0 in
    let took = Unix.gettimeofday () -. t in
    let* () = R.sleep 3. in
    let* g = timed (fun () -> get_topic ch) in
    let* st = pull_state s in
    let evs = take_events () in
    pr
      "  burst of %d cancels in %.2f s: %s; requests handed to a connection: \
       %s; PINGs after cancels: %d; other statuses: [%s]"
      n took
      (match r with
      | Ok h -> Printf.sprintf "%d before their responses" h
      | Error m -> "stopped: " ^ m)
      (string_of_int (requests ch - requests_before - 1))
      (check_pings ch - pings)
      (String.concat "; " (List.rev !others));
    pr "    events: %s; connections: %s; GetTopic after: %s; StreamingPull %s"
      (summary evs) (connections ch)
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
    R.return (if alarm then Error () else Ok ())

  let run ~bursts =
    let* ch = R.channel_with_events (fun e -> events := e :: !events) in
    let* r =
      S.attempt (fun () ->
          (* A first call opens the connection. *)
          let* _ = get_topic ch in
          let* s = open_pull ch in
          let* () = R.sleep 2. in
          let* () = latency ch s in
          let* () =
            if not bursts then R.return ()
            else
              let rec go = function
                | [] -> R.return ()
                | n :: rest -> (
                    let* r = burst ch s n in
                    match r with
                    | Ok () -> go rest
                    | Error () ->
                        pr "  bursts stopped after %d cancels" n;
                        R.return ())
              in
              go [ 5; 20; 100 ]
          in
          R.Stream.cancel s;
          R.return ())
    in
    (match r with
    | Ok () -> ()
    | Error e -> S.fail "cancels" (S.error_to_string e));
    let* () = R.Channel.shutdown ~grace:2. ch in
    pr "  connections opened: %d; events at the end: %s"
      (R.Channel.connections_opened ch)
      (summary (take_events ()));
    R.return ()

  let main () =
    pr "gRPC cancel check: topic and subscription %s" S.prefix;
    let* admin = R.channel () in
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
        pr "latency of a GetTopic, alone or right after a cancel:";
        run ~bursts:true)
      else R.return ()
    in
    (match r with
    | Ok () -> ()
    | Error e -> S.fail "unexpected" (S.error_to_string e));
    let* () =
      S.cleanup admin ~created_sub:!created_sub ~created_topic:!created_topic
    in
    let* () = S.list_leftovers admin in
    let* () = R.Channel.shutdown ~grace:2. admin in
    pr "%s"
      (if !S.failures = 0 then "all passed"
       else Printf.sprintf "%d FAILED" !S.failures);
    R.return (if !S.failures = 0 then 0 else 1)
end

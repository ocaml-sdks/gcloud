(* Live checks of the streaming subscriber (Gcloud_pubsub_grpc) on
   Pub/Sub, the same for each runner, all at once, each scenario with a
   topic and a subscription of its own:

   - basic: messages received and acknowledged once each, none back after
     their deadline;
   - nack: a handler that fails, the message delivered again (and
     whether a nack of the first delivery's ack id reaches the second);
   - lease: a 25 s handler on a subscription with a 10 s deadline, its
     lease extended, the message not delivered again;
   - flow: at most 2 messages outstanding;
   - ordered: an ordered subscription, each key's messages in order, one
     at a time;
   - exactly-once: the outcome of acks (and Google's answer to a unary
     Acknowledge of ids acknowledged, and of an id nacked);
   - shutdown: a subscriber stopped with handlers running, its messages
     received by a second one;
   - graceful (Eio): Gcloud_pubsub_grpc_eio.subscribe cancelled with a
     handler running, the handler finishing, the messages waiting
     received by a second subscriber;
   - idle: streams kept open 75 s by heartbeats (and what happens
     without them);
   - missing: a missing subscription stops the subscriber with NOT_FOUND.

   Resources are named gcloud-ocaml-check-sub-*, in the project
   GCLOUD_CHECK_PROJECT, and deleted at the end, also on failure. The
   output names the project PROJECT, and shows no token, message id or ack
   id. *)

module G = Gcloud_runtime
module P = Gcloud_pubsub_grpc
module Code = Gcloud_grpc.Code
module Status = Gcloud_grpc.Status
module V1 = Gcloud_proto_pubsub.V1
module Rpc = Gcloud_proto_pubsub.Rpc

module type RUNNER = sig
  include Gcloud_grpc.Client.S

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val name : string

  val channel : unit -> Channel.t io
  (** To pubsub.googleapis.com, with application default credentials. *)

  val sleep : float -> unit io

  val all : (unit -> unit io) list -> unit io
  (** Runs them concurrently, until all have returned. *)

  module Sub : P.S with type 'a io = 'a io and type channel = Channel.t

  val unscope : 'a Sub.scoped -> 'a

  val subscribe_until :
    (settings:P.settings ->
    grace:float ->
    Channel.t ->
    string ->
    (Gcloud_pubsub.message -> unit io) ->
    until:(unit -> unit io) ->
    unit io)
    option
  (** Eio: [Gcloud_pubsub_grpc_eio.subscribe] in a fibre cancelled once
      [until ()] returns, until it has stopped; [None] elsewhere. *)
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline
        "Set GCLOUD_CHECK_PROJECT to the project to create and delete \
         resources in.";
      exit 2

let check_prefix = "gcloud-ocaml-check-sub-"

module Make (R : RUNNER) = struct
  module S = R.Sub.Subscriber

  let ( let* ) = R.bind
  let project = project ()
  let () = Random.self_init ()

  let prefix =
    Printf.sprintf "%s%s-%06x" check_prefix R.name (Random.bits () land 0xffffff)

  let topic_name scn =
    Printf.sprintf "projects/%s/topics/%s-%s" project prefix scn

  let subscription_name scn =
    Printf.sprintf "projects/%s/subscriptions/%s-%s" project prefix scn

  let redact s =
    let p = project in
    let n = String.length p in
    let b = Buffer.create (String.length s) in
    let rec go i =
      if i >= String.length s then ()
      else if i + n <= String.length s && String.sub s i n = p then (
        Buffer.add_string b "PROJECT";
        go (i + n))
      else (
        Buffer.add_char b s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents b

  let start_time = Unix.gettimeofday ()

  let pr fmt =
    Printf.ksprintf
      (fun s ->
        Printf.printf "%6.1f %s\n%!"
          (Unix.gettimeofday () -. start_time)
          (redact s))
      fmt

  let failures = ref 0

  let fail what msg =
    incr failures;
    pr "FAILED %s: %s" what msg

  let expect what b msg = if not b then fail what msg

  let error_to_string = function
    | G.Error e -> Format.asprintf "%a" G.pp_error e
    | e -> Printexc.to_string e

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let show_status (s : Status.t) =
    Printf.sprintf "%s (%s)" (Status.to_string s)
      (match s.origin with
      | Server -> "server"
      | Response -> "response"
      | Client -> "client")

  let unary ?wait_for_ready ch m ?(params = []) req =
    R.unary ?wait_for_ready ~timeout:30. ~request_params:params ch m req

  (* {1 Resources} *)

  let topics = ref []
  and subscriptions = ref []

  let create_pair ch scn ?(ordering = false) ?(exactly_once = false) () =
    let topic = topic_name scn and subscription = subscription_name scn in
    topics := topic :: !topics;
    let* (_ : V1.Topic.t) =
      unary ch Rpc.Publisher.create_topic
        ~params:[ ("name", topic) ]
        (V1.Topic.make ~name:topic ())
    in
    subscriptions := subscription :: !subscriptions;
    let* (_ : V1.Subscription.t) =
      unary ch Rpc.Subscriber.create_subscription
        ~params:[ ("name", subscription) ]
        (V1.Subscription.make ~name:subscription ~topic ~ack_deadline_seconds:10
           ~enable_message_ordering:ordering
           ~enable_exactly_once_delivery:exactly_once ())
    in
    R.return (topic, subscription)

  let publish ch topic ?(key = "") data =
    let messages =
      List.map
        (fun d ->
          V1.PubsubMessage.make ~data:(Bytes.of_string d) ~ordering_key:key ())
        data
    in
    let* (_ : V1.PublishResponse.t) =
      unary ch Rpc.Publisher.publish
        ~params:[ ("topic", topic) ]
        (V1.PublishRequest.make ~topic ~messages ())
    in
    R.return ()

  (* A deletion, NOT_FOUND being fine; on another failure, once more on a
     fresh channel. *)
  let delete ch what f =
    let once ch =
      let* r = attempt (fun () -> f ch) in
      match r with
      | Ok () -> R.return (Ok "deleted")
      | Error (G.Error e) when Status.code_of_error e = Some Code.Not_found ->
          R.return (Ok "not found")
      | Error e -> R.return (Error (error_to_string e))
    in
    let* r = once ch in
    let* r =
      match r with
      | Ok _ -> R.return r
      | Error m ->
          pr "  %s failed (%s): again on a new channel" what m;
          let* ch' = R.channel () in
          let* r = once ch' in
          let* () = R.Channel.shutdown ~grace:1. ch' in
          R.return r
    in
    (match r with
    | Ok how -> pr "ok %s: %s" what how
    | Error m -> fail (what ^ " (NOT DELETED)") m);
    R.return ()

  let cleanup ch =
    let rec each f = function
      | [] -> R.return ()
      | x :: l ->
          let* () = f x in
          each f l
    in
    let* () =
      each
        (fun subscription ->
          delete ch ("DeleteSubscription " ^ subscription) (fun ch ->
              unary ~wait_for_ready:true ch Rpc.Subscriber.delete_subscription
                ~params:[ ("subscription", subscription) ]
                (V1.DeleteSubscriptionRequest.make ~subscription ())))
        (List.rev !subscriptions)
    in
    each
      (fun topic ->
        delete ch ("DeleteTopic " ^ topic) (fun ch ->
            unary ~wait_for_ready:true ch Rpc.Publisher.delete_topic
              ~params:[ ("topic", topic) ]
              (V1.DeleteTopicRequest.make ~topic ())))
      (List.rev !topics)

  (* The project's topics and subscriptions named gcloud-ocaml-check-sub-*
     (every page). *)
  let list_leftovers ch =
    let ours name =
      match String.rindex_opt name '/' with
      | Some i ->
          let n = String.sub name (i + 1) (String.length name - i - 1) in
          String.length n >= String.length check_prefix
          && String.sub n 0 (String.length check_prefix) = check_prefix
      | None -> false
    in
    let project_name = "projects/" ^ project in
    let rec topics token acc =
      let* (r : V1.ListTopicsResponse.t) =
        unary ~wait_for_ready:true ch Rpc.Publisher.list_topics
          ~params:[ ("project", project_name) ]
          (V1.ListTopicsRequest.make ~project:project_name ~page_size:1000
             ~page_token:token ())
      in
      let acc =
        acc
        @ List.filter ours (List.map (fun (t : V1.Topic.t) -> t.name) r.topics)
      in
      if r.next_page_token = "" then R.return acc
      else topics r.next_page_token acc
    in
    let rec subscriptions token acc =
      let* (r : V1.ListSubscriptionsResponse.t) =
        unary ~wait_for_ready:true ch Rpc.Subscriber.list_subscriptions
          ~params:[ ("project", project_name) ]
          (V1.ListSubscriptionsRequest.make ~project:project_name
             ~page_size:1000 ~page_token:token ())
      in
      let acc =
        acc
        @ List.filter ours
            (List.map (fun (t : V1.Subscription.t) -> t.name) r.subscriptions)
      in
      if r.next_page_token = "" then R.return acc
      else subscriptions r.next_page_token acc
    in
    let* r =
      attempt (fun () ->
          let* t = topics "" [] in
          let* s = subscriptions "" [] in
          R.return (t, s))
    in
    (match r with
    | Ok (t, s) ->
        pr "listing %s*: topics [%s], subscriptions [%s]" check_prefix
          (String.concat " " t) (String.concat " " s)
    | Error e -> fail "listing" (error_to_string e));
    R.return (match r with Ok l -> l | Error _ -> ([], []))

  (* {1 Helpers} *)

  (* Polls [pred] every 0.2 s for at most [within] seconds. *)
  let poll ~within pred =
    let until = Unix.gettimeofday () +. within in
    let rec go () =
      if pred () then R.return true
      else if Unix.gettimeofday () > until then R.return false
      else
        let* () = R.sleep 0.2 in
        go ()
    in
    go ()

  (* What a scenario's subscribers reported. *)
  let on_event scn (e : P.event) =
    match e with
    | Stream_ended { stream; status; reopen_in } ->
        pr "  %s: stream %d ended: %s, %s" scn stream (show_status status)
          (match reopen_in with
          | Some d -> Printf.sprintf "reopened in %.2f s" d
          | None -> "not reopened")
    | Properties { exactly_once; ordering } ->
        pr "  %s: properties: exactly-once %b, ordering %b" scn exactly_once
          ordering
    | Handler_failed (_, e) ->
        pr "  %s: handler failed: %s" scn (Printexc.to_string e)
    | Ack_failed (m, f) ->
        pr "  %s: ack of %s failed: %s" scn m.data
          (match f with
          | Gcloud_pubsub.Invalid_ack_id -> "invalid ack id"
          | Transient r -> "transient " ^ r
          | Other_failure r -> "other " ^ r)
    | Ack_request_failed e ->
        pr "  %s: ack request failed: %s" scn (error_to_string e)
    | Lease_expired m -> pr "  %s: lease of %s expired" scn m.data
    | Stream_opened _ -> ()

  let show_stats (st : P.stats) =
    Printf.sprintf
      "received %d, acked %d, nacked %d, handled %d, failed %d, extensions %d, \
       expired %d, streams %d, stream requests %d, unary %d, max running %d, \
       max held %d"
      st.received st.acked st.nacked st.handled st.failed st.extensions
      st.expired st.streams_opened st.stream_requests st.unary_requests
      st.max_running st.max_held

  let count tbl k = Option.value ~default:0 (Hashtbl.find_opt tbl k)
  let incr_count tbl k = Hashtbl.replace tbl k (count tbl k + 1)

  let start ?(settings = P.default) ?ended ch scn sub handler =
    let on_event e =
      (match (e, ended) with P.Stream_ended _, Some r -> incr r | _ -> ());
      on_event scn e
    in
    R.unscope (S.start ~settings ~on_event ch sub handler)

  let stop scn s =
    let t = Unix.gettimeofday () in
    let* () = S.stop ~grace:5. s in
    pr "  %s: stopped in %.2f s; %s" scn
      (Unix.gettimeofday () -. t)
      (show_stats (S.stats s));
    R.return ()

  (* {1 Scenarios} *)

  let basic ch =
    let scn = "basic" in
    let* topic, sub = create_pair ch scn () in
    let n = 20 in
    let seen = Hashtbl.create 16 in
    let s =
      start ch scn sub (fun m ->
          incr_count seen m.data;
          R.return ())
    in
    let* () = publish ch topic (List.init n (Printf.sprintf "basic %d")) in
    let* ok = poll ~within:60. (fun () -> Hashtbl.length seen = n) in
    expect scn ok (Printf.sprintf "%d of %d received" (Hashtbl.length seen) n);
    (* Beyond their deadline (10 s): none comes back. *)
    let* () = R.sleep 15. in
    let dups = Hashtbl.fold (fun _ c acc -> acc + c - 1) seen 0 in
    let st = S.stats s in
    pr "  %s: %d of %d received, %d delivered again" scn (Hashtbl.length seen) n
      dups;
    expect scn (dups = 0) "delivered again";
    expect scn (st.acked = n) (Printf.sprintf "%d acked" st.acked);
    stop scn s

  let nack ch =
    let scn = "nack" in
    let* topic, sub = create_pair ch scn () in
    let times = ref [] and ack_ids = ref [] in
    (* The second delivery's handler nacks the first delivery's ack id
       (a unary ModifyAckDeadline of 0 s), and waits 5 s: a third delivery
       would show that a nack of an earlier delivery reaches the next
       one. *)
    let s =
      start ch scn sub (fun m ->
          times := Unix.gettimeofday () :: !times;
          ack_ids := m.ack_id :: !ack_ids;
          match List.length !times with
          | 1 -> R.fail (Failure "nacked once")
          | 2 ->
              let first = List.nth !ack_ids 1 in
              let* r =
                attempt (fun () ->
                    unary ch Rpc.Subscriber.modify_ack_deadline
                      ~params:[ ("subscription", sub) ]
                      (V1.ModifyAckDeadlineRequest.make ~subscription:sub
                         ~ack_ids:[ first ] ~ack_deadline_seconds:0 ()))
              in
              pr "  %s: the first delivery's ack id nacked again: %s" scn
                (match r with Ok () -> "ok" | Error e -> error_to_string e);
              R.sleep 5.
          | _ -> R.return ())
    in
    let* () = publish ch topic [ "nack" ] in
    let* ok = poll ~within:60. (fun () -> (S.stats s).acked >= 1) in
    expect scn ok "not delivered again and acked";
    let* () = R.sleep 3. in
    (match List.rev !times with
    | t1 :: t2 :: _ ->
        pr "  %s: delivered again %.2f s after the nack" scn (t2 -. t1)
    | _ -> ());
    (match List.rev !ack_ids with
    | a1 :: a2 :: _ ->
        pr "  %s: the deliveries' ack ids are %s" scn
          (if a1 = a2 then "equal" else "different")
    | _ -> ());
    pr "  %s: %d deliveries" scn (List.length !times);
    expect scn (List.length !times >= 2) "not delivered again";
    stop scn s

  let lease ch =
    let scn = "lease" in
    let* topic, sub = create_pair ch scn () in
    let deliveries = ref 0 in
    let s =
      start ch scn sub (fun _ ->
          incr deliveries;
          R.sleep 25.)
    in
    let* () = publish ch topic [ "slow" ] in
    let* ok = poll ~within:60. (fun () -> (S.stats s).acked >= 1) in
    expect scn ok "not acked";
    (* Beyond the deadline: not delivered again. *)
    let* () = R.sleep 12. in
    let st = S.stats s in
    pr "  %s: %d deliveries, %d extensions" scn !deliveries st.extensions;
    expect scn (!deliveries = 1) "delivered again";
    expect scn (st.extensions >= 2) "not extended";
    stop scn s

  let flow ch =
    let scn = "flow" in
    let* topic, sub = create_pair ch scn () in
    let n = 10 in
    let running = ref 0 and max_running = ref 0 and handled = ref 0 in
    let max_held = ref 0 in
    let sr = ref None in
    let s =
      start ~settings:{ P.default with max_outstanding = 2 } ch scn sub
        (fun _ ->
          incr running;
          max_running := max !max_running !running;
          Option.iter (fun s -> max_held := max !max_held (fst (S.held s))) !sr;
          let* () = R.sleep 1. in
          decr running;
          incr handled;
          R.return ())
    in
    sr := Some s;
    let* () = publish ch topic (List.init n (Printf.sprintf "flow %d")) in
    let* ok = poll ~within:90. (fun () -> !handled >= n) in
    expect scn ok (Printf.sprintf "%d of %d handled" !handled n);
    let st = S.stats s in
    pr "  %s: at most %d running, %d held (%d in stats)" scn !max_running
      !max_held st.max_held;
    expect scn (!max_running <= 2 && st.max_held <= 2) "more than 2";
    stop scn s

  let ordered ch =
    let scn = "ordered" in
    let* topic, sub = create_pair ch scn ~ordering:true () in
    let a = List.init 10 (Printf.sprintf "a%d")
    and b = List.init 5 (Printf.sprintf "b%d") in
    let order = Hashtbl.create 4 and busy = Hashtbl.create 4 in
    let overlap = ref false and deliveries = ref 0 in
    let firsts = Hashtbl.create 16 in
    let s =
      start ch scn sub (fun m ->
          incr deliveries;
          let key = m.ordering_key in
          if Hashtbl.mem busy key then overlap := true;
          Hashtbl.replace busy key ();
          if not (Hashtbl.mem firsts m.data) then (
            Hashtbl.replace firsts m.data ();
            Hashtbl.replace order key
              (m.data :: Option.value ~default:[] (Hashtbl.find_opt order key)));
          let* () = R.sleep (Random.float 0.3) in
          Hashtbl.remove busy key;
          R.return ())
    in
    let* () = publish ch topic ~key:"a" a in
    let* () = publish ch topic ~key:"b" b in
    let* ok = poll ~within:60. (fun () -> Hashtbl.length firsts = 15) in
    expect scn ok (Printf.sprintf "%d of 15 received" (Hashtbl.length firsts));
    let got k =
      List.rev (Option.value ~default:[] (Hashtbl.find_opt order k))
    in
    pr "  %s: a: %s; b: %s; %d deliveries" scn
      (String.concat " " (got "a"))
      (String.concat " " (got "b"))
      !deliveries;
    expect scn (got "a" = a && got "b" = b) "out of order";
    expect scn (not !overlap) "a key's messages at once";
    expect scn (S.properties s = Some (false, true)) "ordering not told";
    stop scn s

  let exactly_once ch =
    let scn = "exactly-once" in
    let* topic, sub = create_pair ch scn ~exactly_once:true () in
    let s = R.unscope (S.create ~on_event:(on_event scn) ch sub) in
    let* () = publish ch topic [ "e0"; "e1"; "e2"; "e3" ] in
    let show = function
      | P.Acked -> "acked"
      | Failed Gcloud_pubsub.Invalid_ack_id -> "invalid ack id"
      | Failed (Transient r) -> "transient " ^ r
      | Failed (Other_failure r) -> "other " ^ r
      | Expired -> "expired"
    in
    (* A unary Acknowledge: Google's answer. *)
    let acknowledge what (m : Gcloud_pubsub.message) =
      let* r =
        attempt (fun () ->
            unary ch Rpc.Subscriber.acknowledge
              ~params:[ ("subscription", sub) ]
              (V1.AcknowledgeRequest.make ~subscription:sub
                 ~ack_ids:[ m.ack_id ] ()))
      in
      (match r with
      | Ok () -> pr "  %s: unary Acknowledge of %s: ok" scn what
      | Error (G.Error e as exn) ->
          pr "  %s: unary Acknowledge of %s: %s; %s" scn what
            (error_to_string exn)
            (match
               match e with
               | G.Api e -> Gcloud_pubsub.ack_failures e
               | _ -> None
             with
            | None | Some [] -> "no ack id failure"
            | Some l ->
                String.concat ", "
                  (List.map
                     (fun (_, f) ->
                       match f with
                       | Gcloud_pubsub.Invalid_ack_id -> "invalid ack id"
                       | Transient r -> "transient " ^ r
                       | Other_failure r -> "other " ^ r)
                     l))
      | Error e ->
          pr "  %s: unary Acknowledge of %s: %s" scn what (error_to_string e));
      R.return ()
    in
    let results = ref [] and nacked = ref None and acked = ref None in
    let rec take n =
      if n = 0 then R.return ()
      else
        let* m = S.next s in
        match m with
        | None -> R.return ()
        | Some m when !nacked = None ->
            S.nack s m;
            nacked := Some m;
            take n
        | Some m ->
            let t = Unix.gettimeofday () in
            let* r = S.ack s m in
            results := (m.data, r, Unix.gettimeofday () -. t) :: !results;
            if !acked = None then acked := Some m;
            take (n - 1)
    in
    (* At most 60 s: then the subscriber is stopped, and next returns
       None. *)
    let finished = ref false in
    let* r =
      let r = ref (Ok ()) in
      let* () =
        R.all
          [
            (fun () ->
              let* x = attempt (fun () -> take 4) in
              r := x;
              finished := true;
              R.return ());
            (fun () ->
              let* ok = poll ~within:60. (fun () -> !finished) in
              if ok then R.return ()
              else (
                fail scn "60 s without 4 messages";
                S.stop ~grace:0. s));
          ]
      in
      R.return !r
    in
    (match r with Ok () -> () | Error e -> fail scn (error_to_string e));
    List.iter
      (fun (d, r, t) -> pr "  %s: %s: %s in %.2f s" scn d (show r) t)
      (List.rev !results);
    expect scn
      (List.length !results = 4
      && List.for_all (fun (_, r, _) -> r = P.Acked) !results)
      "not all acked";
    let st = S.stats s in
    pr "  %s: %d unary calls, %d requests on the stream" scn st.unary_requests
      st.stream_requests;
    let* () =
      match !acked with
      | Some m -> acknowledge "an id acked" m
      | None -> R.return ()
    in
    let* () =
      match !nacked with
      | Some m -> acknowledge "an id nacked" m
      | None -> R.return ()
    in
    expect scn (S.properties s = Some (true, false)) "exactly-once not told";
    stop scn s

  let shutdown ch =
    let scn = "shutdown" in
    let* topic, sub = create_pair ch scn () in
    let n = 10 in
    let s =
      start ~settings:{ P.default with max_concurrency = 2 } ch scn sub
        (fun _ -> R.sleep 60.)
    in
    let* () = publish ch topic (List.init n (Printf.sprintf "shutdown %d")) in
    let* ok = poll ~within:60. (fun () -> S.running s = 2) in
    expect scn ok "handlers not running";
    let t = Unix.gettimeofday () in
    let* () = S.stop ~grace:3. s in
    let took = Unix.gettimeofday () -. t in
    let st = S.stats s in
    pr "  %s: stopped in %.2f s with 2 handlers running; %s" scn took
      (show_stats st);
    expect scn (took >= 3. && took < 15.) "grace";
    expect scn (st.acked = 0) "acked";
    let seen = Hashtbl.create 16 in
    let s2 =
      start ch (scn ^ " (second)") sub (fun m ->
          incr_count seen m.data;
          R.return ())
    in
    let t = Unix.gettimeofday () in
    let* ok = poll ~within:60. (fun () -> Hashtbl.length seen = n) in
    pr "  %s: the second subscriber received %d of %d in %.2f s" scn
      (Hashtbl.length seen) n
      (Unix.gettimeofday () -. t);
    expect scn ok "not received again";
    stop (scn ^ " (second)") s2

  (* A subscriber whose fibre is cancelled (Eio's subscribe) with a handler
     running: the handler finishes and its message is acked; the messages
     waiting, nacked, come to a second subscriber at once. *)
  let graceful ch =
    match R.subscribe_until with
    | None ->
        pr "  graceful: Eio only, skipped";
        R.return ()
    | Some subscribe_until ->
        let scn = "graceful" in
        let* topic, sub = create_pair ch scn () in
        let n = 4 in
        let* () =
          publish ch topic (List.init n (Printf.sprintf "graceful %d"))
        in
        let started = ref 0 and finished = ref 0 and t = ref 0. in
        let* () =
          subscribe_until
            ~settings:{ P.default with max_concurrency = 1 }
            ~grace:10. ch sub
            (fun _ ->
              incr started;
              let* () = R.sleep 2. in
              incr finished;
              R.return ())
            ~until:(fun () ->
              let* ok = poll ~within:60. (fun () -> !started >= 1) in
              expect scn ok "no handler started";
              t := Unix.gettimeofday ();
              R.return ())
        in
        let took = Unix.gettimeofday () -. !t in
        pr
          "  %s: cancelled with a handler running, stopped in %.2f s; %d \
           handlers started, %d finished"
          scn took !started !finished;
        expect scn (!started >= 1 && !finished = !started) "handler cut";
        expect scn (took < 10.) "grace";
        let seen = Hashtbl.create 8 in
        let s2 =
          start ch (scn ^ " (second)") sub (fun m ->
              incr_count seen m.data;
              R.return ())
        in
        let expected = n - !finished in
        let t = Unix.gettimeofday () in
        let* _ = poll ~within:30. (fun () -> Hashtbl.length seen >= expected) in
        pr "  %s: the second subscriber received %d of %d in %.2f s" scn
          (Hashtbl.length seen) expected
          (Unix.gettimeofday () -. t);
        (* The acked ones do not come back. *)
        let* () = R.sleep 3. in
        expect scn (Hashtbl.length seen = expected) "acked or lost messages";
        stop (scn ^ " (second)") s2

  (* Idle streams: kept open by heartbeats; without them (a heartbeat of
     1000 s), what Pub/Sub does. *)
  let idle ch =
    let scn = "idle" in
    let* _topic, sub = create_pair ch scn () in
    let ended = ref 0 and ended' = ref 0 in
    let s = start ~ended ch scn sub (fun _ -> R.return ()) in
    let s' =
      start ~settings:{ P.default with heartbeat = 1000. }
        ~ended:ended' ch (scn ^ " (no heartbeat)") sub (fun _ -> R.return ())
    in
    let* () = R.sleep 75. in
    let st = S.stats s and st' = S.stats s' in
    pr
      "  %s: with heartbeats: %d stream ends, %d requests; without: %d stream \
       ends, %d streams opened"
      scn !ended st.stream_requests !ended' st'.streams_opened;
    expect scn (!ended = 0 && st.streams_opened = 1) "stream ended";
    expect scn (st.stream_requests >= 2) "no heartbeat";
    let* () = stop scn s in
    stop (scn ^ " (no heartbeat)") s'

  let missing ch =
    let scn = "missing" in
    let sub = subscription_name "missing" in
    let s = start ch scn sub (fun _ -> R.return ()) in
    let result = ref None in
    let* () =
      R.all
        [
          (fun () ->
            let* r = attempt (fun () -> S.wait s) in
            result := Some r;
            R.return ());
          (fun () ->
            let* ok = poll ~within:30. (fun () -> !result <> None) in
            if ok then R.return () else S.stop ~grace:0. s);
        ]
    in
    (match !result with
    | Some (Error (G.Error e as exn)) ->
        pr "  %s: %s" scn (error_to_string exn);
        expect scn
          (Status.code_of_error e = Some Code.Not_found)
          "not NOT_FOUND"
    | Some (Error e) -> fail scn (error_to_string e)
    | Some (Ok ()) -> fail scn "no error"
    | None -> fail scn "still running");
    R.return ()

  let scenarios =
    [
      ("basic", basic);
      ("nack", nack);
      ("lease", lease);
      ("flow", flow);
      ("ordered", ordered);
      ("exactly-once", exactly_once);
      ("shutdown", shutdown);
      ("graceful", graceful);
      ("idle", idle);
      ("missing", missing);
    ]

  (* GCLOUD_CHECK_SWEEP=1: instead of the scenarios, deletes the
     project's topics and subscriptions named gcloud-ocaml-check-sub-*,
     those of a run that could not clean up (killed). Not while another
     run is going. The cleanup below deletes them. *)
  let sweep ch =
    let* t, s = list_leftovers ch in
    topics := t;
    subscriptions := s;
    R.return ()

  let main () =
    let sweeping = Sys.getenv_opt "GCLOUD_CHECK_SWEEP" = Some "1" in
    if sweeping then pr "subscriber live check (%s): sweep" R.name
    else pr "subscriber live check (%s): resources %s-*" R.name prefix;
    let* ch = R.channel () in
    let* () =
      if sweeping then sweep ch
      else
        R.all
          (List.map
             (fun (name, f) () ->
               let t = Unix.gettimeofday () in
               let* r = attempt (fun () -> f ch) in
               (match r with
               | Ok () -> pr "done %s (%.1f s)" name (Unix.gettimeofday () -. t)
               | Error e -> fail name (error_to_string e));
               R.return ())
             scenarios)
    in
    (* Cleanup, whatever happened (a create that failed here may have
       succeeded at the server). *)
    let* () = cleanup ch in
    let* _ = list_leftovers ch in
    pr "connections opened: %d" (R.Channel.connections_opened ch);
    let* () = R.Channel.shutdown ~grace:2. ch in
    pr "%s"
      (if !failures = 0 then "all passed"
       else Printf.sprintf "%d FAILED" !failures);
    R.return (if !failures = 0 then 0 else 1)
end

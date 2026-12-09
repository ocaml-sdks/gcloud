(* Gcloud_pubsub on Fake_pubsub in virtual time (Harness), written once
   for every runner: admin, publishing, the batching publisher
   (thresholds, concurrency, ordering keys, failure and resume, flush,
   close, overflow) and the subscriber loop (leases, acks, nacks,
   redelivery, bounded concurrency, flow control, ordering, exactly-once
   ack failures, pull failures, stop). The output is the same for every
   runner. *)

module G = Gcloud_runtime
module Ps = Gcloud_pubsub
module V1 = Gcloud_pubsub_v1
module F = Fake_pubsub

module type T = sig
  include Ps.S with type client = unit

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val sleep : float -> unit io
  val now : unit -> float

  val use : 'a scoped -> 'a
  (** In the scenario's scope. *)

  val spawn : (unit -> unit io) -> unit
  (** In the scenario's scope. *)
end

module Make (P : T) = struct
  let ( let* ) = P.bind
  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let c = ()
  let model () = !Harness.model

  let rec iter f = function
    | [] -> P.return ()
    | x :: l ->
        let* () = f x in
        iter f l

  let attempt f =
    P.catch
      (fun () -> P.bind (f ()) (fun v -> P.return (Ok v)))
      (fun e -> P.return (Error e))

  let describe = function
    | Ok _ -> "ok"
    | Error e when Ps.is_not_found e -> "NOT_FOUND"
    | Error e when Ps.is_already_exists e -> "ALREADY_EXISTS"
    | Error (G.Error (Api { status = Some s; _ })) -> s
    | Error (Ps.Paused k) -> "Paused " ^ k
    | Error Ps.Overflow -> "Overflow"
    | Error Ps.Closed -> "Closed"
    | Error (Invalid_argument m) -> "Invalid_argument: " ^ m
    | Error e -> Printexc.to_string e

  let await_all ps =
    let rec go acc = function
      | [] -> P.return (List.rev acc)
      | p :: l ->
          let* r = attempt (fun () -> P.await p) in
          go (r :: acc) l
    in
    go [] ps

  let summary rs =
    let tbl = Hashtbl.create 7 in
    List.iter
      (fun r ->
        let d = describe r in
        Hashtbl.replace tbl d
          (1 + Option.value ~default:0 (Hashtbl.find_opt tbl d)))
      rs;
    String.concat ", "
      (List.map
         (fun (d, n) -> Printf.sprintf "%d %s" n d)
         (List.sort compare
            (Hashtbl.fold (fun d n acc -> (d, n) :: acc) tbl [])))

  let batches () =
    String.concat " "
      (List.rev_map
         (fun (k, n) ->
           if k = "" then string_of_int n else Printf.sprintf "%s:%d" k n)
         (model ()).F.publishes)

  let setup ?(sub = true) ?exactly_once ?ordering ?dead_letter
      ?(ack_deadline = 10) () =
    Harness.reset ();
    let* _ = P.create_topic c "t" in
    if sub then
      let* _ =
        P.create_subscription ?exactly_once ?ordering ?dead_letter ~ack_deadline
          c ~topic:"t" "s"
      in
      P.return ()
    else P.return ()

  let t0 = ref 0.
  let start_clock () = t0 := P.now ()
  let elapsed () = P.now () -. !t0

  (* Admin *)

  let admin () =
    pr "== admin";
    Harness.reset ();
    pr "names: %s %s %s"
      (Ps.topic_name ~project:"p" "t")
      (Ps.subscription_name ~project:"p" "projects/q/subscriptions/s")
      (Ps.snapshot_name ~project:"p" "n");
    pr "emulator: %s, none: %b"
      (Option.value ~default:"-"
         (Ps.emulator_base_url
            ~getenv:(function
              | "PUBSUB_EMULATOR_HOST" -> Some "[::1]:8432" | _ -> None)
            ()))
      (Ps.emulator_base_url ~getenv:(fun _ -> None) () = None);
    let* tp =
      P.create_topic
        ~labels:[ ("env", "test") ]
        ~message_retention:(Ptime.Span.of_int_s 600) c "t"
    in
    pr "topic %s, labels %d, retention %s" tp.name
      (G.String_map.cardinal tp.labels)
      (Option.fold ~none:"-" ~some:G.duration_to_string
         tp.message_retention_duration);
    let* r = attempt (fun () -> P.create_topic c "t") in
    pr "again: %s" (describe r);
    let* _ = P.create_topic c "projects/p/topics/t2" in
    let* _ = P.create_topic c "dl" in
    let* a = P.topic_exists c "t2" in
    let* b = P.topic_exists c "nope" in
    pr "exists: %b %b" a b;
    let* n = P.fold_topics ~page_size:1 c (fun n _ -> P.return (n + 1)) 0 in
    pr "topics, pages of 1: %d" n;
    let* s =
      P.create_subscription
        ~delivery:
          (Push
             {
               endpoint = "https://example.invalid/push";
               attributes = [ ("x-goog-version", "v1") ];
               oidc = Some ("sa@p.iam.gserviceaccount.com", "aud");
               unwrapped = true;
             })
        ~ack_deadline:30 ~message_retention:(Ptime.Span.of_int_s 3600)
        ~retain_acked:true ~filter:{|attributes.kind = "a"|}
        ~dead_letter:("dl", 7)
        ~retry_backoff:(Ptime.Span.of_int_s 10, Ptime.Span.of_int_s 60)
        ~exactly_once:true ~ordering:true ~expiration:None
        ~labels:[ ("a", "b") ]
        c ~topic:"t" "push"
    in
    pr "subscription %s on %s" s.name s.topic;
    (match s.push_config with
    | Some pc ->
        pr "  push %s, attributes %d, oidc %s/%s, no wrapper %b"
          pc.push_endpoint
          (G.String_map.cardinal pc.attributes)
          (Option.fold ~none:"-"
             ~some:(fun (o : V1.Oidc_token.t) -> o.service_account_email)
             pc.oidc_token)
          (Option.fold ~none:"-"
             ~some:(fun (o : V1.Oidc_token.t) -> o.audience)
             pc.oidc_token)
          (match pc.wrapper with Some (No_wrapper _) -> true | _ -> false)
    | None -> pr "  no push config");
    pr "  ack deadline %d, retention %s, retain acked %b, filter %s"
      s.ack_deadline_seconds
      (Option.fold ~none:"-" ~some:G.duration_to_string
         s.message_retention_duration)
      s.retain_acked_messages s.filter;
    (match s.dead_letter_policy with
    | Some d ->
        pr "  dead letter %s after %d" d.dead_letter_topic
          d.max_delivery_attempts
    | None -> pr "  no dead letter");
    (match s.retry_policy with
    | Some r ->
        pr "  retry %s..%s"
          (Option.fold ~none:"-" ~some:G.duration_to_string r.minimum_backoff)
          (Option.fold ~none:"-" ~some:G.duration_to_string r.maximum_backoff)
    | None -> pr "  no retry policy");
    pr "  exactly once %b, ordering %b, expiration %s, labels %d"
      s.enable_exactly_once_delivery s.enable_message_ordering
      (match s.expiration_policy with
      | Some { ttl = None } -> "never"
      | Some { ttl = Some d } -> G.duration_to_string d
      | None -> "default")
      (G.String_map.cardinal s.labels);
    let* s = P.create_subscription c ~topic:"t" "s" in
    pr "pull subscription: push %b, ack deadline %d" (s.push_config <> None)
      s.ack_deadline_seconds;
    let* r = attempt (fun () -> P.create_subscription c ~topic:"nope" "s3") in
    pr "on a missing topic: %s" (describe r);
    let* n =
      P.fold_subscriptions ~page_size:1 c (fun n _ -> P.return (n + 1)) 0
    in
    pr "subscriptions: %d" n;
    let* ids = P.publish c "t" [ Ps.outgoing "a"; Ps.outgoing "b" ] in
    pr "published %s" (String.concat "," ids);
    let* sn =
      P.create_snapshot ~labels:[ ("k", "v") ] c ~subscription:"s" "snap"
    in
    pr "snapshot %s" sn.name;
    let* ms = P.pull c "s" in
    let* f = P.ack c "s" (List.map (fun (m : Ps.message) -> m.ack_id) ms) in
    pr "pulled %d, ack failures %d, unacked %d" (List.length ms) (List.length f)
      (F.unacked (model ()) "projects/p/subscriptions/s");
    let* () = P.seek_to_snapshot c "s" ~snapshot:"snap" in
    pr "seek to snapshot: unacked %d"
      (F.unacked (model ()) "projects/p/subscriptions/s");
    let* ms = P.pull c "s" in
    let* _ = P.ack c "s" (List.map (fun (m : Ps.message) -> m.ack_id) ms) in
    let* () = P.seek_to_time c "s" Ptime.epoch in
    pr "seek to the epoch: unacked %d"
      (F.unacked (model ()) "projects/p/subscriptions/s");
    let* n = P.fold_snapshots c (fun n _ -> P.return (n + 1)) 0 in
    pr "snapshots: %d" n;
    let* () = P.delete_snapshot c "snap" in
    let* () = P.delete_subscription c "push" in
    let* () = P.delete_topic c "t2" in
    let* r = attempt (fun () -> P.get_topic c "t2") in
    let* r' = attempt (fun () -> P.delete_subscription c "push") in
    pr "deleted: %s %s" (describe r) (describe r');
    let* r = attempt (fun () -> P.get_subscription c "s") in
    pr "get s: %s" (describe r);
    P.return ()

  (* Publishing, one request *)

  let publishing () =
    pr "== publish";
    let* () = setup () in
    let* ids =
      P.publish c "t"
        [
          Ps.outgoing
            ~attributes:[ ("k", "v") ]
            ~ordering_key:"o" "\x00\xff bytes";
          Ps.outgoing ~ordering_key:"o" "";
        ]
    in
    pr "ids %s" (String.concat "," ids);
    let* id = P.publish_one ~attributes:[ ("a", "1") ] c "t" "one" in
    pr "one: %s" id;
    let* r =
      attempt (fun () ->
          P.publish c "t" [ Ps.outgoing ~ordering_key:"a" "x"; Ps.outgoing "y" ])
    in
    pr "mixed keys: %s" (describe r);
    let* ms = P.pull ~max_messages:10 c "s" in
    List.iter
      (fun (m : Ps.message) ->
        pr "  %s %S key %S attributes %s attempt %s" m.id m.data m.ordering_key
          (String.concat ","
             (List.map (fun (k, v) -> k ^ "=" ^ v) m.attributes))
          (Option.fold ~none:"-" ~some:string_of_int m.delivery_attempt))
      ms;
    pr "size of a 3-byte message with an attribute: %d"
      (Ps.size (Ps.outgoing ~attributes:[ ("k", "v") ] "abc"));
    P.return ()

  (* The batching publisher *)

  let settings ?(max_messages = 10) ?(max_bytes = 1_000_000) ?(max_delay = 0.01)
      ?(max_requests = 10) ?(max_pending_bytes = 100_000_000) () =
    {
      Ps.Batching.max_messages;
      max_bytes;
      max_delay;
      max_requests;
      max_pending_bytes;
    }

  let publisher () =
    pr "== publisher: count, bytes, delay";
    let* () = setup () in
    start_clock ();
    let p =
      P.use (P.Publisher.create ~settings:(settings ~max_delay:1. ()) c "t")
    in
    let ps =
      List.init 25 (fun i ->
          P.Publisher.publish p (Ps.outgoing (string_of_int i)))
    in
    let* rs = await_all ps in
    pr "25 messages, 10 per batch: %s; batches %s; all at %.2f s" (summary rs)
      (batches ()) (elapsed ());
    let ids = List.filter_map Result.to_option rs in
    pr "ids in order: %b"
      (List.sort compare (List.map int_of_string ids)
      = List.map int_of_string ids);
    let* () = setup () in
    let msg = Ps.outgoing (String.make 200 'x') in
    pr "size of one: %d" (Ps.size msg);
    let p =
      P.use
        (P.Publisher.create
           ~settings:(settings ~max_bytes:1000 ~max_delay:0.5 ())
           c "t")
    in
    let ps = List.init 7 (fun _ -> P.Publisher.publish p msg) in
    let* rs = await_all ps in
    pr "7 of them, at most 1000 bytes: %s; batches %s" (summary rs) (batches ());
    let* () = setup () in
    start_clock ();
    let p =
      P.use (P.Publisher.create ~settings:(settings ~max_delay:0.25 ()) c "t")
    in
    let* id = P.await (P.Publisher.publish p (Ps.outgoing "one")) in
    pr "one message: id %s at %.2f s (delay 0.25, latency 0.05)" id (elapsed ());
    pr "== publisher: requests in flight";
    let* () = setup () in
    !Harness.model.delay_publish <- 1.;
    start_clock ();
    let p =
      P.use
        (P.Publisher.create
           ~settings:(settings ~max_messages:1 ~max_requests:3 ())
           c "t")
    in
    let ps =
      List.init 9 (fun i ->
          P.Publisher.publish p (Ps.outgoing (string_of_int i)))
    in
    let* () = P.Publisher.flush p in
    let* rs = await_all ps in
    pr
      "9 batches of 1, 3 at once, 1 s each: %s, at most %d in flight, done at \
       %.2f s"
      (summary rs) Harness.counters.max_publishing (elapsed ());
    P.return ()

  let ordering () =
    pr "== publisher: ordering keys";
    let* () = setup ~ordering:true () in
    !Harness.model.delay_publish <- 0.3;
    let p =
      P.use (P.Publisher.create ~settings:(settings ~max_messages:2 ()) c "t")
    in
    let ps =
      List.init 12 (fun i ->
          let key =
            if i mod 3 = 0 then "" else if i mod 3 = 1 then "a" else "b"
          in
          P.Publisher.publish p
            (Ps.outgoing ~ordering_key:key (Printf.sprintf "%s%02d" key i)))
    in
    let* () = P.Publisher.flush p in
    let* rs = await_all ps in
    pr "12 messages, keys a, b and none: %s; per key at most %d in flight"
      (summary rs) Harness.counters.max_per_key;
    let* ms = P.pull ~max_messages:100 c "s" in
    let order key =
      List.filter_map
        (fun (m : Ps.message) ->
          if m.ordering_key = key then Some m.data else None)
        ms
    in
    pr "a: %s; b: %s"
      (String.concat " " (order "a"))
      (String.concat " " (order "b"));
    pr "== publisher: a failure pauses its key";
    let* () = setup () in
    !Harness.model.failing_key <- Some "a";
    let p =
      P.use (P.Publisher.create ~settings:(settings ~max_messages:2 ()) c "t")
    in
    let pa =
      List.init 5 (fun i ->
          P.Publisher.publish p
            (Ps.outgoing ~ordering_key:"a" (string_of_int i)))
    in
    let pb =
      List.init 3 (fun i ->
          P.Publisher.publish p
            (Ps.outgoing ~ordering_key:"b" (string_of_int i)))
    in
    let* ra = await_all pa in
    let* rb = await_all pb in
    pr "a: %s" (String.concat ", " (List.map describe ra));
    pr "b: %s" (summary rb);
    let* r =
      attempt (fun () ->
          P.await (P.Publisher.publish p (Ps.outgoing ~ordering_key:"a" "late")))
    in
    pr "a again: %s" (describe r);
    !Harness.model.failing_key <- None;
    P.Publisher.resume p "a";
    let* r =
      attempt (fun () ->
          P.await
            (P.Publisher.publish p (Ps.outgoing ~ordering_key:"a" "resumed")))
    in
    pr "a resumed: %s" (describe r);
    pr "== publisher: an unordered failure";
    let* () = setup () in
    !Harness.model.publish_fails <- 1;
    let p =
      P.use (P.Publisher.create ~settings:(settings ~max_messages:2 ()) c "t")
    in
    let ps =
      List.init 4 (fun i ->
          P.Publisher.publish p (Ps.outgoing (string_of_int i)))
    in
    let* rs = await_all ps in
    pr "%s" (String.concat ", " (List.map describe rs));
    P.return ()

  let flush_close () =
    pr "== publisher: flush, close, overflow";
    let* () = setup () in
    start_clock ();
    let p =
      P.use (P.Publisher.create ~settings:(settings ~max_delay:10. ()) c "t")
    in
    let ps =
      List.init 3 (fun i ->
          P.Publisher.publish p (Ps.outgoing (string_of_int i)))
    in
    pr "pending bytes before flush: %d" (P.Publisher.pending_bytes p);
    let* () = P.Publisher.flush p in
    let* rs = await_all ps in
    pr "flushed at %.2f s (delay 10): %s; pending bytes %d" (elapsed ())
      (summary rs)
      (P.Publisher.pending_bytes p);
    let q = P.Publisher.publish p (Ps.outgoing "last") in
    let* () = P.Publisher.close p in
    let* r = attempt (fun () -> P.await q) in
    let* r' =
      attempt (fun () -> P.await (P.Publisher.publish p (Ps.outgoing "after")))
    in
    pr "close sends the last: %s; after: %s" (describe r) (describe r');
    let p =
      P.use
        (P.Publisher.create
           ~settings:(settings ~max_pending_bytes:200 ~max_delay:1. ())
           c "t")
    in
    let ps =
      List.init 4 (fun _ ->
          P.Publisher.publish p (Ps.outgoing (String.make 60 'y')))
    in
    let* () = P.Publisher.close p in
    let* rs = await_all ps in
    pr "4 messages of %d bytes, 200 at most: %s"
      (Ps.size (Ps.outgoing (String.make 60 'y')))
      (summary rs);
    (* Flush returns once what was pending at the call is sent, while another
       fibre keeps publishing (every 5 ms for 5 s: 1,000 messages at most). *)
    pr "== publisher: flush while another fibre publishes";
    start_clock ();
    let p = P.use (P.Publisher.create ~settings:(settings ()) c "t") in
    let stop = ref false and n = ref 0 and sent = ref [] in
    let rec loop () =
      if !stop || !n >= 1000 then P.return ()
      else (
        incr n;
        sent := P.Publisher.publish p (Ps.outgoing (string_of_int !n)) :: !sent;
        let* () = P.sleep 0.005 in
        loop ())
    in
    P.spawn loop;
    P.spawn (fun () ->
        let* () = P.sleep 5. in
        stop := true;
        P.return ());
    let* () = P.sleep 0.1 in
    let before = P.Publisher.publish p (Ps.outgoing "before") in
    let* () = P.Publisher.flush p in
    let at = elapsed () in
    let* r = attempt (fun () -> P.await before) in
    pr
      "flush called at 0.10 s returned %s publishing stopped (5 s); the \
       message before it: %s, %s"
      (if at < 5. then "before" else "after")
      (describe r)
      (if elapsed () = at then "when flush returned" else "later");
    let* () = P.sleep (Float.max 0. (5.1 -. elapsed ())) in
    let* () = P.Publisher.close p in
    let* rs = await_all !sent in
    pr "then: %s" (summary rs);
    P.return ()

  (* The subscriber loop *)

  let sub_settings ?(max_outstanding = 1000)
      ?(max_outstanding_bytes = 100_000_000) ?(max_concurrency = 10)
      ?(pull_max = 100) ?(lease_deadline = 60) ?(max_lease = 3600.)
      ?(nack_on_error = true) () =
    {
      P.Subscriber.max_outstanding;
      max_outstanding_bytes;
      max_concurrency;
      pull_max;
      lease_deadline;
      max_lease;
      ack_delay = 0.1;
      nack_on_error;
      pull_timeout = 90.;
    }

  let publish_n ?(key = fun _ -> "") n =
    let rec go i =
      if i >= n then P.return ()
      else
        let* _ =
          P.publish c "t"
            [ Ps.outgoing ~ordering_key:(key i) (Printf.sprintf "m%03d" i) ]
        in
        go (i + 1)
    in
    go 0

  let stats_line (s : P.Subscriber.stats) =
    Printf.sprintf
      "received %d, acked %d, nacked %d, handled %d, failed %d, extensions %d, \
       max running %d"
      s.received s.acked s.nacked s.handled s.failed s.extensions s.max_running

  (* Wait until [pred], polling every [step] s, at most [limit] s. *)
  let rec until ?(step = 0.5) ?(limit = 600.) pred =
    if pred () || limit <= 0. then P.return ()
    else
      let* () = P.sleep step in
      until ~step ~limit:(limit -. step) pred

  let events = ref []
  let on_event e = events := e :: !events
  let count_events f = List.length (List.filter f !events)

  let subscriber () =
    pr "== subscriber: concurrency, acks";
    let* () = setup () in
    let* () = publish_n 50 in
    start_clock ();
    let seen = Hashtbl.create 64 in
    let s =
      P.use
        (P.Subscriber.start ~settings:(sub_settings ~max_concurrency:5 ()) c "s"
           (fun m ->
             Hashtbl.replace seen m.data ();
             P.sleep 0.5))
    in
    let* () =
      until (fun () -> Hashtbl.length seen = 50 && P.Subscriber.running s = 0)
    in
    let* () = P.Subscriber.stop s in
    let* () = P.Subscriber.wait s in
    pr "50 messages, 5 at once, 0.5 s each: %s; done at %.1f s; unacked %d"
      (stats_line (P.Subscriber.stats s))
      (elapsed ())
      (F.unacked (model ()) "projects/p/subscriptions/s");
    pr "== subscriber: lease extension";
    let* () = setup ~ack_deadline:10 () in
    let* () = publish_n 1 in
    start_clock ();
    let got = ref 0 in
    let s =
      P.use
        (P.Subscriber.start ~settings:(sub_settings ~lease_deadline:20 ()) c "s"
           (fun _ ->
             incr got;
             P.sleep 45.))
    in
    let* () = until (fun () -> !got = 1 && P.Subscriber.running s = 0) in
    let* () = P.Subscriber.stop s in
    pr
      "a 45 s handler, deadline 10 s, extensions of 20 s: delivered %d \
       time(s); %s; modacks %s"
      !got
      (stats_line (P.Subscriber.stats s))
      (String.concat " "
         (List.rev_map
            (fun (d, n) -> Printf.sprintf "%dx%d" d n)
            (model ()).F.modacks));
    pr "== subscriber: nack and redelivery";
    let* () = setup ~dead_letter:("t", 10) () in
    let* () = publish_n 5 in
    let attempts = Hashtbl.create 7 in
    events := [];
    let s =
      P.use
        (P.Subscriber.start ~on_event c "s" (fun m ->
             let a = Option.value ~default:0 m.delivery_attempt in
             Hashtbl.replace attempts m.data a;
             if a < 2 then failwith "first time" else P.return ()))
    in
    let* () = until (fun () -> (P.Subscriber.stats s).handled = 5) in
    let* () = P.Subscriber.stop s in
    pr "5 failing once: %s; attempts seen last %s; handler events %d"
      (stats_line (P.Subscriber.stats s))
      (String.concat ","
         (List.sort compare
            (Hashtbl.fold (fun _ a acc -> string_of_int a :: acc) attempts [])))
      (count_events (function
        | P.Subscriber.Handler_failed _ -> true
        | _ -> false));
    pr "== subscriber: failure without nack";
    let* () = setup () in
    let* () = publish_n 1 in
    start_clock ();
    let times = ref [] in
    let s =
      P.use
        (P.Subscriber.start ~settings:(sub_settings ~nack_on_error:false ())
           c "s" (fun _ ->
             times := elapsed () :: !times;
             if List.length !times = 1 then
               P.bind (P.sleep 1.) (fun () -> failwith "no")
             else P.return ()))
    in
    let* () = until (fun () -> (P.Subscriber.stats s).handled = 1) in
    let* () = P.Subscriber.stop s in
    pr "delivered at %s (deadline 10 s); %s"
      (String.concat ", " (List.rev_map (Printf.sprintf "%.1f") !times))
      (stats_line (P.Subscriber.stats s));
    P.return ()

  let subscriber_more () =
    pr "== subscriber: graceful stop";
    let* () = setup () in
    let* () = publish_n 20 in
    start_clock ();
    let finished = ref 0 in
    let s =
      P.use
        (P.Subscriber.start ~settings:(sub_settings ~max_concurrency:4 ()) c "s"
           (fun _ ->
             let* () = P.sleep 3. in
             incr finished;
             P.return ()))
    in
    let* () = P.sleep 1. in
    let* () = P.Subscriber.stop s in
    pr "stopped at %.1f s: handlers finished %d, running %d; %s; unacked %d"
      (elapsed ()) !finished (P.Subscriber.running s)
      (stats_line (P.Subscriber.stats s))
      (F.unacked (model ()) "projects/p/subscriptions/s");
    let* ms = P.pull ~max_messages:100 c "s" in
    pr "available again at once: %d" (List.length ms);
    pr "== subscriber: flow control";
    let* () = setup () in
    let* () = publish_n 30 in
    let running = ref 0 and held_max = ref 0 in
    let s =
      P.use
        (P.Subscriber.start
           ~settings:(sub_settings ~max_outstanding:7 ~max_concurrency:3 ())
           c "s" (fun _ ->
             incr running;
             held_max := max !held_max !running;
             let* () = P.sleep 1. in
             decr running;
             P.return ()))
    in
    let* () = until (fun () -> (P.Subscriber.stats s).handled = 30) in
    let* () = P.Subscriber.stop s in
    pr "30 messages, 7 outstanding, 3 at once: %s; at most %d asked by a pull"
      (stats_line (P.Subscriber.stats s))
      (model ()).F.max_pull;
    let* () = setup () in
    let* () = publish_n 10 in
    let s =
      P.use
        (P.Subscriber.start
           ~settings:
             (sub_settings ~max_outstanding_bytes:8 ~max_concurrency:10 ())
           c "s" (fun _ -> P.sleep 1.))
    in
    let* () = until (fun () -> (P.Subscriber.stats s).handled = 10) in
    let* () = P.Subscriber.stop s in
    pr
      "10 messages of 4 bytes, 8 bytes outstanding: max running %d (a pull may \
       exceed the bytes)"
      (P.Subscriber.stats s).max_running;
    pr "== subscriber: ordering keys";
    let* () = setup ~ordering:true () in
    let* () = publish_n ~key:(fun i -> if i mod 2 = 0 then "a" else "b") 20 in
    let order = Hashtbl.create 7
    and busy = Hashtbl.create 7
    and overlap = ref false in
    let s =
      P.use
        (P.Subscriber.start ~settings:(sub_settings ~max_concurrency:5 ()) c "s"
           (fun m ->
             if Hashtbl.mem busy m.ordering_key then overlap := true;
             Hashtbl.replace busy m.ordering_key ();
             Hashtbl.replace order m.ordering_key
               (m.data
               :: Option.value ~default:[]
                    (Hashtbl.find_opt order m.ordering_key));
             let* () = P.sleep 0.2 in
             Hashtbl.remove busy m.ordering_key;
             P.return ()))
    in
    let* () = until (fun () -> (P.Subscriber.stats s).handled = 20) in
    let* () = P.Subscriber.stop s in
    let in_order k =
      let l = List.rev (Option.value ~default:[] (Hashtbl.find_opt order k)) in
      l = List.sort compare l
    in
    pr
      "20 messages, keys a and b: in order %b %b, a key's handlers overlapping \
       %b; max running %d"
      (in_order "a") (in_order "b") !overlap (P.Subscriber.stats s).max_running;
    (* A failure does not hold the key back (documented): the key's later
       messages are handled before the failed one comes again. *)
    pr "== subscriber: ordering key, a handler failing once";
    let* () = setup ~ordering:true () in
    let* () = publish_n ~key:(fun _ -> "a") 3 in
    let failed = ref false and seen = ref [] in
    let s =
      P.use
        (P.Subscriber.start c "s" (fun m ->
             seen := m.data :: !seen;
             if m.data = "m000" && not !failed then (
               failed := true;
               raise (Failure "boom"))
             else P.sleep 0.1))
    in
    let* () =
      until ~limit:120. (fun () -> (P.Subscriber.stats s).handled >= 5)
    in
    let* () = P.Subscriber.stop s in
    pr "handler calls, in order: %s" (String.concat " " (List.rev !seen));
    P.return ()

  let subscriber_errors () =
    pr "== subscriber: exactly-once, a lease ended";
    let* () = setup ~exactly_once:true () in
    let* () = publish_n 1 in
    events := [];
    start_clock ();
    let deliveries = ref 0 in
    let s =
      P.use
        (P.Subscriber.start ~on_event
           ~settings:
             (sub_settings ~lease_deadline:10 ~max_lease:12. ~max_concurrency:2
                ()) c "s" (fun _ ->
             incr deliveries;
             if !deliveries = 1 then P.sleep 30. else P.return ()))
    in
    let* () = until (fun () -> (P.Subscriber.stats s).handled = 2) in
    let* () = P.sleep 1. in
    let* () = P.Subscriber.stop s in
    pr "deliveries %d; lease ended %d; acks refused %d (invalid ack id: %b); %s"
      !deliveries
      (count_events (function P.Subscriber.Lease_ended _ -> true | _ -> false))
      (count_events (function P.Subscriber.Ack_failed _ -> true | _ -> false))
      (List.exists
         (function
           | P.Subscriber.Ack_failed (_, Ps.Invalid_ack_id) -> true | _ -> false)
         !events)
      (stats_line (P.Subscriber.stats s));
    let* f = P.ack c "s" [ "projects/p/subscriptions/s-1-1"; "bogus" ] in
    pr "ack of stale ids: %s"
      (String.concat ", "
         (List.map
            (fun (id, f) ->
              id ^ " "
              ^
              match f with
              | Ps.Invalid_ack_id -> "invalid"
              | Transient s -> "transient " ^ s
              | Other_failure s -> "other " ^ s)
            f));
    pr "== subscriber: exactly-once, transient refusals";
    let* () = setup ~exactly_once:true () in
    let* () = publish_n 2 in
    (model ()).F.transient_acks <- 1;
    let* ms = P.pull c "s" ~max_messages:1 in
    let* f = P.ack c "s" (List.map (fun (m : Ps.message) -> m.ack_id) ms) in
    pr "ack refused: %s"
      (String.concat ", "
         (List.map
            (fun (_, f) ->
              match f with
              | Ps.Transient s -> "Transient " ^ s
              | Invalid_ack_id -> "Invalid_ack_id"
              | Other_failure s -> "Other " ^ s)
            f));
    let* _ = P.nack c "s" (List.map (fun (m : Ps.message) -> m.ack_id) ms) in
    (model ()).F.transient_acks <- 2;
    events := [];
    start_clock ();
    let s = P.use (P.Subscriber.start ~on_event c "s" (fun _ -> P.return ())) in
    let* () = until (fun () -> (P.Subscriber.stats s).acked = 2) in
    let* () = P.Subscriber.stop s in
    pr
      "2 messages, the first 2 acks refused as transient: %s; acked by %.1f s; \
       events %d; unacked %d"
      (stats_line (P.Subscriber.stats s))
      (elapsed ()) (List.length !events)
      (F.unacked (model ()) "projects/p/subscriptions/s");
    pr "== subscriber: a lease extension failing";
    let* () = setup ~ack_deadline:10 () in
    let* () = publish_n 1 in
    (model ()).F.modack_fails <- 1;
    events := [];
    let got = ref 0 in
    let s =
      P.use
        (P.Subscriber.start ~on_event c "s" (fun _ ->
             incr got;
             P.sleep 20.))
    in
    let* () = until (fun () -> (P.Subscriber.stats s).handled >= 1) in
    let* () = P.Subscriber.stop s in
    pr
      "a 20 s handler, the first extension failing: delivered %d time(s); \
       request failures %d; %s"
      !got
      (count_events (function
        | P.Subscriber.Ack_request_failed _ -> true
        | _ -> false))
      (stats_line (P.Subscriber.stats s));
    pr "== subscriber: pull failures";
    let* () = setup () in
    let* () = publish_n 3 in
    (model ()).F.pull_fails <- 3;
    events := [];
    start_clock ();
    let s = P.use (P.Subscriber.start ~on_event c "s" (fun _ -> P.return ())) in
    let* () = until ~step:0.05 (fun () -> (P.Subscriber.stats s).handled = 3) in
    pr
      "3 failed pulls (%d reported), then 3 handled at %.2f s (backoff 0.1, \
       0.2, 0.4)"
      (count_events (function P.Subscriber.Pull_failed _ -> true | _ -> false))
      (elapsed ());
    let* () = P.Subscriber.stop s in
    pr "== subscriber: a missing subscription";
    let* () = setup ~sub:false () in
    let s = P.use (P.Subscriber.start c "s" (fun _ -> P.return ())) in
    let* r = attempt (fun () -> P.Subscriber.wait s) in
    pr "wait: %s" (describe r);
    P.return ()

  let all =
    [
      ("admin", admin);
      ("publishing", publishing);
      ("publisher", publisher);
      ("ordering", ordering);
      ("flush_close", flush_close);
      ("subscriber", subscriber);
      ("subscriber_more", subscriber_more);
      ("subscriber_errors", subscriber_errors);
    ]
end

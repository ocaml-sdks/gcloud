(* Live check of Gcloud_pubsub, once for every runner, in the project
   GCLOUD_CHECK_PROJECT. Topics and subscriptions are named
   gcloud-ocaml-check-ps-RUNNER-RANDOM-*, and deleted at the end, also on
   failure; then the project's topics, subscriptions and snapshots named
   gcloud-ocaml-check-* are listed, to see that none of ours is left (those
   of other checks are reported, not deleted).

   - admin: topics (labels, retention), subscriptions (ack deadline,
     retention, filter, dead letter, retry policy, expiration), lists,
     exists, a snapshot, seeks;
   - 300 messages through the batching publisher, received by the
     subscriber loop on a plain and on an exactly-once subscription: no
     loss, duplicates counted;
   - ordering keys: 3 keys of 20 messages, in order;
   - a handler failing once: redelivery, delivery attempts (dead-letter
     policy, nothing forwarded: no IAM change);
   - a 25 s handler on a 10 s ack deadline: leases extended;
   - exactly-once: a stale ack id refused (the error's details). *)

module G = Gcloud_runtime
module Ps = Gcloud_pubsub
module V1 = Gcloud_pubsub_v1

module type RUNNER = sig
  include Ps.S

  val name : string
  val client : client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val sleep : float -> unit io
  val now : unit -> float

  val in_scope : (('a scoped -> 'a) -> 'b io) -> 'b io
  (** [in_scope f]: [f use] in a scope of its own (an Eio switch, ended
      when [f] returns), [use] starting publishers and subscribers in it. *)

  val topic_names : project:string -> client -> string list io
  (** Through the instance's stream. *)
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline "Set GCLOUD_CHECK_PROJECT.";
      exit 2

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let project = project ()
  let () = Random.self_init ()

  let prefix =
    Printf.sprintf "gcloud-ocaml-check-ps-%s-%08x" R.name
      (Random.bits () land 0xffffffff)

  let n s = prefix ^ "-" ^ s
  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let failures = ref 0
  let c = R.client
  let t0 = R.now ()
  let since t = R.now () -. t

  let check what b =
    if not b then (
      incr failures;
      pr "FAILED: %s" what)
    else pr "ok: %s" what

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let describe = function
    | Ok _ -> "ok"
    | Error e when Ps.is_not_found e -> "NOT_FOUND"
    | Error e when Ps.is_already_exists e -> "ALREADY_EXISTS"
    | Error (G.Error (Api { status = Some s; _ })) -> s
    | Error e -> Printexc.to_string e

  let rec iter f = function
    | [] -> R.return ()
    | x :: l ->
        let* () = f x in
        iter f l

  (* What was created, deleted at the end (subscriptions and snapshots
     first). *)
  let created = ref []
  let topic id = created := `Topic (n id) :: !created
  let sub id = created := `Sub (n id) :: !created
  let snap id = created := `Snap (n id) :: !created

  let create_topic ?labels ?message_retention id =
    (* Registered first: a retried PUT may answer ALREADY_EXISTS. *)
    topic id;
    R.create_topic ~project ?labels ?message_retention c (n id)

  let create_subscription ?ack_deadline ?message_retention ?filter ?dead_letter
      ?retry_backoff ?exactly_once ?ordering ?expiration ~topic id =
    sub id;
    let* s =
      R.create_subscription ~project ?ack_deadline ?message_retention ?filter
        ?dead_letter ?retry_backoff ?exactly_once ?ordering ?expiration c
        ~topic:(n topic) (n id)
    in
    R.return s

  let rec until ?(step = 0.5) ~limit pred =
    if pred () then R.return true
    else if limit <= 0. then R.return false
    else
      let* () = R.sleep step in
      until ~step ~limit:(limit -. step) pred

  let stats_line (s : R.Subscriber.stats) =
    Printf.sprintf
      "received %d, acked %d, nacked %d, handled %d, failed %d, extensions %d, \
       pulls %d, max running %d"
      s.received s.acked s.nacked s.handled s.failed s.extensions s.pulls
      s.max_running

  let admin () =
    pr "== admin (%s)" prefix;
    let* t =
      create_topic
        ~labels:[ ("check", "ps") ]
        ~message_retention:(Ptime.Span.of_int_s 600) "admin"
    in
    check "topic with labels and retention"
      (G.String_map.find_opt "check" t.labels = Some "ps"
      && t.message_retention_duration = Some (Ptime.Span.of_int_s 600));
    let* r = attempt (fun () -> R.create_topic ~project c (n "admin")) in
    check "again: ALREADY_EXISTS" (describe r = "ALREADY_EXISTS");
    let* _ = create_topic "dl" in
    let* a = R.topic_exists ~project c (n "admin") in
    let* b = R.topic_exists ~project c (n "none") in
    check "topic_exists" (a && not b);
    let* s =
      create_subscription ~ack_deadline:20
        ~message_retention:(Ptime.Span.of_int_s 1200)
        ~filter:{|attributes.kind = "a"|}
        ~dead_letter:(n "dl", 5)
        ~retry_backoff:(Ptime.Span.of_int_s 10, Ptime.Span.of_int_s 20)
        ~expiration:(Some (Ptime.Span.of_int_s 86400))
        ~topic:"admin" "admin"
    in
    check "subscription as asked"
      (s.ack_deadline_seconds = 20
      && s.filter = {|attributes.kind = "a"|}
      && (match s.dead_letter_policy with
        | Some d -> d.max_delivery_attempts = 5
        | None -> false)
      && (match s.retry_policy with
        | Some r -> r.minimum_backoff = Some (Ptime.Span.of_int_s 10)
        | None -> false)
      &&
      match s.expiration_policy with
      | Some { ttl = Some d } -> Ptime.Span.to_int_s d = Some 86400
      | _ -> false);
    let* l = R.topic_names ~project c in
    check "listed by the stream"
      (List.mem (Ps.topic_name ~project (n "admin")) l);
    let* k =
      R.fold_subscriptions ~project ~page_size:50 c
        (fun k (s : V1.Subscription.t) ->
          R.return
            (if s.name = Ps.subscription_name ~project (n "admin") then k + 1
             else k))
        0
    in
    check "fold_subscriptions" (k = 1);
    let* ids =
      R.publish ~project c (n "admin")
        [
          Ps.outgoing ~attributes:[ ("kind", "a") ] "a1";
          Ps.outgoing ~attributes:[ ("kind", "b") ] "b1";
        ]
    in
    pr "published %d" (List.length ids);
    let* ms = R.pull ~project c (n "admin") in
    check "the filter: only kind a"
      (List.for_all (fun (m : Ps.message) -> m.data = "a1") ms);
    snap "snap";
    let* sn =
      R.create_snapshot ~project c ~subscription:(n "admin") (n "snap")
    in
    pr "snapshot %s" sn.name;
    let* f =
      R.ack ~project c (n "admin")
        (List.map (fun (m : Ps.message) -> m.ack_id) ms)
    in
    check "acked" (f = []);
    let* () = R.seek_to_snapshot ~project c (n "admin") ~snapshot:(n "snap") in
    let* ms' = R.pull ~project c (n "admin") in
    pr "after seeking to the snapshot: %d message(s) again" (List.length ms');
    let* _ =
      R.ack ~project c (n "admin")
        (List.map (fun (m : Ps.message) -> m.ack_id) ms')
    in
    let* () = R.seek_to_time ~project c (n "admin") (Ptime.v (0, 0L)) in
    pr "seek to the epoch: ok";
    let* k = R.fold_snapshots ~project c (fun k _ -> R.return (k + 1)) 0 in
    pr "snapshots in the project: %d" k;
    R.return ()

  (* 300 messages through the publisher; received on a plain and an
     exactly-once subscription. *)
  let volume () =
    pr "== 300 messages";
    let* _ = create_topic "bulk" in
    let* _ = create_subscription ~ack_deadline:10 ~topic:"bulk" "bulk" in
    let* _ = create_subscription ~exactly_once:true ~topic:"bulk" "bulk-eo" in
    let total = 300 in
    let start = R.now () in
    let* ids =
      R.in_scope (fun use ->
          let p =
            use
              (R.Publisher.create ~project
                 ~settings:{ Ps.Batching.default with max_messages = 50 }
                 c (n "bulk"))
          in
          let ps =
            List.init total (fun i ->
                R.Publisher.publish p (Ps.outgoing (Printf.sprintf "m%03d" i)))
          in
          let* () = R.Publisher.close p in
          let rec all acc = function
            | [] -> R.return (List.rev acc)
            | p :: l ->
                let* id = R.await p in
                all (id :: acc) l
          in
          all [] ps)
    in
    pr "published %d (distinct ids %d) in %.2f s" (List.length ids)
      (List.length (List.sort_uniq compare ids))
      (since start);
    let receive sub =
      let seen = Hashtbl.create 512 in
      let deliveries = ref 0 in
      let events = ref 0 in
      let start = R.now () in
      let* stats, complete =
        R.in_scope (fun use ->
            let s =
              use
                (R.Subscriber.start ~project
                   ~on_event:(fun e ->
                     incr events;
                     match e with
                     | R.Subscriber.Ack_failed (_, f) ->
                         pr "  ack failed: %s"
                           (match f with
                           | Ps.Invalid_ack_id -> "invalid ack id"
                           | Transient s | Other_failure s -> s)
                     | Pull_failed e ->
                         pr "  pull failed: %s" (Printexc.to_string e)
                     | Ack_request_failed e ->
                         pr "  request failed: %s" (Printexc.to_string e)
                     | _ -> ())
                   c (n sub)
                   (fun m ->
                     incr deliveries;
                     Hashtbl.replace seen m.data ();
                     R.return ()))
            in
            let* complete =
              until ~limit:120. (fun () -> Hashtbl.length seen >= total)
            in
            let elapsed = since start in
            let* () = R.Subscriber.stop s in
            pr
              "  %s: %d distinct of %d, %d deliveries (%d duplicates) in %.2f \
               s, stopped after %.2f s"
              sub (Hashtbl.length seen) total !deliveries
              (!deliveries - Hashtbl.length seen)
              elapsed (since start);
            R.return (R.Subscriber.stats s, complete))
      in
      pr "  %s" (stats_line stats);
      check
        (sub ^ ": all received, all acked")
        (complete && stats.acked >= total && !events = 0);
      R.return ()
    in
    let* () = receive "bulk" in
    receive "bulk-eo"

  let ordering () =
    pr "== ordering keys";
    let* _ = create_topic "ord" in
    let* _ = create_subscription ~ordering:true ~topic:"ord" "ord" in
    let keys = [ "k1"; "k2"; "k3" ] in
    let* () =
      R.in_scope (fun use ->
          let p =
            use
              (R.Publisher.create ~project
                 ~settings:{ Ps.Batching.default with max_messages = 5 }
                 c (n "ord"))
          in
          let ps =
            List.concat_map
              (fun i ->
                List.map
                  (fun k ->
                    R.Publisher.publish p
                      (Ps.outgoing ~ordering_key:k
                         (Printf.sprintf "%s-%02d" k i)))
                  keys)
              (List.init 20 Fun.id)
          in
          let* () = R.Publisher.close p in
          iter (fun p -> R.bind (R.await p) (fun _ -> R.return ())) ps)
    in
    let order = Hashtbl.create 7 in
    let overlap = ref false and busy = Hashtbl.create 7 in
    let* stats =
      R.in_scope (fun use ->
          let s =
            use
              (R.Subscriber.start ~project c (n "ord") (fun m ->
                   if Hashtbl.mem busy m.ordering_key then overlap := true;
                   Hashtbl.replace busy m.ordering_key ();
                   Hashtbl.replace order m.ordering_key
                     (m.data
                     :: Option.value ~default:[]
                          (Hashtbl.find_opt order m.ordering_key));
                   let* () = R.sleep 0.01 in
                   Hashtbl.remove busy m.ordering_key;
                   R.return ()))
          in
          let* _ =
            until ~limit:120. (fun () ->
                List.for_all
                  (fun k ->
                    List.length
                      (List.sort_uniq compare
                         (Option.value ~default:[] (Hashtbl.find_opt order k)))
                    >= 20)
                  keys)
          in
          let* () = R.Subscriber.stop s in
          R.return (R.Subscriber.stats s))
    in
    pr "  %s" (stats_line stats);
    List.iter
      (fun k ->
        let l =
          List.rev (Option.value ~default:[] (Hashtbl.find_opt order k))
        in
        (* The first delivery of each message, in the order handled. *)
        let firsts =
          List.rev
            (List.fold_left
               (fun acc d -> if List.mem d acc then acc else d :: acc)
               [] l)
        in
        check
          (Printf.sprintf "%s: %d handled, the first deliveries in order" k
             (List.length l))
          (List.length firsts = 20 && firsts = List.sort compare firsts))
      keys;
    check "one handler at a time per key" (not !overlap);
    R.return ()

  let redelivery () =
    pr "== a handler failing once";
    let* _ = create_topic "redo" in
    let* _ = create_topic "redo-dl" in
    let* _ =
      create_subscription ~ack_deadline:10
        ~dead_letter:(n "redo-dl", 10)
        ~topic:"redo" "redo"
    in
    let* _ =
      R.publish ~project c (n "redo")
        (List.init 5 (fun i -> Ps.outgoing (Printf.sprintf "r%d" i)))
    in
    let attempts = Hashtbl.create 7 in
    let start = R.now () in
    let* stats =
      R.in_scope (fun use ->
          let s =
            use
              (R.Subscriber.start ~project c (n "redo") (fun m ->
                   let a = Option.value ~default:0 m.delivery_attempt in
                   Hashtbl.replace attempts m.data
                     (a
                     :: Option.value ~default:[]
                          (Hashtbl.find_opt attempts m.data));
                   if List.length (Hashtbl.find attempts m.data) = 1 then
                     failwith "the first time"
                   else R.return ()))
          in
          let* _ =
            until ~limit:120. (fun () -> (R.Subscriber.stats s).handled >= 5)
          in
          let* () = R.Subscriber.stop s in
          R.return (R.Subscriber.stats s))
    in
    pr "  %s, in %.2f s" (stats_line stats) (since start);
    Hashtbl.iter
      (fun d l ->
        pr "  %s: delivery attempts %s" d
          (String.concat ", " (List.rev_map string_of_int l)))
      attempts;
    check "each failed once, then handled; attempts 1 then 2"
      (stats.handled = 5 && stats.failed = 5
      && Hashtbl.fold (fun _ l ok -> ok && List.rev l = [ 1; 2 ]) attempts true
      );
    R.return ()

  let lease () =
    pr "== a 25 s handler, ack deadline 10 s";
    let* _ = create_topic "lease" in
    let* _ = create_subscription ~ack_deadline:10 ~topic:"lease" "lease" in
    let* _ = R.publish_one ~project c (n "lease") "slow" in
    let deliveries = ref 0 in
    let start = R.now () in
    let* stats =
      R.in_scope (fun use ->
          let s =
            use
              (R.Subscriber.start ~project
                 ~settings:{ R.Subscriber.default with lease_deadline = 15 }
                 c (n "lease") (fun _ ->
                   incr deliveries;
                   R.sleep 25.))
          in
          let* _ =
            until ~limit:90. (fun () -> (R.Subscriber.stats s).handled >= 1)
          in
          (* Long enough for a redelivery, had the lease ended. *)
          let* () = R.sleep 12. in
          let* () = R.Subscriber.stop s in
          R.return (R.Subscriber.stats s))
    in
    pr "  %s, in %.2f s" (stats_line stats) (since start);
    check "delivered once, extended, acked"
      (!deliveries = 1 && stats.extensions >= 2 && stats.acked = 1);
    R.return ()

  let exactly_once () =
    pr "== exactly-once: a stale ack id";
    let* _ = create_topic "eo" in
    let* _ = create_subscription ~exactly_once:true ~topic:"eo" "eo" in
    let* _ = R.publish_one ~project c (n "eo") "once" in
    let rec pull_one k =
      let* ms = R.pull ~project ~max_messages:1 c (n "eo") in
      match ms with
      | m :: _ -> R.return (Some m)
      | [] when k > 0 -> pull_one (k - 1)
      | [] -> R.return None
    in
    let* m = pull_one 3 in
    match m with
    | None ->
        check "pulled" false;
        R.return ()
    | Some m ->
        let* f = R.nack ~project c (n "eo") [ m.ack_id ] in
        pr "  nack: %d refused" (List.length f);
        let* f = R.ack ~project c (n "eo") [ m.ack_id ] in
        pr "  ack after the nack: %s"
          (String.concat ", "
             (List.map
                (fun (_, f) ->
                  match f with
                  | Ps.Invalid_ack_id -> "Invalid_ack_id"
                  | Transient s -> "Transient " ^ s
                  | Other_failure s -> "Other " ^ s)
                f));
        let* f' =
          R.modify_ack_deadline ~project c (n "eo") ~seconds:30 [ m.ack_id ]
        in
        pr "  modack after the nack: %d refused" (List.length f');
        check "a stale ack id refused, as Invalid_ack_id"
          (List.exists (fun (_, f) -> f = Ps.Invalid_ack_id) (f @ f'));
        (* Drain it. *)
        let* m = pull_one 3 in
        let* _ =
          match m with
          | Some m -> R.ack ~project c (n "eo") [ m.ack_id ]
          | None -> R.return []
        in
        R.return ()

  let cleanup () =
    let order = function `Snap _ -> 0 | `Sub _ -> 1 | `Topic _ -> 2 in
    let l =
      List.stable_sort (fun a b -> compare (order a) (order b)) !created
    in
    created := [];
    iter
      (fun r ->
        let what, f =
          match r with
          | `Snap s ->
              ("snapshot " ^ s, fun () -> R.delete_snapshot ~project c s)
          | `Sub s ->
              ("subscription " ^ s, fun () -> R.delete_subscription ~project c s)
          | `Topic t -> ("topic " ^ t, fun () -> R.delete_topic ~project c t)
        in
        let* r = attempt f in
        (match r with
        | Ok () -> ()
        | Error e when Ps.is_not_found e -> ()
        | Error e ->
            incr failures;
            pr "NOT DELETED %s: %s" what (Printexc.to_string e));
        R.return ())
      l

  let leftovers () =
    let check_prefix = "gcloud-ocaml-check-" in
    let base name =
      match String.rindex_opt name '/' with
      | Some i -> String.sub name (i + 1) (String.length name - i - 1)
      | None -> name
    in
    let ours =
      List.filter (fun n -> String.starts_with ~prefix:check_prefix (base n))
    in
    let* topics =
      R.fold_topics ~project c
        (fun acc (t : V1.Topic.t) -> R.return (t.name :: acc))
        []
    in
    let* subs =
      R.fold_subscriptions ~project c
        (fun acc (s : V1.Subscription.t) -> R.return (s.name :: acc))
        []
    in
    let* snaps =
      R.fold_snapshots ~project c
        (fun acc (s : V1.Snapshot.t) -> R.return (s.name :: acc))
        []
    in
    let all = ours topics @ ours subs @ ours snaps in
    pr
      "left named gcloud-ocaml-check-*: %d topics, %d subscriptions, %d \
       snapshots%s"
      (List.length (ours topics))
      (List.length (ours subs))
      (List.length (ours snaps))
      (match all with
      | [] -> ""
      | l -> ": " ^ String.concat " " (List.map base l));
    if List.exists (fun n -> String.starts_with ~prefix (base n)) all then
      incr failures;
    R.return ()

  let step name f =
    let start = R.now () in
    let* r = attempt f in
    (match r with
    | Ok () -> pr "-- %s: %.1f s" name (since start)
    | Error e ->
        incr failures;
        pr "FAILED %s with %s" name (Printexc.to_string e));
    R.return ()

  (* The client's default project, as names without one resolve (no
     request with it: it may not be the check project). *)
  let default_project () =
    let* r = attempt (fun () -> R.resolve c Ps.topic_name "x") in
    pr "default project: %s"
      (match r with
      | Ok name when name = Ps.topic_name ~project "x" -> "the check project"
      | Ok _ -> "another project"
      | Error e -> describe (Error e));
    R.return ()

  let main () =
    let* () = default_project () in
    let* () = step "admin" admin in
    let* () = step "volume" volume in
    let* () = step "ordering" ordering in
    let* () = step "redelivery" redelivery in
    let* () = step "lease" lease in
    let* () = step "exactly-once" exactly_once in
    let* () = cleanup () in
    let* () = leftovers () in
    pr "%s: %d failures, %.1f s" R.name !failures (since t0);
    R.return (if !failures = 0 then 0 else 1)
end

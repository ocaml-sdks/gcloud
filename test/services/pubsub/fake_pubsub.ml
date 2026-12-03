(* An in-memory Pub/Sub, as a function from a request (method, path,
   query, body) and the time to a response (status, body): topics,
   subscriptions (ack deadlines, redelivery, ordering keys, exactly-once
   acks with the error body seen live on 2026-12-03, dead-letter delivery
   attempts), snapshots and seeks, pages. Used behind a fake runner in
   virtual time, and behind Fake_api over HTTP. Faults: failing publishes
   (all, or of one ordering key), failing pulls. *)

module V1 = Gcloud_pubsub_v1
module G = Gcloud_runtime

type msg = {
  id : string;
  m : V1.Pubsub_message.t;
  mutable acked : bool;
  mutable lease_until : float;  (** Available once past. *)
  mutable attempts : int;
  mutable ack_id : string;  (** Of the last delivery. *)
}

type sub = {
  name : string;
  mutable config : V1.Subscription.t;
  mutable msgs : msg list;  (** In publish order. *)
}

type t = {
  topics : (string, V1.Topic.t) Hashtbl.t;
  subs : (string, sub) Hashtbl.t;
  snapshots : (string, string * (string * bool) list) Hashtbl.t;
      (** Name: subscription, acked state by message id. *)
  mutable next_id : int;
  mutable publish_fails : int;  (** The next publishes fail with 503. *)
  mutable failing_key : string option;
      (** Publishes of this key fail with 500. *)
  mutable pull_fails : int;  (** The next pulls fail with 503. *)
  mutable transient_acks : int;
      (** The next acks on an exactly-once subscription are refused as
          transient, for every id. *)
  mutable modack_fails : int;  (** The next lease extensions fail with 503. *)
  mutable publishes : (string * int) list;
      (** Key and size of each publish request, last first. *)
  mutable pulls : int;
  mutable max_pull : int;  (** The largest [maxMessages] asked. *)
  mutable acks : int;  (** Ack ids acknowledged. *)
  mutable modacks : (int * int) list;
      (** Deadline and count of each modack request, last first. *)
  mutable requests : int;
  mutable delay_publish : float;
      (** Simulated latency of publishes, for the runner. *)
}

let create () =
  {
    topics = Hashtbl.create 7;
    subs = Hashtbl.create 7;
    snapshots = Hashtbl.create 7;
    next_id = 0;
    publish_fails = 0;
    failing_key = None;
    pull_fails = 0;
    transient_acks = 0;
    modack_fails = 0;
    publishes = [];
    pulls = 0;
    max_pull = 0;
    acks = 0;
    modacks = [];
    requests = 0;
    delay_publish = 0.;
  }

let encode c v =
  match Jsont_bytesrw.encode_string c v with Ok s -> s | Error e -> failwith e

let decode c s =
  match Jsont_bytesrw.decode_string c (if s = "" then "{}" else s) with
  | Ok v -> v
  | Error e -> failwith e

let error code message status =
  ( code,
    Printf.sprintf {|{"error":{"code":%d,"message":"%s","status":"%s"}}|} code
      message status )

let not_found () = error 404 "Resource not found" "NOT_FOUND"
let ok_empty = (200, "{}")

(* The body of a refused exactly-once ack, as seen live. *)
let eo_failure ?(why = "PERMANENT_FAILURE_INVALID_ACK_ID") ids =
  ( 400,
    Printf.sprintf
      {|{"error":{"code":400,"message":"Some acknowledgement ids in the request were invalid.","status":"INVALID_ARGUMENT","details":[{"@type":"type.googleapis.com/google.rpc.ErrorInfo","reason":"EXACTLY_ONCE_ACKID_FAILURE","domain":"pubsub.googleapis.com","metadata":{%s}}]}}|}
      (String.concat ","
         (List.map (fun id -> Printf.sprintf {|"%s":"%s"|} id why) ids)) )

(* Pages of [pageSize] (default all); the token is the next index. *)
let page query member to_json items =
  let start =
    Option.value ~default:0
      (Option.bind (List.assoc_opt "pageToken" query) int_of_string_opt)
  in
  let size =
    Option.value ~default:max_int
      (Option.bind (List.assoc_opt "pageSize" query) int_of_string_opt)
  in
  let n = List.length items in
  let items = List.filteri (fun i _ -> i >= start && i - start < size) items in
  let next = start + List.length items in
  ( 200,
    Printf.sprintf {|{"%s":[%s]%s}|} member
      (String.concat "," (List.map to_json items))
      (if next < n then Printf.sprintf {|,"nextPageToken":"%d"|} next else "")
  )

let topic_subs t topic =
  Hashtbl.fold
    (fun _ s acc -> if s.config.topic = topic then s :: acc else acc)
    t.subs []

let publish t topic (r : V1.Publish_request.t) now =
  let key = match r.messages with m :: _ -> m.ordering_key | [] -> "" in
  t.publishes <- (key, List.length r.messages) :: t.publishes;
  if t.publish_fails > 0 then (
    t.publish_fails <- t.publish_fails - 1;
    error 503 "unavailable" "UNAVAILABLE")
  else if Some key = t.failing_key && key <> "" then
    error 500 "internal" "INTERNAL"
  else if not (Hashtbl.mem t.topics topic) then not_found ()
  else
    let ids =
      List.map
        (fun (m : V1.Pubsub_message.t) ->
          t.next_id <- t.next_id + 1;
          let id = string_of_int t.next_id in
          let m =
            {
              m with
              message_id = id;
              publish_time = Ptime.of_float_s (Float.max 0. now);
            }
          in
          List.iter
            (fun s ->
              s.msgs <-
                s.msgs
                @ [
                    {
                      id;
                      m;
                      acked = false;
                      lease_until = neg_infinity;
                      attempts = 0;
                      ack_id = "";
                    };
                  ])
            (topic_subs t topic);
          id)
        r.messages
    in
    ( 200,
      encode V1.Publish_response.jsont
        (V1.Publish_response.make ~message_ids:ids ()) )

let pull t s (r : V1.Pull_request.t) now =
  t.pulls <- t.pulls + 1;
  t.max_pull <- max t.max_pull r.max_messages;
  if t.pull_fails > 0 then (
    t.pull_fails <- t.pull_fails - 1;
    error 503 "unavailable" "UNAVAILABLE")
  else begin
    (* With ordering, a key's redelivery takes its successors with it. *)
    if s.config.enable_message_ordering then begin
      let restart = Hashtbl.create 7 in
      List.iter
        (fun m ->
          let k = m.m.ordering_key in
          if k <> "" && not m.acked then
            if Hashtbl.mem restart k then m.lease_until <- neg_infinity
            else if m.lease_until <= now then Hashtbl.replace restart k ())
        s.msgs
    end;
    let blocked = Hashtbl.create 7 in
    let n = ref 0 in
    let max = if r.max_messages <= 0 then 1000 else r.max_messages in
    let out =
      List.filter_map
        (fun m ->
          let k = m.m.ordering_key in
          if m.acked || !n >= max then None
          else if m.lease_until > now then (
            if k <> "" then Hashtbl.replace blocked k ();
            None)
          else if
            s.config.enable_message_ordering && k <> "" && Hashtbl.mem blocked k
          then None
          else begin
            incr n;
            m.attempts <- m.attempts + 1;
            m.ack_id <- Printf.sprintf "%s-%s-%d" s.name m.id m.attempts;
            m.lease_until <- now +. float s.config.ack_deadline_seconds;
            Some
              (V1.Received_message.make ~ack_id:m.ack_id
                 ~delivery_attempt:
                   (if s.config.dead_letter_policy <> None then m.attempts
                    else 0)
                 ~message:m.m ())
          end)
        s.msgs
    in
    ( 200,
      encode V1.Pull_response.jsont
        (V1.Pull_response.make ~received_messages:out ()) )
  end

(* Ack ids of current leases; the others, refused with exactly-once. *)
let leases s ids now f =
  let bad =
    List.filter
      (fun id ->
        match List.find_opt (fun m -> m.ack_id = id && not m.acked) s.msgs with
        | Some m when m.lease_until > now ->
            f m;
            false
        | _ -> true)
      ids
  in
  if bad <> [] && s.config.enable_exactly_once_delivery then eo_failure bad
  else ok_empty

let split path =
  let path =
    if String.starts_with ~prefix:"/v1/" path then
      String.sub path 4 (String.length path - 4)
    else path
  in
  match String.rindex_opt path ':' with
  | Some i ->
      (String.sub path 0 i, String.sub path (i + 1) (String.length path - i - 1))
  | None -> (path, "")

let handle t ~now ~meth ~path ~query ~body =
  t.requests <- t.requests + 1;
  let path, verb = split path in
  let segs = String.split_on_char '/' path in
  match (meth, segs, verb) with
  | "PUT", [ "projects"; _; "topics"; _ ], "" ->
      if Hashtbl.mem t.topics path then
        error 409 "Resource already exists" "ALREADY_EXISTS"
      else
        let tp = { (decode V1.Topic.jsont body) with name = path } in
        Hashtbl.replace t.topics path tp;
        (200, encode V1.Topic.jsont tp)
  | "GET", [ "projects"; _; "topics"; _ ], "" -> (
      match Hashtbl.find_opt t.topics path with
      | Some tp -> (200, encode V1.Topic.jsont tp)
      | None -> not_found ())
  | "DELETE", [ "projects"; _; "topics"; _ ], "" ->
      if Hashtbl.mem t.topics path then (
        Hashtbl.remove t.topics path;
        List.iter
          (fun s -> s.config <- { s.config with topic = "_deleted-topic_" })
          (topic_subs t path);
        ok_empty)
      else not_found ()
  | "GET", [ "projects"; p; "topics" ], "" ->
      let l =
        List.sort compare
          (Hashtbl.fold
             (fun n tp acc ->
               if String.starts_with ~prefix:("projects/" ^ p ^ "/") n then
                 (n, tp) :: acc
               else acc)
             t.topics [])
      in
      page query "topics" (encode V1.Topic.jsont) (List.map snd l)
  | "POST", [ "projects"; _; "topics"; _ ], "publish" ->
      publish t path (decode V1.Publish_request.jsont body) now
  | "PUT", [ "projects"; _; "subscriptions"; _ ], "" ->
      let c = decode V1.Subscription.jsont body in
      if Hashtbl.mem t.subs path then
        error 409 "Resource already exists" "ALREADY_EXISTS"
      else if not (Hashtbl.mem t.topics c.topic) then not_found ()
      else
        let c =
          {
            c with
            name = path;
            ack_deadline_seconds =
              (if c.ack_deadline_seconds = 0 then 10 else c.ack_deadline_seconds);
          }
        in
        Hashtbl.replace t.subs path { name = path; config = c; msgs = [] };
        (200, encode V1.Subscription.jsont c)
  | m, [ "projects"; _; "subscriptions"; _ ], verb -> (
      match Hashtbl.find_opt t.subs path with
      | None -> not_found ()
      | Some s -> (
          match (m, verb) with
          | "GET", "" -> (200, encode V1.Subscription.jsont s.config)
          | "DELETE", "" ->
              Hashtbl.remove t.subs path;
              ok_empty
          | "POST", "pull" -> pull t s (decode V1.Pull_request.jsont body) now
          | "POST", "acknowledge" ->
              let r = decode V1.Acknowledge_request.jsont body in
              if s.config.enable_exactly_once_delivery && t.transient_acks > 0
              then (
                t.transient_acks <- t.transient_acks - 1;
                eo_failure ~why:"TRANSIENT_FAILURE_UNORDERED_ACK_ID" r.ack_ids)
              else
                leases s r.ack_ids now (fun m ->
                    t.acks <- t.acks + 1;
                    m.acked <- true)
          | "POST", "modifyAckDeadline" ->
              let r = decode V1.Modify_ack_deadline_request.jsont body in
              t.modacks <-
                (r.ack_deadline_seconds, List.length r.ack_ids) :: t.modacks;
              if r.ack_deadline_seconds > 0 && t.modack_fails > 0 then (
                t.modack_fails <- t.modack_fails - 1;
                error 503 "unavailable" "UNAVAILABLE")
              else
                leases s r.ack_ids now (fun m ->
                    m.lease_until <-
                      (if r.ack_deadline_seconds = 0 then neg_infinity
                       else now +. float r.ack_deadline_seconds))
          | "POST", "seek" -> (
              let r = decode V1.Seek_request.jsont body in
              match (r.time, r.snapshot) with
              | Some time, _ ->
                  List.iter
                    (fun m ->
                      m.acked <-
                        (match m.m.publish_time with
                        | Some p -> Ptime.is_earlier p ~than:time
                        | None -> false);
                      m.lease_until <- neg_infinity)
                    s.msgs;
                  ok_empty
              | None, Some snap -> (
                  match Hashtbl.find_opt t.snapshots snap with
                  | None -> not_found ()
                  | Some (_, state) ->
                      List.iter
                        (fun m ->
                          m.acked <-
                            Option.value ~default:false
                              (List.assoc_opt m.id state);
                          m.lease_until <- neg_infinity)
                        s.msgs;
                      ok_empty)
              | None, None -> error 400 "seek: nothing" "INVALID_ARGUMENT")
          | _ -> error 400 "bad request" "INVALID_ARGUMENT"))
  | "GET", [ "projects"; p; "subscriptions" ], "" ->
      let l =
        List.sort compare
          (Hashtbl.fold
             (fun n s acc ->
               if String.starts_with ~prefix:("projects/" ^ p ^ "/") n then
                 (n, s.config) :: acc
               else acc)
             t.subs [])
      in
      page query "subscriptions" (encode V1.Subscription.jsont) (List.map snd l)
  | "PUT", [ "projects"; _; "snapshots"; _ ], "" -> (
      let r = decode V1.Create_snapshot_request.jsont body in
      match Hashtbl.find_opt t.subs r.subscription with
      | None -> not_found ()
      | Some s ->
          Hashtbl.replace t.snapshots path
            (r.subscription, List.map (fun m -> (m.id, m.acked)) s.msgs);
          ( 200,
            encode V1.Snapshot.jsont
              (V1.Snapshot.make ~name:path ~topic:s.config.topic
                 ~labels:r.labels ()) ))
  | "DELETE", [ "projects"; _; "snapshots"; _ ], "" ->
      if Hashtbl.mem t.snapshots path then (
        Hashtbl.remove t.snapshots path;
        ok_empty)
      else not_found ()
  | "GET", [ "projects"; _; "snapshots" ], "" ->
      let l =
        List.sort compare
          (Hashtbl.fold (fun n _ acc -> n :: acc) t.snapshots [])
      in
      page query "snapshots"
        (fun n -> encode V1.Snapshot.jsont (V1.Snapshot.make ~name:n ()))
        l
  | _ -> error 404 "no such method" "NOT_FOUND"

(* What tests look at. *)

let sub t name = Hashtbl.find t.subs name

let unacked t name =
  List.length (List.filter (fun m -> not m.acked) (sub t name).msgs)

let published t = t.next_id

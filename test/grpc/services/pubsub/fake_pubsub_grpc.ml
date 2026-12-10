(* Pub/Sub's subscriber service in memory, served by the fake gRPC server
   (gcloud-grpc.fake): StreamingPull, Acknowledge and ModifyAckDeadline on
   one subscription. Messages are leased to streams within their
   flow-control limits, in order (with an ordering key, to the stream that
   holds the key, and again in order after a nack or an expiry);
   leases end at their deadline, timed by the clock given; with
   exactly-once delivery, acks are confirmed on the stream (when [confirm])
   and refused by unary calls as scripted. Faults are scripted: streams
   ended with a status, opening failures, connections closed. Everything
   it saw is recorded for the tests. No I/O. *)

module Fake = Gcloud_grpc_fake
module V1 = Gcloud_proto_pubsub.V1
module Code = Gcloud_grpc.Code

type clock = { now : unit -> float; after : float -> (unit -> unit) -> unit }

type pull = {
  fs : Fake.Stream.t;
  server : Fake.t;
  pid : int;
  client_id : string;
  max_messages : int;
  max_bytes : int;
  mutable deadline : int;
  mutable closed : bool;
  mutable leased : string list;  (** Ack ids leased to it. *)
  mutable max_seen : int;  (** The most leased to it at once. *)
  mutable delivered : int;
}

type msg = {
  id : string;
  data : string;
  key : string;
  seq : int;
  mutable state : state;
  mutable attempts : int;
}

and state = Available | Leased of lease | Acked
and lease = { ack_id : string; mutable until : float; pull : pull }

type t = {
  clock : clock;
  subscription : string;
  mutable exactly_once : bool;
  mutable ordering : bool;
  mutable confirm : bool;  (** Confirmations on the stream. *)
  mutable batch : int;  (** Messages per response, at most. *)
  mutable hold : bool;  (** Deliver nothing. *)
  mutable ignore_limits : bool;  (** The streams' flow control ignored. *)
  mutable ack_id_size : int;  (** Ack ids padded to this length. *)
  mutable drop_stream_acks : bool;
      (** Acks on streams neither applied nor confirmed. *)
  mutable msgs : msg list;  (** In publish order. *)
  by_ack : (string, msg) Hashtbl.t;
  mutable next_id : int;
  mutable next_ack : int;
  mutable pulls : pull list;  (** Newest first. *)
  mutable fail_opens : (Code.t * string) list;
      (** The next streams end at once with these. *)
  mutable unary_failures : (Code.t * string) list;
      (** The next unary calls fail with these. *)
  mutable ack_refusal : string -> string option;
      (** Exactly-once: the reason a unary ack of this data is refused. *)
  (* What happened, newest first. *)
  mutable requests : (float * int * V1.StreamingPullRequest.t) list;
  mutable deliveries : (float * int * string * int) list;
      (** Time, stream, data, attempt. *)
  mutable acks : (float * string * [ `Stream | `Unary ]) list;
  mutable nacks : (float * string * [ `Stream | `Unary ]) list;
  mutable extensions : (float * string * int * [ `Stream | `Unary ]) list;
  mutable expiries : (float * string) list;
  mutable unary_calls : (float * string) list;
}

let create ?(exactly_once = false) ?(ordering = false) ?(confirm = true)
    ?(batch = 100) clock ~subscription =
  {
    clock;
    subscription;
    exactly_once;
    ordering;
    confirm;
    batch;
    hold = false;
    ignore_limits = false;
    drop_stream_acks = false;
    ack_id_size = 0;
    msgs = [];
    by_ack = Hashtbl.create 64;
    next_id = 0;
    next_ack = 0;
    pulls = [];
    fail_opens = [];
    unary_failures = [];
    ack_refusal = (fun _ -> None);
    requests = [];
    deliveries = [];
    acks = [];
    nacks = [];
    extensions = [];
    expiries = [];
    unary_calls = [];
  }

let encode_response r =
  Ocaml_protoc_plugin.Writer.contents (V1.StreamingPullResponse.to_proto r)

let decode f s = f (Ocaml_protoc_plugin.Reader.create s)

let props t =
  V1.StreamingPullResponse.SubscriptionProperties.make
    ~exactly_once_delivery_enabled:t.exactly_once
    ~message_ordering_enabled:t.ordering ()

let open_pulls t = List.filter (fun p -> not p.closed) (List.rev t.pulls)

let respond t p r =
  if not p.closed then Fake.Stream.send p.fs (encode_response r);
  ignore t

(* {1 Leases} *)

let unlease p ack_id = p.leased <- List.filter (fun a -> a <> ack_id) p.leased

(* A message given back (nack, expiry): available again, with the later
   messages of its key leased to the same stream (in order). *)
let rec release t m =
  match m.state with
  | Leased l ->
      unlease l.pull l.ack_id;
      Hashtbl.remove t.by_ack l.ack_id;
      m.state <- Available;
      if t.ordering && m.key <> "" then
        List.iter
          (fun m' ->
            if m'.key = m.key && m'.seq > m.seq then
              match m'.state with Leased _ -> release t m' | _ -> ())
          t.msgs
  | _ -> ()

let rec expire_later t m ack_id until =
  t.clock.after
    (until -. t.clock.now ())
    (fun () ->
      match m.state with
      | Leased l when l.ack_id = ack_id && t.clock.now () >= l.until ->
          t.expiries <- (t.clock.now (), m.data) :: t.expiries;
          release t m;
          deliver_later t
      | _ -> ())

(* {1 Delivery} *)

and deliver_later t = t.clock.after 0. (fun () -> deliver t)

and deliver t =
  if not t.hold then begin
    let pulls = open_pulls t in
    let batches = Hashtbl.create 7 in
    let can p =
      (t.ignore_limits || p.max_messages <= 0
      || List.length p.leased < p.max_messages)
      && List.length (Option.value ~default:[] (Hashtbl.find_opt batches p.pid))
         < t.batch
    in
    (* The stream a key is leased to, if any. *)
    let key_pull key =
      List.find_map
        (fun m ->
          match m.state with
          | Leased l when m.key = key && not l.pull.closed -> Some l.pull
          | _ -> None)
        t.msgs
    in
    let blocked = Hashtbl.create 7 in
    let rr = ref 0 in
    List.iter
      (fun m ->
        if m.state = Available then
          let keyed = t.ordering && m.key <> "" in
          if keyed && Hashtbl.mem blocked m.key then ()
          else
            let target =
              match if keyed then key_pull m.key else None with
              | Some p -> if can p then Some p else None
              | None ->
                  let n = List.length pulls in
                  let rec find i =
                    if i >= n then None
                    else
                      let p = List.nth pulls ((!rr + i) mod n) in
                      if can p then (
                        rr := (!rr + i + 1) mod n;
                        Some p)
                      else find (i + 1)
                  in
                  find 0
            in
            match target with
            | None -> if keyed then Hashtbl.replace blocked m.key ()
            | Some p ->
                t.next_ack <- t.next_ack + 1;
                let ack_id = Printf.sprintf "ack-%s-%d-" m.id t.next_ack in
                let ack_id =
                  if String.length ack_id >= t.ack_id_size then ack_id
                  else
                    ack_id
                    ^ String.make (t.ack_id_size - String.length ack_id) 'x'
                in
                let until = t.clock.now () +. float p.deadline in
                m.state <- Leased { ack_id; until; pull = p };
                m.attempts <- m.attempts + 1;
                Hashtbl.replace t.by_ack ack_id m;
                p.leased <- ack_id :: p.leased;
                p.max_seen <- max p.max_seen (List.length p.leased);
                p.delivered <- p.delivered + 1;
                t.deliveries <-
                  (t.clock.now (), p.pid, m.data, m.attempts) :: t.deliveries;
                expire_later t m ack_id until;
                let rm =
                  V1.ReceivedMessage.make ~ack_id
                    ~message:
                      (V1.PubsubMessage.make ~data:(Bytes.of_string m.data)
                         ~message_id:m.id ~ordering_key:m.key
                         ~publish_time:{ seconds = 1_700_000_000; nanos = 5 }
                         ())
                    ~delivery_attempt:m.attempts ()
                in
                Hashtbl.replace batches p.pid
                  (rm
                  :: Option.value ~default:[] (Hashtbl.find_opt batches p.pid)))
      t.msgs;
    List.iter
      (fun p ->
        match Hashtbl.find_opt batches p.pid with
        | Some rms ->
            respond t p
              (V1.StreamingPullResponse.make ~received_messages:(List.rev rms)
                 ~subscription_properties:(props t) ())
        | None -> ())
      pulls
  end

let publish t ?(key = "") data =
  t.next_id <- t.next_id + 1;
  let m =
    {
      id = string_of_int t.next_id;
      data;
      key;
      seq = t.next_id;
      state = Available;
      attempts = 0;
    }
  in
  t.msgs <- t.msgs @ [ m ];
  deliver t

(* {1 Acks and deadlines} *)

let leased_with t ack_id =
  match Hashtbl.find_opt t.by_ack ack_id with
  | Some ({ state = Leased l; _ } as m) when l.ack_id = ack_id -> Some (m, l)
  | _ -> None

(* An ack: [true] if it took effect. *)
let ack t via ack_id =
  match leased_with t ack_id with
  | Some (m, l) ->
      unlease l.pull ack_id;
      m.state <- Acked;
      t.acks <- (t.clock.now (), m.data, via) :: t.acks;
      true
  | None -> false

let modify t via ack_id seconds =
  match leased_with t ack_id with
  | Some (m, l) ->
      if seconds = 0 then (
        t.nacks <- (t.clock.now (), m.data, via) :: t.nacks;
        release t m)
      else (
        t.extensions <- (t.clock.now (), m.data, seconds, via) :: t.extensions;
        l.until <- t.clock.now () +. float seconds;
        expire_later t m ack_id l.until);
      true
  | None -> false

(* {1 Calls} *)

let end_pull t p code message =
  if not p.closed then (
    p.closed <- true;
    Fake.Stream.finish ~message p.fs code);
  ignore t

let streaming_pull t server fs =
  let pull = ref None in
  Fake.Stream.on_message fs (fun s ->
      let r = decode V1.StreamingPullRequest.from_proto_exn s in
      match !pull with
      | None -> (
          let pid = List.length t.pulls in
          let p =
            {
              fs;
              server;
              pid;
              client_id = r.client_id;
              max_messages = r.max_outstanding_messages;
              max_bytes = r.max_outstanding_bytes;
              deadline = r.stream_ack_deadline_seconds;
              closed = false;
              leased = [];
              max_seen = 0;
              delivered = 0;
            }
          in
          pull := Some p;
          t.pulls <- p :: t.pulls;
          t.requests <- (t.clock.now (), pid, r) :: t.requests;
          if r.subscription <> t.subscription then
            end_pull t p Code.Not_found
              ("Resource not found (resource=" ^ r.subscription ^ ").")
          else if
            r.stream_ack_deadline_seconds < 10
            || r.stream_ack_deadline_seconds > 600
          then end_pull t p Code.Invalid_argument "bad stream_ack_deadline"
          else
            match t.fail_opens with
            | (code, msg) :: rest ->
                t.fail_opens <- rest;
                end_pull t p code msg
            | [] -> deliver t)
      | Some p ->
          t.requests <- (t.clock.now (), p.pid, r) :: t.requests;
          if r.subscription <> "" then
            end_pull t p Code.Invalid_argument "subscription on a later request"
          else (
            if r.stream_ack_deadline_seconds > 0 then
              p.deadline <- r.stream_ack_deadline_seconds;
            let confirmed = ref [] and invalid = ref [] in
            if not t.drop_stream_acks then
              List.iter
                (fun id ->
                  if ack t `Stream id then confirmed := id :: !confirmed
                  else invalid := id :: !invalid)
                r.ack_ids;
            let mconfirmed = ref [] and minvalid = ref [] in
            List.iter2
              (fun id s ->
                if modify t `Stream id s then mconfirmed := id :: !mconfirmed
                else minvalid := id :: !minvalid)
              r.modify_deadline_ack_ids r.modify_deadline_seconds;
            (if t.exactly_once && t.confirm then
               let ack_c =
                 if r.ack_ids = [] || t.drop_stream_acks then None
                 else
                   Some
                     (V1.StreamingPullResponse.AcknowledgeConfirmation.make
                        ~ack_ids:(List.rev !confirmed)
                        ~invalid_ack_ids:(List.rev !invalid) ())
               in
               let mod_c =
                 if r.modify_deadline_ack_ids = [] then None
                 else
                   Some
                     (V1.StreamingPullResponse.ModifyAckDeadlineConfirmation
                      .make ~ack_ids:(List.rev !mconfirmed)
                        ~invalid_ack_ids:(List.rev !minvalid) ())
               in
               if ack_c <> None || mod_c <> None then
                 respond t p
                   (V1.StreamingPullResponse.make
                      ?acknowledge_confirmation:ack_c
                      ?modify_ack_deadline_confirmation:mod_c
                      ~subscription_properties:(props t) ()));
            deliver t));
  Fake.Stream.on_end fs (fun () ->
      match !pull with
      | Some p when not p.closed ->
          p.closed <- true;
          Fake.Stream.finish p.fs Code.Ok
      | _ -> ())

let error_info reasons =
  Gcloud_runtime.Details.Error_info
    {
      reason = "EXACTLY_ONCE_ACKID_FAILURE";
      domain = "pubsub.googleapis.com";
      metadata = reasons;
    }

let unary t fs name f =
  Fake.Stream.on_end fs (fun () ->
      t.unary_calls <- (t.clock.now (), name) :: t.unary_calls;
      match t.unary_failures with
      | (code, msg) :: rest ->
          t.unary_failures <- rest;
          Fake.Stream.finish ~message:msg fs code
      | [] -> (
          match Fake.Stream.messages fs with
          | [ s ] -> (
              match f s with
              | `Ok ->
                  Fake.Stream.send fs "";
                  Fake.Stream.finish fs Code.Ok;
                  deliver_later t
              | `Not_found ->
                  Fake.Stream.finish ~message:"Resource not found" fs
                    Code.Not_found
              | `Refused reasons ->
                  Fake.Stream.finish
                    ~message:
                      "Some acknowledgement ids in the request were invalid."
                    ~details:[ error_info reasons ]
                    fs Code.Invalid_argument;
                  deliver_later t)
          | _ -> Fake.Stream.finish fs Code.Internal))

let acknowledge t fs =
  unary t fs "Acknowledge" (fun s ->
      let r = decode V1.AcknowledgeRequest.from_proto_exn s in
      if r.subscription <> t.subscription then `Not_found
      else
        let refused =
          List.filter_map
            (fun id ->
              if not t.exactly_once then (
                ignore (ack t `Unary id);
                None)
              else
                let reason =
                  match (leased_with t id, Hashtbl.find_opt t.by_ack id) with
                  | Some (m, _), _ -> t.ack_refusal m.data
                  | None, Some { state = Acked; _ } -> None
                  | None, _ -> Some "PERMANENT_FAILURE_INVALID_ACK_ID"
                in
                match reason with
                | Some why -> Some (id, why)
                | None ->
                    ignore (ack t `Unary id);
                    None)
            r.ack_ids
        in
        if refused = [] then `Ok else `Refused refused)

let modify_ack_deadline t fs =
  unary t fs "ModifyAckDeadline" (fun s ->
      let r = decode V1.ModifyAckDeadlineRequest.from_proto_exn s in
      if r.subscription <> t.subscription then `Not_found
      else
        let refused =
          List.filter_map
            (fun id ->
              if modify t `Unary id r.ack_deadline_seconds || not t.exactly_once
              then None
              else Some (id, "PERMANENT_FAILURE_INVALID_ACK_ID"))
            r.ack_ids
        in
        if refused = [] then `Ok else `Refused refused)

let handle t server fs =
  match Fake.Stream.path fs with
  | "/google.pubsub.v1.Subscriber/StreamingPull" -> streaming_pull t server fs
  | "/google.pubsub.v1.Subscriber/Acknowledge" -> acknowledge t fs
  | "/google.pubsub.v1.Subscriber/ModifyAckDeadline" -> modify_ack_deadline t fs
  | _ -> Fake.Stream.finish fs Code.Unimplemented

(* {1 Faults} *)

(* The open streams end with this status. *)
let end_streams t code message =
  List.iter (fun p -> end_pull t p code message) (open_pulls t)

(* The connection of these streams closes, without GOAWAY. *)
let close_connections t =
  List.iter
    (fun p ->
      p.closed <- true;
      Fake.close p.server)
    (open_pulls t)

(* GOAWAY NO_ERROR on the open streams' connections, which then end them
   UNAVAILABLE (as a server going away does). *)
let goaway t =
  List.iter
    (fun p ->
      Fake.goaway p.server ~last_stream:(Fake.Stream.id p.fs) ~code:0;
      end_pull t p Code.Unavailable
        "The service was unable to fulfill your request.")
    (open_pulls t)

(* {1 What happened} *)

let acked t = List.rev_map (fun (_, d, _) -> d) t.acks
let nacked t = List.rev_map (fun (_, d, _) -> d) t.nacks
let delivered t = List.rev_map (fun (_, _, d, _) -> d) t.deliveries
let pulls t = List.rev t.pulls
let requests t = List.rev t.requests

let unacked t =
  List.filter_map
    (fun m -> if m.state = Acked then None else Some m.data)
    t.msgs

let leased t =
  List.length
    (List.filter
       (fun m -> match m.state with Leased _ -> true | _ -> false)
       t.msgs)

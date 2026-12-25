module V1 = Gcloud_pubsub_v1
module G = Gcloud_runtime

(* Names *)

let is_full name = String.starts_with ~prefix:"projects/" name

(* Ids come from callers: one with a '/', or a full name with a "." or
   ".." segment, would name another resource once the path is resolved
   (fetch removes dot segments, and so may a server or a proxy). *)
let check_full name =
  if List.exists (fun s -> s = "." || s = "..") (String.split_on_char '/' name)
  then
    invalid_arg
      (Printf.sprintf "Gcloud_pubsub: %S: a name without . or .. segments" name)

let check_id ~what id =
  if id = "" || id = "." || id = ".." || String.contains id '/' then
    invalid_arg
      (Printf.sprintf
         "Gcloud_pubsub: %S is not a %s id (not empty, no /, not . nor ..; a \
          full name starts with projects/)"
         id what)

let name kind ~project id =
  if is_full id then (
    check_full id;
    id)
  else (
    check_id ~what:"project" project;
    check_id ~what:(String.sub kind 0 (String.length kind - 1)) id;
    Printf.sprintf "projects/%s/%s/%s" project kind id)

let topic_name = name "topics"
let subscription_name = name "subscriptions"
let snapshot_name = name "snapshots"

let emulator_base_url ?(getenv = Sys.getenv_opt) () =
  match getenv "PUBSUB_EMULATOR_HOST" with
  | Some h when String.trim h <> "" -> Some ("http://" ^ String.trim h ^ "/")
  | _ -> None

(* Messages *)

type outgoing = {
  data : string;
  attributes : (string * string) list;
  ordering_key : string;
}

let outgoing ?(attributes = []) ?(ordering_key = "") data =
  { data; attributes; ordering_key }

let size m =
  (* Base64 data, each attribute's key and value with quotes, a colon and a
     comma, the key, and the members' names. *)
  ((String.length m.data + 2) / 3 * 4)
  + List.fold_left
      (fun n (k, v) -> n + String.length k + String.length v + 6)
      0 m.attributes
  + String.length m.ordering_key
  + 48

type message = {
  id : string;
  data : string;
  attributes : (string * string) list;
  publish_time : Ptime.t;
  ordering_key : string;
  delivery_attempt : int option;
  ack_id : string;
  raw : V1.Received_message.t;
}

let message_of_raw (r : V1.Received_message.t) =
  let m =
    match r.message with Some m -> m | None -> V1.Pubsub_message.make ()
  in
  {
    id = m.message_id;
    data = m.data;
    attributes = G.String_map.bindings m.attributes;
    publish_time = Option.value ~default:Ptime.epoch m.publish_time;
    ordering_key = m.ordering_key;
    delivery_attempt =
      (if r.delivery_attempt > 0 then Some r.delivery_attempt else None);
    ack_id = r.ack_id;
    raw = r;
  }

let to_raw (m : outgoing) =
  V1.Pubsub_message.make ~data:m.data
    ~attributes:(G.String_map.of_seq (List.to_seq m.attributes))
    ~ordering_key:m.ordering_key ()

type ack_failure =
  | Invalid_ack_id
  | Transient of string
  | Other_failure of string

let ack_failures (e : G.api_error) =
  match G.Details.error_info e with
  | Some { reason = "EXACTLY_ONCE_ACKID_FAILURE"; metadata; _ } ->
      Some
        (List.map
           (fun (id, why) ->
             ( id,
               if why = "PERMANENT_FAILURE_INVALID_ACK_ID" then Invalid_ack_id
               else if String.starts_with ~prefix:"TRANSIENT_" why then
                 Transient why
               else Other_failure why ))
           metadata)
  | _ -> None

(* Errors *)

let has_status s = function
  | G.Error (Api { status = Some s'; _ }) -> s = s'
  | _ -> false

let is_not_found = function
  | G.Error (Api { code = 404; _ }) -> true
  | e -> has_status "NOT_FOUND" e

let is_already_exists = function
  | G.Error (Api { code = 409; status = None | Some "ALREADY_EXISTS"; _ }) ->
      true
  | e -> has_status "ALREADY_EXISTS" e

exception Paused of string
exception Overflow
exception Closed

let () =
  Printexc.register_printer (function
    | Paused k ->
        Some
          (Printf.sprintf
             "Gcloud_pubsub.Paused %S: publishing an earlier message of this \
              ordering key failed; resume it"
             k)
    | Overflow -> Some "Gcloud_pubsub.Overflow: the publisher is full"
    | Closed -> Some "Gcloud_pubsub.Closed: the publisher is closed"
    | _ -> None)

(* Batching *)

module Batching = struct
  type settings = {
    max_messages : int;
    max_bytes : int;
    max_delay : float;
    max_requests : int;
    max_pending_bytes : int;
  }

  let default =
    {
      max_messages = 100;
      max_bytes = 1_000_000;
      max_delay = 0.01;
      max_requests = 10;
      max_pending_bytes = 100_000_000;
    }

  type 'a batch = { key : string; items : 'a list; bytes : int }

  type 'a open_batch = {
    id : int;
    mutable rev : ('a * int) list;
    mutable count : int;
    mutable size : int;
  }

  type 'a t = {
    s : settings;
    opened : (string, 'a open_batch) Hashtbl.t;
    mutable ready : 'a batch list;  (** Cut, oldest first. *)
    busy : (string, unit) Hashtbl.t;  (** Keys with a batch in flight. *)
    paused : (string, unit) Hashtbl.t;
    mutable in_flight : int;
    mutable pending : int;
    mutable next_id : int;
  }

  let create s =
    {
      s =
        {
          s with
          max_messages = max 1 (min 1000 s.max_messages);
          (* The API's request limit (10 MB). *)
          max_bytes = max 1 (min 10_000_000 s.max_bytes);
          max_requests = max 1 s.max_requests;
        };
      opened = Hashtbl.create 7;
      ready = [];
      busy = Hashtbl.create 7;
      paused = Hashtbl.create 7;
      in_flight = 0;
      pending = 0;
      next_id = 0;
    }

  type added = Added of { timer : int option } | Refused of exn

  let cut t key =
    match Hashtbl.find_opt t.opened key with
    | None -> ()
    | Some b ->
        Hashtbl.remove t.opened key;
        t.ready <-
          t.ready @ [ { key; items = List.rev_map fst b.rev; bytes = b.size } ]

  let open_batch t key =
    t.next_id <- t.next_id + 1;
    let b = { id = t.next_id; rev = []; count = 0; size = 0 } in
    Hashtbl.replace t.opened key b;
    b

  let add t ~key ~size x =
    if Hashtbl.mem t.paused key then Refused (Paused key)
    else if t.pending > 0 && t.pending + size > t.s.max_pending_bytes then
      Refused Overflow
    else begin
      t.pending <- t.pending + size;
      let b, fresh =
        match Hashtbl.find_opt t.opened key with
        | Some b when b.size + size > t.s.max_bytes ->
            cut t key;
            (open_batch t key, true)
        | Some b -> (b, false)
        | None -> (open_batch t key, true)
      in
      b.rev <- (x, size) :: b.rev;
      b.count <- b.count + 1;
      b.size <- b.size + size;
      if b.count >= t.s.max_messages || b.size >= t.s.max_bytes then begin
        cut t key;
        Added { timer = None }
      end
      else Added { timer = (if fresh then Some b.id else None) }
    end

  let expire t ~key id =
    match Hashtbl.find_opt t.opened key with
    | Some b when b.id = id -> cut t key
    | _ -> ()

  let flush t =
    List.iter (cut t)
      (List.sort compare (Hashtbl.fold (fun k _ acc -> k :: acc) t.opened []))

  let next t =
    if t.in_flight >= t.s.max_requests then None
    else
      let rec take before = function
        | [] -> None
        | b :: rest when b.key = "" || not (Hashtbl.mem t.busy b.key) ->
            t.ready <- List.rev_append before rest;
            t.in_flight <- t.in_flight + 1;
            if b.key <> "" then Hashtbl.replace t.busy b.key ();
            Some b
        | b :: rest -> take (b :: before) rest
      in
      take [] t.ready

  let finished t b ~ok =
    t.in_flight <- t.in_flight - 1;
    t.pending <- t.pending - b.bytes;
    if b.key <> "" then Hashtbl.remove t.busy b.key;
    if ok || b.key = "" then []
    else begin
      Hashtbl.replace t.paused b.key ();
      let mine, others = List.partition (fun b' -> b'.key = b.key) t.ready in
      t.ready <- others;
      let queued = List.concat_map (fun b -> b.items) mine in
      let bytes = List.fold_left (fun n b -> n + b.bytes) 0 mine in
      let opened, obytes =
        match Hashtbl.find_opt t.opened b.key with
        | Some o ->
            Hashtbl.remove t.opened b.key;
            (List.rev_map fst o.rev, o.size)
        | None -> ([], 0)
      in
      t.pending <- t.pending - bytes - obytes;
      queued @ opened
    end

  let resume t key = Hashtbl.remove t.paused key
  let paused t key = Hashtbl.mem t.paused key
  let idle t = t.in_flight = 0 && t.ready = [] && Hashtbl.length t.opened = 0
  let pending_bytes t = t.pending
  let in_flight t = t.in_flight
end

(* Runners *)

module type RUNNER = sig
  include G.RUNNER

  val default_project : client -> string option io

  type 'a promise
  type 'a resolver

  val promise : unit -> 'a promise * 'a resolver
  val resolve : 'a resolver -> ('a, exn) result -> unit
  val await : 'a promise -> 'a io

  type scope
  type 'a scoped

  val scoped : (scope -> 'a) -> 'a scoped
  val spawn : scope -> (unit -> unit io) -> unit
  val spawn_daemon : scope -> (unit -> unit io) -> unit
end

module type S = sig
  type 'a io
  type client
  type 'a promise
  type 'a scoped

  val await : 'a promise -> 'a io

  val resolve :
    ?project:string ->
    client ->
    (project:string -> string -> string) ->
    string ->
    string io

  val create_topic :
    ?project:string ->
    ?labels:(string * string) list ->
    ?message_retention:Ptime.Span.t ->
    ?config:V1.Topic.t ->
    client ->
    string ->
    V1.Topic.t io

  val get_topic : ?project:string -> client -> string -> V1.Topic.t io
  val topic_exists : ?project:string -> client -> string -> bool io
  val delete_topic : ?project:string -> client -> string -> unit io

  val fold_topics :
    ?project:string ->
    ?page_size:int ->
    client ->
    ('a -> V1.Topic.t -> 'a io) ->
    'a ->
    'a io

  val list_topics_op :
    ?project:string ->
    ?page_size:int ->
    client ->
    (V1.List_topics_response.t, V1.Topic.t) G.Page.t G.op io

  type delivery =
    | Pull
    | Push of {
        endpoint : string;
        attributes : (string * string) list;
        oidc : (string * string) option;
        unwrapped : bool;
      }

  val create_subscription :
    ?project:string ->
    ?delivery:delivery ->
    ?ack_deadline:int ->
    ?message_retention:Ptime.Span.t ->
    ?retain_acked:bool ->
    ?filter:string ->
    ?dead_letter:string * int ->
    ?retry_backoff:Ptime.Span.t * Ptime.Span.t ->
    ?exactly_once:bool ->
    ?ordering:bool ->
    ?expiration:Ptime.Span.t option ->
    ?labels:(string * string) list ->
    ?config:V1.Subscription.t ->
    client ->
    topic:string ->
    string ->
    V1.Subscription.t io

  val get_subscription :
    ?project:string -> client -> string -> V1.Subscription.t io

  val subscription_exists : ?project:string -> client -> string -> bool io
  val delete_subscription : ?project:string -> client -> string -> unit io

  val fold_subscriptions :
    ?project:string ->
    ?page_size:int ->
    client ->
    ('a -> V1.Subscription.t -> 'a io) ->
    'a ->
    'a io

  val list_subscriptions_op :
    ?project:string ->
    ?page_size:int ->
    client ->
    (V1.List_subscriptions_response.t, V1.Subscription.t) G.Page.t G.op io

  val seek_to_time : ?project:string -> client -> string -> Ptime.t -> unit io

  val create_snapshot :
    ?project:string ->
    ?labels:(string * string) list ->
    client ->
    subscription:string ->
    string ->
    V1.Snapshot.t io

  val seek_to_snapshot :
    ?project:string -> client -> string -> snapshot:string -> unit io

  val delete_snapshot : ?project:string -> client -> string -> unit io

  val fold_snapshots :
    ?project:string ->
    ?page_size:int ->
    client ->
    ('a -> V1.Snapshot.t -> 'a io) ->
    'a ->
    'a io

  val publish :
    ?project:string -> client -> string -> outgoing list -> string list io

  val publish_one :
    ?project:string ->
    ?attributes:(string * string) list ->
    ?ordering_key:string ->
    client ->
    string ->
    string ->
    string io

  module Publisher : sig
    type t

    val create :
      ?settings:Batching.settings ->
      ?project:string ->
      client ->
      string ->
      t scoped

    val publish : t -> outgoing -> string promise
    val resume : t -> string -> unit
    val flush : t -> unit io
    val close : t -> unit io
    val pending_bytes : t -> int
  end

  val pull :
    ?project:string ->
    ?max_messages:int ->
    ?return_immediately:bool ->
    client ->
    string ->
    message list io

  val ack :
    ?project:string ->
    client ->
    string ->
    string list ->
    (string * ack_failure) list io

  val nack :
    ?project:string ->
    client ->
    string ->
    string list ->
    (string * ack_failure) list io

  val modify_ack_deadline :
    ?project:string ->
    client ->
    string ->
    seconds:int ->
    string list ->
    (string * ack_failure) list io

  module Subscriber : sig
    type settings = {
      max_outstanding : int;
      max_outstanding_bytes : int;
      max_concurrency : int;
      pull_max : int;
      lease_deadline : int;
      max_lease : float;
      ack_delay : float;
      nack_on_error : bool;
      pull_timeout : float;
    }

    val default : settings

    type event =
      | Handler_failed of message * exn
      | Ack_failed of message * ack_failure
      | Ack_request_failed of exn
      | Lease_ended of message
      | Pull_failed of exn

    type stats = {
      received : int;
      acked : int;
      nacked : int;
      handled : int;
      failed : int;
      extensions : int;
      pulls : int;
      max_running : int;
    }

    type t

    val start :
      ?settings:settings ->
      ?project:string ->
      ?on_event:(event -> unit) ->
      client ->
      string ->
      (message -> unit io) ->
      t scoped

    val stop : t -> unit io
    val wait : t -> unit io
    val stats : t -> stats
    val running : t -> int
  end
end

module Make (R : RUNNER) = struct
  type 'a io = 'a R.io
  type client = R.client
  type 'a promise = 'a R.promise
  type 'a scoped = 'a R.scoped

  module H = G.Helpers (R)
  module Topics = V1.Projects.Topics
  module Subscriptions = V1.Projects.Subscriptions
  module Snapshots = V1.Projects.Snapshots

  let ( let* ) = R.bind
  let await = R.await
  let string_map l = G.String_map.of_seq (List.to_seq l)

  let project ?project client =
    match project with
    | Some p -> R.return p
    | None -> (
        let* p = R.default_project client in
        match p with
        | Some p -> R.return p
        | None ->
            R.fail
              (Invalid_argument
                 "Gcloud_pubsub: no project given, and the client knows none"))

  (* [projects/P], P checked as the ids are. *)
  let project_name ?project:p client =
    let* p = project ?project:p client in
    match check_id ~what:"project" p with
    | () -> R.return ("projects/" ^ p)
    | exception e -> R.fail e

  let resolve ?project:p client f id =
    if is_full id then
      match check_full id with () -> R.return id | exception e -> R.fail e
    else
      let* project = project ?project:p client in
      match f ~project id with n -> R.return n | exception e -> R.fail e

  let rec iter f = function
    | [] -> R.return ()
    | x :: l ->
        let* () = f x in
        iter f l

  let fold_items client f acc op =
    H.fold_pages client
      (fun acc (p : _ G.Page.t) ->
        let rec go acc = function
          | [] -> R.return acc
          | x :: l ->
              let* acc = f acc x in
              go acc l
        in
        go acc p.items)
      acc op

  let exists f =
    R.catch
      (fun () ->
        let* _ = f () in
        R.return true)
      (fun e -> if is_not_found e then R.return false else R.fail e)

  (* Topics *)

  let create_topic ?project ?labels ?message_retention
      ?(config = V1.Topic.make ()) client id =
    let* name = resolve ?project client topic_name id in
    let body =
      {
        config with
        name;
        labels =
          (match labels with Some l -> string_map l | None -> config.labels);
        message_retention_duration =
          (match message_retention with
          | Some _ -> message_retention
          | None -> config.message_retention_duration);
      }
    in
    R.run client (Topics.create ~name ~body ())

  let get_topic ?project client id =
    let* topic = resolve ?project client topic_name id in
    R.run client (Topics.get ~topic ())

  let topic_exists ?project client id =
    exists (fun () -> get_topic ?project client id)

  let delete_topic ?project client id =
    let* topic = resolve ?project client topic_name id in
    R.run client (Topics.delete ~topic ())

  let list_topics_op ?project:p ?page_size client =
    let* p = project_name ?project:p client in
    R.return (Topics.list ~project:p ?page_size ())

  let fold_topics ?project ?page_size client f acc =
    let* op = list_topics_op ?project ?page_size client in
    fold_items client f acc op

  (* Subscriptions *)

  type delivery =
    | Pull
    | Push of {
        endpoint : string;
        attributes : (string * string) list;
        oidc : (string * string) option;
        unwrapped : bool;
      }

  let create_subscription ?project ?delivery ?ack_deadline ?message_retention
      ?retain_acked ?filter ?dead_letter ?retry_backoff ?exactly_once ?ordering
      ?expiration ?labels ?(config = V1.Subscription.make ()) client ~topic id =
    let* name = resolve ?project client subscription_name id in
    let* topic = resolve ?project client topic_name topic in
    let* dead_letter =
      match dead_letter with
      | None -> R.return config.dead_letter_policy
      | Some (t, n) ->
          let* t = resolve ?project client topic_name t in
          R.return
            (Some
               (V1.Dead_letter_policy.make ~dead_letter_topic:t
                  ~max_delivery_attempts:n ()))
    in
    let ( |? ) o d = match o with Some v -> v | None -> d in
    let body =
      {
        config with
        name;
        topic;
        push_config =
          (match delivery with
          | None -> config.push_config
          | Some Pull -> None
          | Some (Push p) ->
              Some
                (V1.Push_config.make ~push_endpoint:p.endpoint
                   ~attributes:(string_map p.attributes)
                   ?oidc_token:
                     (Option.map
                        (fun (service_account_email, audience) ->
                          V1.Oidc_token.make ~service_account_email ~audience ())
                        p.oidc)
                   ?wrapper:
                     (if p.unwrapped then
                        Some (No_wrapper (V1.No_wrapper.make ()))
                      else None)
                   ()));
        ack_deadline_seconds = ack_deadline |? config.ack_deadline_seconds;
        message_retention_duration =
          (match message_retention with
          | Some _ -> message_retention
          | None -> config.message_retention_duration);
        retain_acked_messages = retain_acked |? config.retain_acked_messages;
        filter = filter |? config.filter;
        dead_letter_policy = dead_letter;
        retry_policy =
          (match retry_backoff with
          | None -> config.retry_policy
          | Some (minimum_backoff, maximum_backoff) ->
              Some (V1.Retry_policy.make ~minimum_backoff ~maximum_backoff ()));
        enable_exactly_once_delivery =
          exactly_once |? config.enable_exactly_once_delivery;
        enable_message_ordering = ordering |? config.enable_message_ordering;
        expiration_policy =
          (match expiration with
          | None -> config.expiration_policy
          | Some ttl -> Some (V1.Expiration_policy.make ?ttl ()));
        labels =
          (match labels with Some l -> string_map l | None -> config.labels);
      }
    in
    R.run client (Subscriptions.create ~name ~body ())

  let get_subscription ?project client id =
    let* subscription = resolve ?project client subscription_name id in
    R.run client (Subscriptions.get ~subscription ())

  let subscription_exists ?project client id =
    exists (fun () -> get_subscription ?project client id)

  let delete_subscription ?project client id =
    let* subscription = resolve ?project client subscription_name id in
    R.run client (Subscriptions.delete ~subscription ())

  let list_subscriptions_op ?project:p ?page_size client =
    let* p = project_name ?project:p client in
    R.return (Subscriptions.list ~project:p ?page_size ())

  let fold_subscriptions ?project ?page_size client f acc =
    let* op = list_subscriptions_op ?project ?page_size client in
    fold_items client f acc op

  let seek ?project client id body =
    let* subscription = resolve ?project client subscription_name id in
    (* Seeking twice to the same point is harmless. *)
    let* _ =
      R.run client
        (G.with_idempotent true (Subscriptions.seek ~subscription ~body ()))
    in
    R.return ()

  let seek_to_time ?project client id time =
    seek ?project client id (V1.Seek_request.make ~target:(Time time) ())

  let seek_to_snapshot ?project client id ~snapshot =
    let* snapshot = resolve ?project client snapshot_name snapshot in
    seek ?project client id
      (V1.Seek_request.make ~target:(Snapshot snapshot) ())

  let create_snapshot ?project ?(labels = []) client ~subscription id =
    let* name = resolve ?project client snapshot_name id in
    let* subscription =
      resolve ?project client subscription_name subscription
    in
    R.run client
      (Snapshots.create ~name
         ~body:
           (V1.Create_snapshot_request.make ~labels:(string_map labels)
              ~subscription ())
         ())

  let delete_snapshot ?project client id =
    let* snapshot = resolve ?project client snapshot_name id in
    R.run client (Snapshots.delete ~snapshot ())

  let fold_snapshots ?project:p ?page_size client f acc =
    let* p = project_name ?project:p client in
    fold_items client f acc (Snapshots.list ~project:p ?page_size ())

  (* Publishing *)

  let publish_raw client topic messages =
    let* r =
      R.run client
        (G.with_idempotent true
           (Topics.publish ~topic
              ~body:
                (V1.Publish_request.make ~messages:(List.map to_raw messages) ())
              ()))
    in
    R.return r.message_ids

  let publish ?project client id (messages : outgoing list) =
    match messages with
    | [] -> R.return []
    | m :: l
      when List.exists
             (fun (m' : outgoing) -> m'.ordering_key <> m.ordering_key)
             l ->
        R.fail
          (Invalid_argument
             "Gcloud_pubsub.publish: messages with different ordering keys")
    | _ ->
        let* topic = resolve ?project client topic_name id in
        publish_raw client topic messages

  let publish_one ?project ?attributes ?ordering_key client id data =
    let* ids =
      publish ?project client id [ outgoing ?attributes ?ordering_key data ]
    in
    match ids with
    | [ id ] -> R.return id
    | _ -> R.fail (Failure "Gcloud_pubsub.publish_one: not one message id")

  (* Waiting for a condition: [wait c] returns at the next [broadcast c]. *)
  type cond = { mutable waiters : unit R.resolver list }

  let cond () = { waiters = [] }

  let wait c =
    let p, r = R.promise () in
    c.waiters <- r :: c.waiters;
    R.await p

  let broadcast c =
    let l = c.waiters in
    c.waiters <- [];
    List.iter (fun r -> R.resolve r (Ok ())) l

  let rec wait_until c pred =
    if pred () then R.return ()
    else
      let* () = wait c in
      wait_until c pred

  module Publisher = struct
    type item = {
      message : outgoing;
      answer : string R.resolver;
      epoch : int;  (** The flushes before it. *)
    }

    type t = {
      batches : item Batching.t;
      settings : Batching.settings;
      client : client;
      topic : string;
      project : string option;
      scope : R.scope;
      mutable name : string option;
      mutable closed : bool;
      idle : cond;  (** Broadcast as batches finish. *)
      mutable epoch : int;
      unsettled : (int, int) Hashtbl.t;
          (** Messages added and not yet answered, by epoch. *)
    }

    let create ?(settings = Batching.default) ?project client topic =
      R.scoped (fun scope ->
          {
            batches = Batching.create settings;
            settings;
            client;
            topic;
            project;
            scope;
            name = None;
            closed = false;
            idle = cond ();
            epoch = 0;
            unsettled = Hashtbl.create 7;
          })

    let topic t =
      match t.name with
      | Some n -> R.return n
      | None ->
          let* n = resolve ?project:t.project t.client topic_name t.topic in
          t.name <- Some n;
          R.return n

    let settle t i r =
      R.resolve i.answer r;
      match Hashtbl.find_opt t.unsettled i.epoch with
      | Some n when n > 1 -> Hashtbl.replace t.unsettled i.epoch (n - 1)
      | _ -> Hashtbl.remove t.unsettled i.epoch

    let rec pump t =
      match Batching.next t.batches with
      | None -> if Batching.idle t.batches then broadcast t.idle
      | Some b ->
          R.spawn t.scope (fun () -> send t b);
          pump t

    and send t (b : item Batching.batch) =
      (* Cancelled before its answer (Eio: the scope's switch failed or
         finished): the batch's messages fail with Closed, and so does the
         publisher (its scope can run nothing more), rather than their
         promises and flush waiting for good. *)
      let settled = ref false in
      let finally () =
        if not !settled then (
          settled := true;
          t.closed <- true;
          List.iter (fun i -> settle t i (Error Closed)) b.items;
          let dropped = Batching.finished t.batches b ~ok:false in
          List.iter (fun i -> settle t i (Error Closed)) dropped;
          broadcast t.idle)
      in
      R.protect
        (fun () ->
          let* r =
            R.catch
              (fun () ->
                let* topic = topic t in
                let* ids =
                  publish_raw t.client topic
                    (List.map (fun i -> i.message) b.items)
                in
                R.return (Ok ids))
              (fun e -> R.return (Error e))
          in
          settled := true;
          let ok =
            match r with
            | Ok ids when List.length ids = List.length b.items ->
                List.iter2 (fun i id -> settle t i (Ok id)) b.items ids;
                true
            | Ok _ ->
                let e =
                  Failure "Gcloud_pubsub: a publish answered too few ids"
                in
                List.iter (fun i -> settle t i (Error e)) b.items;
                false
            | Error e ->
                List.iter (fun i -> settle t i (Error e)) b.items;
                false
          in
          let dropped = Batching.finished t.batches b ~ok in
          List.iter (fun i -> settle t i (Error (Paused b.key))) dropped;
          broadcast t.idle;
          pump t;
          R.return ())
        ~finally

    let publish t (message : outgoing) =
      let p, answer = R.promise () in
      (if t.closed then R.resolve answer (Error Closed)
       else
         let key = message.ordering_key in
         match
           Batching.add t.batches ~key ~size:(size message)
             { message; answer; epoch = t.epoch }
         with
         | Refused e -> R.resolve answer (Error e)
         | Added { timer } ->
             Hashtbl.replace t.unsettled t.epoch
               (1
               + Option.value ~default:0 (Hashtbl.find_opt t.unsettled t.epoch)
               );
             Option.iter
               (fun id ->
                 R.spawn t.scope (fun () ->
                     let* () = R.sleep t.client t.settings.max_delay in
                     Batching.expire t.batches ~key id;
                     pump t;
                     R.return ()))
               timer;
             pump t);
      p

    let resume t key = Batching.resume t.batches key

    (* What was added before the call, not what others add meanwhile
       (under constant publishing, waiting for idle would not end): the
       epochs up to the call's. *)
    let flush t =
      let e = t.epoch in
      t.epoch <- e + 1;
      Batching.flush t.batches;
      pump t;
      wait_until t.idle (fun () ->
          not (Hashtbl.fold (fun k _ acc -> acc || k <= e) t.unsettled false))

    let close t =
      t.closed <- true;
      flush t

    let pending_bytes t = Batching.pending_bytes t.batches
  end

  (* Receiving *)

  let pull ?project ?(max_messages = 100) ?(return_immediately = false) client
      id =
    let* subscription = resolve ?project client subscription_name id in
    let* r =
      R.run client
        (G.with_idempotent true
           (Subscriptions.pull ~subscription
              ~body:(V1.Pull_request.make ~max_messages ~return_immediately ())
              ()))
    in
    R.return (List.map message_of_raw r.received_messages)

  let chunks n l =
    let rec go acc cur k = function
      | [] -> List.rev (if cur = [] then acc else List.rev cur :: acc)
      | x :: l when k = n -> go (List.rev cur :: acc) [ x ] 1 l
      | x :: l -> go acc (x :: cur) (k + 1) l
    in
    go [] [] 0 l

  (* An ack or deadline request, in chunks of 1,000 ids: the ids refused. *)
  let ack_request op ids =
    let rec go acc = function
      | [] -> R.return acc
      | [] :: rest -> go acc rest
      | ids :: rest ->
          let* failures =
            R.catch
              (fun () ->
                let* () = op ids in
                R.return [])
              (function
                | G.Error (Api e) as x -> (
                    match ack_failures e with
                    | Some l -> R.return l
                    | None -> R.fail x)
                | e -> R.fail e)
          in
          go (acc @ failures) rest
    in
    go [] (chunks 1000 ids)

  let ack_with client subscription ids =
    ack_request
      (fun ack_ids ->
        R.run client
          (G.with_idempotent true
             (Subscriptions.acknowledge ~subscription
                ~body:(V1.Acknowledge_request.make ~ack_ids ())
                ())))
      ids

  let modify_with client subscription seconds ids =
    ack_request
      (fun ack_ids ->
        R.run client
          (G.with_idempotent true
             (Subscriptions.modify_ack_deadline ~subscription
                ~body:
                  (V1.Modify_ack_deadline_request.make
                     ~ack_deadline_seconds:seconds ~ack_ids ())
                ())))
      ids

  let ack ?project client id ids =
    let* subscription = resolve ?project client subscription_name id in
    ack_with client subscription ids

  let modify_ack_deadline ?project client id ~seconds ids =
    let* subscription = resolve ?project client subscription_name id in
    modify_with client subscription seconds ids

  let nack ?project client id ids =
    modify_ack_deadline ?project client id ~seconds:0 ids

  module Subscriber = struct
    type settings = {
      max_outstanding : int;
      max_outstanding_bytes : int;
      max_concurrency : int;
      pull_max : int;
      lease_deadline : int;
      max_lease : float;
      ack_delay : float;
      nack_on_error : bool;
      pull_timeout : float;
    }

    let default =
      {
        max_outstanding = 1000;
        max_outstanding_bytes = 100 * 1024 * 1024;
        max_concurrency = 10;
        pull_max = 100;
        lease_deadline = 60;
        max_lease = 3600.;
        ack_delay = 0.1;
        nack_on_error = true;
        pull_timeout = 90.;
      }

    type event =
      | Handler_failed of message * exn
      | Ack_failed of message * ack_failure
      | Ack_request_failed of exn
      | Lease_ended of message
      | Pull_failed of exn

    type stats = {
      received : int;
      acked : int;
      nacked : int;
      handled : int;
      failed : int;
      extensions : int;
      pulls : int;
      max_running : int;
    }

    (* A message held: pulled, its handler not finished. *)
    type held = {
      m : message;
      bytes : int;
      received_at : float;
      mutable due : float;  (** When to extend its lease next. *)
      mutable leased : bool;  (** Still extended. *)
    }

    type t = {
      s : settings;
      client : client;
      id : string;
      project : string option;
      scope : R.scope;
      on_event : event -> unit;
      handler : message -> unit io;
      mutable name : string;
      held : (string, held) Hashtbl.t;  (** By ack id. *)
      mutable bytes : int;
      mutable waiting : held list;
          (** Not handed to a handler, oldest first. *)
      busy : (string, unit) Hashtbl.t;  (** Ordering keys being handled. *)
      mutable running : int;
      mutable acks : held list;
      mutable nacks : held list;
      mutable ack_timer : bool;
      mutable requests : int;  (** Ack and nack requests in flight. *)
      mutable stopping : bool;
      mutable stopped : bool;
      mutable fatal : exn option;
      changed : cond;  (** Room, handlers done, requests done, stop. *)
      lease_wake : cond;
      finished : unit R.promise * unit R.resolver;
      mutable st : stats;
    }

    (* Seconds before the end of a lease at which it is extended; and the
       first extension's delay, the ack deadline being at least 10 s. *)
    let margin = 5.
    let first_extension = 5.
    let report t e = try t.on_event e with _ -> ()

    let message_bytes (m : message) =
      List.fold_left
        (fun n (k, v) -> n + String.length k + String.length v)
        (String.length m.data) m.attributes

    let release t h =
      if Hashtbl.mem t.held h.m.ack_id then begin
        Hashtbl.remove t.held h.m.ack_id;
        t.bytes <- t.bytes - h.bytes
      end;
      broadcast t.changed

    let by_ack_id hs failures =
      List.filter_map
        (fun (id, f) ->
          Option.map
            (fun h -> (h, f))
            (List.find_opt (fun h -> h.m.ack_id = id) hs))
        failures

    (* The count kept by RUNNER.protect: a request cancelled (Eio: the
       scope's switch failed) is uncounted too, so that stop does not wait
       for it for good. *)
    let request t f =
      t.requests <- t.requests + 1;
      R.spawn t.scope (fun () ->
          R.protect
            (fun () ->
              R.catch f (fun e ->
                  report t (Ack_request_failed e);
                  R.return ()))
            ~finally:(fun () ->
              t.requests <- t.requests - 1;
              broadcast t.changed))

    (* Acks with exactly-once delivery: transient refusals sent again. *)
    let rec send_acks t attempt hs =
      let* failures =
        ack_with t.client t.name (List.map (fun h -> h.m.ack_id) hs)
      in
      let failures = by_ack_id hs failures in
      t.st <-
        { t.st with acked = t.st.acked + List.length hs - List.length failures };
      let transient, others =
        List.partition (function _, Transient _ -> true | _ -> false) failures
      in
      List.iter (fun (h, f) -> report t (Ack_failed (h.m, f))) others;
      if transient = [] then R.return ()
      else if attempt >= 3 then begin
        List.iter (fun (h, f) -> report t (Ack_failed (h.m, f))) transient;
        R.return ()
      end
      else
        let* () = R.sleep t.client (0.5 *. (2. ** float attempt)) in
        send_acks t (attempt + 1) (List.map fst transient)

    let flush_acks t =
      let acks = t.acks and nacks = t.nacks in
      t.acks <- [];
      t.nacks <- [];
      if acks <> [] then request t (fun () -> send_acks t 0 (List.rev acks));
      if nacks <> [] then
        request t (fun () ->
            let nacks = List.rev nacks in
            let* _ =
              modify_with t.client t.name 0
                (List.map (fun h -> h.m.ack_id) nacks)
            in
            t.st <- { t.st with nacked = t.st.nacked + List.length nacks };
            R.return ())

    let queue t h ~ack =
      release t h;
      if ack then t.acks <- h :: t.acks else t.nacks <- h :: t.nacks;
      if List.length t.acks + List.length t.nacks >= 1000 then flush_acks t
      else if not t.ack_timer then begin
        t.ack_timer <- true;
        R.spawn t.scope (fun () ->
            let* () = R.sleep t.client t.s.ack_delay in
            t.ack_timer <- false;
            flush_acks t;
            R.return ())
      end

    let rec dispatch t =
      if t.running < t.s.max_concurrency && not t.stopping then
        let rec take before = function
          | [] -> None
          | h :: rest
            when h.m.ordering_key = ""
                 || not (Hashtbl.mem t.busy h.m.ordering_key) ->
              t.waiting <- List.rev_append before rest;
              Some h
          | h :: rest -> take (h :: before) rest
        in
        match take [] t.waiting with
        | None -> ()
        | Some h ->
            run_handler t h;
            dispatch t

    and run_handler t h =
      let key = h.m.ordering_key in
      if key <> "" then Hashtbl.replace t.busy key ();
      t.running <- t.running + 1;
      if t.running > t.st.max_running then
        t.st <- { t.st with max_running = t.running };
      (* A handler cancelled (Eio: the scope's switch failed): not
         counted as running any more, its ordering key free, its message
         released (neither acked nor nacked: its lease ends), by
         RUNNER.protect. *)
      let settled = ref false in
      let settle () =
        settled := true;
        t.running <- t.running - 1;
        if key <> "" then Hashtbl.remove t.busy key
      in
      R.spawn t.scope (fun () ->
          R.protect
            (fun () ->
              let* r =
                R.catch
                  (fun () ->
                    let* () = t.handler h.m in
                    R.return None)
                  (fun e -> R.return (Some e))
              in
              settle ();
              (match r with
              | None ->
                  t.st <- { t.st with handled = t.st.handled + 1 };
                  queue t h ~ack:true
              | Some e ->
                  t.st <- { t.st with failed = t.st.failed + 1 };
                  report t (Handler_failed (h.m, e));
                  if t.s.nack_on_error then queue t h ~ack:false
                  else release t h);
              dispatch t;
              broadcast t.changed;
              R.return ())
            ~finally:(fun () ->
              if not !settled then (
                settle ();
                release t h)))

    let receive t msgs =
      let now = R.now t.client in
      List.iter
        (fun m ->
          let h =
            {
              m;
              bytes = message_bytes m;
              received_at = now;
              due = now +. first_extension;
              leased = true;
            }
          in
          Hashtbl.replace t.held m.ack_id h;
          t.bytes <- t.bytes + h.bytes;
          t.waiting <- t.waiting @ [ h ])
        msgs;
      t.st <- { t.st with received = t.st.received + List.length msgs };
      dispatch t;
      broadcast t.lease_wake

    (* Errors after which pulling again is pointless. *)
    let fatal = function
      | G.Error (Api { code; _ }) ->
          code >= 400 && code < 500 && code <> 408 && code <> 429
      | G.Error (Auth _) | Invalid_argument _ -> true
      | _ -> false

    let rec finish t =
      if t.stopping then
        let* () = wait_until t.changed (fun () -> t.stopped) in
        R.return ()
      else begin
        t.stopping <- true;
        let waiting = t.waiting in
        t.waiting <- [];
        List.iter (fun h -> queue t h ~ack:false) waiting;
        broadcast t.changed;
        let* () = wait_until t.changed (fun () -> t.running = 0) in
        flush_acks t;
        let* () =
          wait_until t.changed (fun () ->
              t.requests = 0 && t.acks = [] && t.nacks = [])
        in
        t.stopped <- true;
        broadcast t.changed;
        broadcast t.lease_wake;
        R.resolve (snd t.finished)
          (match t.fatal with Some e -> Error e | None -> Ok ());
        R.return ()
      end

    and pull_loop t =
      let rec loop backoff empty =
        if t.stopping then R.return ()
        else
          let room = t.s.max_outstanding - Hashtbl.length t.held in
          if room <= 0 || t.bytes >= t.s.max_outstanding_bytes then
            let* () = wait t.changed in
            loop backoff empty
          else
            let started = R.now t.client in
            let* r =
              R.catch
                (fun () ->
                  let* msgs =
                    pull
                      (R.Client.with_ ~timeout:t.s.pull_timeout t.client)
                      t.name ~max_messages:(min room t.s.pull_max)
                  in
                  R.return (Ok msgs))
                (fun e -> R.return (Error e))
            in
            match r with
            | Ok msgs when t.stopping ->
                if msgs <> [] then
                  request t (fun () ->
                      let* _ =
                        modify_with t.client t.name 0
                          (List.map (fun m -> m.ack_id) msgs)
                      in
                      t.st <-
                        { t.st with nacked = t.st.nacked + List.length msgs };
                      R.return ());
                R.return ()
            | Ok [] ->
                t.st <- { t.st with pulls = t.st.pulls + 1 };
                (* A server answering at once (an emulator, a fake): wait a
                   little; the real one waited already. *)
                let* () =
                  if R.now t.client -. started < 1. then R.sleep t.client empty
                  else R.return ()
                in
                loop 0.1 (Float.min 1. (empty *. 2.))
            | Ok msgs ->
                t.st <- { t.st with pulls = t.st.pulls + 1 };
                receive t msgs;
                loop 0.1 0.05
            | Error e when fatal e ->
                t.fatal <- Some e;
                finish t
            | Error e ->
                report t (Pull_failed e);
                let* () = R.sleep t.client backoff in
                loop (Float.min 10. (backoff *. 2.)) empty
      in
      let* r =
        R.catch
          (fun () ->
            let* name =
              resolve ?project:t.project t.client subscription_name t.id
            in
            t.name <- name;
            R.return None)
          (fun e -> R.return (Some e))
      in
      match r with
      | Some e ->
          t.fatal <- Some e;
          finish t
      | None -> loop 0.1 0.05

    let extend t hs =
      let* r =
        R.catch
          (fun () ->
            let* f =
              modify_with t.client t.name t.s.lease_deadline
                (List.map (fun h -> h.m.ack_id) hs)
            in
            R.return (Ok f))
          (fun e -> R.return (Error e))
      in
      (match r with
      | Ok failures ->
          t.st <- { t.st with extensions = t.st.extensions + List.length hs };
          List.iter
            (fun (h, f) ->
              h.leased <- false;
              report t (Ack_failed (h.m, f)))
            (by_ack_id hs failures)
      | Error e ->
          report t (Ack_request_failed e);
          (* Try again soon, before the lease ends. *)
          let soon = R.now t.client +. 1. in
          List.iter (fun h -> h.due <- soon) hs);
      R.return ()

    let rec lease_loop t =
      if t.stopped then R.return ()
      else if Hashtbl.length t.held = 0 then
        let* () = wait t.lease_wake in
        lease_loop t
      else
        let now = R.now t.client in
        let due =
          Hashtbl.fold
            (fun _ h acc -> if h.leased && h.due <= now then h :: acc else acc)
            t.held []
        in
        let ended, due =
          List.partition (fun h -> now -. h.received_at >= t.s.max_lease) due
        in
        List.iter
          (fun h ->
            h.leased <- false;
            report t (Lease_ended h.m);
            if List.memq h t.waiting then begin
              t.waiting <- List.filter (fun h' -> h' != h) t.waiting;
              release t h
            end)
          ended;
        let next = now +. float t.s.lease_deadline -. margin in
        List.iter (fun h -> h.due <- next) due;
        let* () =
          if due = [] then R.return ()
          else
            iter (extend t)
              (chunks 1000
                 (List.sort
                    (fun a b -> compare a.received_at b.received_at)
                    due))
        in
        let earliest =
          Hashtbl.fold
            (fun _ h acc -> if h.leased then Float.min acc h.due else acc)
            t.held infinity
        in
        let now = R.now t.client in
        let* () =
          if earliest = infinity then wait t.lease_wake
          else
            R.sleep t.client (Float.max 0.01 (Float.min 1. (earliest -. now)))
        in
        lease_loop t

    let start ?(settings = default) ?project ?(on_event = ignore) client id
        handler =
      R.scoped (fun scope ->
          let t =
            {
              s =
                {
                  settings with
                  pull_max = max 1 (min 1000 settings.pull_max);
                  max_concurrency = max 1 settings.max_concurrency;
                  lease_deadline = max 10 (min 600 settings.lease_deadline);
                };
              client;
              id;
              project;
              scope;
              on_event;
              handler;
              name = id;
              held = Hashtbl.create 64;
              bytes = 0;
              waiting = [];
              busy = Hashtbl.create 7;
              running = 0;
              acks = [];
              nacks = [];
              ack_timer = false;
              requests = 0;
              stopping = false;
              stopped = false;
              fatal = None;
              changed = cond ();
              lease_wake = cond ();
              finished = R.promise ();
              st =
                {
                  received = 0;
                  acked = 0;
                  nacked = 0;
                  handled = 0;
                  failed = 0;
                  extensions = 0;
                  pulls = 0;
                  max_running = 0;
                };
            }
          in
          let guard f () = R.catch f (fun _ -> R.return ()) in
          R.spawn_daemon scope (guard (fun () -> pull_loop t));
          R.spawn_daemon scope (guard (fun () -> lease_loop t));
          t)

    let stop t = finish t
    let wait t = R.await (fst t.finished)
    let stats t = t.st
    let running t = t.running
  end
end

(** Pub/Sub: topics and subscriptions, publishing with batching, pulling
    with a subscriber loop, over the REST API ([gcloud-api-pubsub.v1],
    {!Gcloud_pubsub_v1}).

    Instances: [Gcloud_pubsub_lwt], [Gcloud_pubsub_eio],
    [Gcloud_pubsub_async] ({!Make} applied to a runner). Failures are
    {!Gcloud_runtime.exception-Error}, in the runner's I/O, but for the few local
    exceptions below ({!Paused}, {!Overflow}, [Invalid_argument]).

    {b REST only.} Messages are received with [pull] (unary), not with
    gRPC's [StreamingPull], which this library does not have (no HTTP/2 or
    gRPC). What it costs, compared with the official clients: one request
    per batch of messages pulled (up to {!S.Subscriber.settings} [pull_max]
    at a time) rather than a stream; when there are no messages, a pull
    waits on the server (about 20 s, measured 2026-12-03) and answers
    empty; lease extensions, acks and nacks are separate requests (batched
    here); and exactly-once delivery confirms acks through error details
    rather than stream responses. Throughput per subscriber loop is bounded
    by one pull in flight at a time (live: 300 small messages received in
    about 6 s, in 3 pulls; run several loops for more).

    {b Delivery.} At least once: a message is redelivered if it is not
    acknowledged before its deadline, if it is nacked, or if an ack is lost;
    duplicates are possible, also with exactly-once delivery when an ack
    fails (reported: {!S.Subscriber.event}). Publishing is retried (as the
    official clients do), so a message can also be published twice.

    {b Names.} A topic, subscription or snapshot is its id ([orders]),
    with [~project] (default: the client's project,
    {!RUNNER.default_project}), or its full name
    ([projects/P/topics/orders]), with which [~project] is ignored.

    {b Emulator.} The official emulator ([gcloud beta emulators pubsub
    start]) is reached with a client whose [base_url] is
    [http://HOST:PORT/] and which has no credentials ([Anonymous]):
    {!emulator_base_url} reads [PUBSUB_EMULATOR_HOST] ([localhost:8085],
    no scheme) as the official clients do; the instances have
    [emulator_client]. Whether the emulator answers the REST API was not
    checked (it was not installed); its documentation lists what it lacks
    (no IAM, no message retention settings, no subscription expiry...).

    {b Generated layer.} IAM, schemas, snapshots' updates, BigQuery and
    Cloud Storage subscriptions, ingestion settings: {!Gcloud_pubsub_v1},
    run with the same client and the runner's [run], with the names from
    {!topic_name} and the like. *)

module V1 = Gcloud_pubsub_v1

(** {1 Names}

    An id is not empty, has no [/] and is not [.] nor [..]; a full name
    (from [projects/]) has no [.] nor [..] segment: such names would name
    another resource once the request's path is resolved. The functions
    below raise [Invalid_argument] (the operations fail with it, before any
    request) otherwise. *)

val topic_name : project:string -> string -> string
(** [projects/P/topics/T]; a full name is returned as is. *)

val subscription_name : project:string -> string -> string
(** [projects/P/subscriptions/S]; a full name is returned as is. *)

val snapshot_name : project:string -> string -> string
(** [projects/P/snapshots/S]; a full name is returned as is. *)

val emulator_base_url :
  ?getenv:(string -> string option) -> unit -> string option
(** [http://HOST:PORT/] if [PUBSUB_EMULATOR_HOST] is set ([HOST:PORT], as
    the official clients read it; an IPv6 host in brackets, [[::1]:8085]),
    [None] otherwise. *)

(** {1 Messages} *)

type outgoing = {
  data : string;  (** Bytes; may be empty if there are attributes. *)
  attributes : (string * string) list;
  ordering_key : string;  (** [""]: none. *)
}
(** A message to publish. *)

val outgoing :
  ?attributes:(string * string) list ->
  ?ordering_key:string ->
  string ->
  outgoing
(** [outgoing data]. *)

val size : outgoing -> int
(** The bytes a message takes in a publish request: its data in base64,
    its attributes and ordering key, with some JSON overhead. What the
    publisher's byte thresholds count. *)

type message = {
  id : string;  (** Unique within the topic. *)
  data : string;
  attributes : (string * string) list;  (** In key order. *)
  publish_time : Ptime.t;  (** The epoch if the server gave none. *)
  ordering_key : string;
  delivery_attempt : int option;
      (** 1 at the first delivery, then 1 + the number of nacks and expired
          deadlines (approximately); only with a dead-letter policy
          ([None] otherwise: the API gives 0). *)
  ack_id : string;  (** For {!S.ack}, {!S.nack}, {!S.modify_ack_deadline}. *)
  raw : V1.Received_message.t;
}
(** A message received. *)

val message_of_raw : V1.Received_message.t -> message
(** A received message, from the generated value. *)

(** Why the server refused an ack id, with exactly-once delivery: an error
    whose [ErrorInfo] has reason [EXACTLY_ONCE_ACKID_FAILURE] and, as
    metadata, the reason of each refused ack id (the others succeeded).
    Subscriptions without exactly-once delivery report none (an expired
    ack id is ignored). *)
type ack_failure =
  | Invalid_ack_id
      (** [PERMANENT_FAILURE_INVALID_ACK_ID]: unknown, malformed, or expired
          (the message will be, or was, delivered again). *)
  | Transient of string
      (** [TRANSIENT_FAILURE_...]: may succeed if sent again. *)
  | Other_failure of string  (** Any other reason the server gives. *)

val ack_failures :
  Gcloud_runtime.api_error -> (string * ack_failure) list option
(** The refused ack ids of such an error; [None] for any other error. *)

(** {1 Errors} *)

val is_not_found : exn -> bool
(** [NOT_FOUND] (404). *)

val is_already_exists : exn -> bool
(** [ALREADY_EXISTS] (409). *)

exception Paused of string
(** A publisher refuses messages of this ordering key: publishing an
    earlier one failed ({!S.Publisher.resume}). *)

exception Overflow
(** A publisher holds as many bytes as it may ({!Batching.settings}
    [max_pending_bytes]). *)

exception Closed
(** The publisher was closed. *)

(** {1 Batching}

    How a publisher cuts its batches, apart from time and I/O (so that it
    can be tested alone). Batches are per ordering key (the API takes one
    key per request), the key [""] being unordered: a batch is cut when
    it reaches [max_messages] or [max_bytes] (before a message that would
    exceed [max_bytes]: a message larger than it is sent alone), when its
    first message is [max_delay] old ({!Batching.expire}), or on {!Batching.flush}. Batches
    are sent in the order cut, at most [max_requests] at once, and for an
    ordering key one at a time. When a batch of an ordering key fails, the
    key is paused: its pending messages are failed and new ones refused
    until {!Batching.resume}. *)
module Batching : sig
  type settings = {
    max_messages : int;
        (** Per request (default 100; the API's limit: 1,000). *)
    max_bytes : int;
        (** Per request, as {!size} counts (default 1 MB; at most the
            API's 10 MB). *)
    max_delay : float;
        (** Seconds a message may wait for others (default 0.01). *)
    max_requests : int;  (** Publish requests in flight (default 10). *)
    max_pending_bytes : int;
        (** Bytes held, waiting or in flight, beyond which {!val-add} refuses
            messages (default 100 MB). *)
  }

  val default : settings
  (** Count 100, 1 MB, 10 ms, 10 requests, 100 MB held. *)

  type 'a t
  (** Messages of type ['a] (with whatever the caller needs to answer
      them) waiting to be sent, and the state of the batches sent. *)

  type 'a batch = {
    key : string;  (** The ordering key. *)
    items : 'a list;  (** In the order added. *)
    bytes : int;
  }

  val create : settings -> 'a t
  (** No batch yet. *)

  type added =
    | Added of { timer : int option }
        (** Added; [Some id] when it opened a batch: call
            [expire t ~key id] after [max_delay]. *)
    | Refused of exn  (** [Paused key] or [Overflow]: not added. *)

  val add : 'a t -> key:string -> size:int -> 'a -> added
  (** Add a message of an ordering key ([""]: none), of [size] bytes
      ({!Gcloud_pubsub.size}), cutting the key's batch if full. *)

  val expire : 'a t -> key:string -> int -> unit
  (** The batch [id] of [key] is cut, if it is still open. *)

  val flush : 'a t -> unit
  (** Cut every open batch. *)

  val next : 'a t -> 'a batch option
  (** A batch to send now, if any (it is then in flight): the oldest cut
      one that the request and key limits allow. *)

  val finished : 'a t -> 'a batch -> ok:bool -> 'a list
  (** A batch sent: its request is done. If it failed and has an ordering
      key, the key is paused, and the messages of that key still waiting
      are removed and returned (to be failed with [Paused key]). *)

  val resume : 'a t -> string -> unit
  (** Accept messages of a paused key again. *)

  val paused : 'a t -> string -> bool
  (** Whether the key is paused. *)

  val idle : 'a t -> bool
  (** Nothing waiting, open or in flight. *)

  val pending_bytes : 'a t -> int
  (** Bytes waiting or in flight. *)

  val in_flight : 'a t -> int
  (** Requests in flight. *)
end

(** {1 Runners} *)

(** What the layer needs from a runner: [Gcloud_lwt.Runner] and the like,
    the client's default project, promises, and a way to run tasks
    concurrently. Implemented by the instances' [Runner] modules (Lwt:
    [Lwt.t] and [Lwt.async]; Eio: [Eio.Promise] and fibers of a switch;
    Async: deferreds and [don't_wait_for]). The functor's state is not
    protected against parallelism: use a publisher or subscriber from one
    domain (Eio). *)
module type RUNNER = sig
  include Gcloud_runtime.RUNNER

  val default_project : client -> string option io
  (** The project of names given without one: the instances give the
      client's ([Gcloud_lwt.Client.project] and the like: its [~project],
      else the credentials', else their quota project). *)

  type 'a promise
  (** The runner's promise of a value or an exception: [Lwt.t],
      [Eio.Promise.or_exn], [('a, exn) result Deferred.t]. *)

  type 'a resolver
  (** Fulfils or fails a promise. *)

  val promise : unit -> 'a promise * 'a resolver
  (** A pending promise and its resolver. *)

  val resolve : 'a resolver -> ('a, exn) result -> unit
  (** Once; later calls are ignored. *)

  val await : 'a promise -> 'a io
  (** The value of a promise (fails with its exception). *)

  type scope
  (** Where tasks run: an [Eio.Switch.t]; nothing with Lwt and Async. *)

  type 'a scoped
  (** ['a] with Lwt and Async, [sw:Eio.Switch.t -> 'a] with Eio: what
      starts tasks takes their scope. *)

  val scoped : (scope -> 'a) -> 'a scoped
  (** [scoped f]: what takes the scope and calls [f] with it. *)

  val spawn : scope -> (unit -> unit io) -> unit
  (** Run a task concurrently (it fails with nothing: the layer catches its
      exceptions). With Eio, the switch waits for it. *)

  val spawn_daemon : scope -> (unit -> unit io) -> unit
  (** The same, for a loop that may never end: with Eio, cancelled when
      the switch's other fibers are done. *)
end

module type S = sig
  type 'a io
  type client
  type 'a promise
  type 'a scoped

  val await : 'a promise -> 'a io
  (** The value of a promise (fails with its exception). *)

  val resolve :
    ?project:string ->
    client ->
    (project:string -> string -> string) ->
    string ->
    string io
  (** [resolve client topic_name id]: a full name, as the functions below
      resolve [id]. Fails with [Invalid_argument] for an id if no project
      is given or known. *)

  (** {1 Topics} *)

  val create_topic :
    ?project:string ->
    ?labels:(string * string) list ->
    ?message_retention:Ptime.Span.t ->
    ?config:V1.Topic.t ->
    client ->
    string ->
    V1.Topic.t io
  (** A new topic. [message_retention] (10 minutes to 31 days): how long
      published messages are kept, acknowledged or not (for seeking back).
      [config]: the other members of the topic (schema settings, storage
      policy, KMS key, ingestion), sent as given ([labels] and
      [message_retention] override its members). Fails with
      [ALREADY_EXISTS] ({!Gcloud_pubsub.is_already_exists}) if it exists. Retried ([PUT]):
      a first attempt that went through makes the retry fail with
      [ALREADY_EXISTS]. *)

  val get_topic : ?project:string -> client -> string -> V1.Topic.t io
  (** The topic; fails with [NOT_FOUND] ({!Gcloud_pubsub.is_not_found}). *)

  val topic_exists : ?project:string -> client -> string -> bool io
  (** Whether it exists ({!get_topic} not failing with [NOT_FOUND]). *)

  val delete_topic : ?project:string -> client -> string -> unit io
  (** Its subscriptions are kept, detached ([topic] is [_deleted-topic_]). *)

  val fold_topics :
    ?project:string ->
    ?page_size:int ->
    client ->
    ('a -> V1.Topic.t -> 'a io) ->
    'a ->
    'a io
  (** Fold over the project's topics, a page at a time. *)

  val list_topics_op :
    ?project:string ->
    ?page_size:int ->
    client ->
    (V1.List_topics_response.t, V1.Topic.t) Gcloud_runtime.Page.t
    Gcloud_runtime.op
    io
  (** The first page's request, for the runners' [items] (the instances'
      streams). *)

  (** {1 Subscriptions} *)

  type delivery =
    | Pull  (** Messages are pulled (the default). *)
    | Push of {
        endpoint : string;  (** An HTTPS URL. *)
        attributes : (string * string) list;
            (** [x-goog-version] and the like. *)
        oidc : (string * string) option;
            (** [Some (service_account_email, audience)]: requests carry an
                OIDC token ([audience] [""]: the endpoint). *)
        unwrapped : bool;
            (** The message's data as the body, without the JSON envelope
                (attributes as headers). *)
      }  (** Pub/Sub sends each message to an endpoint. *)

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
  (** [create_subscription client ~topic id] ([topic] is resolved as the
      subscription's name). [ack_deadline]: seconds, 10 (the default) to
      600. [message_retention]: of unacknowledged messages (and acknowledged
      ones with [retain_acked]), 10 minutes to 31 days (default 7 days).
      [filter]: on attributes ([attributes.kind = "a"]), immutable.
      [dead_letter (topic, max_delivery_attempts)]: messages delivered that
      many times (5 to 100) are forwarded to [topic] (which needs Pub/Sub's
      service account to be allowed to publish there, and to pull from
      this subscription: IAM, not done here); it also makes
      {!Gcloud_pubsub.message.delivery_attempt} available. [retry_backoff (min, max)]:
      redelivery after a nack or an expired deadline is delayed
      exponentially between them (default: at once). [exactly_once]: acks
      are confirmed ({!Gcloud_pubsub.ack_failure}). [ordering]: messages of an ordering
      key are delivered in order. [expiration]: [None] never expires,
      [Some d] after [d] without activity (default 31 days). [config]: the
      other members, as given. Retried as {!create_topic}. *)

  val get_subscription :
    ?project:string -> client -> string -> V1.Subscription.t io
  (** The subscription; fails with [NOT_FOUND]. *)

  val subscription_exists : ?project:string -> client -> string -> bool io
  (** Whether it exists. *)

  val delete_subscription : ?project:string -> client -> string -> unit io
  (** Its unacknowledged messages are dropped. *)

  val fold_subscriptions :
    ?project:string ->
    ?page_size:int ->
    client ->
    ('a -> V1.Subscription.t -> 'a io) ->
    'a ->
    'a io
  (** Fold over the project's subscriptions, a page at a time. *)

  val list_subscriptions_op :
    ?project:string ->
    ?page_size:int ->
    client ->
    (V1.List_subscriptions_response.t, V1.Subscription.t) Gcloud_runtime.Page.t
    Gcloud_runtime.op
    io
  (** The first page's request, for the runners' [items]. *)

  val seek_to_time : ?project:string -> client -> string -> Ptime.t -> unit io
  (** Mark as acknowledged the messages published before the time, and as
      not acknowledged those after it (as far as the subscription's or
      topic's retention allows). *)

  val create_snapshot :
    ?project:string ->
    ?labels:(string * string) list ->
    client ->
    subscription:string ->
    string ->
    V1.Snapshot.t io
  (** [create_snapshot client ~subscription id]: the subscription's
      acknowledgement state, now (kept 7 days at most). *)

  val seek_to_snapshot :
    ?project:string -> client -> string -> snapshot:string -> unit io
  (** Set the subscription's acknowledgement state to the snapshot's. *)

  val delete_snapshot : ?project:string -> client -> string -> unit io
  (** Delete a snapshot. *)

  val fold_snapshots :
    ?project:string ->
    ?page_size:int ->
    client ->
    ('a -> V1.Snapshot.t -> 'a io) ->
    'a ->
    'a io
  (** Fold over the project's snapshots, a page at a time. *)

  (** {1 Publishing} *)

  val publish :
    ?project:string -> client -> string -> outgoing list -> string list io
  (** One request: the message ids, in order. The messages must share one
      ordering key ([Invalid_argument] otherwise), and be at most 1,000
      and 10 MB. Retried after transport errors and 5xx (so a message may
      be published twice). *)

  val publish_one :
    ?project:string ->
    ?attributes:(string * string) list ->
    ?ordering_key:string ->
    client ->
    string ->
    string ->
    string io
  (** [publish_one client topic data]: its message id. *)

  (** A batching publisher, as the official clients have: messages
      accumulate in batches per ordering key ({!Gcloud_pubsub.Batching}), sent
      concurrently; each {!publish} gives a promise of the message id.
      With an ordering key, batches are sent one at a time, in order; a
      failure (after the runner's retries) pauses the key. *)
  module Publisher : sig
    type t

    val create :
      ?settings:Batching.settings ->
      ?project:string ->
      client ->
      string ->
      t scoped
    (** A publisher to a topic (resolved at the first send). With Eio, its
        requests run in the switch given: close it before the switch
        ends. A request cancelled with the switch fails its messages with
        {!Gcloud_pubsub.exception-Closed}, and closes the publisher. *)

    val publish : t -> outgoing -> string promise
    (** Queue a message: the promise is fulfilled with its id once
        published, or fails with the request's error, {!Gcloud_pubsub.exception-Paused} (its
        ordering key is paused), {!Gcloud_pubsub.exception-Overflow} or {!Gcloud_pubsub.exception-Closed}. Does not
        block. *)

    val resume : t -> string -> unit
    (** Accept messages of a paused ordering key again. *)

    val flush : t -> unit io
    (** Send the messages published before the call, and wait for their
        answers (failures included); not for those published meanwhile
        (by other fibres). *)

    val close : t -> unit io
    (** Refuse new messages ({!Gcloud_pubsub.exception-Closed}), then {!flush}. *)

    val pending_bytes : t -> int
    (** Bytes queued or in flight. *)
  end

  (** {1 Receiving} *)

  val pull :
    ?project:string ->
    ?max_messages:int ->
    ?return_immediately:bool ->
    ?timeout:float ->
    client ->
    string ->
    message list io
  (** Up to [max_messages] (default 100) messages, leased for the
      subscription's ack deadline. Without [return_immediately] (deprecated
      by the API, default [false]), the server waits for messages for a
      while (about 20 s) before answering none: [timeout] (default the
      client's, 60 s) must exceed it. Retried (a lost answer leases
      messages that come back after the deadline). *)

  val ack :
    ?project:string ->
    client ->
    string ->
    string list ->
    (string * ack_failure) list io
  (** Acknowledge messages by ack id (in requests of at most 1,000): the
      ids refused, with exactly-once delivery ({!Gcloud_pubsub.ack_failure}); any other
      error fails. Retried. *)

  val nack :
    ?project:string ->
    client ->
    string ->
    string list ->
    (string * ack_failure) list io
  (** Give messages back for redelivery now (a deadline of 0). *)

  val modify_ack_deadline :
    ?project:string ->
    client ->
    string ->
    seconds:int ->
    string list ->
    (string * ack_failure) list io
  (** Set the messages' deadline to [seconds] from now (0 to 600). *)

  (** A subscriber loop: pulls messages and runs a handler on each,
      concurrently, extending their leases while they wait and run, then
      acks those whose handler succeeded and nacks the others.

      - {b Flow control.} At most [max_outstanding] messages and
        [max_outstanding_bytes] bytes of data are held (pulled and not yet
        acked or nacked); pulls ask for no more than the room left, but a
        pull can exceed the byte limit (the API limits counts only).
        At most [max_concurrency] handlers run at once.
      - {b Leases.} A message's lease is extended to [lease_deadline]
        seconds from then, 5 s before it would end: the first time 5 s
        after it was received (the minimum ack deadline being 10 s), then
        every [lease_deadline - 5] s, as long as it is held, and at most
        [max_lease] seconds after it was received (then it is let go: it
        will be delivered again, and its handler's ack may fail).
      - {b Acks.} After its handler, a message is acked or nacked in a
        batch of acks sent [ack_delay] later (or at 1,000). With
        exactly-once delivery, transient refusals are sent again (3
        times), and others are reported ([Ack_failed]).
      - {b Ordering.} Messages of one ordering key are handled one at a
        time, in the order received. A failure does not hold back its key:
        the messages received after the failed one are handled (and
        acked) before it comes back, nacked, with them (duplicates): a
        handler failing once on [a0] sees [a0 a1 a2 a0 a1 a2]. To keep the
        order across failures, retry within the handler.
      - {b Errors.} A handler failing (with an exception or a failed I/O)
        nacks its message ([nack_on_error], default) or lets its lease
        end. A pull failing with a rate limit, 408, 5xx or a transport
        error is retried with backoff (0.1 s doubling to 10 s); any other
        error (the subscription does not exist, permission denied) stops
        the loop, and {!Subscriber.wait} fails with it.
      - {b Stop.} {!Subscriber.stop} stops pulling, nacks the messages not handed to a
        handler, waits for the handlers running, sends their acks and
        nacks, and returns. A pull in flight is not waited for: its
        messages are nacked when it answers (Lwt, Async) or, its fiber
        cancelled with the switch (Eio), delivered again after the ack
        deadline. *)
  module Subscriber : sig
    type settings = {
      max_outstanding : int;  (** Default 1,000. *)
      max_outstanding_bytes : int;  (** Default 100 MiB. *)
      max_concurrency : int;  (** Handlers at once (default 10). *)
      pull_max : int;  (** Messages per pull (default 100, at most 1,000). *)
      lease_deadline : int;
          (** Seconds per extension (default 60, 10 to 600). *)
      max_lease : float;  (** Seconds (default 3,600). *)
      ack_delay : float;  (** Seconds acks wait for others (default 0.1). *)
      nack_on_error : bool;  (** Default [true]. *)
      pull_timeout : float;
          (** Seconds a pull may take (default 90): the server waits about
              20 s before answering that there are no messages. *)
    }

    val default : settings
    (** 1,000 messages, 100 MiB, 10 handlers, pulls of 100 messages
        and at most 90 s, leases of 60 s for at most 3,600 s, acks after
        0.1 s, nack on error. *)

    (** What a loop reports as it goes ([on_event]). *)
    type event =
      | Handler_failed of message * exn
      | Ack_failed of message * ack_failure
          (** An ack refused for good (exactly-once delivery): the message
              may be delivered again. *)
      | Ack_request_failed of exn
          (** An ack, nack or lease request failed (after its retries): its
              messages will be delivered again. *)
      | Lease_ended of message  (** Held [max_lease] seconds: let go. *)
      | Pull_failed of exn  (** A pull failed; retried. *)

    type stats = {
      received : int;
      acked : int;  (** Acks sent and not refused. *)
      nacked : int;
      handled : int;  (** Handlers that returned. *)
      failed : int;  (** Handlers that failed. *)
      extensions : int;  (** Lease extensions (of one message each). *)
      pulls : int;
      max_running : int;  (** The most handlers seen running at once. *)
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
    (** [start client subscription handler]: a loop, running until
        {!stop} or a fatal error. With Eio, its fibers run in the switch
        given. *)

    val stop : t -> unit io
    (** Stop gracefully (see above); returns when done. *)

    val wait : t -> unit io
    (** Returns once the loop has stopped ({!stop}); fails with the error
        that stopped it otherwise. *)

    val stats : t -> stats
    (** Counts since {!start}. *)

    val running : t -> int
    (** Handlers running now. *)
  end
end

module Make (R : RUNNER) :
  S
    with type 'a io = 'a R.io
     and type client = R.client
     and type 'a promise = 'a R.promise
     and type 'a scoped = 'a R.scoped

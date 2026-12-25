(** Pub/Sub's streaming subscriber, over gRPC's [StreamingPull].

    Messages arrive on one or several bidirectional streams
    ([google.pubsub.v1.Subscriber/StreamingPull]) and are handed to a
    handler ({!S.Subscriber.start}) or taken one by one
    ({!S.Subscriber.next}). The subscriber extends their leases while they
    are held, sends acknowledgements and deadline changes in batches on the
    streams, reopens a stream that ends, and keeps at most a number of
    messages and bytes outstanding. Messages are {!Gcloud_pubsub.message}s,
    as the REST layer's ([gcloud-services.pubsub]) give them; failures are
    {!Gcloud_runtime.exception-Error}, a gRPC status as
    {!Gcloud_grpc.Status.to_error} makes it.

    Instances: [Gcloud_pubsub_grpc_lwt], [Gcloud_pubsub_grpc_eio],
    [Gcloud_pubsub_grpc_async] ({!Make} applied to a runner and its gRPC
    client). The subscriber takes a gRPC channel to
    [pubsub.googleapis.com] (e.g. [Gcloud_grpc_lwt.default_channel]), on
    which it opens its streams and sends its unary calls.

    {b Emulator.} The official emulator ([gcloud beta emulators pubsub
    start]) is reached by a channel in clear, without credentials:
    {!emulator_host} reads [PUBSUB_EMULATOR_HOST] as the official clients
    do, and the instances have [emulator_channel].

    {b Compared with the REST subscriber} ({!Gcloud_pubsub.S.Subscriber}):
    no request per batch of messages, which arrive as soon as they are
    published (the REST loop pulls one batch at a time, and a pull waits
    about 20 s on the server when there are none); acknowledgements and
    lease extensions travel on the stream (by unary calls with exactly-once
    delivery). The REST subscriber needs no
    gRPC, and runs under js_of_ocaml.

    {b Streams.} Each stream is opened with the subscription, the stream's
    ack deadline (that of {b leases} below), the subscriber's client id
    (the same for all its streams and their reopenings, so that the server
    balances messages and keeps their state across a reopening), and the
    stream's share of the flow-control limits ({!settings.max_outstanding}
    and {!settings.max_outstanding_bytes} divided by
    {!settings.streams}, rounded up). The streams share the channel's
    HTTP/2 connection. An empty request is sent on a stream after
    {!settings.heartbeat} seconds without one (as Google's clients do:
    Pub/Sub may end a stream idle for 60 s). The stream's ack deadline,
    when it has changed ({b leases} below), goes with the next request
    written on it, a heartbeat or a batch of acks and extensions.

    {b Reopening.} A stream that ends is opened again, unless the
    subscriber is stopping: at once if it ended [OK] after it worked
    (received a response, or stayed open {!settings.heartbeat} seconds),
    otherwise after a delay ({!settings.reopen_backoff}, from its initial
    value again after a stream that worked). Pub/Sub ends streams from time to
    time, and when their connection goes away. The statuses reopened: [OK], [UNAVAILABLE],
    [DEADLINE_EXCEEDED], [INTERNAL], [RESOURCE_EXHAUSTED], [ABORTED],
    [CANCELLED] (not by this subscriber), [UNKNOWN] when it is not the
    server's ([grpc-status] absent: a stream reset, a connection lost),
    and [UNAUTHENTICATED] on a stream that had received a response (its
    token may have expired during the stream; the client already sends a
    call refused at once again with a renewed token). Any other status
    ([NOT_FOUND], [PERMISSION_DENIED], [INVALID_ARGUMENT],
    [FAILED_PRECONDITION], [UNAUTHENTICATED] on a new stream...) stops the
    subscriber with that error ({!S.Subscriber.wait} fails with it).

    {b Leases.} A message held (received, and neither acknowledged nor
    nacked) has its deadline extended before it ends: 5 s before (half the
    deadline if it is shorter), in batches gathering what is due within a
    second, on a stream (by unary [ModifyAckDeadline] while none is open,
    and with exactly-once delivery).
    The deadline asked for is the 99th percentile of the times messages
    took from their reception to their acknowledgement ({!Distribution}),
    bounded by {!settings.min_deadline} (60 s at least with exactly-once
    delivery) and {!settings.max_deadline}; before any acknowledgement, the
    lower bound. A message received with a stream deadline other than the
    one wanted now has its deadline set at once. A message is extended for
    at most {!settings.max_extension} seconds from its reception: then its
    lease is let go ({!Lease_expired}, the server delivers it again after
    its deadline); a message still waiting for a handler is dropped, one
    being handled is left to its handler, whose acknowledgement is still
    sent (it takes effect unless the message was delivered again) and
    reported as {!Expired}. With exactly-once delivery, an extension the
    server refuses (the [EXACTLY_ONCE_ACKID_FAILURE] details of the unary
    call's error) ends the lease the same way.

    {b Acknowledgements.} Acks and nacks (a deadline of 0) wait
    {!settings.ack_delay} seconds for others, and go in requests of at
    most {!settings.max_ack_batch} ids and 512 KiB, on a stream, or by
    unary [Acknowledge] and [ModifyAckDeadline] while none is open. The
    acks and extensions a stream was given in the last 5 seconds, and the
    requests it had not written, are sent again by unary calls when it
    ends (an ack id stays
    valid when its stream ends; acknowledging twice is no error). Nacks
    written are not sent again (one could reach a later delivery of its
    message): a message whose nack was lost comes back after its
    deadline. Unary calls are retried after transient failures
    (5 attempts, from 0.5 s apart, doubling).

    {b Exactly-once delivery} (told by the server in its responses'
    [subscription_properties], from the first one; read before the
    messages of the same response, so that no message is settled before
    it is known). Acks, nacks and lease
    extensions go by unary calls ([Acknowledge], [ModifyAckDeadline]),
    batched as above, never on a stream: an ack's outcome is the answer
    of its [Acknowledge] (its [EXACTLY_ONCE_ACKID_FAILURE] details: the
    ids refused, {!Gcloud_pubsub.ack_failure}); transient refusals are
    sent again as above. While an ack is unanswered, its message's lease
    is still extended. The outcome is {!S.Subscriber.ack}'s result, and an
    {!Ack_failed} event. The streams' confirmations
    ([acknowledge_confirmation], [modify_ack_deadline_confirmation]) are
    ignored. Acks settled before the server told of exactly-once delivery
    (the subscription changed while running) are sent as without it.
    Without exactly-once delivery, an ack succeeds once written
    ({!Acked}): Pub/Sub confirms nothing.

    {b Flow control.} At most {!settings.max_outstanding} messages and
    {!settings.max_outstanding_bytes} bytes (data and attributes) are held.
    The server is asked for no more (per stream, as above); the subscriber
    stops reading its streams while it holds that much, and HTTP/2 flow
    control then holds the server back. A response may bring more than the
    room left: the excess waits, leased, and counts. With {!S.Subscriber.start},
    at most {!settings.max_concurrency} handlers run at once.

    {b Ordering keys.} When the subscription has message ordering (told
    with the first response), messages of one ordering key are handed one
    at a time, in the order received; other keys and messages without a key
    go on in parallel. A message nacked (or whose handler failed) takes the
    messages of its key received after it with it (nacked too): Pub/Sub
    delivers them again, in order.

    {b Stopping.} {!S.Subscriber.stop}: the streams are half-closed (the
    server ends them; what arrives meanwhile is nacked), and acks, nacks
    and extensions go by unary calls from then on; no more messages are
    handed out; those waiting are nacked; the handlers running, and the
    messages taken with {!S.Subscriber.next}, have [grace] seconds to
    finish, then their messages are nacked (a later ack or nack is
    ignored, its result {!Expired}); the subscriber waits for its last
    unary calls (35 s at most, then 30 s for those sent after the
    streams' ends) and the streams' ends, cancelling those not ended
    after 10 s. Handlers still running are left running (their acks are
    not sent).

    {b Memory.} The subscriber holds the messages it leases (at most the
    flow-control limits, and the excess of one response per stream), the
    ack ids waiting to be sent (one per message settled, flushed every
    {!settings.ack_delay} seconds) and those written on a stream in the
    last 5 seconds. Each stream's call holds at most the channel's
    [max_queued] bytes of messages not read, one partial message of up to
    {!settings.max_receive} bytes and its HTTP/2 window
    ({!Gcloud_grpc.Client.type-config}).

    {b Not done.} Messages are handed out before any confirmation of their
    first deadline (Google's clients wait for it with exactly-once
    delivery); [protocol_version] is not sent; flow-control limits cannot
    change while running. *)

(** {1 Settings} *)

type settings = {
  streams : int;  (** Streams open at once (default 1). *)
  max_outstanding : int;
      (** Messages held: received, neither acked nor nacked (default
          1,000). *)
  max_outstanding_bytes : int;
      (** Bytes of their data and attributes (default 100 MiB). *)
  max_concurrency : int;
      (** Handlers at once, with {!S.Subscriber.start} (default 10). *)
  min_deadline : int;
      (** Seconds, the shortest lease (default 10, at least 10; 60 at
          least with exactly-once delivery). *)
  max_deadline : int;  (** Seconds, the longest lease (default 600). *)
  max_extension : float;
      (** Seconds a message is extended for, from its reception (default
          3,600). *)
  ack_delay : float;  (** Seconds acks wait for others (default 0.1). *)
  max_ack_batch : int;  (** Ids per request (default 2,500). *)
  heartbeat : float;
      (** Seconds without a request after which a stream gets an empty one
          (default 30). *)
  reopen_backoff : Gcloud_grpc.Backoff.config;
      (** Delays before reopening a stream (default 0.1 s, doubling, ±20 %,
          at most 10 s). *)
  max_receive : int;
      (** The largest response, in bytes (default 20 MiB: a message may
          have 10 MB of data). *)
  nack_on_error : bool;
      (** A handler that fails nacks its message (default [true]; [false]:
          its lease is let go, and the message comes back after its
          deadline). *)
  client_id : string option;
      (** Sent as the streams' [client_id] (default: random, per
          subscriber). *)
}

val default : settings

(** {1 Observing} *)

(** What a subscriber reports as it goes ([~on_event]; exceptions it
    raises are ignored). *)
type event =
  | Stream_opened of int  (** The stream of this index (from 0) opened. *)
  | Stream_ended of {
      stream : int;
      status : Gcloud_grpc.Status.t;
      reopen_in : float option;
          (** Seconds before it is opened again; [None]: the status stops
              the subscriber. *)
    }
  | Properties of { exactly_once : bool; ordering : bool }
      (** The subscription's, from the server (the first time, and when
          they change). *)
  | Handler_failed of Gcloud_pubsub.message * exn
  | Ack_failed of Gcloud_pubsub.message * Gcloud_pubsub.ack_failure
      (** With exactly-once delivery: an ack refused, or still refused
          ([Transient]) after its retries. The message may be delivered
          again. *)
  | Ack_request_failed of exn
      (** A unary [Acknowledge] or [ModifyAckDeadline] failed after its
          retries: its messages may be delivered again. *)
  | Lease_expired of Gcloud_pubsub.message
      (** Extended {!settings.max_extension} seconds, or its extension was
          refused: not extended again. *)

type stats = {
  received : int;  (** Messages received. *)
  acked : int;
      (** Acks written on a stream or sent by a unary call (accepted by the
          server, with exactly-once delivery). *)
  nacked : int;
  handled : int;  (** Handlers that returned. *)
  failed : int;  (** Handlers that failed. *)
  extensions : int;  (** Lease extensions (one per message). *)
  expired : int;  (** Leases let go ({!Lease_expired}). *)
  streams_opened : int;  (** Streams opened, reopenings included. *)
  stream_requests : int;  (** Requests written on streams. *)
  unary_requests : int;  (** Unary calls, retries included. *)
  max_running : int;  (** The most handlers running at once. *)
  max_held : int;  (** The most messages held at once. *)
}

(** The outcome of an acknowledgement ({!S.Subscriber.ack}). *)
type ack_result =
  | Acked
      (** Accepted by the server's answer to [Acknowledge] (exactly-once
          delivery), or written (without it, Pub/Sub confirms nothing). *)
  | Failed of Gcloud_pubsub.ack_failure
      (** Refused by the server (exactly-once delivery: the message will
          be delivered again, or was), or not sent ([Transient], or
          [Other_failure] with the error, after the retries). *)
  | Expired
      (** The message's lease had been let go (its extension time, a
          refusal, {!S.Subscriber.stop}'s grace): without exactly-once
          delivery the ack is sent anyway and may or may not take effect;
          after [stop], it is not sent. *)

(** {1 Lease deadlines} *)

(** The times messages took, from their reception to their
    acknowledgement, in whole seconds (rounded up) from 0 to 600, as
    Google's clients keep them: the subscriber leases messages for their
    99th percentile. *)
module Distribution : sig
  type t

  val create : unit -> t
  val record : t -> float -> unit

  val percentile : t -> float -> int option
  (** [percentile t p], with [0 < p <= 1]: the smallest value at least [p] of
      the records do not exceed; [None] before any record. *)

  val count : t -> int
end

val deadline : settings -> exactly_once:bool -> Distribution.t -> int
(** The lease the subscriber asks for: the 99th percentile, bounded by
    [min_deadline] (at least 10, and 60 with exactly-once delivery) and
    [max_deadline] (at most 600). *)

val retryable : Gcloud_grpc.Status.t -> responded:bool -> bool
(** Whether a stream that ended with this status is opened again
    ([responded]: it had received a response), as described above. *)

val emulator_host :
  ?getenv:(string -> string option) -> unit -> (string * int) option
(** The host and port of [PUBSUB_EMULATOR_HOST] if it is set ([HOST:PORT],
    as the official clients read it; an IPv6 host in brackets,
    [[::1]:8085]), [None] otherwise. Raises [Invalid_argument] if it has
    no port. *)

val message_of_proto :
  Gcloud_proto_pubsub.V1.ReceivedMessage.t -> Gcloud_pubsub.message
(** A received message, as the REST layer gives it ([raw] is the REST
    form). *)

(** {1 Runners} *)

(** What the subscriber needs from a runner: a monad, a way to wait for a
    callback, the time, tasks and timers in a scope. The gRPC runners'
    ([Gcloud_grpc_lwt.Runner] and the like) have it, with ['a scoped]. *)
module type RUNNER = sig
  type 'a io

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  val wait : (('a -> unit) -> unit -> unit) -> 'a io
  (** As {!Gcloud_grpc.Client.RUNNER.wait}: [register k] arranges for
      [k v] to be called and returns what undoes it (called if the waiting
      is cancelled). *)

  val now : unit -> float

  type scope
  (** Where the subscriber's tasks run: an [Eio.Switch.t]; nothing with
      Lwt and Async. *)

  val spawn : scope -> (unit -> unit io) -> unit
  (** Runs a task in the background (it fails with nothing). *)

  val timer : scope -> float -> (unit -> unit) -> unit -> unit
  (** [timer s d f] calls [f] in [d] seconds; the result cancels it. *)

  type 'a scoped
  (** ['a] with Lwt and Async, [sw:Eio.Switch.t -> 'a] with Eio. *)

  val scoped : (scope -> 'a) -> 'a scoped
end

(** {1 The subscriber} *)

module type S = sig
  type 'a io
  type 'a scoped

  type channel
  (** A gRPC channel to Pub/Sub. *)

  module Subscriber : sig
    type t

    val start :
      ?settings:settings ->
      ?project:string ->
      ?on_event:(event -> unit) ->
      channel ->
      string ->
      (Gcloud_pubsub.message -> unit io) ->
      t scoped
    (** [start channel subscription handler]: receives the subscription's
        messages and runs [handler] on each (at most
        [max_concurrency] at once), acknowledging the message when it
        returns, nacking it when it fails ([nack_on_error]); until
        {!stop}, or a status that is not retried. [subscription] is a
        full name ([projects/P/subscriptions/S]), or an id with
        [project] ({!Gcloud_pubsub.subscription_name}; [Invalid_argument]
        otherwise). A handler may also call {!ack} on its message to learn
        the outcome (the message is then not acknowledged again). *)

    val create :
      ?settings:settings ->
      ?project:string ->
      ?on_event:(event -> unit) ->
      channel ->
      string ->
      t scoped
    (** The same without a handler: messages are taken with {!next}, and
        settled with {!ack} or {!nack} ([max_concurrency] does not
        apply). *)

    val next : t -> Gcloud_pubsub.message option io
    (** The next message (with ordering keys, one of a key not being
        handled), waiting for one; [None] once stopping; fails with the
        error that stopped the subscriber. *)

    val ack : t -> Gcloud_pubsub.message -> ack_result io
    (** Acknowledges a message received by the subscriber: resolved once
        the outcome is known (with exactly-once delivery, the server's;
        otherwise once written). *)

    val nack : t -> Gcloud_pubsub.message -> unit
    (** Gives a message back for redelivery now (with an ordering key,
        the messages of its key received after it too). *)

    val stop : ?grace:float -> t -> unit io
    (** Stops gracefully (see above; [grace] defaults to 30 s), and
        returns when done. Other calls wait for the first one. *)

    val wait : t -> unit io
    (** Returns once stopped by {!stop}; fails with the error that stopped
        the subscriber otherwise. *)

    val stats : t -> stats
    (** Counts since {!start}. *)

    val running : t -> int
    (** Handlers running now. *)

    val held : t -> int * int
    (** Messages held now, and their bytes. *)

    val properties : t -> (bool * bool) option
    (** The subscription's exactly-once delivery and ordering, once the
        server has told them. *)

    val client_id : t -> string
  end
end

module Make (R : RUNNER) (C : Gcloud_grpc.Client.S with type 'a io = 'a R.io) :
  S
    with type 'a io = 'a R.io
     and type 'a scoped = 'a R.scoped
     and type channel = C.Channel.t

(** gRPC calls over httpc: channels, calls, typed calls.

    The client is written once, over a small {!RUNNER} signature (a monad,
    a way to wait for a callback, a clock, timers) and httpc's driver for
    the same runner ({!HTTP}): [gcloud-grpc-lwt], [gcloud-grpc-eio] and
    [gcloud-grpc-async] apply {!Make} to theirs, and code written over {!S}
    runs on all three.

    {b Channels.} A {!S.Channel.t} is an httpc client of its own (navette),
    limited to HTTP/2 (ALPN [h2] over TLS, prior knowledge in clear) and to
    one connection at a time: opened at the first call, opened again when
    it goes away (GOAWAY from the server), fails or closes. Failed attempts
    are spaced by {!Backoff}, reset once a connection succeeds; while it
    waits, a call fails at once with [UNAVAILABLE], unless it is started
    with [~wait_for_ready:true] (then it waits, within its deadline). Calls
    beyond the server's SETTINGS_MAX_CONCURRENT_STREAMS wait for one to
    end. Over TLS, connections go through the proxy of the environment
    ([https_proxy], as httpc reads it); in clear, through none.

    {b Calls.} A call is started with its credentials (asked for each
    attempt), its deadline ([grpc-timeout] to the server; the call ends
    [DEADLINE_EXCEEDED] here when it passes, with RST_STREAM CANCEL), its
    metadata and Google's headers ([x-goog-api-client],
    [x-goog-request-params]). A call the server did not process (httpc did
    not send it, the server refused its stream with REFUSED_STREAM, or it
    was above the last stream of a GOAWAY) is sent again, at most
    [transparent_retries] times, with the messages sent so far (kept until
    the first response arrives, up to [replay_limit] bytes; beyond, the
    call is not sent again). A call refused [UNAUTHENTICATED] before any
    response is sent once more with credentials renewed ([~rejected]).
    Other failures are the call's status: it is not retried (retrying an
    API's calls is the caller's decision, by method and code).

    {b Dead connections.} {!Keepalive} PINGs, while a call waits for the
    server, take a connection whose server does not answer as dead (its
    calls end [UNAVAILABLE]). After a call that timed out or was cancelled
    before its response, httpc sends a PING too, unless something came
    from the server since the call went: at most three without a response
    from the server in between, after which new calls go to another
    connection.

    {b What a call sees of its connection.} The messages a call has
    received are taken first, then what ended it: a stream reset by the
    server or a connection lost is seen when the call reads that far.
    Until then, its final status is unknown ({!S.Call.final} is [None]),
    and its stream keeps its place on the connection. And a connection
    whose server is gone goes unnoticed while the only call open is one
    whose messages are not taken (its queue full, [max_queued]): no PING is
    sent for it until it reads again.

    {b Errors.} Functions that give a message or a result fail with
    [Gcloud_runtime.Error] for a status other than [OK]
    ({!Status.to_error}); {!S.Call.next} and {!S.Call.status} give the
    status as a value. *)

(** {1 Runners} *)

module type RUNNER = sig
  type 'a io

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  val wait : (('a -> unit) -> unit -> unit) -> 'a io
  (** [wait register]: [register k] arranges for [k v] to be called (once,
      from the runner's own thread of control) and returns a function that
      undoes it; the result is [v]. If the waiting is cancelled (Lwt's
      [Lwt.cancel], Eio's fiber cancellation), the function returned is
      called. *)

  val now : unit -> float
  (** Seconds, for deadlines and timers. *)

  type scope
  (** What owns the fibers (an Eio switch; nothing for Lwt and Async). *)

  val spawn : scope -> (unit -> unit io) -> unit
  (** Runs in the background; it must not fail. It may raise if the scope
      cannot start anything more (an Eio switch that has ended): the
      client then takes back what it set up for it, and the call fails
      with that exception. *)

  val timer : scope -> float -> (unit -> unit) -> unit -> unit
  (** [timer s d f] calls [f] in [d] seconds; the result cancels it. It may
      raise as {!spawn} does. *)
end

(** httpc's driver for the runner: its client, and a way to cancel what a
    function waits for. *)
module type HTTP = sig
  type 'a io
  type scope

  module H : Httpc.Client.S with type 'a io = 'a io

  val create :
    scope ->
    tls:Httpc.Client.tls ->
    on_event:(Httpc.Client.event -> unit) ->
    Httpc.Client.config ->
    H.t
  (** A client over the runner's driver, which calls [on_event] at each
      event of its connections. Raises [Invalid_argument] for a
      configuration httpc refuses. *)

  val cancellable :
    scope -> ((unit -> unit) -> unit) -> (unit -> 'a io) -> 'a io
  (** [cancellable s register f] runs [f ()], after calling [register] with
      a function that cancels it: what [f ()] waits for on httpc is then
      undone (a request in progress resets its stream), and [f ()] fails. *)
end

(** {1 Configuration} *)

type transport =
  | Tls of Tls_config.t  (** TLS, ALPN [h2] required. *)
  | Plain  (** HTTP/2 in clear (prior knowledge): for tests and emulators. *)

type config = {
  window : int;
      (** Bytes of a call's response that the server may send before they
          are taken: HTTP/2's window of each stream, from 65535 to
          2{^ 31} - 1. A connection's window is 2{^ 31} - 1 bytes: calls
          whose messages are not taken do not hold the others back, and
          each may keep up to [window] bytes in memory besides its queue.
          The data received is delivered before an error: a smaller
          window bounds what a slow reader takes before it sees that its
          connection died. *)
  max_receive : int;  (** The largest message received, in bytes. *)
  max_send : int;  (** The largest message sent, in bytes. *)
  max_queued : int;
      (** Bytes of received messages a call queues before it stops reading
          (at least one message). *)
  user_agent : string;
  keepalive : Keepalive.config option;  (** [None]: no keepalive PING. *)
  backoff : Backoff.config;
  connect_timeout : float;
      (** Seconds to open a connection (TCP, a proxy's tunnel, TLS, the
          server's HTTP/2 settings): then the attempt has failed, as a
          {!Connect_failed} whose error is "no connection within N s",
          followed by what the connection was doing ("during the TLS
          handshake", "at the proxy"...). A call's deadline is its own: one
          that passes while the connection opens ends the call with
          [DEADLINE_EXCEEDED]. *)
  transparent_retries : int;  (** Refused calls sent again, at most. *)
  replay_limit : int;
      (** Bytes of messages kept to send a refused call again. *)
  api_client : string list;
      (** Added to [x-goog-api-client] (e.g. [["gccl/1.2.3"]]). *)
}

val default_config : config
(** A window of 4 MiB, messages of at most 4 MiB received (gRPC's
    default), no limit on those sent, 4 MiB queued per call,
    {!Google.user_agent}, {!Keepalive.default_config},
    {!Backoff.default_config}, 20 s to connect, 2 transparent retries,
    1 MiB kept for them. *)

(** {1 Observing} *)

(** What a channel reports as it goes ([~on_event] of {!S.Channel.create};
    exceptions it raises are ignored). Connections are numbered from 1, in
    the order of their attempts. *)
type event =
  | Connected of { connection : int }
      (** Ready (TLS done, ALPN [h2]): new calls go on it. *)
  | Connect_failed of { connection : int; error : string; retry_in : float }
      (** The attempt failed, did not open within [connect_timeout], or
          the connection closed before it was ready; the next attempt is in
          [retry_in] seconds (calls meanwhile fail [UNAVAILABLE], unless
          they wait for ready). *)
  | Goaway of {
      connection : int;
      last_stream : int;
      code : int;
          (** HTTP/2's error code: 0 NO_ERROR, 11 ENHANCE_YOUR_CALM... *)
      debug : string;  (** The frame's debug data, as sent (bytes). *)
    }
      (** A GOAWAY frame from the server (each one: a graceful shutdown may
          send two). No new call goes on the connection; the calls started
          go on to their end, those above [last_stream] are sent again. *)
  | Closed of { connection : int; error : string option }
      (** A connection that was ready is closed: [error] says why it failed
          (a broken socket, a protocol error, a PING not acknowledged...);
          [None] for an orderly end. Its calls still open end [UNAVAILABLE]
          when they read that far. *)
  | Ping_sent of { connection : int }
      (** A keepalive PING (not the PING sent after a call that timed out
          or was cancelled: {!stats}'s [check_pings]). *)
  | Ping_acked of { connection : int; rtt : float }
      (** Its acknowledgement, [rtt] seconds after it was sent. *)

type connection_info = {
  number : int;  (** As in {!type-event}. *)
  calls : int;  (** Calls in progress on it. *)
  age : float;  (** Seconds since it was opened. *)
  leaving : bool;
      (** No new call goes on it (after a GOAWAY, or after PINGs that
          followed cancelled calls); those in progress carry on. *)
}

type stats = {
  opened : int;  (** Connections opened, or tried. *)
  connect_failures : int;
      (** Connections that failed before they were ready. *)
  failures : int;  (** Connections that failed later. *)
  goaways : int;  (** Connections that left after a GOAWAY without an error. *)
  requests : int;  (** Call attempts handed to a connection. *)
  reused : int;  (** Of those, the ones on a connection used before. *)
  busy_pings : int;  (** Keepalive PINGs while calls were open. *)
  idle_pings : int;  (** Keepalive PINGs without calls ([without_calls]). *)
  unanswered_pings : int;  (** Connections given up for a PING not answered. *)
  check_pings : int;
      (** PINGs sent after a call that timed out or was cancelled before its
          response. *)
}

type call_stats = {
  received : int;  (** Messages received in the attempt in progress. *)
  queued_bytes : int;  (** Bytes of those not taken yet. *)
  reading : bool;
      (** Whether the call reads its response (not when its queue is full,
          [max_queued]). *)
}

(** {1 The client} *)

module type S = sig
  type 'a io
  type scope

  type credentials =
    ?rejected:(string * string) list -> unit -> (string * string) list io
  (** The headers that carry credentials ([authorization],
      [x-goog-user-project]), asked for each attempt of a call; with
      [rejected], those a call was refused with ([UNAUTHENTICATED]): give
      others, or the same to give up. [Gcloud_auth]'s
      [credentials_provider] is one. *)

  module Channel : sig
    type t

    val create :
      ?config:config ->
      ?port:int ->
      ?transport:transport ->
      ?credentials:credentials ->
      ?allow_http:bool ->
      ?on_event:(event -> unit) ->
      scope ->
      string ->
      t
    (** [create scope host]: calls to [host] (e.g.
        [pubsub.googleapis.com]), port [port] (default 443), over
        [transport] (default: TLS with the system's CA certificates, read
        here). No connection is opened before the first call.
        [on_event]: what happens to the channel's connections
        ({!Gcloud_grpc.Client.type-event}).

        Raises [Invalid_argument] if the system's CA certificates cannot be
        read, for a [window] out of bounds, and if [credentials] would go
        to [host] in clear ([Plain]) while [host] is not this machine
        ([localhost], [127.x.x.x], [::1]), unless [allow_http] (default
        [false]): for an emulator in another container. *)

    val host : t -> string

    val shutdown : ?grace:float -> t -> unit io
    (** No new call (they fail [UNAVAILABLE]); calls open may end within
        [grace] seconds (default 5), then they are ended [UNAVAILABLE]
        (RST_STREAM CANCEL); then the connections are closed. *)

    val connections_opened : t -> int
    (** Connection attempts so far. *)

    val connections : t -> connection_info list
    (** The connections not closed yet, oldest first. *)

    val stats : t -> stats

    val last_error : t -> string option
    (** Why the last attempt to connect failed, until one succeeds. *)
  end

  (** Calls on messages as bytes (serialized). *)
  module Call : sig
    type t

    val start :
      ?timeout:float ->
      ?metadata:Metadata.t ->
      ?request_params:(string * string) list ->
      ?max_receive:int ->
      ?max_queued:int ->
      ?wait_for_ready:bool ->
      Channel.t ->
      string ->
      t io
    (** [start ch path] starts a call to [path] ([/package.Service/Method])
        once a connection is ready. [timeout]: the call's deadline, in
        seconds from now (none by default). [request_params]: the request's
        routing fields ([x-goog-request-params], e.g.
        [[("subscription", name)]]). [max_receive], [max_queued]: the
        channel's by default ({!Gcloud_grpc.Client.type-config}). Fails with
        the call's status if it ends before it is started (deadline, no
        connection). *)

    val send : t -> string -> unit io
    (** Sends a message: resolved once httpc has written it, which HTTP/2
        flow control may delay (the server reads slowly). Fails with the
        call's status if it has ended (not [OK]). Raises
        [Invalid_argument] after {!close_send}. *)

    val close_send : t -> unit io
    (** No more messages (half-close). *)

    val next :
      ?timeout:float ->
      t ->
      [ `Message of string | `End of Status.t | `Timeout ] io
    (** The next message, else the status once the call has ended;
        [`Timeout] if neither comes within [timeout] seconds (the call goes
        on). *)

    val recv : t -> string option io
    (** The next message, [None] at the end with [OK]; fails with another
        status. *)

    val status : t -> Status.t io
    (** The status, once the call has ended (messages not taken are
        kept). *)

    val response_metadata : t -> Metadata.t io
    (** The response's headers, once they have arrived (empty if the call
        ends without them). *)

    val trailing_metadata : t -> Metadata.t option
    (** The trailers, once they have arrived. *)

    val cancel : t -> unit
    (** Ends the call ([CANCELLED], RST_STREAM CANCEL), unless it has
        ended. *)

    val final : t -> Status.t option
    (** The call's status as soon as it is known, before the messages
        received are all taken; [None] while the call goes on. *)

    val stats : t -> call_stats
    (** The attempt in progress. *)

    val retries : t -> int
    (** Times the call was sent again (refused). *)
  end

  (** {2 Typed calls}

      With a {!Gcloud_grpc.Method.t}, whose kind selects the function. *)

  type ('req, 'resp) stream
  (** A typed call. *)

  val unary :
    ?timeout:float ->
    ?metadata:Metadata.t ->
    ?request_params:(string * string) list ->
    ?max_receive:int ->
    ?wait_for_ready:bool ->
    Channel.t ->
    ('req, 'resp, Method.unary) Method.t ->
    'req ->
    'resp io
  (** One request, one response. *)

  val server_streaming :
    ?timeout:float ->
    ?metadata:Metadata.t ->
    ?request_params:(string * string) list ->
    ?max_receive:int ->
    ?max_queued:int ->
    ?wait_for_ready:bool ->
    Channel.t ->
    ('req, 'resp, Method.server_streaming) Method.t ->
    'req ->
    ('req, 'resp) stream io
  (** One request (sent, half-closed), then {!Stream.recv} the
      responses. *)

  val client_streaming :
    ?timeout:float ->
    ?metadata:Metadata.t ->
    ?request_params:(string * string) list ->
    ?max_receive:int ->
    ?wait_for_ready:bool ->
    Channel.t ->
    ('req, 'resp, Method.client_streaming) Method.t ->
    ('req, 'resp) stream io
  (** {!Stream.send} the requests, then {!Stream.finish}. *)

  val bidi_streaming :
    ?timeout:float ->
    ?metadata:Metadata.t ->
    ?request_params:(string * string) list ->
    ?max_receive:int ->
    ?max_queued:int ->
    ?wait_for_ready:bool ->
    Channel.t ->
    ('req, 'resp, Method.bidi_streaming) Method.t ->
    ('req, 'resp) stream io
  (** Requests and responses in both directions, independently. *)

  module Stream : sig
    val send : ('req, _) stream -> 'req -> unit io
    val close_send : _ stream -> unit io

    val recv : (_, 'resp) stream -> 'resp option io
    (** A response that does not decode ends the call [INTERNAL] (it is
        cancelled) and fails with it. *)

    val next :
      ?timeout:float ->
      (_, 'resp) stream ->
      [ `Message of 'resp | `End of Status.t | `Timeout ] io

    val finish : (_, 'resp) stream -> 'resp io
    (** Half-closes, then the single response and the status [OK]. *)

    val status : _ stream -> Status.t io
    val response_metadata : _ stream -> Metadata.t io
    val cancel : _ stream -> unit
    val call : _ stream -> Call.t
  end
end

val check_plain_credentials :
  transport -> host:string -> credentials:bool -> allow_http:bool -> unit
(** The rule of {!S.Channel.create} on credentials in clear: raises
    [Invalid_argument] if it is broken. *)

module Make
    (R : RUNNER)
    (_ : HTTP with type 'a io = 'a R.io and type scope = R.scope) :
  S with type 'a io = 'a R.io and type scope = R.scope

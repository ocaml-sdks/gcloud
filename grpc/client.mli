(** gRPC calls over a runner: channels, calls, typed calls.

    The client is written once, over a small {!RUNNER} signature (a
    monad, a way to wait for a callback, a clock, timers, TCP sockets):
    [gcloud-grpc-lwt], [gcloud-grpc-eio] and [gcloud-grpc-async] apply
    {!Make} to theirs, and code written over {!S} runs on all three.

    {b Channels.} A {!S.Channel.t} holds one HTTP/2 connection to a host
    ({!Connection}), opened at the first call and opened again when it
    goes away (GOAWAY from the server), fails or closes. Failed attempts
    are spaced by {!Backoff}, reset once a connection succeeds; while it
    waits, a call fails at once with [UNAVAILABLE], unless it is started
    with [~wait_for_ready:true] (then it waits, within its deadline).
    Calls beyond the server's SETTINGS_MAX_CONCURRENT_STREAMS wait for
    one to end. {!Keepalive} PINGs detect a dead connection while calls
    are open.

    {b Calls.} A call is started with its credentials (asked for each
    attempt), its deadline ([grpc-timeout] to the server; the call ends
    [DEADLINE_EXCEEDED] here when it passes, with RST_STREAM CANCEL), its
    metadata and Google's headers ([x-goog-api-client],
    [x-goog-request-params]). A call the server did not process (its
    stream refused: RST_STREAM REFUSED_STREAM, or above the last stream
    of a GOAWAY) is sent again, at most [transparent_retries] times, on
    the connection then open, with the messages sent so far (kept until
    the first response arrives, up to [replay_limit] bytes; beyond, the
    call is not sent again). A call refused [UNAUTHENTICATED] before any
    response is sent once more with credentials renewed ([~rejected]).
    Other failures are the call's status: it is not retried (retrying an
    API's calls is the caller's decision, by method and code).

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
  (** What owns the fibers and the sockets (an Eio switch; nothing for Lwt
      and Async). *)

  val spawn : scope -> (unit -> unit io) -> unit
  (** Runs in the background; it must not fail. *)

  val timer : scope -> float -> (unit -> unit) -> unit -> unit
  (** [timer s d f] calls [f] in [d] seconds; the result cancels it. *)

  type socket

  val connect : scope -> host:string -> port:int -> socket io
  (** A TCP connection. *)

  val read : socket -> Bigstringaf.t -> off:int -> len:int -> int io
  (** At most [len] bytes; 0 at the end of the input. *)

  val write : socket -> string list -> unit io

  val close : socket -> unit
  (** Shuts the socket down (a [read] in progress returns 0), and closes
      it. *)
end

(** {1 Configuration} *)

type transport =
  | Tls of Tls_config.t  (** TLS, ALPN [h2] required. *)
  | Plain  (** HTTP/2 in clear (prior knowledge): for tests and emulators. *)

type config = {
  connection : Connection.config;
  keepalive : Keepalive.config option;  (** [None]: no PING. *)
  backoff : Backoff.config;
  connect_timeout : float;
      (** Seconds for TCP, TLS and the server's SETTINGS: then the attempt
          has failed. *)
  transparent_retries : int;  (** Refused calls sent again, at most. *)
  replay_limit : int;
      (** Bytes of messages kept to send a refused call again. *)
  api_client : string list;
      (** Added to [x-goog-api-client] (e.g. [["gccl/1.2.3"]]). *)
}

val default_config : config
(** {!Connection.default_config}, {!Keepalive.default_config},
    {!Backoff.default_config}, 20 s to connect, 2 transparent retries,
    1 MiB kept for them. *)

(** {1 Observing} *)

(** What a channel reports as it goes ([~on_event] of {!S.Channel.create};
    exceptions it raises are ignored). Connections are numbered from 1, in
    the order of their attempts ({!S.Channel.connections_opened}). *)
type event =
  | Connected of { connection : int }
      (** Ready: TLS done (ALPN [h2]), the server's SETTINGS received; new
          calls go on it. *)
  | Connect_failed of { connection : int; error : string; retry_in : float }
      (** The attempt failed; the next one is in [retry_in] seconds (calls
          meanwhile fail [UNAVAILABLE], unless they wait for ready). *)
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
      (** A connection that was ready is closed (its reading and writing
          are over, the socket is closed): [error] says why it failed (a
          broken socket, a protocol error, a keepalive PING not
          acknowledged...); [None] for an orderly end (the server's end of
          the input, after a GOAWAY or not; a shutdown). Its calls still
          open ended [UNAVAILABLE]. *)
  | Ping_sent of { connection : int }  (** A keepalive PING. *)
  | Ping_acked of { connection : int; rtt : float }
      (** Its acknowledgement, [rtt] seconds after it was sent. *)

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
      [credentials_provider] is one. [authorization] is sent never indexed
      (HPACK). *)

  module Channel : sig
    type t

    val create :
      ?config:config ->
      ?port:int ->
      ?transport:transport ->
      ?credentials:credentials ->
      ?on_event:(event -> unit) ->
      scope ->
      string ->
      t
    (** [create scope host]: calls to [host] (e.g.
        [pubsub.googleapis.com]), port [port] (default 443), over
        [transport] (default: TLS with the system's CA certificates; raises
        [Invalid_argument] if they cannot be read). No connection is opened
        before the first call. [on_event]: what happens to the channel's
        connections ({!Gcloud_grpc.Client.type-event}). *)

    val host : t -> string

    val shutdown : ?grace:float -> t -> unit io
    (** No new call (they fail [UNAVAILABLE]); calls open may end within
        [grace] seconds (default 5), then they are ended [UNAVAILABLE];
        then GOAWAY, and the sockets are closed. *)

    val connections_opened : t -> int
    (** Connection attempts so far. *)

    val connection : t -> Connection.t option
    (** The connection new calls go on, if one is ready. *)

    val connections : t -> Connection.t list
    (** The connections not closed yet, oldest first: the one new calls go
        on, those going away with calls still open ({!Gcloud_grpc.Connection.active}),
        an attempt in progress. *)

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
        connection's by default ({!Gcloud_grpc.Connection.type-config}). Fails with the
        call's status if it ends before it is started (deadline, no
        connection). *)

    val send : t -> string -> unit io
    (** Sends a message: resolved once h2 has written it, which HTTP/2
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

    val current : t -> Connection.call
    (** The attempt in progress (for its counters). *)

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

module Make (R : RUNNER) : S with type 'a io = 'a R.io and type scope = R.scope

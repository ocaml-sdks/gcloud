(** One HTTP/2 connection and its gRPC calls, without I/O.

    TLS ([Tls.Engine]) under h2's client connection
    ([H2.Client_connection]): a runner moves bytes between a TCP socket and
    the connection with two loops ({!next_read} and {!read_done},
    {!next_write} and {!write_done}, waiting with {!on_writable}), and
    turns the calls' events into its own promises ({!Client.Make} does it
    once for every runner).

    {b Receiving, with back-pressure.} Each call keeps the messages
    received and not yet taken ({!next}) in a queue; the response body is
    read from h2 only while that queue holds less than [max_queued] bytes
    (or is empty, so that a message larger than that still arrives). h2
    gives back flow-control credit (WINDOW_UPDATE) only for bytes read, so
    a consumer that does not take messages stops the server once the
    stream's window is used: a call holds at most [max_queued] bytes of
    messages (plus one DATA frame's, 16 KiB), one partial message (at most
    [max_receive] bytes), and [window] bytes in h2. The connection's window
    ([connection_window]), shared by its calls, is larger than theirs by
    default (2{^ 31} - 1 bytes, the largest): calls whose consumers stall
    do not hold back the other calls of the connection. Memory is then
    bounded per call: a connection holds at most that much for each call
    open on it, and calls beyond the server's
    SETTINGS_MAX_CONCURRENT_STREAMS wait ({!max_concurrent}). A smaller
    [connection_window] bounds what all the calls hold in h2 together, but
    calls whose consumers stall with that many bytes then hold back the
    others.

    {b Sending, with flow control.} {!send} hands a message to h2, and its
    callback runs once h2 has written it, which flow control may delay:
    a sender that waits for it before sending the next keeps one message
    per call in memory. *)

type config = {
  window : int;
      (** h2's initial flow-control window of each call's stream (65535 to
          2{^ 31} - 1). *)
  connection_window : int;
      (** h2's flow-control window of the connection, shared by its calls
          (65535 to 2{^ 31} - 1). *)
  max_receive : int;  (** The largest message received, in bytes. *)
  max_send : int;  (** The largest message sent, in bytes. *)
  max_queued : int;
      (** Bytes of received messages a call queues before it stops reading
          (at least one message). *)
  user_agent : string;
}

val default_config : config
(** A window of 4 MiB per call and of 2{^ 31} - 1 bytes for the
    connection, messages of at most 4 MiB received (gRPC's default), no
    limit on those sent, 4 MiB queued per call, {!Google.user_agent}. *)

type t

val create :
  ?config:config -> ?tls:Tls.Config.client -> authority:string -> unit -> t
(** A connection to [authority] (the [:authority] of its requests, the
    host); over TLS with [tls] (see {!Tls_config.client}), else in clear
    (for tests). Raises [Invalid_argument] for a window out of bounds. *)

(** {1 The loops' steps} *)

val next_read : t -> [ `Read of Bigstringaf.t * int * int | `Close ]
(** [`Read (buf, off, len)]: read at most [len] bytes from the socket into
    [buf] at [off], then call {!read_done}. [`Close]: the reading is over. *)

val read_done : t -> int -> unit
(** [n] bytes were read where {!next_read} said; 0 at the end of the
    input. *)

val read_failed : t -> string -> unit
(** The read failed: the end of the input, the connection failed. *)

val next_write : t -> [ `Write of string list | `Yield | `Close ]
(** [`Write strings]: write them in order, then call {!write_done};
    [`Yield]: wait for {!on_writable}; [`Close]: the writing is over (close
    the socket once the reading is over too). *)

val write_done : t -> unit
val write_failed : t -> string -> unit

val on_writable : t -> (unit -> unit) -> unit
(** After [`Yield]: the function is called once there is something to
    write (or the writing is over). *)

(** {1 State} *)

val failure : t -> string option
(** Why the connection failed (TLS, a protocol error, a broken socket). *)

val is_ready : t -> bool
(** The TLS handshake is done (ALPN [h2]) and the server's first SETTINGS
    frame has arrived, and the connection has not failed nor closed. *)

val is_going_away : t -> bool
(** No new call can be started: GOAWAY sent or received, {!drain}ed,
    failed or closed. *)

val is_closed : t -> bool
(** The reading is over: no call hears from the server anymore. *)

val writer_closed : t -> bool
(** h2 writes nothing more (its GOAWAY was written). *)

val active : t -> int
(** Calls started whose status is not known yet. *)

val max_concurrent : t -> int option
(** The server's SETTINGS_MAX_CONCURRENT_STREAMS, once received. *)

val goaway : t -> (int * int) option
(** The last stream id and error code of a GOAWAY from the server (the
    last one received). *)

val goaway_debug : t -> string option
(** Its debug data, as sent (bytes: often text, possibly empty). *)

val goaways : t -> int
(** GOAWAY frames received from the server (a graceful shutdown may send
    two: the first with the largest stream id, then the last one
    processed). *)

val set_on_change : t -> (unit -> unit) -> unit
(** Called when a call ends, when the connection goes away or fails or
    closes, and when the server's settings arrive. *)

val config : t -> config
val authority : t -> string

(** {1 Ending} *)

val ping : t -> (bool -> unit) -> unit
(** A PING; the function gets [true] when it is acknowledged, [false] if
    the connection closes first. *)

val drain : t -> unit
(** No new call: those started go on. *)

val shutdown : t -> unit
(** GOAWAY NO_ERROR, then h2 closes the connection once it is written:
    calls still open end [UNAVAILABLE]. *)

val abort : t -> string -> unit
(** Fails the connection at once: open calls end [UNAVAILABLE]. *)

(** {1 Calls} *)

type call

val start :
  t ->
  ?timeout:float ->
  ?metadata:Metadata.t ->
  ?extra:(string * string) list ->
  ?sensitive:(string * string) list ->
  ?max_receive:int ->
  ?max_queued:int ->
  string ->
  call
(** [start t path] opens a stream: [POST path] with gRPC's headers
    ([:authority], [grpc-timeout] for [timeout] seconds, [content-type],
    [te], [user-agent]), [metadata], [extra] headers (Google's: not
    checked), then [sensitive] ones (credentials: [authorization] is
    never indexed by HPACK). The headers are sent at once. On a
    connection going away, the call is not sent: it ends at once
    [UNAVAILABLE], refused. *)

val send : call -> string -> (bool -> unit) -> [ `Queued | `Closed | `Too_large ]
(** [send c msg k]: [`Queued]: the message is handed to h2, and [k true]
    is called once it is written, [k false] if the stream closes first.
    [`Closed]: the request side is closed or the call has ended.
    [`Too_large]: over [max_send]: the call is cancelled
    [RESOURCE_EXHAUSTED]. *)

val close_send : call -> unit
(** Half-close: END_STREAM after the messages sent. *)

val next : call -> [ `Message of string | `End of Status.t | `Wait ]
(** The next message received, else the status once the call has ended
    (each message received before it has been taken, unless the call was
    cancelled here), else [`Wait] (see {!on_readable}). Taking a message
    lets the reading go on. *)

val on_readable : call -> (unit -> unit) -> int
(** The function is called once, when a message arrives or the call ends;
    the result removes it ({!remove_readable}). *)

val remove_readable : call -> int -> unit

val on_headers : call -> (unit -> unit) -> int
(** Called once, when the response headers arrive or the call ends. *)

val remove_headers : call -> int -> unit

val response_headers : call -> (int * (string * string) list) option
(** The HTTP status and the headers of the response, once received. *)

val trailers : call -> (string * string) list option

val status : call -> Status.t option
(** The status, once the call has ended and its messages are all
    received (they may still be queued). *)

val final : call -> Status.t option
(** The status as soon as it is known (messages may still come from h2's
    buffer before {!status}). *)

val cancel : ?status:Status.t -> call -> unit
(** Ends the call here, unless it has ended: [status] (default
    [CANCELLED], from the client), its queued messages dropped,
    RST_STREAM CANCEL. *)

val queued_bytes : call -> int
val queued : call -> int

val is_reading : call -> bool
(** A read of the response body is scheduled on h2 (back-pressure: [false]
    while the queue is full). *)

val sent : call -> int
val received : call -> int
val stream_id : call -> int
val path : call -> string
val connection : call -> t

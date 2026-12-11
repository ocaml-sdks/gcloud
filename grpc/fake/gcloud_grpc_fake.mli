(** A gRPC server without I/O, for tests (library [gcloud-grpc.fake]).

    It speaks HTTP/2 with h2's server connection, over TLS
    ([Tls.Engine]) or in clear: the client's bytes go in with {!input},
    the server's come out of {!output}. Each call is given to a handler,
    which reads the request messages and answers (messages, then a status
    with metadata and details), or misbehaves on purpose: frames injected
    as they are ({!goaway}, {!Stream.reset}), a call's messages left
    unread ({!Stream.pause_reading}: the server gives the call no
    flow-control credit, so that the client's sends wait). The frames the
    client sends are recorded ({!frames}). Flow control is h2's on both
    sides: the server sends no more than the client's windows allow, and
    {!Stream.unsent} says how much it holds back. *)

(** {1 Calls} *)

module Stream : sig
  type t

  val id : t -> int
  val path : t -> string

  val request_headers : t -> (string * string) list
  (** As received, pseudo-headers included. *)

  val header : t -> string -> string option

  val on_message : t -> (string -> unit) -> unit
  (** Called with each request message, in order (those already received
      first). *)

  val on_end : t -> (unit -> unit) -> unit
  (** Called once the client has half-closed (at once if it has). *)

  val messages : t -> string list
  (** The request messages received so far, in order. *)

  val half_closed : t -> bool

  val pause_reading : t -> unit
  (** Stop reading the call's request: the messages that arrive are kept by
      h2, which gives the client no flow-control credit for them. *)

  val resume_reading : t -> unit
  (** Read the request again, the messages kept first. *)

  val send : ?headers:(string * string) list -> t -> string -> unit
  (** A response message; the response headers first, with [headers]
      added, if they are not sent yet. *)

  val unsent : t -> int
  (** Bytes of messages the server holds back (flow control). *)

  val written : t -> int
  (** Bytes of messages written to the client. *)

  val finish :
    ?message:string ->
    ?details:Gcloud_runtime.Details.t list ->
    ?trailers:(string * string) list ->
    t ->
    Gcloud_grpc.Code.t ->
    unit
  (** The status in the trailers ([grpc-status], [grpc-message]
      percent-encoded, [grpc-status-details-bin] with [details]), after the
      messages sent; or, if no message was sent, in the response headers
      (a response that ends at once). *)

  val reset : t -> int -> unit
  (** A RST_STREAM frame with this HTTP/2 error code (7: REFUSED_STREAM,
      0: NO_ERROR...), as it is: h2 does not know of it. *)

  val goaway : ?debug:string -> t -> last_stream:int -> code:int -> unit
  (** A GOAWAY frame on the stream's connection, as it is ({!val-goaway}). *)

  val respond_http : t -> int -> unit
  (** A response with this HTTP status and no gRPC status, ending the
      stream. *)
end

(** {1 The server} *)

type t

val create :
  ?tls:Tls.Config.server ->
  ?window:int ->
  ?max_concurrent:int ->
  (Stream.t -> unit) ->
  t
(** A server whose handler is called for each call, once its request
    headers have arrived. [window]: its h2 initial window (default 65535,
    HTTP/2's). [max_concurrent]: its SETTINGS_MAX_CONCURRENT_STREAMS. *)

val echo : Stream.t -> unit
(** A handler that sends each request message back, and ends [OK] once the
    client half-closes. *)

val input : t -> string -> unit
(** Bytes from the client. *)

val input_eof : t -> unit
(** The end of the client's bytes. *)

val close : t -> unit
(** The server closes the connection, without GOAWAY: once its output is
    taken, the client reads the end of the input. *)

val output : t -> string
(** The bytes to send to the client, taken. *)

val is_closed : t -> bool
(** The server writes nothing more. *)

val goaway : ?debug:string -> t -> last_stream:int -> code:int -> unit
(** A GOAWAY frame, as it is, with [debug] as its debug data (none by
    default). *)

val ping : t -> unit
(** A PING frame from the server, as it is. *)

val streams : t -> Stream.t list
(** The calls received, in order. *)

(** {1 What the client sent} *)

type frame = {
  typ : int;
      (** 0 DATA, 1 HEADERS, 3 RST_STREAM, 4 SETTINGS, 6 PING, 7 GOAWAY, 8 WINDOW_UPDATE... *)
  flags : int;
  stream : int;
  length : int;
  code : int option;
      (** The error code of RST_STREAM and GOAWAY; the increment of WINDOW_UPDATE. *)
}

val frames : t -> frame list
(** The frames received from the client, in order (after TLS). *)

val resets : t -> (int * int) list
(** The RST_STREAM frames received: stream and error code. *)

(** {1 TLS for tests} *)

module Test_ca : sig
  type t

  val create : ?hosts:string list -> unit -> t
  (** A certificate authority made now, and a certificate it signs for
      [hosts] (default [["localhost"; "test.example.com"]]), valid for a
      day. *)

  val authenticator : t -> X509.Authenticator.t
  (** Trusts the authority only: for {!Gcloud_grpc.Tls_config.of_authenticator}. *)

  val server : ?alpn:string list -> t -> Tls.Config.server
  (** The server's configuration: its certificate, ALPN [alpn] (default
      [["h2"]]). *)
end

(** {!Gcloud_grpc.Client.S} over httpc's HTTP/2 client (navette), in
    place of {!Gcloud_grpc.Connection} and the fork of h2.

    A channel is an httpc client of its own, limited to HTTP/2 (ALPN [h2]
    over TLS, prior knowledge in clear) and to one connection at a time:
    httpc opens it, pools it, sends PINGs while calls are open, and opens
    another after a GOAWAY. A call is one httpc request per attempt:
    [POST path] whose body is a stream of the call's messages, and whose
    response body is read only while the call's queue has room, so that
    HTTP/2's flow control holds the server back. The status comes from
    the trailers ({!Httpc.Client.S.Body.trailers}) or from the response's
    headers. Over TLS, connections go through the proxy of the environment
    ([https_proxy], as httpc reads it), in clear through none
    ({!http_config}). Without a transport, {!Gcloud_grpc.Client.S.Channel.create} reads the
    system's trust anchors ({!Gcloud_grpc.Tls_config.system}), and raises
    [Invalid_argument] if it cannot.

    The channel's events are httpc's connection events: [Ping_sent] and
    [Ping_acked] are those of keepalive PINGs (not of the PING httpc sends
    after a call that timed out or was cancelled, which can end the
    connection with [Closed] all the same), and a connection closed before
    it was ready is a [Connect_failed].

    What this module does not give: {!Gcloud_grpc.Client.S.Channel.connection},
    {!Gcloud_grpc.Client.S.Channel.connections} ([None] and [[]]) and {!Gcloud_grpc.Client.S.Call.current}
    (raises [Invalid_argument]), which expose {!Gcloud_grpc.Connection}
    (httpc's view of the connections is [http_connections]); the
    connection's HTTP/2 window, [connection_window] of
    {!Gcloud_grpc.Connection.type-config}, which is ignored: httpc's is
    2{^ 31} - 1 bytes. Each call's window is [window], httpc's
    [http2_stream_window]: out of 65535 .. 2{^ 31} - 1, {!Gcloud_grpc.Client.S.Channel.create}
    raises [Invalid_argument]. *)

(** What a runner adds for httpc: its client, and a way to cancel what a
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
      event of its connections. *)

  val cancellable :
    scope -> ((unit -> unit) -> unit) -> (unit -> 'a io) -> 'a io
  (** [cancellable s register f] runs [f ()], after calling [register] with
      a function that cancels it: what [f ()] waits for on httpc is then
      undone (a request in progress resets its stream), and [f ()] fails. *)
end

val http_config :
  Gcloud_grpc.Client.config ->
  Gcloud_grpc.Client.transport ->
  Httpc.Client.config
(** The httpc configuration a channel uses. *)

module Make
    (R : Gcloud_grpc.Client.RUNNER)
    (_ : HTTP with type 'a io = 'a R.io and type scope = R.scope) : sig
  include
    Gcloud_grpc.Client.S with type 'a io = 'a R.io and type scope = R.scope

  val http_stats : Channel.t -> Httpc.Client.stats
  (** The counters of the channel's httpc client. *)

  val http_connections : Channel.t -> Httpc.Client.connection_info list
  (** The connections of the channel's httpc client, the oldest first. *)

  val http_check_pings : Channel.t -> int
  (** How many PINGs the channel's httpc client sent after a call that
      timed out or was cancelled (not channel events, nor counted in
      [http_stats]). *)
end

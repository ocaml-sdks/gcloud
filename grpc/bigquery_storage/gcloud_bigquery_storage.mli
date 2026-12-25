(** The BigQuery Storage Read API: a table's rows, read in parallel streams
    over gRPC (library [gcloud-bigquery-storage]).

    Reading a table this way is faster and cheaper than [tabledata.list]
    for many rows: a read session ({!S.create_session}) splits the table
    (or the columns and rows selected) into streams, each read by a
    server-streaming call ([ReadRows]) that sends blocks of rows in Avro;
    the session's schema says how to decode them. A session costs a
    [CreateReadSession] call; the rows are billed per byte read (the
    Storage Read API's pricing, not a query's).

    Written once over a runner and gcloud-grpc's client ({!Make}), with an
    instance per runner: [Gcloud_bigquery_storage_lwt]
    ([gcloud-bigquery-storage-lwt]), [Gcloud_bigquery_storage_eio]
    ([gcloud-bigquery-storage-eio]), [Gcloud_bigquery_storage_async]
    ([gcloud-bigquery-storage-async]). Rows are
    {!Gcloud_bigquery.Row.t}s with the REST layer's values
    ({!Gcloud_bigquery_storage.module-Avro}), the same as [tabledata.list] or
    a query gives for the same rows.

    {[
      (* Lwt *)
      let* ch = Gcloud_grpc_lwt.default_channel "bigquerystorage.googleapis.com" in
      let* session =
        Gcloud_bigquery_storage_lwt.create_session ch ~project ~dataset:"d"
          ~selected_fields:[ "id"; "name" ] ~row_restriction:"id > 10" "t"
      in
      Gcloud_bigquery_storage_lwt.fold_rows ch session
        (fun n row -> Format.printf "%a@." Gcloud_bigquery.Row.pp row; Lwt.return (n + 1))
        0
    ]}

    {b Streams in parallel.} A reader reads the streams it is given (all
    the session's by default) at once, one call each, and hands out their
    blocks as they come, taking the streams in turn: rows of one stream
    are in order, those of different streams interleaved. The number of
    streams is the server's choice, at most [max_streams].

    {b Back-pressure and memory.} Each stream holds at most one block
    received and not yet taken; its call then keeps at most
    [settings.max_queued] bytes of messages (one message, by default) in
    its queue, one partial message, and the channel's per-call HTTP/2
    window, past which the server waits: a reader of [n] streams holds
    about [n] × (2 blocks + the window), whatever the size of the table.
    A block is at most [max_receive] bytes (128 MiB, the Read API's
    documented limit on a response; BigQuery's are much smaller in
    practice). {!S.fold_rows} decodes one block at a time. A reader taking
    blocks slowly, its queues full, does not notice that the connection
    died until it takes the blocks already received (no PING is sent
    meanwhile): the channel's [window] ({!Gcloud_grpc.Client.type-config})
    bounds them.

    {b A slow reader's memory.} The window fills when blocks are taken
    slowly, whatever [settings.max_queued] is: each stream open holds up
    to the channel's [window] (4 MiB with
    {!Gcloud_grpc.Client.default_config}; the reader takes the channel's
    configuration as it is). A process reading two streams from a local
    server, a block of 70 KB a second each, had 10.8 MiB in use in
    malloc's heap with 4 MiB windows, 4.5 MiB with 1 MiB windows. The
    window belongs to the channel. A program that reads slowly can give
    the reader a channel created with a smaller window, here 1 MiB:

    {[
      let config = { Gcloud_grpc.Client.default_config with window = 1 lsl 20 } in
      let* ch = Gcloud_grpc_lwt.default_channel ~config "bigquerystorage.googleapis.com" in
    ]}

    Reading BigQuery's tables went at the same speed with either window.

    {b Failures, and resuming.} A stream's call that ends with a failure
    that may pass is started again from the offset of the rows received
    (counted by the responses' [row_count]), after a delay (backoff from
    0.1 s, × 1.3, at most 60 s, ± 20 %: the service's configuration), so
    that no row is lost nor delivered twice. Such failures are:
    - [UNAVAILABLE] (the service's configuration for [ReadRows]; also a
      connection lost or closed by GOAWAY, as this client reports them);
    - [UNKNOWN] (Python's client: a transport failure without a status);
    - [INTERNAL] when the stream was broken off: reset (RST_STREAM) or
      ended without a status, as this client reports them (origin
      [Response]), or a server's message naming such a cause as Google's
      clients list them ([RST_STREAM], [Received unexpected EOS],
      [Connection closed with unknown cause]...);
    - [RESOURCE_EXHAUSTED] with a [RetryInfo] detail (Google's clients),
      after its delay (at most [backoff.max]).
    Every other status fails the read at once, as it is
    ({!Gcloud_runtime.exception-Error}): [NOT_FOUND], [PERMISSION_DENIED],
    [INVALID_ARGUMENT], [FAILED_PRECONDITION], [RESOURCE_EXHAUSTED]
    without [RetryInfo], [DEADLINE_EXCEEDED], [ABORTED]... A session
    expires 6 hours or more after its creation ([session.expire_time]);
    its streams then fail with the server's status (not retried), and a new
    session is needed. A stream fails as well after [retry_for] seconds
    of failures with no row received in between. *)

(** {1 Sessions and blocks} *)

type format = Avro | Arrow

type session = {
  name : string;  (** [projects/P/locations/L/sessions/S]. *)
  table : string;  (** [projects/P/datasets/D/tables/T]. *)
  format : format;
  schema : Gcloud_bigquery.Schema.t option;
      (** The columns read, from the Avro schema
          ({!Gcloud_bigquery.Schema.of_avro}); [None] for Arrow. *)
  avro_schema : string option;  (** The Avro schema of a row (JSON). *)
  arrow_schema : string option;  (** The serialized Arrow schema. *)
  streams : string list;
      (** The streams' names; empty when there is no row to read. *)
  expire_time : Ptime.t option;
  estimated_row_count : int;
  estimated_bytes_scanned : int;
  raw : Gcloud_proto_bigquery_storage.V1.ReadSession.t;
}

type block = {
  stream : int;  (** Its stream, an index in [session.streams]. *)
  offset : int;  (** Its first row's offset in the stream. *)
  row_count : int;
  data : [ `Avro of string | `Arrow of string ];
      (** Avro: the rows' records, concatenated
          ({!Gcloud_bigquery_storage.Avro.decode}). Arrow:
          a serialized record batch. *)
  progress : (float * float) option;
      (** The fraction of the stream read at the start and at the end of
          the block, as the server estimates it. *)
  throttle_percent : int;
      (** How much the server throttles the stream (0 to 100). *)
}

(** {1 Settings} *)

type settings = {
  max_receive : int;
      (** The largest block, in bytes: a larger one fails the read
          ([RESOURCE_EXHAUSTED]). *)
  max_queued : int;
      (** Bytes of messages a stream's call keeps beyond the block held:
          one message at least. *)
  backoff : Gcloud_grpc.Backoff.config;
      (** The delay before a stream's call is started again. *)
  retry_for : float;
      (** Seconds of failures with no row in between after which a stream
          fails. *)
}

val default : settings
(** 128 MiB, 1 byte (one message), 0.1 s × 1.3 at most 60 s ± 20 %, 600
    s. *)

type event =
  | Retry of {
      stream : int;
      status : Gcloud_grpc.Status.t;
      offset : int;  (** Where the stream starts again. *)
      delay : float;
    }  (** A stream's call failed and will be started again. *)
  | Stream_done of { stream : int; rows : int }
      (** A stream read to its end. *)

type stats = {
  calls : int;  (** [ReadRows] calls started. *)
  responses : int;
  rows : int;  (** Rows received. *)
  bytes : int;  (** Bytes of rows received. *)
  retries : int;
  max_throttle : int;  (** The largest [throttle_percent] seen. *)
}

val retryable : Gcloud_grpc.Status.t -> bool
(** Whether a stream's call that ended with this status is started again
    (above). *)

module Avro = Avro_rows

(** {1 The reader, over a runner} *)

module type RUNNER = sig
  type 'a io

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  val wait : (('a -> unit) -> unit -> unit) -> 'a io
  (** As {!Gcloud_grpc.Client.RUNNER.wait}. *)

  val now : unit -> float

  type scope
  (** Where a reader's tasks run: an [Eio.Switch.t]; nothing with Lwt and
      Async. *)

  val spawn : scope -> (unit -> unit io) -> unit
  val timer : scope -> float -> (unit -> unit) -> unit -> unit

  val on_release : scope -> (unit -> unit) -> unit
  (** [f] once the scope ends (Eio: [Switch.on_release]); nothing with Lwt
      and Async, whose scope never ends. *)

  type 'a scoped
  (** ['a] with Lwt and Async, [sw:Eio.Switch.t -> 'a] with Eio. *)

  val scoped : (scope -> 'a) -> 'a scoped

  val with_scope : (scope -> 'a io) -> 'a io
  (** [f] in a scope of its own, which ends with it (Eio: a switch). *)
end

module type S = sig
  type 'a io
  type 'a scoped

  type channel
  (** A gRPC channel to [bigquerystorage.googleapis.com]. *)

  val create_session :
    ?billing_project:string ->
    ?selected_fields:string list ->
    ?row_restriction:string ->
    ?max_streams:int ->
    ?min_streams:int ->
    ?snapshot_time:Ptime.t ->
    ?format:format ->
    ?sample_percentage:float ->
    ?timeout:float ->
    channel ->
    project:string ->
    dataset:string ->
    string ->
    session io
  (** [create_session ch ~project ~dataset table]: a read session on
      [projects/project/datasets/dataset/tables/table] ([CreateReadSession],
      routed by [read_session.table]). [billing_project]: the project
      billed and whose quota is used, [project] by default (the session's
      parent). [selected_fields]: the columns read, all by default (a
      STRUCT's fields as [s.x]). [row_restriction]: a SQL predicate on the
      rows ([id > 10 AND name IS NOT NULL]). [max_streams]: the most streams
      ([0], the default: the server's choice); [min_streams]: the fewest
      the server should try to give. [snapshot_time]: the table as it was
      then. [format]: [Avro] by default (columns named by
      [displayName] when their names are not valid Avro names);
      {!fold_rows} decodes only Avro. [sample_percentage]: a sample of the
      rows. [timeout]: 600 s. Sent again after [UNAVAILABLE] and
      [DEADLINE_EXCEEDED] (5 attempts); any other failure is raised. *)

  val split_stream :
    ?fraction:float ->
    ?timeout:float ->
    channel ->
    string ->
    (string * string) option io
  (** [split_stream ch stream]: the stream split in two streams, the first
      with the rows up to [fraction] of it (half by default), the second
      with the rest ([SplitReadStream]); [None] when it cannot be split
      (too few rows left). The original stream is still readable up to
      its new end. *)

  (** A reader of a session's streams, handing out their blocks. *)
  module Reader : sig
    type t

    val create :
      ?settings:settings ->
      ?on_event:(event -> unit) ->
      ?streams:int list ->
      ?offsets:(int * int) list ->
      channel ->
      session ->
      t scoped
    (** Starts reading [streams] (indexes in [session.streams], all by
        default), each from its offset in [offsets] (0 by default). With
        Eio, its fibres run in the switch given: they end with it. *)

    val next : t -> block option io
    (** The next block of any stream, as they come; [None] once every
        stream is read to its end, or the reader closed. Fails with the
        failure of a stream (then the reader's calls are cancelled). *)

    val close : t -> unit
    (** Cancels the calls (RST_STREAM CANCEL) and drops the blocks not
        taken; [next] then gives [None]. *)

    val offset : t -> int -> int
    (** The offset of the rows of a stream handed out by [next]: where to
        start again ([offsets]) with another reader of the same session. *)

    val stats : t -> stats
  end

  val fold_blocks :
    ?settings:settings ->
    ?on_event:(event -> unit) ->
    ?streams:int list ->
    channel ->
    session ->
    ('a -> block -> 'a io) ->
    'a ->
    'a io
  (** [f] on each block, as {!Reader.next} gives them, one at a time: the
      next block of a stream is not taken while [f] runs. The reader is
      closed when the fold ends, also when [f] or a stream fails (with
      Lwt: when the promise is cancelled; with Eio: when the fibre is). *)

  val fold_rows :
    ?settings:settings ->
    ?on_event:(event -> unit) ->
    ?streams:int list ->
    channel ->
    session ->
    ('a -> Gcloud_bigquery.Row.t -> 'a io) ->
    'a ->
    'a io
  (** {!fold_blocks} with each block's rows decoded
      ({!Gcloud_bigquery_storage.module-Avro}), [f] on each row. Rows that do
      not decode fail the fold ([Gcloud_runtime.Error (Other (Unexpected
      _))]). Fails with [Invalid_argument] for an Arrow session. *)
end

module Make (R : RUNNER) (C : Gcloud_grpc.Client.S with type 'a io = 'a R.io) :
  S
    with type 'a io = 'a R.io
     and type 'a scoped = 'a R.scoped
     and type channel = C.Channel.t

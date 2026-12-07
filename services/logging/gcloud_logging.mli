(** Cloud Logging: writing entries (directly or through a batching writer),
    structured logs on stdout, reading entries, the monitored resource
    this program runs as; over the generated API ([gcloud-api-logging.v2],
    {!Gcloud_logging_v2}).

    The pure part (entries, severities, resources, the stdout format, the
    batching policy) is here; the operations are {!S}, implemented once
    over a runner by {!Make}, with instances [Gcloud_logging_lwt],
    [Gcloud_logging_eio] and [Gcloud_logging_async]. A [Logs] reporter is
    in [gcloud-services.logging-logs] ([Gcloud_logging_logs]).

    [entries.tail] (live streaming of entries) is gRPC only and out of
    scope: poll {!S.list_entries} with a time filter instead. *)

module V2 = Gcloud_logging_v2

(** {1 Entries} *)

module Severity : sig
  type t =
    | Default  (** No severity given. *)
    | Debug
    | Info
    | Notice
    | Warning
    | Error
    | Critical
    | Alert
    | Emergency

  val to_string : t -> string
  (** As the API and structured logs name it: [DEFAULT], [WARNING]... *)

  val of_string : string -> t option
  val to_raw : t -> V2.Log_entry_severity.t

  val of_raw : V2.Log_entry_severity.t -> t
  (** An unknown severity is [Default]. *)

  val compare : t -> t -> int
  (** In increasing severity. *)
end

module Resource : sig
  type t = { type_ : string; labels : (string * string) list }
  (** A monitored resource: [global], [cloud_run_revision],
      [k8s_container], [gce_instance]... with the labels its type
      requires. *)

  val global : project:string -> t
  (** [global], with label [project_id]. *)

  val to_raw : t -> V2.Monitored_resource.t
  val of_raw : V2.Monitored_resource.t -> t
end

type source_location = { file : string; line : int; function_ : string }

type payload =
  | Text of string
  | Json of (string * Jsont.json) list
      (** The members of a JSON object ([jsonPayload]; sent in name order). *)
  | Proto of Jsont.json  (** A [protoPayload] (read only: audit logs...). *)
  | No_payload

module Entry : sig
  type t = {
    log_name : string option;
        (** [projects/P/logs/ID]; [None]: the request's or writer's. *)
    severity : Severity.t;
    payload : payload;
    labels : (string * string) list;
    timestamp : Ptime.t option;  (** [None]: when the API receives it. *)
    trace : string option;
        (** [projects/P/traces/TRACE_ID] ({!trace_name}); Logging also takes
            the bare id. *)
    span_id : string option;  (** 16 hexadecimal digits. *)
    trace_sampled : bool;
    http_request : V2.Http_request.t option;
    source_location : source_location option;
    insert_id : string option;
        (** With the timestamp, how Logging drops duplicates. *)
    resource : Resource.t option;  (** [None]: the request's or writer's. *)
    raw : V2.Log_entry.t option;
        (** The entry as read ({!S.list_entries}): its other members
            ([receiveTimestamp], [operation], [split]...). *)
  }

  val make :
    ?log_name:string ->
    ?severity:Severity.t ->
    ?labels:(string * string) list ->
    ?timestamp:Ptime.t ->
    ?trace:string ->
    ?span_id:string ->
    ?trace_sampled:bool ->
    ?http_request:V2.Http_request.t ->
    ?source_location:source_location ->
    ?insert_id:string ->
    ?resource:Resource.t ->
    payload ->
    t

  val text :
    ?severity:Severity.t ->
    ?labels:(string * string) list ->
    ?timestamp:Ptime.t ->
    string ->
    t
  (** A text entry. *)

  val json :
    ?severity:Severity.t ->
    ?labels:(string * string) list ->
    ?timestamp:Ptime.t ->
    (string * Jsont.json) list ->
    t
  (** A JSON entry. *)

  val to_raw : t -> V2.Log_entry.t
  (** The entry as the API takes it: its strings valid UTF-8 (U+FFFD for
      each invalid sequence; Logging would refuse the request, and its
      batch, otherwise). *)

  val of_raw : V2.Log_entry.t -> t

  val message : t -> string option
  (** The text payload, or a JSON payload's [message] member. *)
end

val log_name : project:string -> string -> string
(** [log_name ~project id]: [projects/PROJECT/logs/ID], the id
    percent-encoded as the API wants it ([/] as [%2F]). Raises
    [Invalid_argument] if the project is empty, has a [/] or is [.] or
    [..], or the id is empty, [.] or [..]; a full name given to the
    functions below must have no [.] nor [..] segment. *)

val trace_name : project:string -> string -> string
(** [projects/PROJECT/traces/TRACE_ID]. *)

(** {1 Structured logs on stdout}

    One JSON object per line, as the logging agents of Cloud Run, Cloud
    Functions, GKE and App Engine read standard output and error: no API
    call, no client. *)
module Structured : sig
  val to_json : ?project:string -> Entry.t -> Jsont.json
  (** Its strings valid UTF-8 (U+FFFD for each invalid sequence).
      [severity]; [message] (the text payload), or the JSON payload's
      members; [time] (RFC 3339); [logging.googleapis.com/labels],
      [/insertId], [/spanId], [/trace] (prefixed with
      [projects/PROJECT/traces/] given [project], when it is a bare id),
      [/trace_sampled], [/sourceLocation]; [httpRequest]. The log name and
      resource are the agent's. *)

  val to_string : ?project:string -> Entry.t -> string
  (** {!to_json} on one line, without newline. *)

  val print : ?project:string -> ?out:out_channel -> Entry.t -> unit
  (** {!to_string} and a newline on [out] (default [stdout]), flushed. *)
end

(** {1 Batching}

    The writer's policy, without I/O: what {!S.val-writer} runs. *)
module Batch : sig
  type config = {
    max_count : int;  (** Send once this many entries are waiting. *)
    max_bytes : int;  (** Or once they are this large (JSON). *)
    delay : float;  (** Or once the oldest has waited this long, in seconds. *)
    max_buffered_bytes : int;
        (** Entries waiting or being sent, at most: beyond, an entry is
            dropped or waits for room ({!overflow}). *)
  }

  val default : config
  (** 500 entries, 4 MiB (a request takes at most 10 MB), 1 s, 32 MiB. *)

  type 'a t

  val create : config -> 'a t

  val add : 'a t -> now:float -> size:int -> 'a -> bool
  (** [false] (nothing added) if there is no room. An entry larger than
      [max_buffered_bytes] is added when nothing else is buffered. *)

  val take : ?force:bool -> 'a t -> now:float -> 'a list option
  (** The next batch, if one is due (count, bytes or delay reached; any
      waiting entries with [force]), at most [max_count] entries and
      [max_bytes] (but at least one); it counts against the buffer until
      {!sent}. *)

  val sent : 'a t -> 'a list -> unit
  (** A batch {!take} gave is done with (sent or failed). *)

  val due : 'a t -> float option
  (** When the oldest waiting entry's delay ends, if any is waiting. *)

  val waiting : 'a t -> int
  val buffered_bytes : 'a t -> int
end

type overflow =
  | Drop  (** Drop the entry (reported to [on_error]). *)
  | Block  (** {!S.write} waits for room. *)

type failure =
  | Write_failed of { error : exn; entries : int }
      (** A batch could not be written ({!Gcloud_runtime.Error}); its
          entries are lost. *)
  | Dropped of { entries : int }
      (** Entries dropped: no room ([Drop], or {!S.add}), or the writer
          closed. *)

val pp_failure : Format.formatter -> failure -> unit

(** {1 Operations} *)

(** What {!Make} takes: a runner ([Gcloud_lwt.Runner], ...), its clients'
    project, and how to run work in the background. *)
module type RUNNER = sig
  include Gcloud_runtime.RUNNER

  val project_id : client -> string option io
  (** The client's default project, if it knows one: the instances give
      [Gcloud_lwt.Client.project] and the like. *)

  type switch
  (** Where background work runs: [unit] (Lwt, Async), an [Eio.Switch.t]. *)

  val spawn : switch -> (unit -> unit io) -> unit
  (** Run in the background; its failures are its own. *)

  val signal : unit -> (unit -> unit io) * (unit -> unit)
  (** A one-shot signal: waiting for it, and waking the waiter. *)

  val own : (unit -> 'a io) -> 'a io
  (** [own f]: [f ()], marked as a writer's own work: {!in_own} is [true]
      in it and in what it starts (fibres, callbacks), until its result.
      An Eio fibre binding, an Lwt key, an Async execution-context
      local. *)

  val in_own : unit -> bool
end

module type S = sig
  type 'a io
  type client
  type switch

  type t
  (** A client and a default project. *)

  val v : ?project:string -> client -> t
  (** [project]: else the runner's ({!Gcloud_logging.RUNNER.project_id}: the
      client's [~project], else the credentials' project, from [GOOGLE_CLOUD_PROJECT], gcloud's
      configuration or the metadata server, else their quota project). *)

  val client : t -> client

  val project : t -> string io
  (** The default project. Fails with [Invalid_argument] if there is none. *)

  (** {2 Writing} *)

  val write_entries :
    ?log_name:string ->
    ?resource:Resource.t ->
    ?labels:(string * string) list ->
    ?partial_success:bool ->
    t ->
    Entry.t list ->
    unit io
  (** One [entries.write]: [log_name] (an id, or [projects/...]), the
      default of entries without one; [resource] (default [global] of the
      project); [labels], added to every entry's. Retried after failures
      that may have been performed only if every entry has an insert id
      and a timestamp (Logging then drops the duplicates).
      [partial_success] (default [false]): write the valid entries even if
      some are not. *)

  type writer
  (** Entries buffered and written in batches, in the background. *)

  val writer :
    ?log_name:string ->
    ?resource:Resource.t ->
    ?labels:(string * string) list ->
    ?config:Batch.config ->
    ?overflow:overflow ->
    ?on_error:(failure -> unit) ->
    t ->
    switch ->
    writer
  (** A writer to [log_name] (an id or [projects/.../logs/...]; default
      [gcloud-ocaml]), its batches sent one at a time from [switch]
      ({!Gcloud_logging.Batch}: [config]). Entries get a timestamp and an insert id when
      written to the writer if they have none, so that a batch is retried
      safely. Failures go to [on_error] (default: ignored), never to the
      code writing: a failed batch is lost after the client's retries.
      [overflow] (default [Drop]): when [max_buffered_bytes] are waiting.
      {!flush} or {!close} before exiting.

      With Eio, close the writer before its switch ends. If the fibre
      sending a batch is cancelled (the switch fails or finishes), or the
      switch cannot run one any more, the batch is dropped and reported
      ({!Gcloud_logging.constructor-Dropped}), and the writer is dead: closed, the
      entries it holds dropped and reported, those written later too;
      {!flush} returns.

      Entries written while the writer sends a batch, from its own work
      (the transport's and the client's log messages about its requests,
      an [on_error] logging a failed batch), and entries written from
      [on_error] are dropped without being reported: a [Logs] reporter
      writing here ([Gcloud_logging_logs]) would otherwise feed on its own
      requests, a write leading to another. *)

  val write : writer -> Entry.t -> unit io
  (** Buffer an entry; with [Block], wait for room first. Never fails. *)

  val add : writer -> Entry.t -> unit
  (** Buffer an entry if there is room, else drop it (reported), whatever
      the overflow policy: for code that cannot wait (a [Logs] reporter). *)

  val flush : writer -> unit io
  (** Send what is buffered now, and wait for it (failures are reported to
      [on_error]); not for what is written meanwhile (by other fibres). *)

  val close : writer -> unit io
  (** Entries written from now on are dropped (reported); then {!flush}. *)

  (** {2 Reading}

      All retried after transport errors, 408 and 5xx: [entries.list] is a
      POST but a read, sent as idempotent; [logs.list] a GET;
      [logs.delete] a DELETE (a retried deletion can answer 404 although
      the first attempt succeeded). *)

  val list_entries_op :
    ?resource_names:string list ->
    ?filter:string ->
    ?order:[ `Asc | `Desc ] ->
    ?since:Ptime.t ->
    ?until:Ptime.t ->
    ?page_size:int ->
    string ->
    (V2.List_log_entries_response.t, V2.Log_entry.t) Gcloud_runtime.Page.t
    Gcloud_runtime.op
  (** [list_entries_op project]: the [entries.list] request (the page token
      in its body), for the runners' [items] and [fold_pages].
      [resource_names] default [projects/PROJECT]; [filter] (the logging
      query language; [Invalid_argument] if its parentheses, outside
      strings, do not balance, as it is one group), with [since] and [until]
      added
      ([timestamp >= "..."]: without a time, Logging searches the last 24
      hours only); [order] by timestamp (default [`Asc]; [`Desc] finds
      recent entries faster). *)

  val list_entries :
    ?project:string ->
    ?resource_names:string list ->
    ?filter:string ->
    ?order:[ `Asc | `Desc ] ->
    ?since:Ptime.t ->
    ?until:Ptime.t ->
    ?page_size:int ->
    ?max:int ->
    t ->
    Entry.t list io
  (** The entries {!list_entries_op} selects, all of them, or the first
      [max] (pages are fetched until then), in memory. Pages are reads,
      retried. *)

  val list_logs : ?project:string -> t -> string list io
  (** The names of the project's logs with entries ([projects/P/logs/ID],
      the id percent-encoded), all pages. *)

  val delete_log : ?project:string -> t -> string -> unit io
  (** [delete_log t id]: delete a log's entries ([logs.delete]; an id, or a
      [projects/.../logs/...] name). Entries received after are kept, so
      wait for the last ones to arrive first. *)

  (** {2 The resource of this program} *)

  type metadata = {
    on_gce : unit -> bool io;
        (** Whether a metadata server answers ([Gcloud_auth]'s
            [Metadata.detect]). *)
    get : string -> string option io;
        (** A value ([instance/zone]...), [None] if it cannot be read. *)
  }
  (** The metadata server: the instances' [metadata]. *)

  val detect_resource :
    ?getenv:(string -> string option) ->
    ?read_file:(string -> string option) ->
    metadata:metadata ->
    t ->
    Resource.t io
  (** What this program runs as, from environment variables and the
      metadata server: Cloud Run services ([K_SERVICE], [K_REVISION]:
      [cloud_run_revision]) and jobs ([CLOUD_RUN_JOB]: [cloud_run_job]),
      Cloud Functions ([FUNCTION_TARGET] or [FUNCTION_NAME]:
      [cloud_function]), App Engine ([GAE_SERVICE]: [gae_app]), GKE
      ([KUBERNETES_SERVICE_HOST]: [k8s_container], the namespace from
      [NAMESPACE] or the service account's namespace file, the pod from
      [HOSTNAME], the container from [CONTAINER_NAME]), Compute Engine (a
      metadata server: [gce_instance]); else [global]. The project, region,
      zone, cluster and instance come from the metadata server where there
      is one. [getenv] (default [Sys.getenv_opt]) and [read_file] are for
      tests. *)
end

module Make (R : RUNNER) :
  S
    with type 'a io = 'a R.io
     and type client = R.client
     and type switch = R.switch

(** A [Logs] reporter for Cloud Logging.

    Each message becomes a {!Gcloud_logging.Entry.t}: its level a severity
    ({!severity}), its source a label ([logs_src]), its tags labels, the
    tags {!trace}, {!span_id} and {!labels} the entry's trace, span and
    labels. Entries go to a function: a writer's
    [Gcloud_logging_lwt.add writer] (never blocks; entries are dropped,
    and reported, when its buffer is full), or {!stdout_reporter}'s
    structured lines, which Cloud Run, Cloud Functions and GKE ingest
    without any API call.

    {[
      Logs.set_reporter (Gcloud_logging_logs.stdout_reporter ~project ());
      Logs.info (fun m -> m "hello" ~tags:(Gcloud_logging_logs.with_trace "abc"))
    ]} *)

val severity : Logs.level -> Gcloud_logging.Severity.t
(** [App] is [DEFAULT] (no severity: application output), [Error]
    [ERROR], [Warning] [WARNING], [Info] [INFO], [Debug] [DEBUG]. *)

val trace : string Logs.Tag.def
(** The entry's trace: a trace id, or [projects/P/traces/ID]. *)

val span_id : string Logs.Tag.def
val labels : (string * string) list Logs.Tag.def

val with_trace : ?span_id:string -> string -> Logs.Tag.set
(** Tags with a trace (and span). *)

val entry :
  ?src_label:string ->
  ?timestamp:Ptime.t ->
  Logs.src ->
  Logs.level ->
  ?header:string ->
  ?tags:Logs.Tag.set ->
  string ->
  Gcloud_logging.Entry.t
(** The entry for a message: its text (after [header], if any), labels
    from the source (label [src_label], default [logs_src]; none for the
    default source) and the tags (other tags as labels named after them,
    their values printed). *)

val reporter :
  ?src_label:string ->
  ?now:(unit -> Ptime.t option) ->
  (Gcloud_logging.Entry.t -> unit) ->
  Logs.reporter
(** A reporter giving each message's entry to the function, with a
    timestamp from [now] (default: none, the writer's or the API's). *)

val stdout_reporter :
  ?src_label:string ->
  ?project:string ->
  ?out:out_channel ->
  unit ->
  Logs.reporter
(** Structured lines on [out] (default [stdout]):
    {!Gcloud_logging.Structured.print}, without [time] (the agent's, when
    it reads the line: no clock is needed). *)

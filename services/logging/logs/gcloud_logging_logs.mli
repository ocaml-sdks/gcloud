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

val is_transport : Logs.src -> bool
(** A source of the HTTP stacks under the runners: named [cohttp],
    [conduit], [tls], [handshake], [ca-certs], [x509], [mirage-crypto],
    [happy-eyeballs] or [dns], or starting with one of them and [.], [-]
    or [_] ([cohttp.eio.io], [cohttp.lwt.io], [tls.tracing]...). Their
    [Debug] messages can carry what a request sends and receives:
    [tls.tracing] hex-dumps every record, decrypted, access tokens and
    bodies included (over TLS with Lwt's cohttp backend, when
    conduit-lwt-unix uses the [tls] library; httpc keeps that source
    above [Debug]), and cohttp's [Io] modules, which the runners do not
    use, log every line written and read. httpc itself logs nothing. *)

val default_filter : Logs.src -> Logs.level -> bool
(** Every message but the [Info] and [Debug] ones of {!is_transport}
    sources. *)

val reporter :
  ?src_label:string ->
  ?now:(unit -> Ptime.t option) ->
  ?filter:(Logs.src -> Logs.level -> bool) ->
  (Gcloud_logging.Entry.t -> unit) ->
  Logs.reporter
(** A reporter giving each message's entry to the function, with a
    timestamp from [now] (default: none, the writer's or the API's), if
    [filter] keeps it (default {!default_filter}: no transport's details,
    which would put tokens and payloads in Cloud Logging).

    Given a writer's [add], the writer's own requests do not come back to
    it: what they log (their transport's messages, a client's [~log]
    forwarded to [Logs], an [on_error] that logs) is dropped by the writer
    ({!Gcloud_logging.S.val-writer}). *)

val stdout_reporter :
  ?src_label:string ->
  ?filter:(Logs.src -> Logs.level -> bool) ->
  ?project:string ->
  ?out:out_channel ->
  unit ->
  Logs.reporter
(** Structured lines on [out] (default [stdout]), [filter] as for
    {!reporter}:
    {!Gcloud_logging.Structured.print}, without [time] (the agent's, when
    it reads the line: no clock is needed). *)

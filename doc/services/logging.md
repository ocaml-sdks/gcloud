# Cloud Logging

`gcloud-services.logging` (`Gcloud_logging`): writing log entries (one
request, or a batching writer), structured logs on stdout, reading entries,
the monitored resource this program runs as, and a `Logs` reporter
(`gcloud-services.logging-logs`), over Logging's REST API
(`gcloud-api-logging.v2`). Written once as a functor
(`Gcloud_logging.Make`), with an instance per runner: `Gcloud_logging_lwt`
(`gcloud-services-lwt.logging`), `Gcloud_logging_eio`
(`gcloud-services-eio.logging`), `Gcloud_logging_async`
(`gcloud-services-async.logging`).

## What it offers

- **Entries**: `Entry.t` (severity, a text, JSON or proto payload, labels,
  timestamp, trace, span id, sampled flag, HTTP request, source location,
  insert id, monitored resource; `raw`, the generated `Log_entry.t`, when
  read), built with `Entry.text`, `Entry.json` or `Entry.make`. Log names:
  an id (`app`) or `projects/P/logs/ID` (`log_name ~project id` encodes the
  id).
- **Writing**: `write_entries` (one `entries.write`; the resource defaults
  to `global` of the project). `writer` buffers entries and sends them in
  the background, one batch at a time, when 500 are waiting, 4 MiB, or the
  oldest has waited 1 s (`Batch.config`); `flush`, `close`. Memory is
  bounded (32 MiB waiting or in flight): beyond, `Drop` (default) drops the
  entry, `Block` makes `write` wait. `add` never waits (drops when full).
  Failures and drops go to `~on_error`, never to the code logging. The
  writer gives entries a timestamp and an insert id, so that a batch is
  retried safely after a 5xx or a transport error (Logging drops the
  duplicates).
- **Structured logs on stdout**: `Structured.print entry` writes one JSON
  line (`severity`, `message` or the JSON payload's members, `time`,
  `logging.googleapis.com/labels`, `/trace`, `/spanId`, `/trace_sampled`,
  `/insertId`, `/sourceLocation`, `httpRequest`): what the agents of Cloud
  Run, Cloud Functions, GKE and App Engine ingest, with no client and no
  API call.
- **A `Logs` reporter** (`Gcloud_logging_logs`, a separate library needing
  `logs`): `reporter emit` maps levels to severities (`App` is `DEFAULT`),
  the source to a label (`logs_src`), the tags `trace`, `span_id` and
  `labels` to the entry's, other tags to labels; `emit` is a writer's
  `add`, or `stdout_reporter` for structured lines. It leaves out the
  `Info` and `Debug` messages of the HTTP stacks' sources (TLS,
  certificates, cohttp: `is_transport`), which can carry access tokens and bodies
  ([Tokens in logs](../authentication.md#tokens-in-logs)); `~filter`
  chooses otherwise. `tls.tracing`, which dumps TLS records at `Debug`,
  stays at `Info` with httpc whatever the reporter; with Lwt's cohttp
  backend over TLS, `Gcloud_runtime.quiet_tls_tracing ()` after
  `Logs.set_level` keeps it there (`Logs.set_level` sets every source). A writer drops, unreported, the entries written from
  its own work while it sends a batch (its requests' transport and client
  log messages, an `on_error` that logs) and from `on_error`: a reporter
  over its `add` does not feed on its own requests, whatever the runner
  (an Eio fibre binding, an Lwt key, an Async execution-context local
  mark that work).
- **Reading**: `list_entries ?filter ?since ?until ?order ?max` (all pages,
  or the first `max` entries), the instances' `entries` (a stream), and
  `list_entries_op` for the runners' paging helpers. Without a time,
  Logging searches the last 24 hours only. `list_logs`, `delete_log`.
- **The resource this program runs as**: `detect_resource ~metadata t`
  (`metadata` is the instances' `metadata ()`, or `metadata conn` with
  Eio): `cloud_run_revision`, `cloud_run_job`, `cloud_function`,
  `gae_app`, `k8s_container`, `gce_instance` from environment variables and
  the metadata server, else `global`.

## Examples

Lwt, a writer and the reporter:

<!-- example: logging.ml lwt -->
```ocaml
let ( let* ) = Lwt.bind

module Lg = Gcloud_logging_lwt

let main () =
  let* client = Gcloud_lwt.Client.default () in
  let lg = Lg.v client in
  let* resource = Lg.detect_resource ~metadata:(Lg.metadata ()) lg in
  let w =
    Lg.writer ~log_name:"my-app" ~resource
      ~on_error:(fun f -> Format.eprintf "%a@." Gcloud_logging.pp_failure f)
      lg ()
  in
  Logs.set_reporter (Gcloud_logging_logs.reporter (Lg.add w));
  Logs.set_level (Some Logs.Info);
  Logs.info (fun m -> m "started");
  let* () =
    Lg.write w
      (Gcloud_logging.Entry.json ~severity:Warning
         [ ("message", Jsont.Json.string "disk"); ("free", Jsont.Json.int 3) ])
  in
  Lg.close w

let () = Lwt_main.run (main ())
```

Eio, reading the last hour's errors:

<!-- example: logging.ml eio -->
```ocaml
let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let clock = Eio.Stdenv.clock env in
  let conn = Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock () in
  let lg = Gcloud_logging_eio.v (Gcloud_eio.Client.default conn) in
  let since = Option.get (Ptime.of_float_s (Eio.Time.now clock -. 3600.)) in
  Seq.iter
    (fun (e : Gcloud_logging.Entry.t) ->
      print_endline
        (Option.value (Gcloud_logging.Entry.message e) ~default:"-"))
    (Gcloud_logging_eio.entries ~filter:"severity>=ERROR" ~since ~order:`Desc
       lg)
```

Without a client, on Cloud Run or GKE:

<!-- example: logging.ml stdout -->
```ocaml
let () =
  Logs.set_reporter
    (Gcloud_logging_logs.stdout_reporter ~project:"my-project" ());
  Logs.err (fun m ->
      m "request failed" ~tags:(Gcloud_logging_logs.with_trace "4bf92f35"))
```

With Async, the writer's switch is `()` as with Lwt; with Eio it is the
`Eio.Switch.t` whose fibers send the batches: close the writer before
the switch ends. If the switch fails or finishes while a batch is being
sent, that batch is dropped and reported to `on_error` (`Dropped`), and
the writer is dead: closed, the entries it holds dropped and reported,
those written later too; `flush` returns.

## The generated API with the same client

Sinks, exclusions, metrics, buckets, views and `entries.copy` are in
`Gcloud_logging_v2`, run with the same client (`Gcloud_lwt.run client
(Gcloud_logging_v2.Projects.Sinks.list ~parent:"projects/p" ())`).
`Entry.to_raw`/`of_raw` and `Resource.to_raw`/`of_raw` convert.

## Limits

- `entries.tail` (live streaming) is gRPC only: not here (the gRPC
  packages, [gRPC](../grpc.md), do not include Logging's messages). Poll
  `list_entries` with `~since` instead; entries take seconds to be
  readable (10 to 15 s in the live check).
- `delete_log` deletes the entries received so far; entries arriving later
  recreate the log.
- JSON payloads are sent with their members in name order (the generated
  type is a map).
- A failed batch is lost (after the client's retries), reported to
  `on_error`; with `partial_success` (on `write_entries`) the valid
  entries of a request are written.
- js_of_ocaml: the pure part (entries, the stdout format, the batching
  policy) gives the same results under node (checked); the
  writer needs only the runner's sleep and a background task;
  `detect_resource`'s default `read_file` (the GKE namespace file) uses
  `In_channel`.

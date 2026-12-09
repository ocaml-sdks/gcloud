# Cloud Logging service layer (2026-12-03)

PLAN Phase 4, `services/logging/` (guide: `doc/services/logging.md`). Run
unless it says otherwise: offline tests (`test/services/logging`: the pure
part, the `Logs` reporter, and the operations against a fake with Lwt, Eio
and Async, identical output), live checks (`checks/services/logging`, Lwt
and Eio, 0 failures each) in project `<test-project>`.

## Shape

- `Gcloud_logging`: `Severity`, `Resource`, `Entry` (payload as `Text`,
  `Json`, `Proto`, `No_payload`; `raw` when read), `log_name`,
  `trace_name`, `Structured` (stdout lines), `Batch` (the writer's policy,
  pure), `overflow`, `failure`; `RUNNER`, `S`, `Make`. Instances
  `Gcloud_logging_{lwt,eio,async}` (`Runner`, `metadata`, `entries`).
- **Runner signature**: `Gcloud_runtime.RUNNER`, `project_id`, and for
  the writer `switch` (unit for Lwt and Async, `Eio.Switch.t`), `spawn`
  (`Lwt.async`, `Eio.Fiber.fork`, `don't_wait_for`) and a one-shot
  `signal` (`Lwt.wait`, `Eio.Promise`, `Ivar`): the delay timer and the
  `Block` policy need background work and wake-ups, which `bind` and
  `sleep` cannot express in Eio's direct style.
- **Metadata server**: `detect_resource ~metadata`, where `metadata` is a
  record (`on_gce`, `get`) the instances build from `Gcloud_auth`'s
  `Metadata.detect` and `get` (`Gcloud_lwt.http ()`; with Eio
  `Gcloud_eio.http conn`, since `Gcloud_eio.Client.t` does not give its
  connection): tests inject fakes.
- **`Logs` reporter**: its own library, `gcloud-services.logging-logs`
  (`(optional)`, `logs` a `depopt` of `gcloud-services`): `logs` 0.10.0 is
  installed but nothing else in the repository uses it, and a plain
  dependency would make every user of `gcloud-services` install it.
  Flagged: a new (optional) dependency.

## Decisions

- **Writer**: one batch in flight at a time (order kept, the 10 MB request
  limit far), thresholds 500 entries, 4 MiB, 1 s (Go's are 1000, 8 MiB,
  1 s, as I recall them, not re-read), memory bound 32 MiB counting
  batches in flight; `Drop` by default (a logger should not stall the
  program), `Block` on request; `add` never waits (for `Logs`, which is
  synchronous). Every entry gets a timestamp (when written to the
  writer, the more accurate time) and a random insert id, so that
  `entries.write` is retried after a 5xx or a transport error (Logging
  drops entries with the same insert id and timestamp); `write_entries`
  is retried only when the caller's entries all have both.
- **Failures** go to `on_error` (`Write_failed`, `Dropped`), which may not
  raise into the writer (exceptions in it are ignored).
- **Structured format**: `severity`, `message`, `time` (RFC 3339), the
  `logging.googleapis.com/*` keys, `httpRequest`; a bare trace id is
  prefixed with `projects/P/traces/` when the project is given (the agents
  want the full name). Exact output pinned in `test_logging_pure`.
- **`App` level** is `DEFAULT` (application output, no severity).
- **Reading**: `entries.list`'s token is in the body; the generated paging
  (`Page.body`) handles it (offline: the second request carries
  `pageToken`; live: the stream with pages of 2). `since`/`until` are
  added to the filter.

## Live checks (`checks/services/logging`)

Last Lwt run (Eio the same, 0 failures):

```
Logging live check (lwt), log gcloud-ocaml-check-lwt-3638896e
  2 entries written directly
  ok: 5 entries through the writer, no failure
  0 entries so far, again in 5 s
  0 entries so far, again in 5 s
  WARNING direct text    labels marker=M, trace ...abcdef, span 0011223344556677, line 7, http 418
  DEBUG   batched 1      labels marker=M
  ... batched 2 to 5 ...
  INFO    direct json    labels marker=M
  ok: 7 entries read back
  ok: the direct entry's members        (insert id, span, trace, resource global, receiveTimestamp)
  ok: through the stream: the 5 batched entries
  ok: the log listed
deleted log gcloud-ocaml-check-lwt-3638896e
logs gcloud-ocaml-check-* left: none
resource detected here: global (1 labels)
0 failures
```

Ingestion took 10 to 15 s. The entry without a timestamp sorts last: the
API stamps it when received, after the writer's (stamped when added).
Cost: 14 entries, within the free allotment.

## Problems found

- **`logs.delete` double encoding** (as first found): `Gcloud_logging_v2.Projects.Logs.delete
  ~log_name:"projects/p/logs/a%2Fb"` sends `/v2/projects/p/logs/a%252Fb`
  (`path_reserved` encodes `%`). Not a bug (2026-12-03,
  `generator-pass-2`): the server decodes the path once and gets the
  name as documented, `a%2Fb`; live, both runners (`checks/live_api`,
  "log names"), a log written as `PREFIX-la%2Fsub` is deleted at
  `.../logs/PREFIX-la%252Fsub` (and another at `%2F`: the server takes
  both). google-api-go-client's `logging/v2` sends the same (`{+logName}`
  through its uritemplates, `%` encoded). `delete_log` now uses the
  generated operation; `dev/notes/generator-pass-2.md`.
- The proto3 presence rule makes `Log_entry.t` pleasant (plain `string`,
  maps), but an absent `trace` and an empty one are the same: the layer
  maps `""` to `None`.
- `Log_entry.json_payload` is a `String_map`: members are sent in name
  order, and a JSON payload read back loses its order.
- **`test_logging_lwt`'s flake** (fixed 2026-12-04, a test bug): an extra
  `POST /v2/entries:write` in the reading section, or `write [late]` in
  the overflow section. `after_switch` (`scenarios.ml`) added "late" to a
  writer it never closed. Eio's finished switch drops the entry. With Lwt
  and Async (switch `unit`) the writer still runs: its timer sent the
  entry after the 1 s delay, inside a later section when the run was
  slow (overflow and reading take about 0.85 s). Async had the same
  latent race. The scenario now closes the writer and shows its write
  (Lwt and Async: `write [late]`; Eio: none). Shown with a 1.2 s sleep
  added (not committed) before the reading section prints its requests:
  the extra line every time with Lwt and Async before, never after.
  Loops of the Lwt executable, 3 at a time under `nice`, every failure
  this entry: before, OCaml 5.4 50 of 1200 and 4.14 18 of 600 (mostly in
  bursts while another heavy job ran), and 5.4 31 of 300 alongside the
  gates; after, 5.4 0 of 1700 and 4.14 0 of 1100 (300 of each alongside
  that last before loop). Six CPU-bound busy loops did not raise the
  rate (0 of 200 before). Not a library bug: the writer's documentation
  asks for `flush` or `close` before exiting, and a timer left after
  `close` finds nothing to send. The writer's count and delay
  thresholds run on a clock of the test's (`Lc` in `scenarios.ml`), and
  the flush under constant writes is bounded by counts of writes: the
  scenarios wait for what they count (5 s at most), with no margin on
  how fast a run is.

## Not done or not run

- Resource detection: offline only (fake environments and metadata) but
  `global` here; not run on Cloud Run, GKE or GCE.
- `partial_success` and its partial errors: not run live.
- The Async instance: live once (2026-12-04,
  `checks/services/logging/live_async.exe`, 0 failures: 7 entries read
  back after three 5 s polls, the 5 batched ones through the pipe, the
  log listed, deleted, none left).
- `entries.tail`: gRPC only, out of scope.

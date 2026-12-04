# Pub/Sub service layer (2026-12-03)

PLAN Phase 4, `services/pubsub/` (guide: `doc/services/pubsub.md`). Run
unless it says otherwise: offline tests (`test/services/pubsub`, Lwt, Eio,
Async), live checks (`checks/services/pubsub`, Lwt and Eio) in project
`<test-project>` with user credentials.

## Shape

- `Gcloud_pubsub`: names, `outgoing` and `message` (`raw` kept),
  `ack_failure`, errors (`is_not_found`, `is_already_exists`, exceptions
  `Paused`, `Overflow`, `Closed`), `Batching` (pure), `RUNNER`, `S`,
  `Make`. Instances: `Gcloud_pubsub_{lwt,eio,async}` (`Runner`, streams of
  topics and subscriptions, `emulator_client`).
- **Runner signature.** `Gcloud_runtime.RUNNER` (run, sleep, now) plus
  `default_project`, promises (`promise`, `resolve` once, `await`), and
  tasks: `spawn` and `spawn_daemon` in a `scope`, with `'a scoped` the
  type of what starts tasks: `'a` for Lwt and Async, `sw:Eio.Switch.t ->
  'a` for Eio, so that each runner is idiomatic with one `S`
  (`Publisher.create client "t"` with Lwt, `... ~sw` with Eio). Daemons
  (the pull and lease loops) are Eio daemon fibers, cancelled when the
  switch's other fibers end; publish requests, timers, handlers and ack
  requests are ordinary fibers (the switch waits for them).
- **Runtime change** (own commit, additive): each runner exposes `Runner`,
  the `Gcloud_runtime.RUNNER` it already built for `Helpers`
  (`Gcloud_lwt.Runner`, ...): the service layers need `sleep` and `now`,
  which were not public. And `{!Error}` in `RUNNER`'s doc qualified
  (unresolved once `RUNNER` is expanded elsewhere). Proposed, not done:
  `Client.project` in the runners (each instance computes the default
  project from `Client.credentials`: `Auth.project_id`, else
  `Auth.quota_project`). Done (`generator-pass-2.md`).

## Compared with the official clients

Go v1 (`pubsub/topic.go`, `subscription.go`, `iterator.go`; deprecated for
v2, whose defaults were not read) and Python (`pubsub_v1/types.py`), read
2026-12-03.

| | Go | Python | here |
|---|---|---|---|
| batch count / bytes / delay | 100 / 1e6 / 10 ms | 100 / 1 MB / 10 ms | 100 / 1 MB / 10 ms |
| publish concurrency | 25 × GOMAXPROCS | (threads) | 10 requests |
| publisher buffer | 10 × 10 MB (deprecated), flow control off | flow control off | `Overflow` past 100 MB |
| ordering failure | key paused, `ResumePublish` | same | `Paused`, `Publisher.resume` |
| receive outstanding | 1,000 msgs, 1 GB | 1,000 msgs, 100 MiB | 1,000 msgs, 100 MiB |
| max lease | 60 min | 1 h | 3,600 s |
| lease period | 99th percentile of ack latency, 10–600 s (60 s min with exactly-once) | same | fixed `lease_deadline`, 60 s |
| exactly-once acks | `AckWithResult`; `TRANSIENT_` retried up to 600 s; `PERMANENT_FAILURE_INVALID_ACK_ID` → invalid | same idea | `ack` returns refused ids; the loop retries transient 3 times, reports the rest (`Ack_failed`) |
| transport | StreamingPull (gRPC) | StreamingPull | unary `pull` (REST) |

Not offered: publisher flow control that blocks (Go's `FlowControlBlock`),
compression, OpenTelemetry, schema-aware encoding, a dynamic lease period.

## Decisions

- **Retries.** pull, acknowledge, modifyAckDeadline, seek and publish are
  sent `~idempotent:true` (POSTs, otherwise not retried after a 5xx or a
  transport error): a lost pull answer leases messages that come back; ack
  and modack are idempotent; publishing twice duplicates a message, which
  the official clients accept too. create (`PUT`) and delete are retried by
  method.
- **Leases.** No receipt modack (one request per pull saved): the first
  extension is 5 s after receipt (the minimum ack deadline is 10 s), then
  every `lease_deadline − 5` s, messages waiting for a handler included;
  the lease loop wakes at least every second while it holds messages.
- **Acks** wait `ack_delay` (100 ms) for others, 1,000 ids a request; a
  message leaves flow control when its handler ends.
- **Empty pulls.** The server waits about 20 s (21 s measured with curl);
  a pull answering empty in under 1 s (an emulator, a fake) is followed by
  a sleep of 50 ms doubling to 1 s.
- **Pull errors.** 4xx other than 408 and 429 (and `Invalid_argument`,
  `Auth`) stop the loop (`wait` fails with it); others back off 0.1 s
  doubling to 10 s.
- **Stop** does not wait for a pull in flight (up to 20 s).
- **Pull timeout.** The loop's pulls take `pull_timeout` (90 s), not the
  client's timeout: a client made with a short one (the tests' 10 s) would
  otherwise time out every idle pull.
- **A failed extension** (the request, after the runner's retries) is
  tried again a second later, not a period later (the lease would have
  ended).
- `delivery_attempt`: `None` when the API gives 0 (no dead-letter policy).

## Live (2026-12-03), REST behaviour seen

- Empty pull with `returnImmediately` false: `{}` after 21.0 s (curl).
- `deliveryAttempt` only with a dead-letter policy: 1, then 2 after a nack
  (no IAM grant needed for that; nothing was forwarded).
- Exactly-once: acking an id already acked answers `{}`; a modack of it,
  or an ack of an id nacked since, answers 400 `INVALID_ARGUMENT` with
  `ErrorInfo` reason `EXACTLY_ONCE_ACKID_FAILURE`, domain
  `pubsub.googleapis.com`, metadata `{ACK_ID: "PERMANENT_FAILURE_INVALID_ACK_ID"}`
  (the body pinned in `Fake_pubsub.eo_failure`). A malformed id fails the
  whole request (400, no details), on any subscription; so does, without
  exactly-once, an id of another subscription.

`checks/services/pubsub/live_{lwt,eio}.exe`, run twice each (the second
time both at once, after the review fixes), 0 failures every time; the
second run's figures:

| step | Lwt | Eio |
|---|---|---|
| default project of the client (resolved, no request) | the check project | the check project |
| admin (topic, subscription options, lists, filter, snapshot, seeks) | 49.2 s | 48.7 s |
| 300 messages through the publisher (batches of 50) | 0.54 s | 0.25 s |
| received, plain subscription: distinct / deliveries, 3 pulls | 300 / 300 in 5.0 s | 300 / 300 in 5.5 s |
| received, exactly-once: distinct / deliveries, ack failures | 300 / 300 in 5.0 s, 0 | 300 / 300 in 6.0 s, 0 |
| ordering: 3 keys × 20, first deliveries in order, one handler per key | ok, 12.7 s | ok, 17.7 s |
| a handler failing once (5 messages): attempts 1 then 2 | ok, 5.5 s | ok, 5.0 s |
| a 25 s handler, deadline 10 s, `lease_deadline` 15: delivered once, 2 extensions, acked | ok, 39.5 s | ok, 40.5 s |
| exactly-once: an ack id nacked then acked → `Invalid_ack_id` | ok | ok |
| total | 214.5 s | 220.6 s |

The steps take longer than their work because a pull of an empty
subscription waits about 20 s. After seeking to the snapshot, one run
pulled the message again, the next pulled none within a pull's wait (not
asserted). Left `gcloud-ocaml-check-*` topics, subscriptions, snapshots
after both: 0 (listed again with curl afterwards; the Lwt run's own listing
saw the Eio run's topics, not yet deleted).

Push subscriptions were created offline only (no real endpoint).

## Async live (2026-12-04)

`checks/services/pubsub/live_async.exe` (the scenario's functor with
`Gcloud_pubsub_async`, scopes the identity, the topics through the pipe):
0 failures, 191.8 s. The same steps as above: 300 / 300 distinct
deliveries on each subscription (0 duplicates, 4 pulls each), ordering
keys in order with one handler per key, attempts 1 then 2 after a
failure, the 25 s handler extended twice and acked once, the stale ack id
refused as `Invalid_ack_id`. Left `gcloud-ocaml-check-*` topics,
subscriptions, snapshots: 0.

## Offline

- `virtual_lwt` and `virtual_eio`: `Gcloud_pubsub.Make` over a fake runner
  (`Harness`) whose requests go to `Fake_pubsub` (an in-memory Pub/Sub:
  leases, redelivery, ordering, exactly-once refusals, dead-letter
  attempts, snapshots, seeks, pages, faults), on a virtual clock (Lwt: a
  list of sleeps, the earliest woken when nothing else runs; Eio:
  `Eio_mock.Backend.run_full`, whose clock advances when all fibers wait;
  its trace of each step goes to stderr, discarded by the test's action).
  About 0.2 s each, identical output: thresholds (count, bytes, delay),
  requests in flight, ordering keys (one batch in flight per key, order),
  pause and resume, an unordered failure, flush, close, overflow; the
  subscriber's concurrency, lease extension (45 s handler: 3 extensions),
  nack and redelivery (attempts), failure without nack (redelivered after
  the deadline), graceful stop (running handlers finish, waiting messages
  nacked), flow control, ordering, an ended lease with exactly-once (the
  late ack refused), pull failures and backoff, a missing subscription.
- `test_ps_{lwt,eio,async}`: the instances over HTTP (Fake_api with
  Fake_pubsub), real time: the publish body as sent
  (`{"messages":[{"attributes":{"k":"v"},"data":"AP8=","orderingKey":"o"}]}`),
  streams, publisher, subscriber, exactly-once refusals parsed, errors.
  Async runs.
- `test_batching`: `Gcloud_pubsub.Batching` alone (no runner, no time):
  thresholds, the request limit, pause and resume, overflow.
- Also in virtual time: transient exactly-once refusals (`TRANSIENT_...`,
  a fake knob; never seen live) retried until acked; a lease extension
  failing once, tried again after 1 s, the message not redelivered.
- Not offline: retries of the runners themselves (the fake runner has
  none).

## Not run live

Pause and resume of an ordering key, `Overflow`, push configuration,
`Lease_ended`, transient ack refusals, a failing lease extension, the loop
stopped by a fatal pull error, the `subscriptions` stream, the emulator
(all offline only). The guide's examples were compiled (a scratch
directory, deleted), not run.

## js_of_ocaml

A scratch executable (deleted) linking `gcloud-services-lwt.pubsub` and
`.secretmanager` with `openapi-lwt-js` built and ran under node: `Batching`,
CRC32C, and a publisher whose batch is sent after its timer and fails with
a transport error (fetch to a closed port). Not run against the service.
Eio and Async do not apply.

## Emulator

`PUBSUB_EMULATOR_HOST` read as the official clients do (no scheme). The
`gcloud` CLI's `pubsub-emulator` component is not installed here (checked
with `gcloud components list`), so nothing was run against it. Its page
(docs.cloud.google.com/pubsub/docs/emulator, read 2026-12-03) never says
whether it serves REST: its samples are gRPC (Java) or set an `http://`
endpoint (Rust). It lists as unsupported: `UpdateTopic`, `UpdateSnapshot`,
IAM, configurable retention, subscription expiry, protobuf schemas, seek
to a timestamp on ordered subscriptions; exactly-once is not mentioned.

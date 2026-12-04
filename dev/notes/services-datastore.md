# Datastore service layer (2026-12-04)

PLAN Phase 4, done: `gcloud-services.datastore` (`Gcloud_datastore`,
`services/datastore/`), a functor over the runner with Lwt, Eio and Async
instances (`gcloud-services-{lwt,eio,async}.datastore`), for Firestore in
Datastore mode over `gcloud-api-datastore.v1`. The interface
(`gcloud_datastore.mli`) is the reference; the guide is
`doc/services/datastore.md`. This note keeps the decisions, what the live
check found, and the sources.

## What the generated layer gives, and what it lacks

`Gcloud_datastore_v1.Projects`: `lookup`, `run_query`,
`run_aggregation_query`, `begin_transaction`, `commit`, `rollback`,
`allocate_ids`, `reserve_ids`; all `POST /v1/projects/{projectId}:method`,
the database id in the body. Keys travel in bodies, never in URLs: none
of Firestore's path problems. No server stream. The codecs were checked
on the wire shapes the layer sends and reads (`test_ds_pure`, "wire
shapes", and live): bytes in base64 decoded, int64 as strings, doubles
through `Gcloud_runtime.double` (`"NaN"`, `"Infinity"`), unspecified enums
and default `excludeFromIndexes` omitted, `nullValue: null`.

**The one gap: the routing header.** A request to a named database must
carry `x-goog-request-params: project_id=P&database_id=D`; without it
Datastore answers `400 INVALID_ARGUMENT` "Missing routing header. Please
fill in the request header with format
x-goog-request-params:project_id=...&database_id=...", over REST too
(found on the first live run). The Discovery document has no routing
annotations (they are `google.api.routing` options of
`google/datastore/v1/datastore.proto`), so the generated operations do
not send it. The layer adds it to every request (`routing_header`,
exported for the generated layer, with `Gcloud_runtime.with_headers`);
the fake refuses a request to a named database without it (the
scenarios fail at their first write when the layer does not send it:
checked by disabling it). **Upstream** (gcloud-gen or openapi-gen, not
patched here): generate the header for operations whose proto has
routing parameters, from googleapis' protos or a per-API annotation
(Datastore: `project_id` and `database_id` from the body; Firestore's
REST paths carry the database already). No `gen/` or `api/` change was
needed.

## Decisions

- **Keys**: the `Value` reference's rules, the entities page's for kinds
  (no kind starting with `__`); checked when built (`Invalid_argument`,
  long names cut to 40 bytes in messages). A database id as Firestore's
  (4 to 63 of `a-z0-9-`); `"(default)"` read as `""`. Keys in answers
  carry the project, the database and the namespace (live); a missing
  project or database is filled from the request's partition.
- **Indexing**: `unindexed : string list` per entity; for an array the
  flag is set on each element (the reference: an `arrayValue` must not
  set it). Reading an array of indexed and unindexed elements is an
  error (python-datastore raises too); an empty array carries no flag, so
  it reads back indexed (the normal form the pure test checks). `meaning`
  is dropped. Long indexed strings are left to the server, whose message
  names the property (live: "The value of property "long" is longer
  than 1500 bytes.").
- **Lookup**: by 1,000 keys (limits page; live, 1,002 keys in two
  requests, 1.1 to 1.6 s), a key asked twice read once, answers matched
  by database, namespace and path (their order is undefined), `deferred`
  keys asked again at most 128 rounds (python-datastore `client.py:54`
  `_MAX_LOOPS`), then an error.
- **Commits**: `commit ?atomic`, default `true`: `TRANSACTIONAL` with a
  single-use read-write transaction, all or nothing (live: the first
  mutation not written when the second fails); `~atomic:false`:
  `NON_TRANSACTIONAL`, as python-datastore without a transaction
  (`batch.py:302`): earlier mutations applied (live), an entity at most
  once (live: `INVALID_ARGUMENT` otherwise; atomic, twice is applied in
  order). Conditions: `Version` (`baseVersion`) or `Update_time`; `Skip`
  (the server's default) or `Fail`, which is `400 FAILED_PRECONDITION`
  (live; not `ABORTED`, so a transaction does not retry it). A stale
  delete is skipped with `conflict_detected` (live). Transform results:
  `Maximum` gives the value kept, `Append_missing` null, `Server_time`
  milliseconds (live).
- **Property names**: masks and transforms take Firestore's field paths
  (live: mask `a.b` is the embedded one, `` `a.b` `` the property named
  so, `a\.b` refused): `property_path`. Queries take flat names, never
  quoted (live, last run: a filter on `dotted.name` finds the top-level
  property `dotted.name`, on `` `dotted.name` `` nothing): the interface
  first said paths everywhere; corrected in the interface, the guide and
  the fake. Checked live for filters only; orders, projections and
  distinct on are taken to name properties the same way.
- **Queries**: a batch at a time; while `NOT_FINISHED`, from the end
  cursor, offset less `skippedResults`, limit less the results given
  (python-datastore `query.py:769-782, 831-848`), with a progress check
  (no result, none skipped, the same cursor: an error, not a loop).
  `run_query` (all, in memory), `fold_query` and the instances' streams
  (a batch held), `run_query_batch`/`next_query` for the batches.
  Cursors are opaque bytes, `cursor_to_string` in base64url.
- **GQL**: `run_gql` with named and positional bindings; the batches after
  the first run the query Datastore parsed (the answer's `query`, seen
  live), an error if it has none.
- **Transactions**: the loop shared with Firestore
  (`gcloud-services.runner`, `Transaction`): rollback after any failure or
  cancellation (under `on_failure`), retry on `ABORTED` only, the next
  naming the previous (`previousTransaction`). Defaults Firestore's (5
  attempts, 1 s ×2 up to 30 s), not Go datastore's (3, 20 ms ×1.3,
  `transaction.go:43-47, 74`): the live contention case needed 3 attempts
  for two transactions, and one API family should behave alike. Reads in
  a transaction see its snapshot, not its mutations (the transactions
  page; live: a read after an upsert of 1 gave the value before, 9): allowed and
  documented, unlike Firestore's layer, which refuses a read after a
  write. Incomplete keys refused in `Tx` (their ids would be lost).
  Every transaction ends with a commit, even without mutations,
  read-only ones included (review 4, 1): Google's clients do the same
  (google-cloud-go `datastore/transaction.go:432-456`, `Commit` always
  sent by `RunInTransaction`; python-datastore `transaction.py:308-345`,
  committed once begun), and a read-write transaction left open holds
  its read locks in a PESSIMISTIC database until it expires (live: a
  plain write of the entity it read waits, then fails; see "Live").
  Rolled back instead: rejected, a rollback is not idempotent and would
  differ from the clients. A handle used after its body has returned or
  failed raises `Invalid_argument`; the protected rollback is one attempt
  of at most 10 s (no retries). `run_gql` binds values by default
  (`allow_literals` false, the API's default).
- **Retries** per `datastore_grpc_service_config.json`: `lookup`,
  `runQuery`, `runAggregationQuery`, `reserveIds` idempotent
  (`UNAVAILABLE`, `DEADLINE_EXCEEDED`); `beginTransaction`, `commit`,
  `rollback`, `allocateIds` have no policy: retried after 429 only.
- **Sharing with Firestore**: only the runner signature with
  `default_project`/`on_failure` and the transaction loop
  (`gcloud-services.runner`, Firestore moved onto it, its outputs
  unchanged). Values, keys, filters and queries differ and are not
  shared.

## Tests

- `test/services/datastore`: `Fake_datastore`, an in-memory Datastore
  (history on a logical clock; lookups with deferred keys on demand;
  commits atomic or not with the statuses seen live; conditions, masks,
  transforms; ids; queries with Datastore's order of types and keys, the
  implicit order on inequality properties, unindexed and missing
  properties invisible, arrays matched by element, batches of 3 with
  offsets skipped a batch at a time; GQL by registered strings;
  aggregations; transactions optimistic or pessimistic; the routing
  header required; faults), the scenarios on the three runners (148
  lines of output, the same but the cancellation), and the pure test
  (fixed LCG seed: 500 random entities and 300 keys through JSON, 300
  property paths parsed back, 200 cursors; key rules; mutations and
  queries as sent; the paging rule; decoders).
- Each test 10 times: no failure; peak RSS 7.5 MiB (pure), 22 MiB (Lwt),
  24 MiB (Eio), 41 MiB (Async).

What the fake does not model: lock waits (an outside write to an entity
a pessimistic transaction read is `ABORTED` at once, not after a wait);
composite indexes (every query is answered); projections of array
properties (one result per element); cursors are
positions in the current results, not values; GQL parsing; eventual
consistency; the limits (sizes, 500 transforms, disjunctions); the age
limit of past reads; batch sizes by bytes or time; real version numbers.

## Live

`checks/services/datastore` (opt-in), with Lwt and Eio, each on a named
Datastore-mode database `gcloud-ocaml-check-<hex>` it creates (Firestore
Admin API, europe-west1, no delete protection) and deletes, kinds
`gcloud-ocaml-check-ds-<runner>-<hex>*` in the default namespace and
`gcloud-ocaml-check-ns`. A new database is free tier, `PESSIMISTIC`.
Results (runs of 2026-12-04, Europe to europe-west1):

- Contention: two concurrent transfers both committed, 3 attempts in
  all, 1.4 to 1.6 s (three runs, Lwt and Eio); a write right after a failed or cancelled
  transaction 0.1 s.
- Composite indexes needed (`FAILED_PRECONDITION`, "no matching index
  found. recommended index is: ..."): a projection of two properties, an
  equality with an order on another property.
- Key order: by ancestor path first (children of `parent` after `e9`),
  ids before names.
- Aggregations: a `Sum` of strings is 0.
- 1,000 entities of 1 KiB: written in 2 non-transactional commits of 500
  (1.3 to 1.8 s); a query of all in batches of 300, 300, 300 and 100
  (1.6 to 2.1 s, peak RSS up by 2 MiB); limit 700: 300, 300, 100; offset 600 and
  limit 100: one batch; `fold_query` 1.6 to 2.0 s; count 1,000.
- Operations counted by each run of the check: 83 to 87 requests, 3,880
  to 3,885 entity reads, 1,040 writes, 1,022 deletes.

Async (later the same day): `checks/services/datastore/live_async.exe`,
the functor with `Gcloud_datastore_async` (results through the pipe), on
its own database, deleted at the end (then 404 `NOT_FOUND`): 0 failures.
Two concurrent transfers: 3 attempts in all, 1.4 s; a transaction left
open after a read, then an outside write: 409 `ABORTED` after 19.8 s.
Async cannot cancel: `cancel_in_transaction` makes the function fail
(`Exit`), the transaction is rolled back and a write right after takes
0.1 s. 1,000 entities: batches 300, 300, 300, 100 in 0.4 s (peak RSS up
by 5 MiB), `fold_query` 0.5 s, count 1,000; kinds left: none.

## Sources

Research of 2026-12-04: googleapis
`0e66c11` (`datastore_grpc_service_config.json:30-50`, `query.proto`,
`datastore.proto` routing options), google-cloud-python `63a1cfc`
(python-datastore `client.py`, `query.py`, `batch.py`), google-cloud-go
`bbffc9a` (`datastore/transaction.go`), the Datastore reference (`Value`,
`Key`, `PartitionId`, `Mutation`), the entities, queries, transactions
and limits pages (updated 2026-12-03).

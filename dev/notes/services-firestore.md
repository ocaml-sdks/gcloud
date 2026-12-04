# Firestore service layer (2026-12-04)

PLAN Phase 4, `services/firestore/` (guide: `doc/services/firestore.md`;
the interface, `gcloud_firestore.mli`, is the reference). Native mode
only; Datastore mode: see the end. Run unless it says otherwise.

## Shape

- `Gcloud_firestore`, without I/O: references (`database`, abstract
  `collection` and `doc` as lists of ids, checked when built), `value`
  (with `Vector`), `Field_path` (backticks), `document`, `Decode`
  (applicative, errors naming the path), `Write` (create, set with or
  without merge, update with `Delete` and transforms, delete;
  preconditions), `Filter`, `Query` (orders completed for document
  cursors, `limit_to_last` flipped), `aggregation`, errors, `RUNNER`
  (`Gcloud_runtime.RUNNER` with `default_project` and `on_failure`), `S`,
  `Make`. The instances `Gcloud_firestore_{lwt,eio,async}` add a
  `documents` stream (listDocuments).
- `get` is a `batchGet` of one document: a missing document is a
  `missing` element, a missing database an error (`GET` answers 404 for
  both). `exists` is a `get` with an empty mask.
- Every operation with a document path in its URL (list, runQuery,
  runAggregationQuery, listCollectionIds) gets its path from the layer:
  the database's documents as the generated code writes them, then the
  path, every byte but unreserved ones and `/` percent-encoded, then the
  method unencoded. Live (2026-12-04, curl backend): Firestore reads a
  `+` in a path as a space (`GET .../pl+us`: 404 for `pl us`; a runQuery
  under it: silently empty) and a final `:verb` as a method
  (`GET .../x:commit`: 200 `{}`); `%2B` and `%3A` are read as `+` and
  `:`. Commit, batchGet, beginTransaction, rollback and batchWrite name
  only the database in their URL and are the generated operations
  unchanged.
- Server streams (`batchGet`, `runQuery`, `runAggregationQuery`) are read
  as a `Jsont.json list` and each element checked for an `error` member
  before it is decoded: the generated list codec would read a mid-stream
  `{"error": ...}` as an empty response (every member optional). The
  answers are matched to the documents asked by path (not by name: a
  name may come back written otherwise), and a document without an
  answer is an error, not `None`.
- `fold_query` pages by cursor (`start_after_document` of the page's
  last document, the offset dropped after the first page, the query's
  limit counted down); with `select`, the orders' fields are added to the
  projection for the cursors and taken away from the documents given to
  `f`. `limit_to_last` is refused there (`Invalid_argument`).
- Timestamps are truncated to the microsecond when written (Firestore
  "rounds down" finer ones: the Value reference), so a value written and
  read back is equal.

## Decisions and alternatives

- **Transactions retry on `ABORTED` from any part** (the function, a
  read, the commit), at most 5 attempts in all, the next naming the
  latest transaction (`retry_transaction`), after a random delay in (0,
  d], d from 1 s doubling to 30 s at most; always rolled back after a
  failure. Sources (pinned copies in the session's scratch directory,
  research of 2026-12-04): Go `firestore/transaction.go:60`
  (`DefaultTransactionMaxAttempts = 5`), `:142-153` (`isAborted`: only
  `codes.Aborted`), `:252` (rollback, then retry only if aborted),
  `:261-274` (`RetryTransaction: t.id`, the latest), gax-go
  `call_option.go:169-207` (initial 1 s, max 30 s, multiplier 2, "a random
  value between 1ns and the current retry limit"). Rejected: Node's set
  of retried codes (`transaction.ts:981-1005`: also `UNAVAILABLE`,
  `INTERNAL`, `DEADLINE_EXCEEDED`...), which retries a commit whose
  outcome is unknown; python's retry of the commit only
  (`transaction.py:308-335`), which misses an `ABORTED` read (pessimistic
  lock contention); python's reuse of the first id (`transaction.py:280-
  285`) rather than the latest: the latest is what Go does and what the
  field documents ("An optional transaction to retry"). Assumed, not
  documented: that naming the latest keeps the queue position as well as
  the first would.
- **Per-operation retries** (`firestore_grpc_service_config.json` at
  googleapis `0e66c11`, lines 3-171): reads, `beginTransaction`,
  `rollback` and `listCollectionIds` are sent `~idempotent:true` (the
  runners then retry 5xx and transport errors, the config's
  `UNAVAILABLE`, `INTERNAL`, `DEADLINE_EXCEEDED`); `commit` and
  `batchWrite` are not idempotent (429 only). Rejected: the config's
  retry of `Commit` on `UNAVAILABLE`, which can apply a non-idempotent
  write (an increment) twice; and of `BatchWrite` on `ABORTED`, as
  `batch_write` answers a status per write and the caller decides. The
  runners' own attempt count and backoff are used, not the config's (5,
  0.1 s, ×1.3).
- **Cancellation**: `RUNNER.on_failure f cleanup` (Lwt: `Lwt.catch`,
  the cleanup under `Lwt.no_cancel`; Eio: the cleanup under
  `Eio.Cancel.protect`; Async: no cancellation). The rollback is one
  attempt with a 10 s timeout, without retries (review 4, 7: with the
  client's retries, 429s and their Retry-After could hold a cancelled
  fibre for minutes), so a protected cleanup is bounded. Alternative
  rejected: `Fun.protect`-like finalisers (no I/O in them with Lwt).
- **Handles** (review 4, 6): a `transaction` is usable while its body
  runs, from any fibre; once the body has returned or failed, before
  the commit or rollback is sent, any use raises `Invalid_argument`
  (before: a write made then was dropped silently). A transaction begun
  in a body is another, independent one (not nested): documented, not
  refused (detecting it would need fibre-local state in three runners).
- **Order completion** (review 4, 2): as the StructuredQuery reference
  says for Standard edition, also with explicit orders: the orders
  given, the fields of inequality filters not among them by path, then
  `__name__`, all in the last order's direction. `fold_query` sends the
  completed orders from its first page on, so that its pages, the
  document cursors and `limit_to_last` agree with Firestore's order.
- **Streams** (review 4, 4): an element of a stream's array with an
  `error` member ends it with that error, in `run_stream` (even one not
  read strictly) and in the generated operations (`Gcloud_runtime.stream`,
  the generator's codec for the annotations' streaming methods).
- **Project ids** (review 4, 3) checked as Resource Manager documents
  them (lowercase letters, digits, hyphens not at either end), possibly
  after `domain:`, without the length and first-letter rules (older ids,
  project numbers), and encoded in hand-built paths as the generated
  operations encode them.
- **Reads after writes in a transaction** raise `Invalid_argument`:
  writes are buffered until the commit, and a read after one would not
  see it (Firestore's rule for its clients too).
- **No Listen**, and no polling instead (a bidirectional gRPC stream;
  PLAN 6).
- **Values**: `Map` as an association list (order of the document's
  fields: sorted when read), `Vector` read back from Firestore's map
  `{__type__: "__vector__", value: [doubles]}` (a map of exactly that
  shape: a user map of that shape is read as a vector). Integers are
  `int64`; `Decode.int` checks the range.
- **Database ids** checked as the management page documents them (4-63
  of `[a-z0-9-]`, a letter first, not a hyphen last, or `(default)`);
  not the "not UUID-like" rule (the server refuses those).

## The generated layer: changes made for this layer

Committed before the layer (branch `firestore`):

- **Doubles** (`Gcloud_runtime.double`, 35 files of 10 APIs
  regenerated): openapi-gen's `Jsont.number` writes NaN and the
  infinities as `null`, which Firestore stores as a null; proto3 JSON
  has them as the strings `"NaN"`, `"Infinity"`, `"-Infinity"`
  (protobuf.dev, JSON mapping). The codec reads numbers, those strings
  and `null`. For openapi-gen upstream: its `Prim Float` codec has the
  same loss for any OpenAPI document; a profile hook was enough here
  (`profile_google.ml`).
- **Server streams** (`gen/src/discovery.ml`, `main.ml`, annotation
  files' `streaming` section): a method listed there returns a list of
  its response type; Firestore's four (`batchGet`, `executePipeline`,
  `runAggregationQuery`, `runQuery`). Discovery does not mark them; the
  study found 31 server-streaming methods in 10 APIs, the other 27 not
  annotated yet. Before: `runQuery` was typed as one `RunQueryResponse`,
  and its array body failed to decode.
- **Errors in an array** (`Gcloud_runtime.of_runner_error`,
  `decode_error_body`): a stream's error comes as `[{"error": ...}]`
  (HTTP 400, live); it was `Other (Unexpected "Expected failure object
  but found array")`, it is `Api`.
- For upstream (openapi-gen), not done: the generated Firestore
  operations build paths with `path_reserved`, which keeps `+` and `:`;
  ids with them are misread by Firestore (above). A per-API path
  encoding (all but unreserved and `/`) in the generator would fix the
  generated layer; the service layer does it itself.

## Offline tests

`test/services/firestore`: `test_fs_pure` (no I/O: values through the
API's JSON and back, 2,000 random values from an LCG with seed 12345,
depth 3; field paths printed and parsed back, 2,000 random ones; ids
against the rules written again in the test, 5,000 random strings;
names; writes and queries as sent; decoders' errors) and the scenarios
against `fake_firestore.ml` with Lwt (curl), Eio and Async, the same
output but the cancellation line.

The fake: documents with their history (reads at a time), commits
(preconditions, masks, the six transforms with their results, atomic:
all or none), batchWrite (a status per write; a document twice
refused), runQuery (field, unary and composite filters with Firestore's
type order and number equality, orders completed as the Standard
edition does, cursors with `before`, offset, limit, projections,
collection groups under a parent), runAggregationQuery (count with
`up_to`, sum, avg; with a sum or avg, the documents having the fields
only, as Firestore: live), listDocuments (with `showMissing`: the absent
documents having a document below them, by name only) and
listCollectionIds in pages, deletes (of a missing document: done, but
`NOT_FOUND` with `Exists true`; the result without an update time, as
the API's `WriteResult`), transactions (optimistic: `ABORTED` at commit after a write to what was
read; pessimistic: an outside write to a document read is `ABORTED` at
once, where Firestore waits about 20 s first; read-only at a time),
errors in Firestore's shapes (stream errors in an array), and faults: an
answer replaced (503, 429), a request applied then answered 503, an
error after a stream's first element. Paths are read as Firestore reads
them (`+` a space, a final `:verb` a method), so the scenarios'
`pl+us` and `x:commit` ids fail without the layer's encoding.

Not modelled by the fake: `in`/`not_in` limits, index
requirements, the 20 s lock wait, transaction expiry, `executePipeline`,
`!=` excluding nulls.

Cancellation: Lwt (`Lwt.cancel` of the transaction's promise while it
waits on a task) and Eio (`Fiber.first`): the fake's log shows `begin`
then `rollback` for the cancelled transaction; both bounded (5 s).

## Live (2026-12-04)

`checks/services/firestore/live_{lwt,eio}.exe` in the check project,
OCaml 5.4, curl backend for Lwt. Collections
`gcloud-ocaml-check-fs-RUNNER-RANDOM-*`, deleted at the end; then the
database's top-level collections listed: none of them left.

- Eio: its own database `gcloud-ocaml-check-<hex>` created (europe-west1,
  Native, Standard; the operation answered done at once; free tier:
  false, a free-tier database existing then; concurrency `PESSIMISTIC`),
  the checks, the database deleted (then `get`: `NOT_FOUND`). 0 failures.
- Lwt: first on the probe database (given by
  `GCLOUD_CHECK_FIRESTORE_DATABASE`, kept by the check and deleted with
  `gcloud` afterwards): two runs, which found the two facts below (an
  order by `__name__` descending needs an index; a count with a sum
  counts the documents having the field), and the check was corrected;
  then on its own database (created with the free tier: the probe
  database was gone), 0 failures, the database deleted (`NOT_FOUND`).
  The deletion's operation took minutes to be done (not timed); the
  database was gone from `gcloud firestore databases list` before.

What they showed (both runners):

- Values: 16 kinds read back equal (NaN, ±infinity, `Int64.min_int` and
  `max_int`, 256 bytes, a reference, a geo point, nested maps with a key
  `odd key.\``, a vector); the timestamp's nanoseconds truncated to
  microseconds.
- Ids `pl+us`, `x:commit`, `sp ace`, `(par)`, `a=b&c`, `%41`, `été`,
  `q?x#y`, `x:runQuery`: get, a query of a subcollection under each, its
  collection ids, and the instance's stream of the collection.
- Writes: `ALREADY_EXISTS`, `NOT_FOUND`, a stale update time
  `FAILED_PRECONDITION`; nested update with `Delete` and a quoted name; a
  transform-only update (`updateMask` empty) keeps the other fields, its
  results `[5, timestamp]`; increment by a double (int 5 → 5.5), maximum,
  array union then remove; merge `All` and `Fields`; `exists` with an
  empty mask; `get` with a mask; `get_all` with a missing and a repeated
  document; a read at an earlier time.
- Queries on single fields (no index created): comparisons, `in`,
  `not_in`, `array_contains`, `or` on one field, offset, `limit_to_last`
  with `start_at`/`end_before`, `start_after_document` with an inequality
  and no order (orders completed: right), `select []` (names only),
  `select`, `fold_query` with `select` by 2. Needing an index
  (`FAILED_PRECONDITION`, "The query requires an index. You can create it
  here: <link>"): an equality on one field with an order by another, and
  an order by `__name__` descending. A collection group query without
  filter: served.
- Aggregations: count, sum and avg of a field; **with a sum or avg in
  the call, the count is of the documents having the field** (6 users, 5
  with an age: count 5), so the guide says to count alone; avg of an
  absent field `null`; `count ~up_to:3`.
- Commit atomic (an update of a missing document: nothing written);
  batch_write: `409 ALREADY_EXISTS`, ok, `404 NOT_FOUND`.
- Transactions: optimistic with a write in between: 2 attempts, the
  second reading the new value; pessimistic; read-only at a time (a
  query and an aggregation in it); a failure of the function: rolled
  back, a write to the document read right after takes 0.2 s (not the
  20 s of a held lock); a cancelled transaction (Lwt: `Lwt.Canceled`;
  Eio: the fiber cancelled by `Fiber.first`): the write right after,
  0.1 to 0.2 s.
- 1,000 documents of 1 KiB written with two `batch_write` of 500 (1.3 to
  2.0 s); `run_query` of all: 0.5 to 2.0 s, peak RSS up by 4 to 5 MiB;
  `fold_query` by 100: 0.8 to 2.9 s; by 500: 0.4 to 1.8 s; `count`
  1,000. Three runs (Lwt on the probe database, Lwt and Eio on their
  own), from one machine in Europe to europe-west1: the spread is the
  network's and the server's more than the runners'. The memory is a
  ratio (about 4 to 5 KiB per KiB of document held), not a ceiling.

Async (later the same day): `checks/services/firestore/live_async.exe`,
the functor with `Gcloud_firestore_async` (the stream a pipe), on its own
database (created at once, free tier true, `PESSIMISTIC`; deleted, then
`NOT_FOUND`): 0 failures, the same results. Async cannot cancel, so its
`cancel_in_transaction` makes the function fail after its read (as the
offline Async test does): rolled back, the write right after 0.1 s.
1,000 documents: written in 0.6 s, `run_query` 0.2 s (peak RSS up by 4.4
MiB), `fold_query` by 100 0.4 s, by 500 0.3 s.

Earlier probe (raw requests, the same day): pessimistic contention, an
outside write waited 19.6 s, then `409 ABORTED` "Too much contention on
these documents"; optimistic: the outside write went through and the
transaction's commit was `409 ABORTED`; a rollback of a committed
transaction answers 200; `runQuery` with no result answers
`[{"readTime": ...}]`.

## Costs and quotas

No charge for creating or deleting a named database ("There's no
additional cost to you for creating or deleting the named databases":
pricing page; "Deleting a database does not incur charges for delete
operations": management page). The free tier goes to one database per
project (the first created without one existing: quotas page; the
pricing page says named databases get none, which the probe database's
`freeTier: true` contradicts). A check run: about 1,100 writes, 1,100
deletes and 3,000 document reads (most of them the 1,000-document
measurements), within the free daily quota (50,000 reads, 20,000 writes,
20,000 deletes) where it applies, a few US cents where it does not.
Limits: 100 databases per project; a deleted database's id is not
reusable for about 5 minutes (the checks use random ids).

## Datastore mode

Firestore databases in Datastore mode answer the Datastore API only;
this layer refuses nothing up front: the requests fail (not checked
live). For them, the Datastore layer (`services-datastore.md`), which
shares this layer's runner signature and transaction loop.

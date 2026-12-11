# BigQuery Storage's Read API

The reader of the Storage Read API (`gcloud-bigquery-storage`,
`Gcloud_bigquery_storage`) and its messages
(`gcloud-proto-bigquery-storage`): the packaging, the Avro decoder and
why it is avro-simple, the retries and the defaults with their sources,
the memory bound, how it was tested, and what BigQuery did live.

## Packages

- `gcloud-proto-bigquery-storage`: the whole package
  `google.cloud.bigquery.storage.v1` (the Read and the Write APIs'
  messages, with `google/rpc/status.proto`, which they import), generated
  by ocaml-protoc-plugin through `gen/gen-proto.sh`, which regenerates
  every gRPC API (Pub/Sub's and BigQuery Storage's) in one run; and the
  typed descriptors `Rpc.Big_query_read` (`create_read_session`,
  `read_rows`, `split_read_stream`) and `Rpc.Big_query_write`. OCaml
  4.14. The generated code is committed: CI needs no protoc. The Write
  API's messages come with the package at no cost (one `.proto`
  package), so that a layer over it, or a direct call, needs no other
  package.
- `gcloud-bigquery-storage` (`Gcloud_bigquery_storage`, in
  `grpc/bigquery_storage/`): the reader, a functor over a runner and
  gcloud-grpc's client, and the Avro rows' decoder (`Avro_rows`,
  `Gcloud_bigquery_storage.Avro`); it depends on
  `gcloud-proto-bigquery-storage`, `avro-simple`, `zarith` and `jsont`.
  Instances in `gcloud-bigquery-storage-lwt`, `-eio`, `-async`
  (`Gcloud_bigquery_storage_lwt`, ...). OCaml 4.14 for the core and Lwt,
  5.1 for Eio and Async. Packages of their own, not libraries of
  `gcloud-services-grpc` as Pub/Sub's subscriber is: the reader brings
  dependencies of its own (avro-simple, and through it decompress,
  yojson, uuidm, bigstringaf; zarith and GMP), which Pub/Sub's users
  would otherwise install (`pubsub-subscriber.md` has the rule).
- `gcloud-services` (`Gcloud_bigquery`) gains `Schema.of_avro`,
  `Value.of_string` and `Row.of_list`, without a new dependency: its opam
  file is unchanged. The decoder needs avro-simple (and zarith for the
  decimals), which stays out of the REST layer; the rows it gives are
  the REST layer's (`Row.t`, `Value.t`), so that code reading a query's
  rows reads the Storage API's unchanged.

## Avro, by avro-simple

BigQuery sends a stream's rows as blocks of Avro records, concatenated
without a container header, uncompressed (no Avro codec), and the
row's Avro schema once, as JSON, in the session. Arrow is the other
format; there is no Arrow library for OCaml (`grpc.md`, section 4), so
Arrow blocks are handed out raw (`` `Arrow ``, with
`session.arrow_schema`) and Avro is the default.

[avro-simple](https://github.com/tmcgilchrist/avro-simple) (pure OCaml,
BSD-3; dependencies yojson, decompress, bigstringaf, uuidm, zarith)
decodes records into a generic value from a `Schema.t`. Its release
needs OCaml 5; the fork `ocaml-sdks/avro-simple` (commit
`4190c9afd98e1f4f0a5be58e6ba0b946bc815717`, `vendor/AVRO_SIMPLE_VERSION`)
builds it on 4.14 (a `[@warning "-69"]` moved from a record field to its
type; nothing else needs OCaml 5). `dev/avro-simple-pin.sh [REV]`
records the commit and runs `dev/openapi-gen-pin.sh`, which writes the
`pin-depends` of the packages that depend on avro-simple directly
(`gcloud-bigquery-storage`), as `dev/ocaml-h2-pin.sh` does for h2; CI pins
it. Locally: a checkout at `vendor/avro-simple` (git-ignored), or the
package pinned in the switch.

Its gaps, for untrusted input (the blocks come from the network), at the
pinned commit:

- `Decoder` allocates `Array.init` and `List.init` of a block count read
  from the input, unchecked (`src/decoder.ml:55,59,71,79`): a few bytes
  can ask for an array of 2^62 items.
- `Input.read_bytes` and `read_string` raise `Invalid_argument` on a
  negative length (`src/input.ml:72-74,79-81`: only the upper bound is
  checked); a union or enum index out of range raises `Invalid_argument`
  (`src/decoder.ml:118-119,124`).
- After a negative block count, Avro's encoding has the block's size in
  bytes; the decoder does not read it (`src/decoder.ml:54-56,70-72`), so
  that such blocks decode wrong.
- `Schema_json` does not register named records (`src/schema_json.ml:98-127`),
  while a name is looked up there (`:213`): a schema that refers to a
  record by its name fails to parse, as BigQuery's do when two columns
  have the same RANGE type (the second names the first's record,
  `google.sqlType.RANGE_DATE`).

So the schema is compiled by our own code (from `Jsont`'s JSON) into
avro-simple's `Schema.t`, and each block is checked against the schema
before avro-simple reads it (`avro_rows.ml`): every length within the
bytes left, integers of at most 10 bytes, union indexes, array block
counts at most the bytes left (an item takes a byte at least), decimals
of at most 64 bytes, negative block counts refused (BigQuery does not
send them), the exact row count. A malformed block is an `Error`, never
an exception nor an allocation larger than the block. These gaps are to
be reported upstream. avro-simple's `Input.of_string` copies the block
once (`Bytes.of_string`).

The types, as BigQuery sends them (the session's Avro schema) and as
they are decoded, every one checked live against `tabledata.list`:

| BigQuery | Avro | `Value.t` |
|---|---|---|
| BOOL | `boolean` | `Bool` |
| INT64 | `long` | `Int64` |
| FLOAT64 | `double` | `Float` |
| NUMERIC | `bytes`, `decimal` (38, 9) | `Numeric` (decimal text, the fraction's trailing zeros trimmed, as `tabledata.list`) |
| BIGNUMERIC | `bytes`, `decimal` (77, 38) | `Numeric` |
| STRING | `string` | `String` |
| BYTES | `bytes` | `Bytes` |
| TIMESTAMP | `long`, `timestamp-micros` | `Timestamp` |
| DATE | `int`, `date` | `Date` |
| TIME | `long`, `time-micros` | `Time` |
| DATETIME | `string`, logical type `datetime` (`2024-01-02T03:04:05.123456`) | `Datetime` |
| GEOGRAPHY | `string`, `sqlType` `GEOGRAPHY` (WKT) | `Geography` |
| JSON | `string`, `sqlType` `JSON` | `Json` |
| INTERVAL | record `google.sqlType.INTERVAL` (`months: int`, `days: int`, `microseconds: long`) | `Interval` |
| RANGE<T> | record of `sqlType` `RANGE` (`start`, `end`, nullable), named `google.sqlType.RANGE_T`, later columns referring to it by name | `Range` (`Null` for an unbounded end) |
| STRUCT | record | `Struct` |
| ARRAY | array (a REPEATED column) | `Array` |
| NULLABLE | union `[null, T]` | `Null` or T's |

INTERVAL as a record is not in Google's documented Avro mapping; it is
what BigQuery sent. The schema comes from the Avro schema
(`Schema.of_avro`): `required` for a column neither nullable nor an
array, the description from Avro's `doc`, the name from `displayName`
when there is one (the session asks for it,
`enable_display_name_attribute`: column names that are not valid Avro
names).

## Retries

A `ReadRows` call is resumed at the offset of the rows received (the
sum of the responses' `row_count`), so that no row is lost or delivered
twice. The statuses, and where each comes from:

| Status | Retried | Source |
|---|---|---|
| `UNAVAILABLE` (a lost connection and GOAWAY included, as this client reports them) | yes | the service config |
| `UNKNOWN` | yes | Python's client (`_STREAM_RESUMPTION_EXCEPTIONS`) |
| `INTERNAL` of origin `Response` (a stream reset or ended without a status, as this client reports a broken stream), or whose message has `RST_STREAM`, `Rst Stream`, ` Rst `, `Received unexpected EOS`, `Connection closed with unknown cause`, `HTTP/2 error code: INTERNAL_ERROR` | yes | Java's client (`Errors.isRetryableInternalStatus`), Python's (`_STREAM_RESUMPTION_INTERNAL_ERROR_MESSAGES`) |
| `RESOURCE_EXHAUSTED` with a `RetryInfo` detail | yes, after its delay (at most the backoff's maximum) | Java's and Python's clients |
| any other (`NOT_FOUND`, `PERMISSION_DENIED`, `INVALID_ARGUMENT`, `FAILED_PRECONDITION`, `RESOURCE_EXHAUSTED` without `RetryInfo`, `DEADLINE_EXCEEDED`, `ABORTED`, `CANCELLED`, another `INTERNAL`...) | no: the read fails with `Gcloud_runtime.Error` | |

An expired session (sessions last 6 hours at least, `expire_time`): its
streams fail with the server's status, not retried; a new session is
needed. `CreateReadSession` and `SplitReadStream` are sent again after
`UNAVAILABLE` and `DEADLINE_EXCEEDED`, 5 attempts (the service config's
codes), with the same backoff.

## Defaults

- `max_receive`, 128 MiB: the Read API's documented limit on the
  serialized rows of a `ReadRowsResponse` (128 MB). Real blocks are far
  smaller (300 rows of a 22-column table: one block of 85 KB).
- `max_queued`, 1 byte: one message queued per call beyond the block
  held.
- Backoff 0.1 s, × 1.3, at most 60 s, ± 20 % jitter: the service's gRPC
  service config (`bigquerystorage_grpc_service_config.json` in
  googleapis).
- `retry_for`, 600 s: a stream fails after 600 s of failures with no row
  received in between.
- `CreateReadSession` and `SplitReadStream` time out after 600 s (the
  service config).

## Memory

Per stream: at most one block held for the consumer, `max_queued` (one
message) in its call's queue, one partial message (at most
`max_receive`), and the channel's HTTP/2 window of a call (4 MiB by
default). A reader of n streams holds about n × (2 blocks + the window),
whatever the size of the table; `fold_rows` decodes one block at a time
(plus avro-simple's copy of it).

## Leaving early

A fold runs its reader and closes it when it ends, also when its
function raises; with Lwt when its promise is cancelled, with Eio when
its fibre is (the fold runs its reader in a switch of its own). Closing
cancels the calls (RST_STREAM CANCEL). Async has no cancellation:
`Gcloud_bigquery_storage_async.rows` gives a pipe of rows and how the read
ended; closing the pipe stops the read.

## Tests

- `test/grpc/bigquery_storage/fake_bigquery_storage.ml`: the Read API
  over `gcloud-grpc.fake`, with scripted failures.
- `test_bigquery_storage.ml`: the functor over Vrun (a deterministic
  runner and a virtual clock) against it: the session's request and its
  routing header, rows across blocks, the resumption with the exact
  sequence of rows after `UNAVAILABLE`, `UNKNOWN`, `INTERNAL`
  (RST_STREAM, EOS), `RESOURCE_EXHAUSTED` with `RetryInfo`, GOAWAY, a
  lost connection, RST_STREAM `INTERNAL_ERROR` and `NO_ERROR`; exact
  offsets; the statuses not retried; the backoff's timing; `RetryInfo`'s
  delay; `retry_for`; several streams; the back-pressure bound; leaving
  early; an expired session; `SplitReadStream`; malformed responses.
- `test_avro_rows.ml`: every type by a hand-written encoder, decimals,
  display names, refused schemas, malformed rows, BigQuery's own rows
  (the fixture in `avro/`), 3,000 random mutations.
- `runners/test_bqs_{lwt,eio,async}.ml`: each runner over localhost TLS.
- `checks/grpc/bigquery/`: live, `live_lwt.exe`, `live_eio.exe`,
  `live_async.exe` (`scenarios.ml`): every type compared with
  `tabledata.list` with one stream and with several; selected fields and
  a row restriction; the public table
  `bigquery-public-data.samples.shakespeare` in several blocks; a stream
  split; a fold left early; a missing table (`NOT_FOUND`). The dataset,
  `gcloud_ocaml_check_bqs_*` in `GCLOUD_CHECK_PROJECT`, is deleted at
  the end; `GCLOUD_CHECK_SWEEP=1` deletes those left over.

## Live findings

Runs of the live check (`checks/grpc/bigquery`), each of the three
runners, about 11 s each:

- The table of every type (300 rows: NULLs, extremes, NaN and
  infinities, nested and repeated columns, negative and fractional
  intervals): every row equal to `tabledata.list`'s, and the session's
  schema equal to `tables.get`'s (names and types).
- Its 300 rows came as one block of 85 KB, in one stream, also when 3 to
  4 streams were asked (`preferred_min_stream_count` is a preference):
  BigQuery gave one stream to `samples.shakespeare` (164,656 rows, two
  columns: 41 blocks, the largest 34.5 KB) and to
  `usa_names.usa_1910_current` (6.3 million rows) as well, and 4 to
  `samples.natality` (137.8 million rows), whose first blocks came from
  the four in parallel.
- INTERVAL came as the record `google.sqlType.INTERVAL` (`months`,
  `days`, `microseconds`), not as a string with `sqlType` as the
  documented mapping suggests; DATETIME as a string with `logicalType`
  `datetime`; RANGE columns of the same type as references to the first
  one's named record.
- A session expires 6 h (21,600 s) after its creation.
- `SplitReadStream` at 0.5 on the never-read stream of `shakespeare` gave
  a primary stream with every row and an empty remainder: the split is
  the server's choice.
- A missing table: `NOT_FOUND` from `CreateReadSession` (`Not found:
  Table PROJECT:dataset.table`).
- No retry happened in the runs: resumption is tested offline only.
- The soak check (`checks/grpc/soak`, `grpc.md`): two streams of
  `samples.natality` read slowly (a block every 20 s) for 75 minutes, with
  each runner: no status to retry came, the streams outlived their token
  by 871 s, and the connection's `max_age` GOAWAY came only when the
  check ended the streams (age 4,460 s). The rows read again at the end
  were equal to the slow read's.

## Open questions

- avro-simple: its gaps reported upstream, the fork's 4.14 change
  proposed, then a release instead of the pin.
- Arrow: blocks are handed out raw; decoding them needs an Arrow IPC
  reader (`grpc.md`, section 4).
- LZ4: the Read API can compress responses (LZ4); it is not asked for,
  and a compressed response fails the read.
- The Write API: its messages and descriptors are packaged; no layer.

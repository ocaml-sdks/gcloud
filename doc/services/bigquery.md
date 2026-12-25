# BigQuery

`gcloud-services.bigquery` (`Gcloud_bigquery`): queries with typed rows and
parameters, datasets and tables, streaming inserts and load jobs, jobs, over
BigQuery's REST API (`gcloud-api-bigquery.v2`). A reader of the Storage
Read API over gRPC, for a table's rows in parallel streams, is in
`gcloud-bigquery-storage` ([below](#the-storage-read-api)). Written once as
a functor (`Gcloud_bigquery.Make`), with an instance per runner:
`Gcloud_bigquery_lwt` (`gcloud-services-lwt.bigquery`),
`Gcloud_bigquery_eio` (`gcloud-services-eio.bigquery`),
`Gcloud_bigquery_async` (`gcloud-services-async.bigquery`).

## What it offers

- **A handle**: `v ?project ?location client`. The project (billed for
  queries) defaults to the client's (`Gcloud_lwt.Client.project`: its
  `~project`, else the credentials' project, else their quota project);
  every operation also takes `~project`.
- **Queries**: `query` runs `jobs.query`, then, if the job is not done
  within `timeout` (10 s, waited on the server), polls
  `jobs.getQueryResults` (again a server-side wait) until it is, within a
  `deadline` (3600 s, then `Operation_timeout`), passing the job's location
  along. GoogleSQL by default (`useLegacySql = false`). Options:
  `~params` (named or positional), `~default_dataset` (`ds` or
  `project.ds`), `~maximum_bytes_billed`, `~labels`, `~use_query_cache`,
  `~location`, `~page_size`, and `~request` to set any other member of the
  generated `Query_request.t`. The result: the first page (`schema`,
  `rows`, `total_rows`), the job, bytes processed and billed, cache hit,
  DML rows affected, statement type, warnings. `next_page`, `fold_rows`,
  `all_rows` (in memory) and the instances' `rows` (an `Lwt_seq.t`, a
  `Seq.t`, an Async pipe of results) read the following pages.
- **`dry_run`**: the bytes a query would process and its result's schema.
- **Values and rows**: `Value.t` has a case for every type (`Null`,
  `Bool`, `Int64`, `Float`, `Numeric` (and BIGNUMERIC) as decimal text,
  `String`, `Bytes`, `Timestamp` (`Ptime.t`), `Date`, `Time`, `Datetime`,
  `Geography` (WKT), `Json` (text), `Interval`, `Range`, `Array`,
  `Struct`). Rows are decoded against the result's schema; requests ask
  for timestamps in int64 microseconds (`formatOptions.useInt64Timestamp`),
  and the other two forms are read too. `Row` decoders read rows into
  OCaml values by column name or position, with messages naming the path
  (`column "a.b[2]": expected STRING, got INT64 42`).
- **Parameters**: `Param.t` is a type and a value (a NULL or an empty array
  needs its type): `Param.int64`, `string`, `timestamp`, ..., `null ty`,
  `array ty l`, `struct_ l`, `range ty start end_`, or `Param.v ty value`.
- **Datasets and tables**: `create_dataset`, `get_dataset` (`None` if
  absent), `list_datasets`, `delete_dataset ?delete_contents`;
  `create_table ~schema` (`Schema.t` is a list of `Type.field`, built with
  `Type.field`; `~raw` for partitioning, clustering...), `get_table`,
  `list_tables`, `delete_table`, `list_rows` (`tabledata.list`, the same
  pages as a query's).
- **Loading**: `insert_all` (streaming inserts; the rows refused are
  returned, with their errors; retried only if every row has an insert
  id); `load` from `gs://` URIs, a string or a stream (the media upload of
  `jobs.insert`: multipart, resumable beyond 8 MiB), waited for. Its job
  id is a new random one per call unless `~job_id` is given: a retry that
  finds it taken (409) reads back the job of the call's first attempt; a
  `~job_id` given that is taken fails with the 409.
- **Jobs**: `get_job`, `wait_job` (polls `jobs.get`, backoff, deadline),
  `cancel_job`. Extract and copy jobs are started with the generated
  `Gcloud_bigquery_v2.Jobs.insert` and waited for with `wait_job`.
- **Errors**: `Gcloud_runtime.Error` for API errors (a query refused by
  `jobs.query`, e.g. a syntax error or `bytesBilledLimitExceeded`, is a
  400), `Gcloud_bigquery.Job_failed` (the job's `errorResult` and `errors`)
  for a job that fails after it started, `Operation_timeout` after a
  deadline. `is_not_found`.

## Examples

Lwt (httpc, or a backend that the program links, e.g. `openapi-lwt-cohttp`):

<!-- example: bigquery.ml lwt -->
```ocaml
let ( let* ) = Lwt.bind

module Bq = Gcloud_bigquery_lwt
module Row = Gcloud_bigquery.Row
module Param = Gcloud_bigquery.Param

let word = Row.(both (col "word" string) (col "n" int))

let main () =
  let* client = Gcloud_lwt.Client.default () in
  let bq = Bq.v client in
  let* r =
    Bq.query bq ~maximum_bytes_billed:100_000_000L ~page_size:100
      ~params:(`Named [ ("corpus", Param.string "hamlet") ])
      "SELECT word, word_count AS n FROM \
       `bigquery-public-data.samples.shakespeare` WHERE corpus = @corpus \
       ORDER BY n DESC LIMIT 1000"
  in
  Lwt_seq.iter
    (fun row ->
      let w, n = Row.decode_exn word row in
      Printf.printf "%s %d\n" w n)
    (Bq.rows bq r.page)

let () = Lwt_main.run (main ())
```

Eio (direct style; failures raise):

<!-- example: bigquery.ml eio -->
```ocaml
let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
      ~clock:(Eio.Stdenv.clock env) ()
  in
  let bq = Gcloud_bigquery_eio.v (Gcloud_eio.Client.default conn) in
  let schema =
    Gcloud_bigquery.Type.
      [ field ~required:true "id" Int64; field "name" String ]
  in
  let _ = Gcloud_bigquery_eio.create_dataset bq "my_dataset" in
  let _ =
    Gcloud_bigquery_eio.create_table bq ~dataset:"my_dataset" ~schema "t"
  in
  let job =
    Gcloud_bigquery_eio.load bq ~format:Ndjson ~dataset:"my_dataset" "t"
      (String "{\"id\": 1, \"name\": \"a\"}\n{\"id\": 2}\n")
  in
  ignore job;
  let r =
    Gcloud_bigquery_eio.query bq ~maximum_bytes_billed:20_000_000L
      "SELECT COUNT(*) AS n FROM my_dataset.t"
  in
  Seq.iter
    (fun row -> Format.printf "%a@." Gcloud_bigquery.Row.pp row)
    (Gcloud_bigquery_eio.rows bq r.page)
```

Async:

<!-- example: bigquery.ml async -->
```ocaml
let main () =
  let open Async_kernel in
  Deferred.bind (Gcloud_async.Client.default ()) ~f:(fun client ->
      let bq = Gcloud_bigquery_async.v client in
      Deferred.map
        (Gcloud_bigquery_async.dry_run bq "SELECT * FROM my_dataset.t")
        ~f:(fun e -> Printf.printf "%Ld bytes\n" e.bytes_processed))
```

## The generated API with the same client

Everything else is `Gcloud_bigquery_v2` with the same client: routines,
models, row access policies, IAM, table patches, extract and copy jobs:

<!-- example: bigquery.ml generated -->
```ocaml
let* job =
  Gcloud_lwt.run client
    (Gcloud_bigquery_v2.Jobs.insert ~project_id:"p"
       ~body:(Gcloud_bigquery_v2.Job.make ~configuration:extract ())
       ())
in
let* _ = Bq.wait_job bq (Bq.job_ref job) in
```

`Gcloud_bigquery.Schema.of_raw`/`to_raw`, `Param.to_raw`, `Row.of_raw`
and `Value.of_json` convert between this layer's types and the generated
ones; `Bq.Runner` is what the instance was made from.

## The Storage Read API

`gcloud-bigquery-storage` (`Gcloud_bigquery_storage`): a reader of
the BigQuery Storage Read API, written once as a functor
(`Gcloud_bigquery_storage.Make`) with an instance per runner:
`Gcloud_bigquery_storage_lwt` (`gcloud-bigquery-storage-lwt`),
`Gcloud_bigquery_storage_eio` (`gcloud-bigquery-storage-eio`),
`Gcloud_bigquery_storage_async` (`gcloud-bigquery-storage-async`). It
takes a gRPC channel to `bigquerystorage.googleapis.com`
([gRPC](../grpc.md)) and gives the same `Gcloud_bigquery.Row.t`s as
`tabledata.list` and queries. It reads a table (or the columns and rows
selected) from BigQuery's storage, in parallel streams of Avro blocks,
where the REST layer reads JSON pages one request at a time: it is the
way for many rows, as Google's clients read large results (not measured
here).

- **Sessions**: `create_session ch ~project ~dataset table`
  (`CreateReadSession`) splits the table into streams (`max_streams`, the
  server's choice by default; `min_streams`). `~selected_fields`: the
  columns (a STRUCT's field as `s.x`); `~row_restriction`: a SQL
  predicate on the rows; `~snapshot_time`, `~sample_percentage`;
  `~billing_project`: the project billed, whose quota is used, `project`
  by default (give yours to read another project's table, a public one
  for instance). The session has its streams, its schema
  (`Gcloud_bigquery.Schema.t`, from the Avro schema:
  `Gcloud_bigquery.Schema.of_avro`), its expiry and the estimated rows
  and bytes. Sent again after `UNAVAILABLE` and `DEADLINE_EXCEEDED` (the
  service's configuration: those codes, a 600 s timeout), 5 attempts.
- **Reading**: `fold_rows` (each row decoded), `fold_blocks` (each block:
  its stream, its offset, its rows' count, its Avro data, the server's
  progress and throttling), or `Reader.create` and `Reader.next`, the
  blocks one by one. A reader reads its streams (all the session's by
  default, or `~streams`) at once, a `ReadRows` call each, and hands out
  the blocks as they come: the rows of a stream in order, those of
  different streams interleaved. `Gcloud_bigquery_storage.Avro` decodes a
  block. `split_stream` (`SplitReadStream`) splits a stream in two: a
  session whose `streams` are the two names
  (`{ session with streams = [ a; b ] }`) reads them.
- **Rows**: the values `tabledata.list` gives for the same rows, every
  type included (compared row by row, live: NULLs, extremes, NaN and
  infinities, nested and repeated columns, INTERVAL, RANGE, JSON,
  GEOGRAPHY). In the schema, from Avro's, a column is `required` when it
  is neither nullable nor repeated, and its description is Avro's `doc`.
  Rows are checked against the schema before they are decoded: a
  malformed block fails the read (`Gcloud_runtime.Error`), never with an
  exception of the decoder or an allocation larger than the block.
- **Back-pressure**: each stream holds at most one block not taken; its
  call then keeps one message in its queue (`settings.max_queued`), a
  partial one and the channel's HTTP/2 window of a call (4 MiB), and the
  server waits. A reader of n streams holds about n × (2 blocks + the
  window), whatever the size of the table; `fold_rows` decodes one block
  at a time. A block is at most `max_receive` bytes (128 MiB, the API's
  documented limit on a response; BigQuery's are much smaller: 85 KB for
  300 rows of 22 columns). A reader taking blocks slowly, its queues
  full, does not notice that the connection died until it takes the
  blocks already received (no PING is sent meanwhile); the channel's
  `window` (`Gcloud_grpc.Client.config`) bounds them.
- **Memory of a slow reader**: the window fills when blocks are taken
  slowly, whatever `settings.max_queued` is: each stream open holds up
  to the channel's `window` (4 MiB with
  `Gcloud_grpc.Client.default_config`; the reader takes the channel's
  configuration as it is). A process reading two streams from a local
  server, a block of 70 KB a second each, had 10.8 MiB in use in
  malloc's heap with 4 MiB windows, 4.5 MiB with 1 MiB windows. The
  window belongs to the channel. A program that reads slowly can give
  the reader a channel created with a smaller window, e.g.
  `~config:{ Gcloud_grpc.Client.default_config with window = 1 lsl 20 }`
  for 1 MiB. Reading BigQuery's tables went at the same speed with
  either window ([gRPC: Memory](../grpc.md#memory)).
- **Resuming**: a stream's call that fails with a status that may pass is
  started again at the offset of the rows received (counted by the
  responses' `row_count`): no row is lost or delivered twice. After a
  delay of 0.1 s, × 1.3, at most 60 s, ± 20 % (the service's
  configuration). Retried: `UNAVAILABLE` (a lost connection and GOAWAY
  included), `UNKNOWN`, `INTERNAL` when the stream was broken off (reset,
  ended without a status, or a server's message naming such a cause, as
  Google's clients list them), `RESOURCE_EXHAUSTED` with a `RetryInfo`
  (after its delay, at most 60 s). Any other status fails the read with
  `Gcloud_runtime.Error` (`NOT_FOUND`, `PERMISSION_DENIED`,
  `INVALID_ARGUMENT`, `FAILED_PRECONDITION`, `RESOURCE_EXHAUSTED` without
  `RetryInfo`, `DEADLINE_EXCEEDED`...), and so does a stream that has
  failed for `retry_for` (600 s) with no row in between.
  `Gcloud_bigquery_storage.retryable` is the rule; `~on_event` reports each
  retry (`Retry`) and each stream's end (`Stream_done`); `Reader.stats`
  counts calls, responses, rows, bytes, retries.
- **Expiry**: a session lasts 6 hours or more (`session.expire_time`);
  then its streams fail with the server's status, not retried, and a new
  session is needed. `Reader.offset` gives where a stream is, to go on
  with another reader of the same session (`Reader.create ~offsets`)
  while it lasts.
- **Leaving early**: a fold whose function raises closes its reader, and
  its calls are cancelled (RST_STREAM CANCEL); so does the cancellation
  of the fold, with Lwt of its promise, with Eio of its fibre (a fold runs
  its reader in a switch of its own; a reader made with
  `Reader.create ~sw` ends with that switch). With Async,
  `Gcloud_bigquery_storage_async.rows` gives the rows in a pipe and how the
  read ended: closing the pipe stops the read. `Reader.close` closes a
  reader.
- **Cost**: the Storage Read API's pricing, by the bytes read
  (`session.estimated_bytes_scanned` estimates them), not a query's;
  `billing_project` pays, also for a public table.

Lwt, a public table (the billing project pays for the bytes read):

<!-- example: bigquery_storage.ml storage-lwt -->
```ocaml
let ( let* ) = Lwt.bind

module Bqs = Gcloud_bigquery_storage_lwt
module Row = Gcloud_bigquery.Row

let word = Row.(both (col "word" string) (col "word_count" int))

(* The words of a public table used more than 500 times, two columns
   read in parallel streams; [project] is billed for the bytes read. *)
let main ~project =
  let* ch =
    Gcloud_grpc_lwt.default_channel "bigquerystorage.googleapis.com"
  in
  let* session =
    Bqs.create_session ch ~billing_project:project
      ~selected_fields:[ "word"; "word_count" ]
      ~row_restriction:"word_count > 500" ~max_streams:4
      ~project:"bigquery-public-data" ~dataset:"samples" "shakespeare"
  in
  let* n =
    Bqs.fold_rows ch session
      (fun n row ->
        let w, c = Row.decode_exn word row in
        let* () = Lwt_io.printlf "%s %d" w c in
        Lwt.return (n + 1))
      0
  in
  let* () = Lwt_io.printlf "%d rows" n in
  Gcloud_grpc_lwt.Channel.shutdown ch
```

The blocks, the retries and the streams' ends as they come:

<!-- example: bigquery_storage.ml storage-blocks -->
```ocaml
(* The rows of each block, counted as they come; the retries and the
   streams' ends reported. *)
let count_rows ch session =
  let on_event = function
    | Gcloud_bigquery_storage.Retry { stream; status; offset; delay } ->
        Format.eprintf "stream %d: %a, again from row %d in %.1f s@." stream
          Gcloud_grpc.Status.pp status offset delay
    | Gcloud_bigquery_storage.Stream_done { stream; rows } ->
        Format.eprintf "stream %d: %d rows@." stream rows
  in
  Bqs.fold_blocks ~on_event ch session
    (fun n (b : Gcloud_bigquery_storage.block) ->
      Lwt.return (n + b.row_count))
    0
```

Eio, a fold left as soon as it has what it wants:

<!-- example: bigquery_storage.ml storage-eio -->
```ocaml
module Bqs = Gcloud_bigquery_storage_eio

exception Found of Gcloud_bigquery.Row.t

(* The first row whose [name] is [name]: the fold is left as soon as it
   is found, and its calls are cancelled. *)
let find ~net ~clock ~project name =
  Eio.Switch.run @@ fun sw ->
  let ch =
    Gcloud_grpc_eio.default_channel ~sw ~net ~clock
      "bigquerystorage.googleapis.com"
  in
  let session = Bqs.create_session ch ~project ~dataset:"my_dataset" "t" in
  let found =
    match
      Bqs.fold_rows ch session
        (fun () row ->
          match Gcloud_bigquery.Row.get row "name" with
          | Some (Gcloud_bigquery.Value.String n) when n = name ->
              raise (Found row)
          | _ -> ())
        ()
    with
    | () -> None
    | exception Found row -> Some row
  in
  Gcloud_grpc_eio.Channel.shutdown ch;
  found
```

Async, the first rows, then the read stopped:

<!-- example: bigquery_storage.ml storage-async -->
```ocaml
open Async

(* The first 100 rows of a table; the read stops when the pipe is
   closed. *)
let first_rows ~project =
  Gcloud_grpc_async.default_channel "bigquerystorage.googleapis.com"
  >>= fun ch ->
  Gcloud_bigquery_storage_async.create_session ch ~project
    ~dataset:"my_dataset" "t"
  >>= fun session ->
  let rows, ended = Gcloud_bigquery_storage_async.rows ch session in
  Pipe.read_exactly rows ~num_values:100 >>= fun first ->
  Pipe.close_read rows;
  ended >>= fun _ ->
  Gcloud_grpc_async.Channel.shutdown ch >>| fun () ->
  match first with
  | `Eof -> []
  | `Fewer q | `Exactly q -> Core.Queue.to_list q
```

`Arrow` sessions (`~format:Arrow`) give their blocks as serialized Arrow
record batches (`` `Arrow ``, with `session.arrow_schema`), not decoded.
The packages `gcloud-bigquery-storage` and `-lwt` need OCaml 4.14 or
later, `-eio` and `-async` 5.1; `gcloud-bigquery-storage` decodes Avro with
[avro-simple](https://github.com/tmcgilchrist/avro-simple), from a fork
that builds on OCaml 4.14 ([ocaml-sdks/avro-simple](https://github.com/ocaml-sdks/avro-simple),
pinned by the opam files). The REST layer depends on none of them.

## Limits

- **Large results over REST** come page by page as JSON through
  `jobs.getQueryResults` or `tabledata.list`, one page at a time; the
  Storage Read API's reader ([above](#the-storage-read-api)) reads a
  table in parallel streams. Use an export job to Cloud Storage for big
  extracts. Loading is by `insertAll` or load jobs, not the Storage Write
  API (no exactly-once streams; its messages are in
  `gcloud-proto-bigquery-storage`, without a layer).
- The default TIMESTAMP form of results (seconds as a FLOAT64's text) loses
  digits (`9999-12-31 23:59:59.999999` comes as `2.534023008E11`, the year
  10000): this layer asks for int64 microseconds. A `~request` that clears
  `formatOptions` gets the default form, which then fails on such values.
- Streaming inserts are billed by the byte (not in the free tier) and may
  answer 404 for a while after a table is created; rows streamed recently
  are in the streaming buffer (`tabledata.list`'s `totalRows` does not
  count them yet).
- `insert_all` without insert ids is not retried after a failure that may
  have been performed (a duplicate would be inserted).
- `list_rows ~selected_fields`: top-level columns, returned in the
  table's order whatever the order given.
- js_of_ocaml: the pure part (values, rows, parameters, schemas) gives the
  same results under node as natively (checked); the
  operations work wherever `Gcloud_lwt` does (with `openapi-lwt-js`); not
  run live in JavaScript.

### The Storage Read API's limits

- Only Avro is decoded: Arrow blocks are handed out as they come (there
  is no Arrow library for OCaml to read them with).
- The API's LZ4 compression of responses is not asked for, and a
  compressed response fails the read. BigQuery's Avro rows come
  uncompressed (no Avro codec).
- No layer over the Storage Write API: its messages and methods are in
  `gcloud-proto-bigquery-storage` (`Rpc.Big_query_write`), to call with
  the gRPC runners ([gRPC](../grpc.md)).
- The server may close a stream that is not read for an hour (Google's
  documentation): a block left untaken that long holds its stream back.
- The retries and the resumption were seen offline only, against a fake
  of the API (every status above, GOAWAY, lost connections, resets):
  reading for 75 minutes, across the expiry of the token the streams
  were opened with, Google sent nothing to retry.
- avro-simple is pinned to a fork, not a release.

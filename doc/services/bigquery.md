# BigQuery

`gcloud-services.bigquery` (`Gcloud_bigquery`): queries with typed rows and
parameters, datasets and tables, streaming inserts and load jobs, jobs, over
BigQuery's REST API (`gcloud-api-bigquery.v2`). Written once as a functor
(`Gcloud_bigquery.Make`), with an instance per runner: `Gcloud_bigquery_lwt`
(`gcloud-services-lwt.bigquery`), `Gcloud_bigquery_eio`
(`gcloud-services-eio.bigquery`), `Gcloud_bigquery_async`
(`gcloud-services-async.bigquery`).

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

Lwt (link a backend, e.g. `openapi-lwt-curl`):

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
  let conn =
    Gcloud_eio.make ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env) ()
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

## Limits

- **REST only.** The BigQuery Storage Read and Write APIs are gRPC only
  and not here (the gRPC packages, [gRPC](../grpc.md), do not include
  their messages). Large results are read page by page as JSON through
  `jobs.getQueryResults` or `tabledata.list`, one page at a time, where
  the Storage Read API streams them in parallel as Arrow or Avro (the
  official clients use it for large results; not measured here). Use
  an export job to Cloud Storage for big extracts. Loading is by
  `insertAll` or load jobs, not the Storage Write API (no exactly-once
  streams).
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

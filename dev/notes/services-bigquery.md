# BigQuery service layer (2026-12-03)

PLAN Phase 4, `services/bigquery/` (guide: `doc/services/bigquery.md`).
Run unless it says otherwise: offline tests (`test/services/bigquery`,
Lwt, Eio, Async: identical output), live checks
(`checks/services/bigquery`, Lwt and Eio, 0 failures each, last runs
2026-12-03) in project `<test-project>` with user
credentials.

## Shape

- `Gcloud_bigquery`: `Type`, `Schema`, `Value`, `Row` (values and
  decoders), `Param`, job references, `Job_failed`, pages and results,
  insert rows; `RUNNER`, `S`, `Make`. Instances
  `Gcloud_bigquery_{lwt,eio,async}` (`Runner`, `rows`: `Lwt_seq.t`,
  `Seq.t`, pipe of results, as the runners' `items`).
- **Runner signature**: `Gcloud_runtime.RUNNER` (the runners' new
  `Runner`), plus `Media : Gcloud_media.S` on the same `io` and `client`
  (the runners' `Media`, unchanged) and `project_id` (the credentials'
  `Auth.project_id`, else `Auth.quota_project`, else
  `GOOGLE_CLOUD_PROJECT` for static credentials), built by each instance
  from the runners' public modules.
- **Runtime changes** (own commits, additive): `Gcloud_{lwt,eio,async}.Runner`,
  text identical to the Storage branch's (then formatted by `dune fmt`), and
  `{!Error}` qualified in `RUNNER`'s doc as on `main`. `git diff main --
  runtime/`: empty once both are in.
- **Job failure.** A job that fails after it started raises
  `Gcloud_bigquery.Job_failed { job; error; errors }` with BigQuery's own
  `ErrorProto`s (`reason`, `location`, `message`, `debugInfo`), not a
  `Gcloud_runtime.error`: that type is shared, and `Operation_failed`'s
  `api_error` has no place for `debugInfo` nor an HTTP status for most
  reasons. CONVENTIONS asks for recognisers rather than new error types;
  this is the exception it allows for an outcome with its own data
  (`job_failure` is the recogniser). Refusals before a job starts are
  `Gcloud_runtime.Error`; deadlines reuse `Operation_timeout`.

## Compared with the official clients

From the Go (`cloud.google.com/go/bigquery`: `Query`, `QueryConfig`,
`RowIterator`, `Job.Wait`, `Inserter`, `Loader`) and Python
(`google-cloud-bigquery`: `query`, `query_and_wait`, `QueryJobConfig`,
`*QueryParameter`, `insert_rows_json`, `load_table_from_file`) APIs as I
know them; their sources were not re-read for this note.

| | Go | Python | here |
|---|---|---|---|
| query, wait, rows | `Query.Read` (jobs.query, then getQueryResults) | `query_and_wait` | `query` (same path) |
| parameters | Go values, `QueryParameterValue` for explicit types | `Scalar/Array/Struct/RangeQueryParameter` with type names | `Param` (type + value) |
| row values | `[]Value`, structs by field tags, `civil` types | `Row` by index or name, Python types | `Value.t`, `Row` decoders |
| typed rows | reflection | none | `Row.(let+ ... and+ ...)` |
| dry run | `QueryConfig.DryRun` | `QueryJobConfig(dry_run=True)` | `dry_run` |
| cap | `MaxBytesBilled` | `maximum_bytes_billed` | `~maximum_bytes_billed` |
| big results | Storage Read API | Storage Read API (`to_dataframe`) | JSON pages only |
| inserts | `Inserter.Put` (insert ids from struct or random) | `insert_rows_json(row_ids=...)` | `insert_all` (ids are the caller's) |
| load | `Loader` from GCS or a reader | `load_table_from_file/uri/json` | `load` (URIs, string, stream) |
| job ids for retries | client-chosen | client-chosen | client-chosen (`load`), `requestId` (`query`) |

Not here: sessions, scripts' child jobs, table/dataset patches, IAM,
routines, models, the Storage APIs, `jobCreationMode` (through `~request`).

## Decisions

- **Timestamps**: requests set `formatOptions.useInt64Timestamp` (as the
  Python client does): the default form is a FLOAT64's text, which loses
  digits (live: `9999-12-31 23:59:59.999999` is `2.534023008E11`). The
  decoder also reads that form exactly from its digits (no float) and
  ISO 8601 (`timestampOutputFormat`), checked live on every literal.
- **INTERVAL**: three signed parts, the time part as `seconds : int64` and
  `nanoseconds`: the largest interval (87,840,000 hours) overflows int64
  nanoseconds, and BigQuery keeps nanoseconds (live:
  `INTERVAL '0:0:0.123456789'` reads back as `0:0:0.123456789`).
- **NUMERIC, BIGNUMERIC, JSON, GEOGRAPHY**: text (no decimal or JSON
  library imposed; a JSON value may hold integers beyond 2^53).
- **Parameters**: NULL is a `parameterValue` without `value` (`{}`),
  accepted for scalars and structs (live). DATETIME is sent with a space,
  TIMESTAMP as `YYYY-MM-DD HH:MM:SS.ffffff+00:00`, FLOAT64 with 17 digits.
- **Retries**: `jobs.query` carries a `requestId` (a UUID: at most 36
  characters, checked live with a longer one: 400) and is retried as
  idempotent; polls are reads; `load` chooses its job id, retries, and on
  409 reads the job back; `insert_all` is retried only if every row has an
  insert id; dataset and table creation are not retried (POST).
- **Polling**: getQueryResults waits on the server (`timeoutMs`); when it
  answers in under a second (a fake, an overloaded server) the loop backs
  off (0.5 s, x1.5, at most 5 s). When getQueryResults answers an API
  error, `jobs.get` tells a failed job (`Job_failed`) from another error.
  The statistics getQueryResults lacks (bytes billed, statement type,
  warnings) come from one `jobs.get` at the end of the slow path.
- **Dataset ids** take no hyphen: the check's are `gcloud_ocaml_check_*`.

## Live checks (`checks/services/bigquery`)

Both runners, 0 failures. The last Lwt run, condensed by hand (the full
output has one line per value; project and ids replaced):

```
  schema: b BOOL, b_null BOOL, i INT64, ..., r_dt RANGE<DATETIME>, arr ARRAY<INT64>, ...
    b          true            f_nan      NaN               ts_max     9999-12-31T23:59:59.999999Z
    b_null     NULL            f_inf      Infinity          d          2024-02-29
    i_min      -9223372036854775808                         t          03:04:05.123456
    i_max      9223372036854775807                          dt         2024-01-02T03:04:05.123456
    f_tenth    0.10000000000000001                          g          "POINT(1.5 2.5)"
    n          -123.456        bn  1.23456789012345678901234567890123456789
    s          "h\195\169llo \"q\" \n"                      byt        b"\000\255\016"
    j          "{\"a\":[1,2,{\"b\":null}],\"big\":12345678901234567890}"
    iv 1-2 3 4:5:6.789   iv_neg 0-0 -5 0:0:0   iv_negym -1-6 0 -0:0:1.5   iv_max 10000-0 3660000 87840000:0:0
    r_date [2024-01-01, UNBOUNDED)   r_ts [2024-01-01T00:00:00.000000Z, 2024-02-01T00:00:00.000000Z)
    arr [1, 2, 3]   arr_empty []   st {x: 1, y: "a"}   arr_st [{x: 1, ys: [1.5, 2.5]}]
    st_nullx {x: NULL}   st_null NULL   st_nested {b: {c: 1}}
  ok: every literal decoded as expected            (int64 timestamps)
  ok: every literal decoded as expected            (default form, ts_max left out)
  ok: every literal decoded as expected            (ISO 8601)
  ok: 26 named parameters round-tripped            (every type, NULLs, arrays, structs, ranges)
  ok: positional parameters
  dry run: 1332943 bytes
  25 rows over pages of 10 (public shakespeare, maximum_bytes_billed 50 MB)
  cap of 1000 bytes: HTTP 400 ... (bytesBilledLimitExceeded)
  slow job polled to completion (jobComplete false, getQueryResults)
  BigQuery job PROJECT:US.job_... failed: late failure 122571449 (invalidQuery, at query)
  a query failing at once: HTTP 400
  cancelled: ... Job execution was cancelled: User requested cancellation (stopped)
  insertAll: row 1 refused (invalid: Cannot convert value to integer), the others inserted
  load job (NDJSON string, multipart upload): 5 rows
  query back: 8 rows; tabledata.list in pages of 3: 8 rows (totalRows 5: streaming buffer)
  selected fields [name; id]: columns come in the table's order
datasets gcloud_ocaml_check_* left: 0
```

The literals were also saved as fixtures (`test/services/bigquery/fixtures`,
project and job ids replaced) and are decoded offline.

Cost: 5 queries of stored data billed the 10 MiB minimum each (52,428,800
bytes in all, within the free 1 TiB a month: $0); literal queries and
dry runs 0 bytes; 6 runs of 4 streamed rows (billed per KB:
negligible); load jobs free. No reservation, BI Engine or scheduled query.

## Non-finite FLOAT64 and doubles (2026-12-04)

Section `doubles` of `checks/services/bigquery` (run with Async and Lwt,
0 failures each; the rows' strings had been seen before, in the literals
and the fixtures):

- Rows: a FLOAT64 cell is a string, the non-finite ones proto3 JSON's.
  `jobs.query` (the generated one, cells as JSON) of `CAST('nan' AS
  FLOAT64)`, `CAST('inf' ...)`, `CAST('-inf' ...)`, `1.5`: `"NaN"`,
  `"Infinity"`, `"-Infinity"`, `"1.5"`. The layer's rows and the typed
  decoder (`Row.float`) give `nan`, `infinity`, `neg_infinity`, `1.5`.
- Written: `insert_all` of the four (the layer writes the three strings
  and a number) accepted; read back by a query as the same four strings.
  Parameters: `Param.float` of NaN, +inf (added: the check sent -inf
  only) and -inf round-trip.
- Reading (`Value.float_of_string`, `services/bigquery/gcloud_bigquery.ml`):
  the three strings, else `Stdlib.float_of_string_opt`, which also reads
  `"inf"`, `"nan"`, `"infinity"` and OCaml's own `"0x1p3"`, `"1_000"`
  (INT64 cells are checked to be digits; this from the code, not run).
  BigQuery sends none of these (live: the three strings, decimals such as
  `1.0E300`): left lenient.
- A generated type's double from user input (`Gcloud_runtime.double`,
  which writes the three strings): a view's
  `privacyPolicy.differentialPrivacyPolicy` (`tables.insert`), BigQuery
  v2's writable doubles being those, models' (written by SQL) and
  `Routine.externalRuntimeOptions.containerCpu` (Python UDFs). A finite
  policy (`epsilonBudget` 10, `deltaBudget` 0.001) is created and read
  back (`epsilonBudgetRemaining` 0). `epsilonBudget` `"NaN"` or
  `"Infinity"`, `deltaBudget` `"-Infinity"`: HTTP 500 `internalError`
  ("An internal error occurred ... Error: 4319708"). Probes with the JSON
  body edited: `epsilonBudget` as the text `"10"` is created (the parser
  reads quoted numbers, as proto3 JSON's do); as `-1`, the same 500 and
  error number; as the text `"abc"`, 400 `INVALID_ARGUMENT` "Invalid value
  at 'table.view.privacy_policy.differential_privacy_policy.epsilon_budget'
  (TYPE_DOUBLE), "abc"" (run with Lwt only). So the three strings are
  parsed as doubles, and the values refused by the validation that
  refuses `-1`, which answers 500 instead of 400 (not retried: a POST).
  Before `Gcloud_runtime.double`, `null` left the member unset.

## Problems found

- **All-`option` records** (REST-first, PLAN 6.6): every member read is an
  `Option.value`/`Option.bind`, every response member needed a default
  (`schema`, `rows`, `job_complete = Some true`, `status.state = Some
  "DONE"`), and `Table_field_schema.type_`/`mode` are free strings. It is
  the layer's main reason to exist; inside it, manageable (some 40
  `Option.*` calls).
- `Table_cell.v : Jsont.json option`: NULL is `None`, but nested cells are
  raw JSON (`{"v": ...}` objects), decoded by hand: fine, since their type
  comes from the schema.
- `Job.user_email` and `principal_subject` are snake_case in JSON (the API's
  own naming; the generated codec matches it).
- `Query_parameter_value.struct_values` is a `String_map`: struct
  parameters with duplicate or empty field names cannot be sent.
- `Get_query_results_response` has no `totalBytesBilled`, statement type
  or warnings (an extra `jobs.get`).
- `dune-project`: the four `gcloud-services*` stanzas as on `main` (the
  Storage branch's), plus `(depopts logs)` on `gcloud-services` for
  `gcloud-services.logging-logs`: `logs` is a new optional dependency.
- Proposed for the runtime: a `Client.project` in the runners (each
  service instance computes it from `Client.credentials`).

## Not done or not run

- Load from a `Stream` (the resumable protocol): not run, offline or live
  (it is `Gcloud_media`'s, tested there with Storage). Load from a string:
  multipart, offline and live. Load from `gs://`: offline only (no bucket
  created).
- The Async instance: live once (2026-12-04, `live_async.exe`, 0
  failures, the same lines as Lwt's).
- js_of_ocaml: the pure tests (`test_values`, `test_logging_pure`)
  compiled with `js_of_ocaml` and run under node give the same output
  (checked, not committed). Not run in JavaScript: the functors, and the
  random ids (`requestId`, load job ids, Logging insert ids) drawn from
  `Gcloud_runtime.rng` (`Domain.DLS`); no live JavaScript run.
- `Value.to_json` (the insertAll form) checked live for INT64, STRING,
  FLOAT64, TIMESTAMP, ARRAY and STRUCT columns only.
- Job metadata: the checks delete the jobs they record, but jobs.query
  refusals, the probes run before the layer existed and one interrupted
  run left about 40 job records in the project's history (no cost; they
  expire after six months). Deleting them with `bq rm -j` was refused by
  this session's permission settings.

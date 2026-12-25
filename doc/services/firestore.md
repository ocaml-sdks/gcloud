# Firestore

`gcloud-services.firestore` (`Gcloud_firestore`): documents, queries,
aggregations, batched writes and transactions of Firestore in Native
mode, over its REST API. A functor (`Gcloud_firestore.Make`) with an
instance per runner: `Gcloud_firestore_lwt`, `Gcloud_firestore_eio`,
`Gcloud_firestore_async` (`gcloud-services-{lwt,eio,async}.firestore`).
The interface (`gcloud_firestore.mli`) is the reference; this page is the
tour.

## What it offers

- **References**: a `database` (a project and `(default)` or a named
  database; `S.database` takes the client's project), `collection`,
  `doc`, `subcollection`, `doc_of_path`, `doc_of_name`. They are values
  built without I/O; ids are checked as Firestore documents them (UTF-8,
  at most 1,500 bytes, no `/`, not `.` or `..`, not `__.*__`): an invalid
  one raises `Invalid_argument`.
- **Values**: `Null`, `Bool`, `Int` (64 bits), `Double` (NaN and the
  infinities included), `Timestamp` (`Ptime.t`, kept to the microsecond),
  `String`, `Bytes`, `Reference`, `Geo_point`, `Array`, `Map`, `Vector`
  (an embedding). `Decode` reads documents into OCaml values, with errors
  that name the field (`field "address.lines[2]": expected a string, got
  42`).
- **Field paths**: `Field_path.v ["address"; "city"]` or
  `Field_path.of_string "address.city"`, with names that are not
  identifiers quoted with backticks (`` `first.name` ``), as the API
  writes them.
- **Reading**: `get` (`None` if absent; `~mask` for some fields,
  `~read_time` for a past version), `exists`, `get_all` (one request for
  many), `fold_documents` and the instances' `documents` stream (a
  collection, by id, in pages), `fold_collection_ids`.
- **Writing**: `create` (`ALREADY_EXISTS` if it exists), `set` (replaces;
  `~merge:All` or `~merge:(Fields paths)` for some fields), `update`
  (fields at paths, `Delete` to remove one; `NOT_FOUND` if the document
  does not exist), `delete`, with preconditions (`Exists`, `Update_time`)
  and server-side transforms (`Server_timestamp`, `Increment`, `Maximum`,
  `Minimum`, `Array_union`, `Array_remove`), whose results come back in
  the `write_result`. `commit` writes several documents atomically;
  `batch_write` writes them each on its own, a result per write.
- **Queries**: `Query.collection` or `Query.collection_group`, `where`
  with `Filter` (comparisons, `in_`, `not_in`, `array_contains`,
  `array_contains_any`, `is_null`, `is_nan`, `and_`, `or_`), `order_by`,
  `limit`, `limit_to_last`, `offset`, `select`, cursors by values
  (`start_at`, `start_after`, `end_at`, `end_before`) or by document
  (`start_after_document`: the orders are completed as Firestore
  completes them). `run_query` returns the results; `fold_query` pages
  through any number of them.
- **Aggregations**: `aggregate` (`Count`, with an upper bound or not,
  `Sum`, `Avg`) and `count`.
- **Transactions**: `run_transaction` runs a function's reads, then
  commits its writes; it rolls the transaction back after any failure
  (a cancellation with Lwt or Eio included) and runs it again after a
  conflict (`ABORTED`), up to 5 times in all. `run_read_only` reads
  consistently, at a time if given.
- **Errors**: `is_not_found`, `is_already_exists`, `is_aborted`,
  `is_failed_precondition` (a stale `Update_time`, or a query that needs
  an index: its message has the link to create it).

## Examples

Lwt: a document written, updated with transforms, read:

<!-- example: firestore.ml lwt -->
```ocaml
let open Gcloud_firestore in
let* client = Gcloud_lwt.Client.default () in
let* db = Gcloud_firestore_lwt.database client in
let users = collection db "users" in
let alice = doc users "alice" in
let* _ =
  Gcloud_firestore_lwt.set client alice
    [
      ("name", String "Alice");
      ("age", int 30);
      ("address", Map [ ("city", String "Paris") ]);
    ]
in
let* _ =
  Gcloud_firestore_lwt.update client alice
    [
      (Field_path.of_string "address.city", Set (String "Lyon"));
      (Field_path.of_string "visits", Transform (Increment (int 1)));
      (Field_path.of_string "seen", Transform Server_timestamp);
    ]
in
let* d = Gcloud_firestore_lwt.get client alice in
```

Reading documents into a record:

<!-- example: firestore.ml decode -->
```ocaml
type person = { name : string; age : int; city : string option }

let person =
  Gcloud_firestore.Decode.(
    let+ name = field "name" string
    and+ age = field "age" int
    and+ city = field_opt "address" (record (field "city" string)) in
    { name; age; city })

let read client alice =
  Lwt.map
    (Option.map (Gcloud_firestore.Decode.document_exn person))
    (Gcloud_firestore_lwt.get client alice)
```

Queries:

<!-- example: firestore.ml query -->
```ocaml
let open Gcloud_firestore in
let age = Field_path.of_string "age" in
let adults =
  Query.(
    collection users
    |> where (Filter.ge age (int 18))
    |> order_by ~direction:Descending age
    |> limit 10)
in
let* oldest = Gcloud_firestore_lwt.run_query client adults in
let* n = Gcloud_firestore_lwt.count client (Query.collection users) in
(* Any number of results, 500 at a time: *)
let* total =
  Gcloud_firestore_lwt.fold_query client (Query.collection users)
    (fun acc (d : document) ->
      match field d.fields age with
      | Some (Int a) -> Lwt.return (Int64.add acc a)
      | _ -> Lwt.return acc)
    0L
in
```

Eio: a transfer in a transaction, in a named database (`b` must exist:
`update`):

<!-- example: firestore.ml eio -->
```ocaml
let open Gcloud_firestore in
let client = Gcloud_eio.Client.default conn in
let db = Gcloud_firestore_eio.database ~database:"orders" client in
let accounts = collection db "accounts" in
let a = doc accounts "a" and b = doc accounts "b" in
let balance = Field_path.of_string "balance" in
let amount = 10L in
Gcloud_firestore_eio.run_transaction client db (fun tx ->
    let read d =
      match Gcloud_firestore_eio.Tx.get tx d with
      | Some d -> (
          match field d.fields balance with Some (Int n) -> n | _ -> 0L)
      | None -> 0L
    in
    let from = read a in
    if from < amount then failwith "insufficient funds";
    Gcloud_firestore_eio.Tx.update tx a
      [ (balance, Set (Int (Int64.sub from amount))) ];
    Gcloud_firestore_eio.Tx.update tx b
      [ (balance, Transform (Increment (Int amount))) ])
```

Async:

<!-- example: firestore.ml async -->
```ocaml
Gcloud_firestore_async.get client alice >>| function
| Some d ->
    Gcloud_firestore.field d.fields
      (Gcloud_firestore.Field_path.v [ "name" ])
| None -> None
```

## Transactions

`run_transaction client db f` begins a read-write transaction, runs `f`
(its reads, `Tx.get`, `Tx.get_all`, `Tx.run_query`, `Tx.aggregate`,
then its writes, `Tx.set`, `Tx.update`..., which are buffered: a read
after a write raises `Invalid_argument`), then commits the writes.

- **Conflicts.** If `f` or the commit fails with `ABORTED`, the
  transaction is rolled back and the whole runs again, at most
  `max_attempts` times in all (default 5, as Google's clients), the new
  transaction naming the previous one (`retry_transaction`, which keeps
  its place in the lock queue), after a random delay up to `backoff`
  (default 1 s, doubling, at most 30 s: the Go client's). `f` may thus
  run several times: it should have no other effect.
- **Failures.** Any other failure, of `f`, of a read or of the commit,
  rolls the transaction back (best effort, its own failure ignored) and
  goes on, as does a cancellation: cancelling the Lwt promise or the Eio
  fiber sends the rollback (protected from the cancellation, with a
  10 s timeout), so the locks are released at once rather than when the
  transaction expires (checked live: a write right after a cancelled
  transaction's read goes through in 0.1 s). Async has no cancellation.
  With Eio, the rollback needs the switch given to `Gcloud_eio.make`: if
  that switch is cancelled during the transaction (another of its fibres
  failing, for example), httpc's connections and timers stop with it,
  and the rollback, so the transaction, never returns, nor does the
  switch finish; make the client on a switch that outlives the work and
  is not the one that fails.
- **A lost answer.** A commit whose answer is lost (a 503, a timeout) is
  not sent again: it may have been applied.
- **Concurrency.** Native databases lock what a transaction reads
  (`Pessimistic`, their default): another write to it waits, about 20 s
  at most, then fails with `ABORTED` ("Too much contention", measured
  live). `~mode:Optimistic` takes no locks; the commit fails with
  `ABORTED` (and is retried) if a document read was written since.
- **Read-only.** `run_read_only ?read_time` reads consistently, without
  locks, at a past time if given (within the past hour), once.
- Limits: 270 s per transaction, 60 s idle.

## Queries and large results

Each query is one request whose answer is one JSON array (Firestore's
REST API streams the results of `runQuery` as an array), read whole and
held in memory. Give the query a `limit`, or use `fold_query`, which
pages by cursor: each page a query starting after the last document of
the previous one, `page_size` documents at a time (default 500). Without
`read_time`, each page reads the latest data. Measured live (three
runs, Europe to europe-west1): 1,000 documents of 1 KiB came back in 0.5
to 2.0 s with `run_query` (peak memory up by 4 to 5 MiB), in 0.4 to
1.8 s with `fold_query` by 500 and 0.8 to 2.9 s by 100.

Indexes: Firestore indexes every field on its own, which serves
comparisons on one field and orders by it. A query mixing fields (an
equality on one with an order by another, for one) or ordering by
`Field_path.document_id` alone descending fails with
`FAILED_PRECONDITION`, its message a link to create the index; indexes
are made with the console, `gcloud firestore indexes`, or the generated
layer. Aggregations combining a `Sum` or `Avg` with other aggregations
count only the documents having the fields summed (Firestore's rule:
ask for `count` alone for all of them).

## Retries

Reads (`batchGet`, `runQuery`, `runAggregationQuery`, `listDocuments`,
`listCollectionIds`) and `beginTransaction` and `rollback` are retried
after a transport error or a 5xx, as Google's clients retry them
(`firestore_grpc_service_config.json`: `UNAVAILABLE`, `INTERNAL`,
`DEADLINE_EXCEEDED`). `commit` and `batchWrite` are retried only after a
rate limit (429): Google's configuration also retries a commit after
`UNAVAILABLE`, which may then be applied twice (an increment, an array
union); a transaction is retried as a whole, after `ABORTED`.

## Limits

- **No real-time updates**: `Listen` is a bidirectional gRPC stream,
  which this layer does not use (the gRPC packages, [gRPC](../grpc.md),
  do not include Firestore's messages); there are no listeners or snapshots,
  and polling is not offered in their place.
- Native mode only; for databases in Datastore mode, the Datastore layer
  ([datastore.md](datastore.md)).
- Documents are at most 1 MiB, a request 10 MiB; a commit has no limit on
  its number of writes since 2023, but a document takes at most 500
  field transforms per commit; at most 30 disjunctions in a query's
  filter (`in_` counts one per value), one `not_in` or `ne` per query.
- Ids with `+` or a `:` in them: the generated operations (and so the
  layer) keep only letters, digits, `-._~` and slashes of a name in a
  URL (`Gcloud_runtime.path_strict`), so that Firestore reads them right
  (live, Firestore reads a `+` in a path as a space and a final `:verb`
  as a method, and decodes `%2B`, `%3A` and `%28default%29`).
- Names in answers carry the project id; references to another project
  or database are read as such (`doc_database`).
- **Billing**: the free tier (a daily quota of 50,000 reads, 20,000
  writes and 20,000 deletes, 1 GiB stored) applies to one database per
  project ("Cloud Firestore allows exactly one free database per
  project", quotas page); other databases, named ones included, are
  billed from their first operation. Creating or deleting a database
  costs nothing in itself.

## The generated layer

Indexes, databases, backups, exports and imports, partition queries,
explain, pipelines: `Gcloud_firestore_v1`, run with the same client;
`database_name`, `doc_name` and the `to_raw`/`of_raw` functions give
what it needs:

<!-- example: firestore.ml generated -->
```ocaml
Gcloud_lwt.run client
  (Gcloud_firestore_v1.Projects.Databases.Collection_groups.Indexes.list
     ~parent:(Gcloud_firestore.database_name db ^ "/collectionGroups/users")
     ())
```

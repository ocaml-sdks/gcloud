# Datastore

`gcloud-services.datastore` (`Gcloud_datastore`): entities, lookups,
mutations, queries, GQL, aggregations and transactions of Firestore in
Datastore mode (Cloud Datastore), over its REST API. A functor
(`Gcloud_datastore.Make`) with an instance per runner:
`Gcloud_datastore_lwt`, `Gcloud_datastore_eio`, `Gcloud_datastore_async`
(`gcloud-services-{lwt,eio,async}.datastore`). The interface
(`gcloud_datastore.mli`) is the reference; this page is the tour.

## What it offers

- **Partitions and keys**: a `partition` is a project, a database (`""`
  for the default one; `"(default)"` is read as `""`) and a namespace
  (`""` for the default one); `S.partition` takes the client's project.
  A `key` is a partition and a path of kinds and ids (`Id` of an
  `int64`, or `Name`), built without I/O: `key`, `child`, `incomplete`
  (the last element without id, for Datastore to choose). Names, kinds,
  ids, namespaces and database ids are checked as Datastore documents
  them (UTF-8, at most 1,500 bytes, no `__.*__`, no kind starting with
  `__`, no id 0, at most 100 elements): an invalid one raises
  `Invalid_argument`.
- **Values**: `Null`, `Bool`, `Int` (64 bits), `Double` (NaN and the
  infinities included), `Timestamp` (`Ptime.t`, kept to the
  microsecond), `String`, `Blob`, `Key`, `Geo_point`, `Array`, `Entity`
  (an embedded entity, with a key or not). An entity is a key, its
  properties, and the names of those excluded from indexes
  (`unindexed`: an array's elements, an embedded entity and all its
  properties; strings and blobs over 1,500 bytes must be). `Decode`
  reads entities into OCaml values, with errors that name the property
  (`property "address.lines[2]": expected a string, got 42`).
- **Lookups**: `lookup` (the entities of keys, in the order asked, `None`
  for a missing one; by 1,000 keys a request; the keys Datastore defers
  are asked again) and `get`; `~mask` for some properties, `~read` for
  `Eventual` consistency or a past time (`At`).
- **Mutations**: `insert` (`ALREADY_EXISTS` if it exists), `upsert`,
  `update` (`NOT_FOUND` if it does not exist), `delete`, with conditions
  (`Version` or `Update_time` of the entity as read; on a conflict the
  mutation is skipped, `conflict_detected` in its result, or with
  `~on_conflict:Fail` the whole commit fails with `FAILED_PRECONDITION`),
  a `~mask` (the properties to write, the others kept), and server-side
  transforms (`Server_time`, `Increment`, `Maximum`, `Minimum`,
  `Append_missing`, `Remove_all`) whose results come back in the
  `mutation_result`. `commit` applies several, atomically by default
  (`~atomic:false`: each on its own, an entity at most once). An
  incomplete key gets its id from Datastore: the result's `key`.
- **Ids**: `allocate_ids` completes incomplete keys (to know them before
  writing, in a transaction for one); `reserve_ids` keeps ids of your
  own from being allocated.
- **Queries**: `Query.kind` or `Query.kindless`, `where` with `Filter`
  (comparisons, `in_`, `not_in`, `has_ancestor`, `and_`, `or_`; on a
  property's name, `"address.city"` for one of an embedded entity, or
  `Gcloud_datastore.key_property` for keys), `order_by`, `project`, `keys_only`, `distinct_on`,
  `start_cursor`, `end_cursor`, `limit`, `offset`. `run_query` returns
  the results; `fold_query` and the instances' `results` stream go
  through any number of them a batch at a time; `run_query_batch` and
  `next_query` give the batches themselves, with their cursors.
- **GQL**: `run_gql` with named (`@name`) or positional (`@1`) bindings.
- **Aggregations**: `aggregate` (`Count`, with an upper bound or not,
  `Sum`, `Avg`) and `count`.
- **Transactions**: `run_transaction` runs a function's reads, then
  commits its mutations; it rolls the transaction back after any
  failure (a cancellation with Lwt or Eio included) and runs it again
  after a conflict (`ABORTED`), up to 5 times in all. `run_read_only`
  reads consistently, at a time if given.
- **Errors**: `is_not_found`, `is_already_exists`, `is_aborted`,
  `is_failed_precondition` (a `Fail` condition, or a query that needs a
  composite index: its message is the index to create),
  `is_invalid_argument`.

## Examples

Lwt: an entity written, then updated with transforms (an empty mask
keeps its properties), read:

<!-- example: datastore.ml lwt -->
```ocaml
let open Gcloud_datastore in
let* client = Gcloud_lwt.Client.default () in
let* p = Gcloud_datastore_lwt.partition client in
let task = key p [ ("Task", Name "t1") ] in
let* _ =
  Gcloud_datastore_lwt.upsert client
    (entity ~unindexed:[ "notes" ] task
       [
         ("title", String "Write the guide");
         ("priority", int 2);
         ("done", Bool false);
         ("notes", String "long text, not indexed");
       ])
in
let* _ =
  Gcloud_datastore_lwt.update ~mask:[]
    ~transforms:[ ("edits", Increment (int 1)); ("at", Server_time) ]
    client (entity task [])
in
let* r = Gcloud_datastore_lwt.get client task in
```

Reading entities into a record:

<!-- example: datastore.ml decode -->
```ocaml
type task = { title : string; priority : int; done_ : bool }

let task =
  Gcloud_datastore.Decode.(
    let+ title = property "title" string
    and+ priority = property "priority" int
    and+ done_ = property "done" bool in
    { title; priority; done_ })

let read client key =
  Lwt.map
    (Option.map (fun (r : Gcloud_datastore.entity_result) ->
         Gcloud_datastore.Decode.entity_exn task r.entity))
    (Gcloud_datastore_lwt.get client key)
```

Queries:

<!-- example: datastore.ml query -->
```ocaml
let open Gcloud_datastore in
let urgent =
  Query.(
    kind p "Task"
    |> where (Filter.eq "done" (Bool false))
    |> where (Filter.ge "priority" (int 3))
    |> order_by ~direction:Descending "priority"
    |> limit 10)
in
let* first = Gcloud_datastore_lwt.run_query client urgent in
let* n = Gcloud_datastore_lwt.count client (Query.kind p "Task") in
(* Any number of results, a batch at a time: *)
let* total =
  Gcloud_datastore_lwt.fold_query client (Query.kind p "Task")
    (fun acc (r : entity_result) ->
      match property r.entity "priority" with
      | Some (Int n) -> Lwt.return (Int64.add acc n)
      | _ -> Lwt.return acc)
    0L
in
```

Ids chosen by Datastore:

<!-- example: datastore.ml ids -->
```ocaml
let open Gcloud_datastore in
(* Datastore picks the id: *)
let* r =
  Gcloud_datastore_lwt.insert client
    (entity (incomplete p "Task") [ ("title", String "New") ])
in
Printf.printf "inserted as %s\n" (Format.asprintf "%a" pp_key r.key);
(* Ids first, to know the keys before writing (a transaction needs
   them): *)
let* keys =
  Gcloud_datastore_lwt.allocate_ids client
    [ incomplete p "Task"; incomplete p "Task" ]
in
```

Eio: a transfer in a transaction, in a named database:

<!-- example: datastore.ml eio -->
```ocaml
let open Gcloud_datastore in
let client = Gcloud_eio.Client.default conn in
let p = Gcloud_datastore_eio.partition ~database:"orders" client in
let a = key p [ ("Account", Name "a") ]
and b = key p [ ("Account", Name "b") ] in
let amount = 10L in
Gcloud_datastore_eio.run_transaction client p (fun tx ->
    let balance k =
      match Gcloud_datastore_eio.Tx.get tx k with
      | Some r -> (
          match property r.entity "balance" with
          | Some (Int n) -> n
          | _ -> 0L)
      | None -> 0L
    in
    let from = balance a and to_ = balance b in
    if from < amount then failwith "insufficient funds";
    Gcloud_datastore_eio.Tx.upsert tx
      (entity a [ ("balance", Int (Int64.sub from amount)) ]);
    Gcloud_datastore_eio.Tx.upsert tx
      (entity b [ ("balance", Int (Int64.add to_ amount)) ]))
```

Async:

<!-- example: datastore.ml async -->
```ocaml
Gcloud_datastore_async.get client task >>| function
| Some r -> Gcloud_datastore.property r.entity "title"
| None -> None
```

## Named databases

A request to a database other than the default one must say so in a
header as well as in its body: `x-goog-request-params:
project_id=P&database_id=D`. Without it Datastore answers `400
INVALID_ARGUMENT` ("Missing routing header"), over REST too (found
live). The layer sends it with every request (`routing_header`); the
generated operations do not, so add it when using them
(`Gcloud_runtime.with_headers`, as in the last example below).

## Transactions

`run_transaction client p f` begins a read-write transaction in `p`'s
database, runs `f` (its reads, `Tx.lookup`, `Tx.get`, `Tx.run_query`,
`Tx.aggregate`, and its mutations, `Tx.insert`, `Tx.upsert`...), then
commits the mutations.

- **Reads see the snapshot.** Mutations are buffered and sent with the
  commit: a read after a mutation sees the data as it was when the
  transaction began, not the mutation (Datastore's rule; checked live).
- **Keys must be complete.** An incomplete key in a transaction raises
  `Invalid_argument`: its id would be known only after the commit, out
  of `f`'s reach. `allocate_ids` first.
- **Conflicts.** If `f` or the commit fails with `ABORTED`, the
  transaction is rolled back and the whole runs again, at most
  `max_attempts` times in all (default 5), the new transaction naming
  the previous one (`previousTransaction`), after a random delay up to
  `backoff` (default 1 s, doubling, at most 30 s). `f` may thus run
  several times: it should have no other effect. A conflicting
  condition with `Fail` is `FAILED_PRECONDITION`, not retried.
- **Failures.** Any other failure, of `f`, of a read or of the commit,
  rolls the transaction back (best effort, its own failure ignored) and
  goes on, as does a cancellation: cancelling the Lwt promise or the Eio
  fiber sends the rollback, so the locks are released at once (checked
  live: a write right after a failed or a cancelled transaction goes
  through in 0.1 s). Async has no cancellation.
  With Eio, the rollback needs the switch given to `Gcloud_eio.make`: if
  that switch is cancelled during the transaction (another of its fibres
  failing, for example), httpc's connections and timers stop with it,
  and the rollback, so the transaction, never returns, nor does the
  switch finish; make the client on a switch that outlives the work and
  is not the one that fails.
- **A lost answer.** A commit whose answer is lost (a 503, a timeout) is
  not sent again: it may have been applied.
- **Concurrency.** A new Datastore-mode database is pessimistic (seen
  live): a transaction locks what it reads; two transactions writing
  the same entity conflict, and one of them is retried (live: both
  committed, 3 attempts in all, 1.4 to 1.6 s).
- **Read-only.** `run_read_only ?read_time` reads consistently, at a
  past time if given, once.
- Limits: 270 s per transaction, 60 s idle, 10 MiB.

## Queries and large results

`runQuery` answers a batch at a time: the layer asks for the next one
from the batch's end cursor while Datastore says `NOT_FINISHED`, the
offset less the results skipped and the limit less the results given
(python-datastore's rule). Measured live on 1,000 entities of 1 KiB
(Europe to europe-west1): batches of 300, 300, 300 and 100 for a query of
all of them, 1.6 to 2.1 s, peak memory up by 2 MiB; `fold_query` 1.6 to
2.0 s (three runs, Lwt and Eio); with a
limit of 700, 300, 300 and 100; with an offset of 600 and a limit of
100, one batch. `run_query` holds the results in memory; `fold_query`
and `results` hold a batch.

Indexes: Datastore indexes each property on its own (unless
`unindexed`), which serves filters on one property, orders by it and
ancestor queries. An equality on one property with an order on another,
a projection of two properties, and the like need a composite index:
`FAILED_PRECONDITION`, its message the index to declare (in
`index.yaml`, with `gcloud datastore indexes create`). Missing and
unindexed properties do not match any filter (`ne` and `not_in`
included) and leave the entity out of an order on them. An array
property matches a filter if one of its elements does. Results come by
key unless ordered: by ancestor path first (a child after its parent,
whatever its kind's name), ids before names.

Property names: queries (filters, orders, projections, distinct on)
name a property of an embedded entity by the names joined with dots,
never quoted: `"address.city"`. A top-level property named
`address.city` is the same name to a query, and a backtick is part of
the name (checked live: a filter on `` `dotted.name` `` finds nothing).
Masks and transforms take Firestore's field paths instead, where `a.b`
is the property `b` of the embedded entity `a` and `` `a.b` `` the
property named `a.b`: `property_path ["a.b"]` writes them.

## Retries

Lookups, queries, aggregations and `reserveIds` are retried after a
transport error or a 5xx, as Google's clients retry them
(`datastore_grpc_service_config.json`: `UNAVAILABLE`,
`DEADLINE_EXCEEDED`). `commit`, `beginTransaction`, `rollback` and
`allocateIds` are retried only after a rate limit (429), as the service
configuration has no retry for them; a transaction is retried as a
whole, after `ABORTED`.

## Limits

- An entity is at most 1 MiB, a key 6 KiB, a request 10 MiB; at most
  1,000 keys per lookup (the layer splits), 500 property transforms per
  entity; an indexed string or blob at most 1,500 bytes
  (`INVALID_ARGUMENT` naming the property). Commits of 500 mutations
  were measured; Datastore documents no limit.
- An array is read as all indexed or all unindexed: an array written by
  another client with elements of both reads as indexed (written back,
  its unindexed elements are indexed; one longer than 1,500 bytes then
  fails).
- **Entities of App Engine and NDB clients.** The `meaning` of values (a
  legacy annotation) is not kept: an entity read and written back whole
  loses it. NDB marks a compressed `BlobProperty` with meaning 22 (zlib)
  and a `UserProperty` with 20, and python-datastore writes back the
  meanings of values it read unchanged; an NDB model reading such a
  property as not compressed would then get the zlib bytes. With such
  entities, write only the properties you change (`~mask` of `upsert`
  and `update`, which keeps the others as stored, meanings included), or
  leave them to the clients that wrote them.
- GQL: the batches after the first run the query as Datastore parsed it
  (from its answer).
- Answers' keys carry the project, the database and the namespace.
- **Billing**: Firestore's free tier (a daily quota of reads, writes and
  deletes, 1 GiB stored) applies to one database per project, in either
  mode ([firestore.md](firestore.md)); other databases, named ones
  included, are billed from their first operation.

## The generated layer

Indexes, databases, exports and imports: `Gcloud_datastore_v1` and the
Firestore Admin API (`Gcloud_firestore_v1.Projects.Databases`), run with
the same client; `routing_header`, `partition_to_raw` and the
`to_raw`/`of_raw` functions give what they need:

<!-- example: datastore.ml generated -->
```ocaml
let open Gcloud_datastore in
Gcloud_lwt.run client
  (Gcloud_runtime.with_headers (routing_header p)
     (Gcloud_datastore_v1.Projects.run_query ~project_id:p.project
        ~body:
          (Gcloud_datastore_v1.Run_query_request.make
             ~database_id:p.database ~partition_id:(partition_to_raw p)
             ~query_type:(Query (Query.to_raw (Query.kind p "Task")))
             ())
        ()))
```

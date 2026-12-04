# Datastore service layer: design only (2026-12-04)

PLAN Phase 4. **Not implemented.** The Firestore layer
(`services-firestore.md`) took the session; a Datastore layer to the same
standard (interface, fake, tests on three runners, guide, live check on
a Datastore-mode database) is about as much work again, so this note
stops at the design, for the next session. Nothing here was run but the
research (facts gathered on 2026-12-04, sources below).

## What the generated layer gives

`gcloud-api-datastore.v1` (`Gcloud_datastore_v1.Projects`): `lookup`,
`run_query`, `run_aggregation_query`, `begin_transaction`, `commit`,
`rollback`, `allocate_ids`, `reserve_ids`; all `POST
/v1/projects/{projectId}:method`, the database id in the body
(`databaseId`). Keys travel in bodies, never in URLs: none of
Firestore's path problems. No server stream (`runQuery` answers one
batch). Doubles already go through `Gcloud_runtime.double` (regenerated
with Firestore's change).

## Interface (sketch)

```ocaml
module Gcloud_datastore : sig
  type partition = private { project : string; database : string; namespace : string }
  val partition : ?database:string -> ?namespace:string -> string -> partition

  type id = Id of int64 | Name of string
  type key                       (* a partition and a path of (kind, id) *)
  val key : partition -> (string * id) list -> key
  val incomplete : partition -> ?parent:key -> string -> key   (* last element without id *)
  val child : key -> string -> id -> key
  val parent : key -> key option
  val kind : key -> string
  val id : key -> id option
  val is_complete : key -> bool
  val key_to_raw : key -> V1.Key.t
  val key_of_raw : V1.Key.t -> (key, string) result

  type value =
    | Null | Bool of bool | Int of int64 | Double of float
    | Timestamp of Ptime.t | String of string | Blob of string
    | Key of key | Geo_point of { latitude : float; longitude : float }
    | Array of value list | Entity of entity
  and entity = {
    key : key option;                         (* none for embedded entities *)
    properties : (string * value) list;
    unindexed : string list;                  (* exclude_from_indexes *)
  }
  module Decode : (* as Gcloud_firestore.Decode, over properties *)

  type mutation = Insert of entity | Upsert of entity | Update of entity | Delete of key
  (* ?base_version or ?update_time (conflict detection, one of the two:
     the generated Mutation's conflict_detection_strategy),
     ?transforms (property transforms), ?mask (propertyMask) *)

  module Filter, Query (kind, ancestor, where, order_by, project, distinct_on,
                        start/end cursor (opaque strings), limit, offset)
  type aggregation = Count of int64 option | Sum of string | Avg of string

  module type RUNNER (* = Gcloud_firestore.RUNNER *)
  module type S = sig
    val partition : ?project:string -> ?database:string -> ?namespace:string -> client -> partition io
    val lookup : ?read:read -> client -> key list -> (key * entity option) list io
    val get : ?read:read -> client -> key -> entity option io
    val allocate_ids : client -> key list -> key list io     (* incomplete -> complete *)
    val reserve_ids : client -> key list -> unit io
    val commit : client -> mutation list -> mutation_result list io   (* non-transactional *)
    val insert / upsert / update / delete : ...
    val run_query : ?read:read -> client -> Query.t -> batch io       (* one batch, with its cursor *)
    val fold_query : ?read:read -> client -> Query.t -> ('a -> entity -> 'a io) -> 'a -> 'a io
    val run_gql : ?read:read -> ?named:(string * value) list -> ?positional:value list -> client -> string -> batch io
    val aggregate : ... ; val count : ...
    val run_transaction : ?max_attempts:int -> ?backoff:_ -> ?read_only:bool -> client -> partition -> (transaction -> 'a io) -> 'a io
    module Tx : sig (* lookup, run_query, aggregate; mutations buffered *) end
  end
end
```

`read` is `Strong | Eventual | At of Ptime.t` (`readOptions`).

## Decisions to make or made

- **Keys**: the rules of the `Value` reference
  (`.../datastore/docs/reference/data/rest/Shared.Types/Value`): kind and
  name non-empty, at most 1,500 bytes, not `__.*__` (the entities page is
  stricter: no kind starting with `__`; follow it for kinds); id never 0;
  namespace and database `[A-Za-z\d\.\-_]{1,100}` or empty, not `__.*__`.
  Checked when built (`Invalid_argument`), as Firestore's ids.
- **Indexing**: `exclude_from_indexes` per property (`unindexed`); for an
  array property it is set on each element (the reference: an
  `arrayValue` "must not set fields meaning or excludeFromIndexes").
  Strings and blobs over 1,500 bytes must be unindexed: check before
  sending (`Invalid_argument`) or leave to the server (`INVALID_ARGUMENT`)
  — to decide; the server's message names the property.
- **Lookup**: at most 1,000 keys per request (limits page): chunks of
  1,000; `deferred` keys looked up again, in a loop bounded as
  python-datastore's (`client.py:54`, `_MAX_LOOPS = 128`: then an
  error); answers matched to the keys asked (their order "is undefined").
- **Queries**: a batch at a time; `moreResults = NOT_FINISHED`: run again
  from `endCursor`, the offset reduced by `skippedResults`, the limit by
  the results so far (python-datastore `query.py:769-782, 831-848`);
  `MORE_RESULTS_AFTER_LIMIT`/`AFTER_CURSOR`/`NO_MORE_RESULTS` end the
  fold. `limit` is an `Int32Value` (a bare number in proto3 JSON; the
  generated field is an `int option`). Cursors are
  opaque bytes (base64 in JSON): the type `cursor = string`, given back
  in each batch.
- **GQL**: cheap (`gqlQuery` with bindings; `allowLiterals`): include.
- **Transactions**: the same loop as Firestore's (retry on `ABORTED`
  from any part, roll back after any failure or cancellation, the next
  naming the previous id, `previousTransaction`). Defaults to decide:
  Go datastore's (3 attempts, backoff 20 ms ×1.3 up to 32 s:
  `datastore/transaction.go:43-47, 74`) or Firestore's (5, 1 s ×2 up to
  30 s); python-datastore has no automatic retry (the docs' sample
  retries 5 times on `Conflict`). Recommendation: Go datastore's, as the
  Datastore client of the same family. Begin, commit and rollback are not
  retried by the service config
  (`datastore_grpc_service_config.json:30-50`); lookup, runQuery,
  runAggregationQuery and reserveIds are (`UNAVAILABLE`,
  `DEADLINE_EXCEEDED`): sent `~idempotent:true`.
- **Sharing with Firestore** (only what is the same): the `RUNNER`
  signature with `on_failure`, and the transaction loop (attempts,
  jittered backoff, rollback under `on_failure`). Proposed: an internal
  module of `gcloud-services` (`Gcloud_services_transaction.Make (R)`,
  parameterised by begin, commit, rollback and the retry test), the
  Firestore layer moved onto it. Values, keys, filters and queries are
  different types in the two APIs (Datastore's `Value` has no reference
  or vector, has keys and embedded entities and per-value indexing):
  not shared.
- **Limits** to state: entity 1 MiB − 4 bytes, key 6 KiB, nesting 20,
  request and transaction 10 MiB, 500 property transforms per entity;
  the number of mutations per commit is not documented (the 500 of
  older releases is gone from the limits page; Firestore removed its own
  in 2023): measure it live.

## Tests and live check (plan)

- Fake (`test/services/datastore`): entities by key with versions,
  lookup with injected `deferred` keys, commit (insert on existing:
  `ALREADY_EXISTS`; update of missing: `NOT_FOUND`; `baseVersion`
  mismatch: `conflictDetected`), allocateIds, queries (filters, orders,
  projection, distinct on, ancestor, cursors, batches of a fixed size with
  `NOT_FINISHED`), aggregations, transactions (optimistic conflict
  `ABORTED`), faults. Pure tests: keys and values to JSON and back
  (LCG-seeded), key rules.
- Live (`checks/services/datastore`): a Datastore-mode database
  `gcloud-ocaml-check-<hex>` created and deleted through the Firestore
  Admin API (`type: DATASTORE_MODE`; `firestore.googleapis.com` is now
  enabled in the check project), kinds `gcloud-ocaml-check-ds-*`;
  to measure: the concurrency mode of a Datastore-mode database, the
  batch size of `runQuery` (when `NOT_FINISHED` comes), mutations per
  commit, deferred keys (likely never on a small database).

## Sources

As for Firestore (`services-firestore.md`), research of 2026-12-04:
googleapis `0e66c11` (service configs, `query.proto`),
google-cloud-python `63a1cfc` (python-datastore), google-cloud-go
`bbffc9a` (`datastore/transaction.go`), and the Datastore reference and
limits pages (updated 2026-12-03).

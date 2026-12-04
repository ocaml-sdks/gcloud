(** Datastore (Firestore in Datastore mode): keys, entities, lookups,
    mutations, queries, aggregations and transactions, over the REST API
    ([gcloud-api-datastore.v1], {!Gcloud_datastore_v1}).

    Instances: [Gcloud_datastore_lwt], [Gcloud_datastore_eio],
    [Gcloud_datastore_async] ({!Make} applied to a runner, with streams of
    query results). Failures are {!Gcloud_runtime.exception-Error}, in the
    runner's I/O; partitions, keys and mutations that cannot be valid raise
    [Invalid_argument] when built (the operations taking them fail with it,
    before any request).

    {b Keys.} A {!type-partition} is a project, a database ([""], the
    default one, or a named database) and a namespace ([""], the default
    one). A {!type-key} is a partition and a path of (kind, id) pairs from a
    root entity; the last id may be missing (an {e incomplete} key, which
    {!S.allocate_ids} or an insert completes). Kinds, names, ids and
    namespaces are checked as Datastore documents them.

    {b Entities.} An {!type-entity} is its key and its properties, each a
    {!value}; [unindexed] names the properties excluded from indexes
    (strings and blobs over 1,500 bytes must be). {!Decode} reads entities
    into OCaml values.

    {b Retries.} [lookup], [runQuery], [runAggregationQuery] and
    [reserveIds] are retried after transport errors and 5xx, as Google's
    clients do ([datastore_grpc_service_config.json]: [UNAVAILABLE],
    [DEADLINE_EXCEEDED]); [beginTransaction], [commit], [rollback] and
    [allocateIds] have no retry policy there, and are retried only after
    rate limits (429). Transactions are retried as a whole after [ABORTED]
    ({!S.run_transaction}).

    {b Generated layer.} Indexes, exports and imports, explain, vector
    search ([findNearest]), request tags: {!Gcloud_datastore_v1}, run with
    the same client; the [to_raw]/[of_raw] functions give what it needs. *)

module V1 = Gcloud_datastore_v1

(** {1 Partitions and keys} *)

type partition = private {
  project : string;
  database : string;  (** [""] for the default database. *)
  namespace : string;  (** [""] for the default namespace. *)
}

val partition : ?database:string -> ?namespace:string -> string -> partition
(** [partition ~database:"orders" ~namespace:"tenant1" project]. [database]
    defaults to the default database ([""]; ["(default)"] is read as [""],
    the API's name for it), else is 4 to 63 lowercase letters, digits and
    hyphens, starting with a letter and not ending with a hyphen;
    [namespace] defaults to [""], else is at most 100 of letters, digits,
    [.], [-] and [_], not [__.*__]. Raises [Invalid_argument] otherwise, or
    if the project id is empty or has a [/]. *)

val equal_partition : partition -> partition -> bool
val pp_partition : Format.formatter -> partition -> unit
val partition_to_raw : partition -> V1.Partition_id.t

val routing_header : partition -> (string * string) list
(** [x-goog-request-params: project_id=P&database_id=D], which a request to
    a named database must have ("Missing routing header" otherwise:
    [INVALID_ARGUMENT], checked live, over REST too), and the generated
    operations do not send: for them, with {!Gcloud_runtime.with_headers}.
    This layer sends it with every request. *)

type id =
  | Id of int64  (** Numeric: never 0 (negative ones are discouraged). *)
  | Name of string  (** UTF-8, 1 to 1,500 bytes, not [__.*__]. *)

type key
(** A partition and a path: (kind, id) pairs from a root entity, each id
    present but maybe the last (an incomplete key). *)

val key : partition -> (string * id) list -> key
(** [key p ["Task", Name "sample"]], [key p ["User", Id 5L; "Task", Name
    "t1"]]. A kind is UTF-8, 1 to 1,500 bytes, not starting with [__]
    (reserved). Raises [Invalid_argument] for an empty path, a path of more
    than 100 elements, or an invalid kind or id. *)

val incomplete : ?parent:key -> partition -> string -> key
(** A key without its last id, of this kind (under [parent], complete and
    in the partition, if given): {!S.allocate_ids} or an insert gives it
    one. *)

val child : key -> string -> id -> key
(** [child parent kind id]. Raises [Invalid_argument] if [parent] is
    incomplete. *)

val key_partition : key -> partition
val kind : key -> string

val id : key -> id option
(** The last id; [None] for an incomplete key. *)

val path : key -> (string * id option) list
val parent : key -> key option
val is_complete : key -> bool
val equal_key : key -> key -> bool

val compare_key : key -> key -> int
(** A total order (partition, then path; not Datastore's order of keys). *)

val pp_key : Format.formatter -> key -> unit
(** [User:5/Task:"t1"], with the namespace and database if not the
    default. *)

val key_to_raw : key -> V1.Key.t

val key_of_raw : V1.Key.t -> (key, string) result
(** A key as the API gives it: reserved kinds and names accepted (the keys
    of metadata queries: [__kind__], [__namespace__], [__property__]). *)

(** {1 Values and entities} *)

type value =
  | Null
  | Bool of bool
  | Int of int64
  | Double of float  (** NaN and the infinities included. *)
  | Timestamp of Ptime.t
      (** Stored to the microsecond: finer is truncated when written. A
          projection query gives timestamps back as [Int] microseconds
          (Datastore's rule). *)
  | String of string  (** UTF-8; at most 1,500 bytes if indexed. *)
  | Blob of string  (** Bytes; at most 1,500 if indexed. *)
  | Key of key
  | Geo_point of { latitude : float; longitude : float }
  | Array of value list  (** An array cannot hold an array directly. *)
  | Entity of entity  (** An embedded entity, with a key or not. *)

and entity = {
  key : key option;  (** [None] for an embedded entity without key. *)
  properties : (string * value) list;
      (** Names are distinct (a duplicate raises [Invalid_argument] when
          written); read back sorted by name. *)
  unindexed : string list;
      (** The properties excluded from indexes: an array's elements, an
          embedded entity and all its properties. Read back sorted, without
          the names of properties holding an empty array (which carries no
          flag), nor of an array only some of whose elements are excluded
          ({!value_of_raw}). *)
}

val int : int -> value
(** [Int (Int64.of_int n)]. *)

val entity : ?unindexed:string list -> key -> (string * value) list -> entity
(** A top-level entity. *)

val equal_value : value -> value -> bool
(** Structural, NaN equal to itself, entities' properties in any order and
    their [unindexed] as sets. *)

val equal_entity : entity -> entity -> bool
val pp_value : Format.formatter -> value -> unit
val pp_entity : Format.formatter -> entity -> unit

val value_to_raw : value -> V1.Value.t
(** Raises [Invalid_argument] for an entity with a duplicate property. *)

val value_of_raw : V1.Value.t -> (value, string) result
(** [meaning] (kept by the API for older clients) is not kept: a value with
    one reads as its plain value, and an entity written back loses it. NDB
    marks a compressed [BlobProperty]'s value with meaning 22 (zlib) and a
    [UserProperty]'s with 20, and python-datastore writes back the meanings
    of the values it read unchanged: rewriting such an entity whole with
    this layer drops them (an NDB model whose property is not declared
    compressed then reads the zlib bytes). Write only the properties
    changed (the [mask] of [upsert] and [update]), or leave those
    entities to their clients. An array whose elements are indexed for
    some and not others (written by another client) reads as indexed
    (python-datastore refuses it): written back, its unindexed elements
    are indexed, and one too long to be fails. *)

val entity_to_raw : entity -> V1.Entity.t
val entity_of_raw : V1.Entity.t -> (entity, string) result
val property : entity -> string -> value option

val property_path : string list -> string
(** A path to a property, through embedded entities, as masks and
    transforms take it: the names joined with [.], a name that is not
    [[A-Za-z_][A-Za-z0-9_]*] quoted with backticks (a backtick or a
    backslash in it escaped with a backslash). [property_path ["address";
    "city"]] is [address.city], the property [city] of the embedded entity
    [address]; [property_path ["a.b"]] is [`a.b`], the property named [a.b]
    (checked live: a mask [a.b] is the embedded one, [`a.b`] the other).
    Not for queries, which name properties without quotes
    ({!module-Filter}). Raises [Invalid_argument] for an empty list or
    name. *)

(** Reading entities into OCaml values. *)
module Decode : sig
  type 'a t
  (** Reads a value. *)

  type 'a properties
  (** Reads an entity's properties. *)

  val entity : 'a properties -> entity -> ('a, string) result

  val entity_exn : 'a properties -> entity -> 'a
  (** Raises [Failure] with {!val-entity}'s message. *)

  val value : 'a t -> value -> ('a, string) result

  val property : string -> 'a t -> 'a properties
  (** The property of this name; an error if absent. *)

  val property_opt : string -> 'a t -> 'a option properties
  (** [None] if absent or [Null]. *)

  val key : key properties
  (** The entity's key; an error if it has none. *)

  val return : 'a -> 'a properties
  val map : ('a -> 'b) -> 'a properties -> 'b properties
  val ( let+ ) : 'a properties -> ('a -> 'b) -> 'b properties
  val ( and+ ) : 'a properties -> 'b properties -> ('a * 'b) properties

  (** {2 Values}

      Each accepts its kind only (and fails on [Null], unless in
      {!option}). Errors name the path: [property "address.lines[2]":
      expected a string, got 42]. *)

  val any : value t
  val bool : bool t
  val int64 : int64 t

  val int : int t
  (** An integer that fits in an [int]. *)

  val float : float t
  (** A double, or an integer. *)

  val string : string t
  val blob : string t

  val timestamp : Ptime.t t
  (** A timestamp, or an integer of microseconds since the epoch (as a
      projection query gives it). *)

  val key_value : key t
  val geo_point : (float * float) t
  val option : 'a t -> 'a option t
  val list : 'a t -> 'a list t

  val embedded : 'a properties -> 'a t
  (** An embedded entity, its properties read with the decoder. *)

  val custom : string -> (value -> 'a option) -> 'a t
  (** [custom expected f]: an error naming [expected] when [f] gives
      [None]. *)
end

(** {1 Results} *)

type cursor
(** A position in a query's results (bytes, opaque). *)

val cursor_to_string : cursor -> string
(** URL-safe base64, for a web page's next link. *)

val cursor_of_string : string -> (cursor, string) result
(** Base64, URL-safe or not. *)

val cursor_to_raw : cursor -> string
(** The bytes, as the generated layer takes them. *)

val cursor_of_raw : string -> cursor

type entity_result = {
  entity : entity;
  version : int64;
      (** Increases with each change of the entity: for {!Version}. *)
  create_time : Ptime.t option;
  update_time : Ptime.t option;  (** For {!Update_time}. *)
  cursor : cursor option;
      (** In a query's results: the position after this one. *)
}

(** {1 Mutations} *)

(** A check against concurrent writes: the mutation applies only if the
    stored entity is still the one read. *)
type condition =
  | Version of int64  (** {!entity_result.version}. *)
  | Update_time of Ptime.t  (** {!entity_result.update_time}. *)

(** What a {!condition} that does not hold does. *)
type on_conflict =
  | Skip
      (** The mutation is not applied; its result says so
          ({!mutation_result.conflict_detected}): the API's default
          ([SERVER_VALUE]). *)
  | Fail  (** The whole commit fails ([FAIL]). *)

(** Changes applied by the server to a property, after the mutation's
    properties are written. *)
type transform =
  | Server_time  (** The time the server applies it (milliseconds). *)
  | Increment of value  (** An [Int] or a [Double]. *)
  | Maximum of value
  | Minimum of value
  | Append_missing of value list
      (** The values not already in the array, appended. *)
  | Remove_all of value list  (** Every occurrence removed. *)

module Mutation : sig
  type t
  (** One write of a commit, on one entity. *)

  val insert : ?transforms:(string * transform) list -> entity -> t
  (** The entity, which must not exist ([ALREADY_EXISTS] otherwise); its
      key may be incomplete (an id is allocated: the result's key). *)

  val upsert :
    ?mask:string list ->
    ?transforms:(string * transform) list ->
    ?condition:condition ->
    ?on_conflict:on_conflict ->
    entity ->
    t
  (** The entity, replaced whole or created; [mask]: only these properties
      written (the others kept; one in the mask but not in the entity:
      removed). A key may be incomplete. *)

  val update :
    ?mask:string list ->
    ?transforms:(string * transform) list ->
    ?condition:condition ->
    ?on_conflict:on_conflict ->
    entity ->
    t
  (** As {!upsert}, but the entity must exist ([NOT_FOUND] otherwise). *)

  val delete : ?condition:condition -> ?on_conflict:on_conflict -> key -> t
  (** Deleting an entity that does not exist succeeds. *)

  val key : t -> key

  val to_raw : t -> V1.Mutation.t
  (** Raises [Invalid_argument] (a duplicate property). *)
end

type mutation_result = {
  key : key;  (** The mutation's key, completed if it was incomplete. *)
  version : int64;
      (** The entity's version after the mutation (after a delete: a
          version, of no entity). *)
  create_time : Ptime.t option;  (** [None] after a delete. *)
  update_time : Ptime.t option;  (** [None] after a delete. *)
  conflict_detected : bool;
      (** The {!condition} did not hold (and the mutation was skipped). *)
  transform_results : value list;  (** The transforms' results, in order. *)
}

(** {1 Queries} *)

module Filter : sig
  type t

  (** Properties are named as the indexes name them, in filters, orders,
      projections and distinct on: [address.city] for the property [city]
      of an embedded entity [address], the names joined with [.] and never
      quoted (checked live: a filter on [dotted.name] finds a top-level
      property named [dotted.name], on [`dotted.name`] nothing; so the two
      are the same name to a query). [__key__] ({!key_property}) is the
      entity's key, compared with {!Key} values. *)

  val eq : string -> value -> t
  val ne : string -> value -> t
  val lt : string -> value -> t
  val le : string -> value -> t
  val gt : string -> value -> t
  val ge : string -> value -> t

  val in_ : string -> value list -> t
  (** At most 30 values, as other disjunctions. *)

  val not_in : string -> value list -> t
  (** At most 10 values. *)

  val has_ancestor : key -> t
  (** The entity of this key and its descendants. *)

  val and_ : t list -> t
  val or_ : t list -> t
  val to_raw : t -> V1.Filter.t
end

val key_property : string
(** [__key__]. *)

type direction = Ascending | Descending

module Query : sig
  type t
  (** A query of a partition. Run it with {!S.run_query}, {!S.fold_query},
      {!S.run_query_batch}, {!S.aggregate}. *)

  val kind : partition -> string -> t
  (** The entities of a kind. *)

  val kindless : partition -> t
  (** The entities of every kind (filters by key or ancestor only). *)

  val where : Filter.t -> t -> t
  (** Added to the query's filter (and). *)

  val order_by : ?direction:direction -> string -> t -> t
  (** Added after the query's orders. *)

  val project : string list -> t -> t
  (** Only these properties in the results (a projection query: its
      results are [PROJECTION] results, without key if [__key__] is not
      asked, and their timestamps integers). *)

  val keys_only : t -> t
  (** The keys only ([__key__] projected). *)

  val distinct_on : string list -> t -> t
  (** The first result for each combination of these properties' values
      (which must come first in the orders). *)

  val start_cursor : cursor -> t -> t
  val end_cursor : cursor -> t -> t
  val limit : int -> t -> t
  val offset : int -> t -> t
  val query_partition : t -> partition
  val to_raw : t -> V1.Query.t

  val of_raw : partition -> V1.Query.t -> t
  (** A query as the generated layer has it (a GQL query's parsed form). *)
end

type more_results =
  | Not_finished  (** There may be more results: ask after the cursor. *)
  | More_after_limit  (** The query is done; more results past its limit. *)
  | More_after_cursor
      (** The query is done; more results past its end cursor. *)
  | No_more_results

type batch = {
  results : entity_result list;
  end_cursor : cursor option;  (** The position after the batch. *)
  more_results : more_results;
  skipped_results : int;  (** Skipped for the offset. *)
  read_time : Ptime.t option;
}

val next_query : Query.t -> batch -> (Query.t option, string) result
(** After a batch, the query for the rest ([None] when the query is done):
    from the batch's end cursor, its offset less the results skipped, its
    limit less the results given (python-datastore's rule). An error if
    the batch is [Not_finished] but made no progress (no result, none
    skipped, the same cursor). *)

(** {1 Aggregations} *)

type aggregation =
  | Count of int64 option  (** With an upper bound ([up_to]) or not. *)
  | Sum of string
      (** Of the numbers only; [Int] unless a double was summed or it
          overflows. *)
  | Avg of string  (** A [Double], [Null] without numbers. *)

(** {1 Errors} *)

val is_not_found : exn -> bool
(** [NOT_FOUND]: an update of a missing entity, a missing database. *)

val is_already_exists : exn -> bool
(** [ALREADY_EXISTS]: an insert of an entity that exists. *)

val is_aborted : exn -> bool
(** [ABORTED] (HTTP 409): a transaction's conflict, or contention. *)

val is_failed_precondition : exn -> bool
(** [FAILED_PRECONDITION]: a query that needs an index (its message says
    which). *)

val is_invalid_argument : exn -> bool
(** [INVALID_ARGUMENT]: an indexed string over 1,500 bytes, an entity too
    big... *)

(** {1 Runners} *)

module type RUNNER = Gcloud_services_runner.RUNNER
(** What the layer needs from a runner ({!Gcloud_services_runner.RUNNER}). *)

(** How reads see the data. *)
type read =
  | Strong  (** The latest data (the default). *)
  | Eventual  (** Maybe not the latest, maybe faster. *)
  | At of Ptime.t
      (** As it was then (within the past hour, to the microsecond; further
          back with point-in-time recovery). *)

type gql_binding = Value of value | Cursor of cursor

module type S = sig
  type 'a io
  type client

  val partition :
    ?project:string ->
    ?database:string ->
    ?namespace:string ->
    client ->
    partition io
  (** The client's project ({!Gcloud_services_runner.RUNNER.default_project})
      unless [project]. *)

  (** {1 Lookups} *)

  val lookup :
    ?read:read ->
    ?mask:string list ->
    client ->
    key list ->
    (key * entity_result option) list io
  (** The entities of these keys (complete, of one project and database),
      in the order asked, a key asked twice read once; [mask]: these
      properties only. By 1,000 keys a request (Datastore's limit); the keys
      Datastore defers are asked again, at most 128 rounds (as
      python-datastore), then an error. *)

  val get :
    ?read:read -> ?mask:string list -> client -> key -> entity_result option io

  (** {1 Ids} *)

  val allocate_ids : client -> key list -> key list io
  (** Ids for incomplete keys, in order: the keys completed. *)

  val reserve_ids : client -> key list -> unit io
  (** Complete keys whose numeric ids Datastore must not allocate. *)

  (** {1 Mutations}

      None is retried but after rate limits (it may have been applied). *)

  val commit :
    ?atomic:bool -> client -> Mutation.t list -> mutation_result list io
  (** The mutations (of one project and database), in order, a result
      each. [atomic] (default [true]): all or none, in a transaction of the
      commit alone; [false]: each on its own ([NON_TRANSACTIONAL], an
      entity at most once). No request for an empty list. *)

  val insert :
    ?transforms:(string * transform) list ->
    client ->
    entity ->
    mutation_result io
  (** Fails with [ALREADY_EXISTS] ({!Gcloud_datastore.is_already_exists}) if
      it exists. *)

  val upsert :
    ?mask:string list ->
    ?transforms:(string * transform) list ->
    ?condition:condition ->
    ?on_conflict:on_conflict ->
    client ->
    entity ->
    mutation_result io

  val update :
    ?mask:string list ->
    ?transforms:(string * transform) list ->
    ?condition:condition ->
    ?on_conflict:on_conflict ->
    client ->
    entity ->
    mutation_result io
  (** Fails with [NOT_FOUND] if it does not exist. *)

  val delete :
    ?condition:condition ->
    ?on_conflict:on_conflict ->
    client ->
    key ->
    mutation_result io

  (** {1 Queries} *)

  val run_query_batch : ?read:read -> client -> Query.t -> batch io
  (** One request: a batch of results, maybe not all of them
      ({!Gcloud_datastore.next_query}). *)

  val run_query : ?read:read -> client -> Query.t -> entity_result list io
  (** All the results, held in memory: give the query a limit, or use
      {!fold_query}. *)

  val fold_query :
    ?read:read ->
    client ->
    Query.t ->
    ('a -> entity_result -> 'a io) ->
    'a ->
    'a io
  (** The results, a batch at a time ({!Gcloud_datastore.next_query}).
      Without [read] [At], each batch reads the latest data. *)

  val run_gql :
    ?read:read ->
    ?allow_literals:bool ->
    ?named:(string * gql_binding) list ->
    ?positional:gql_binding list ->
    client ->
    partition ->
    string ->
    entity_result list io
  (** A GQL query's results (all of them: the batches after the first run
      the query as Datastore parsed it). Values are bound ([@name] in
      [named], [@1] in [positional]): a literal in the query is refused
      unless [allow_literals] (default [false], the API's default: building
      a query string from data invites GQL injection). Raises
      [Invalid_argument] if a name is bound twice. *)

  val aggregate :
    ?read:read ->
    client ->
    Query.t ->
    (string * aggregation) list ->
    (string * value) list io
  (** At most 5 aggregations, by alias, in the order given. *)

  val count : ?up_to:int64 -> ?read:read -> client -> Query.t -> int64 io

  (** {1 Transactions} *)

  type transaction
  (** Reads in a transaction, and mutations buffered until it commits. *)

  val run_transaction :
    ?max_attempts:int ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    client ->
    partition ->
    (transaction -> 'a io) ->
    'a io
  (** [run_transaction client p f]: begins a read-write transaction in
      [p]'s database, runs [f] (its reads and its mutations, which are
      buffered: reads do not see them, they see the data as it was when the
      transaction began), then commits [f]'s mutations (a commit is sent
      even without any, as Google's clients do: it ends the transaction and
      releases its locks). If [f] or the
      commit fails with [ABORTED] (a conflict), the transaction is rolled
      back and the whole runs again, at most [max_attempts] times in all
      (default 5), the next transaction naming the previous one
      ([previousTransaction]), after a random delay up to [backoff]
      (default 1 s, times 2 each attempt, at most 30 s). After the last
      attempt, the last [ABORTED] error. Any other failure, and a
      cancellation, rolls the transaction back and goes on: [f] may run
      several times, so it should have no other effect. The rollback, which runs
      protected from cancellation, is one attempt (not retried, not even
      after a 429) of at most 10 s, plus a token refresh if one is due; its
      failure is ignored (the transaction expires). A commit whose
      answer is lost is not retried (it may have been applied). Limits: 270
      s per transaction, 60 s idle, 10 MiB.

      The handle belongs to [f]'s run: once [f] has returned or failed
      (before the commit or the rollback is sent), any use of it raises
      [Invalid_argument] (a read fails with it), rather than a write being
      dropped. Other fibres may use it while [f] runs (reads run
      concurrently in the transaction; mutations are buffered in the order
      made), but only until [f] returns: a fibre that outlives [f] gets
      [Invalid_argument]. A transaction begun inside [f] is another one, not
      nested: it does not see [f]'s mutations, and it may wait on the locks
      [f]'s transaction holds, which cannot be released before [f] returns:
      do not. *)

  val run_read_only :
    ?read_time:Ptime.t -> client -> partition -> (transaction -> 'a io) -> 'a io
  (** A read-only transaction: consistent reads (at [read_time] if given),
      no mutations ([Invalid_argument]), run once (its commit sent, as for
      {!run_transaction}). The handle is usable while [f] runs only, as
      {!run_transaction}'s. *)

  module Tx : sig
    val lookup :
      ?mask:string list ->
      transaction ->
      key list ->
      (key * entity_result option) list io

    val get : ?mask:string list -> transaction -> key -> entity_result option io
    val run_query : transaction -> Query.t -> entity_result list io

    val aggregate :
      transaction ->
      Query.t ->
      (string * aggregation) list ->
      (string * value) list io

    val mutate : transaction -> Mutation.t -> unit
    (** Buffered, sent with the commit. Raises [Invalid_argument] for an
        incomplete key (its id would be lost: {!allocate_ids} first), a
        key of another database, or in a read-only transaction. *)

    val insert :
      ?transforms:(string * transform) list -> transaction -> entity -> unit

    val upsert :
      ?mask:string list ->
      ?transforms:(string * transform) list ->
      ?condition:condition ->
      ?on_conflict:on_conflict ->
      transaction ->
      entity ->
      unit

    val update :
      ?mask:string list ->
      ?transforms:(string * transform) list ->
      ?condition:condition ->
      ?on_conflict:on_conflict ->
      transaction ->
      entity ->
      unit

    val delete :
      ?condition:condition ->
      ?on_conflict:on_conflict ->
      transaction ->
      key ->
      unit

    val id : transaction -> string
    (** The API's transaction id (bytes), for the generated layer. *)
  end
end

module Make (R : RUNNER) :
  S with type 'a io = 'a R.io and type client = R.client

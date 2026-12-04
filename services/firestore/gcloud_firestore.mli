(** Firestore (Native mode): documents, queries, batched writes and
    transactions, over the REST API ([gcloud-api-firestore.v1],
    {!Gcloud_firestore_v1}).

    Instances: [Gcloud_firestore_lwt], [Gcloud_firestore_eio],
    [Gcloud_firestore_async] ({!Make} applied to a runner, with streams of
    documents). Failures are {!Gcloud_runtime.exception-Error}, in the
    runner's I/O; references, field paths and writes that cannot be valid
    raise [Invalid_argument] when built (the operations taking them fail with
    it, before any request).

    {b References.} A {!type-database} is a project and a database id
    ([(default)] or a named database); a {!type-collection} and a {!type-doc} are paths
    in it ([users], [users/alice], [users/alice/posts]). They are values,
    built without I/O ({!val-collection}, {!val-doc}, {!subcollection}); {!S.database}
    takes the client's project. Ids are checked as Firestore documents them:
    valid UTF-8, at most 1,500 bytes, no [/], not [.] nor [..], not
    [__.*__]. In URLs, names are percent-encoded but for unreserved
    characters and slashes, by the generated operations
    ({!Gcloud_runtime.path_strict}, for every operation of the Firestore
    API): Firestore reads a [+] in a path as a space, and a final [:verb] as
    a method (checked live: [GET .../pl+us] reads [pl us],
    [GET .../x:commit] answers [{}]), and decodes the escapes ([%2B],
    [%3A], [%28default%29]).

    {b Values.} {!value} maps Firestore's values ({!Gcloud_firestore_v1.Value}):
    64-bit integers, doubles (NaN and the infinities included), timestamps
    (microseconds: finer is truncated, as Firestore does when it stores
    them), bytes, references, geo points, arrays, maps and vectors.
    {!Decode} reads documents into OCaml values.

    {b Retries.} Reads (get, queries, aggregations, lists) and
    [beginTransaction] and [rollback] are retried after transport errors and
    5xx, as Google's clients do ([firestore_grpc_service_config.json]:
    [UNAVAILABLE], [INTERNAL], [DEADLINE_EXCEEDED]); [commit] and
    [batchWrite] only after rate limits (429): Google's config also retries
    a commit after [UNAVAILABLE], which may have been applied (an increment
    twice). Transactions are retried as a whole after [ABORTED]
    ({!S.run_transaction}).

    {b REST only.} No real-time listeners: [Listen] (and [Write]) are
    bidirectional gRPC streams, which this library does not have; polling
    is no substitute and is not offered. Query results come back whole in
    one response (a JSON array, held in memory): {!S.run_query} for small
    results, {!S.fold_query} pages by cursor for large ones.

    {b Generated layer.} Indexes, databases, backups, exports, partition
    queries, explain, pipelines: {!Gcloud_firestore_v1}, run with the same
    client and the runner's [run]; {!database_name}, {!doc_name} and the
    [to_raw]/[of_raw] functions give what it needs. *)

module V1 = Gcloud_firestore_v1

(** {1 References} *)

type database = private { project : string; database : string }
(** [projects/P/databases/D]. *)

val database : ?database:string -> string -> database
(** [database ~database:"orders" project]; [database] defaults to
    [(default)]. Raises [Invalid_argument] unless the project id is made of
    lowercase letters, digits and hyphens, not starting or ending with a
    hyphen (Resource Manager's syntax, but for its length and first letter:
    older ids and project numbers pass), possibly after a domain and a colon
    ([example.com:name], the legacy domain-scoped ids); or unless the
    database id is [(default)] or 4 to 63 lowercase letters, digits and
    hyphens, starting with a letter and not ending with a hyphen. Both are
    also percent-encoded in the paths the layer writes. *)

val database_name : database -> string
(** [projects/P/databases/D]. *)

type collection
(** A collection: its database and path ([users], [users/alice/posts]). *)

type doc
(** A document: its database and path ([users/alice]). *)

val check_id : string -> unit
(** Raises [Invalid_argument] unless the string is a valid collection or
    document id (above). *)

val collection : database -> string -> collection
(** [collection db "users"], or a path of an odd number of ids
    ([users/alice/posts]). *)

val doc : collection -> string -> doc
(** [doc users "alice"]. *)

val subcollection : doc -> string -> collection

val doc_of_path : database -> string -> doc
(** [doc_of_path db "users/alice"]: an even number of ids. *)

val doc_id : doc -> string
val collection_id : collection -> string
val parent : doc -> collection

val parent_doc : collection -> doc option
(** [None] for a top-level collection. *)

val doc_database : doc -> database
val collection_database : collection -> database

val doc_path : doc -> string
(** [users/alice]. *)

val collection_path : collection -> string

val doc_name : doc -> string
(** [projects/P/databases/D/documents/users/alice]: the API's name. *)

val doc_of_name : string -> (doc, string) result
(** A document's full name, as the API gives it (ids then follow the API's
    rules only: [__id7__], for one, is the name Firestore gives a document
    imported from Datastore with a numeric id). *)

val equal_doc : doc -> doc -> bool
val compare_doc : doc -> doc -> int
val pp_doc : Format.formatter -> doc -> unit

(** {1 Values} *)

type value =
  | Null
  | Bool of bool
  | Int of int64
  | Double of float  (** NaN and the infinities included. *)
  | Timestamp of Ptime.t
      (** Stored to the microsecond: finer is truncated when written. *)
  | String of string  (** UTF-8. *)
  | Bytes of string
  | Reference of doc
  | Geo_point of { latitude : float; longitude : float }
  | Array of value list  (** An array cannot hold an array directly. *)
  | Map of (string * value) list
      (** Keys are distinct (a duplicate raises [Invalid_argument] when
          written); read back sorted by key. *)
  | Vector of float list
      (** A vector embedding: stored as Firestore stores them, a map
          [{__type__: "__vector__", value: [...]}] (read back as [Vector]). *)

val int : int -> value
(** [Int (Int64.of_int n)]. *)

val equal_value : value -> value -> bool
(** Structural, NaN equal to itself, maps in any order. *)

val pp_value : Format.formatter -> value -> unit

val value_to_raw : value -> V1.Value.t
(** Raises [Invalid_argument] for a map with a duplicate key. *)

val value_of_raw : V1.Value.t -> (value, string) result
(** An error for a reference that is not a document name, and for the
    values of pipelines (function, field and variable references), which no
    document holds. *)

type fields = (string * value) list
(** A document's fields, or a map's entries. *)

(** {1 Field paths} *)

module Field_path : sig
  type t
  (** A path to a field: names, from the document's top level. *)

  val v : string list -> t
  (** [v ["address"; "city"]]. Raises [Invalid_argument] if the list or a
      name is empty, or a name is not UTF-8 or longer than 1,500 bytes. *)

  val of_string : string -> t
  (** The API's syntax: names separated by [.], a name that is not
      [[A-Za-z_][A-Za-z0-9_]*] quoted with backticks, a backtick or a
      backslash inside escaped with a backslash: [address.city],
      [`first.name`], [`a\`b`]. Raises [Invalid_argument] otherwise. *)

  val parse : string -> (t, string) result
  (** {!of_string}'s result. *)

  val to_string : t -> string
  (** The API's syntax ({!of_string} reads it back). *)

  val names : t -> string list

  val document_id : t
  (** [__name__]: the document's name, for queries' filters, orders and
      cursors (its value a {!Reference}). Ordering by it alone in
      descending order needs an index (checked live:
      [FAILED_PRECONDITION]). *)

  val equal : t -> t -> bool
  val compare : t -> t -> int
  val pp : Format.formatter -> t -> unit
end

val field : fields -> Field_path.t -> value option
(** The value at a path (through maps). *)

(** {1 Documents} *)

type document = {
  doc : doc;
  fields : fields;  (** Sorted by name. *)
  create_time : Ptime.t option;
  update_time : Ptime.t option;  (** For a precondition ({!Update_time}). *)
}

val document_of_raw : V1.Document.t -> (document, string) result

(** Reading documents into OCaml values. *)
module Decode : sig
  type 'a t
  (** Reads a value. *)

  type 'a fields
  (** Reads a document's fields (or a map's entries). *)

  val document : 'a fields -> document -> ('a, string) result

  val document_exn : 'a fields -> document -> 'a
  (** Raises [Failure] with {!val-document}'s message. *)

  val fields : 'a fields -> (string * value) list -> ('a, string) result
  val value : 'a t -> value -> ('a, string) result

  val field : string -> 'a t -> 'a fields
  (** The field of this name; an error if absent. *)

  val field_opt : string -> 'a t -> 'a option fields
  (** [None] if absent or [Null]. *)

  val return : 'a -> 'a fields
  val map : ('a -> 'b) -> 'a fields -> 'b fields
  val ( let+ ) : 'a fields -> ('a -> 'b) -> 'b fields
  val ( and+ ) : 'a fields -> 'b fields -> ('a * 'b) fields

  (** {2 Values}

      Each accepts its kind only (and fails on [Null], unless in
      {!option}). Errors name the path: [field "address.lines[2]":
      expected a string, got 42]. *)

  val any : value t
  val bool : bool t
  val int64 : int64 t

  val int : int t
  (** An integer that fits in an [int]. *)

  val float : float t
  (** A double, or an integer (Firestore compares them as numbers). *)

  val string : string t
  val bytes : string t
  val timestamp : Ptime.t t
  val reference : doc t
  val geo_point : (float * float) t
  val vector : float list t
  val option : 'a t -> 'a option t
  val list : 'a t -> 'a list t

  val entries : 'a t -> (string * 'a) list t
  (** A map's entries, each read with the decoder. *)

  val record : 'a fields -> 'a t
  (** A map, its entries read as a document's fields. *)

  val custom : string -> (value -> 'a option) -> 'a t
  (** [custom expected f]: an error naming [expected] when [f] gives
      [None]. *)
end

(** {1 Writes} *)

type precondition =
  | Exists of bool  (** The document must exist ([true]) or not. *)
  | Update_time of Ptime.t
      (** The document must exist and have been last updated then
          ({!document.update_time}). *)

(** Changes applied by the server, after the write's fields are set. *)
type transform =
  | Server_timestamp  (** The time the server applies the write. *)
  | Increment of value  (** An [Int] or a [Double]; a missing field is 0. *)
  | Maximum of value
  | Minimum of value
  | Array_union of value list
      (** Appends the values not already there (array union). *)
  | Array_remove of value list  (** Removes every occurrence. *)

type change =
  | Set of value
  | Delete  (** The field is removed. *)
  | Transform of transform

type merge =
  | All
      (** Every field of the data, down to the leaves of maps (the others
          kept): set with merge, as the official clients' [merge: true]. *)
  | Fields of Field_path.t list
      (** These fields only (absent from the data: removed); other fields of
          the data are not written. *)

module Write : sig
  type t
  (** One write of a commit: on one document. *)

  val create : ?transforms:(Field_path.t * transform) list -> doc -> fields -> t
  (** The document, which must not exist ([ALREADY_EXISTS] otherwise). *)

  val set :
    ?merge:merge ->
    ?transforms:(Field_path.t * transform) list ->
    doc ->
    fields ->
    t
  (** The document, replaced whole (or created); with [merge], only some of
      its fields. *)

  val update :
    ?precondition:precondition -> doc -> (Field_path.t * change) list -> t
  (** These fields of the document, which must exist ([NOT_FOUND]
      otherwise), unless [precondition] says otherwise. Raises
      [Invalid_argument] if the list is empty, or a path is given twice or
      is a prefix of another. *)

  val delete : ?precondition:precondition -> doc -> t
  (** Deleting a document that does not exist succeeds, unless
      [precondition]. Its subcollections are not deleted. *)

  val doc : t -> doc

  val to_raw : t -> V1.Write.t
  (** Raises [Invalid_argument] (a map with a duplicate key). *)
end

type write_result = {
  update_time : Ptime.t option;
      (** The document's update time once written ([None] after a delete;
          the previous one if the write changed nothing: the API's
          [WriteResult]). *)
  transform_results : value list;
      (** The transforms' results, in order (a server timestamp, the
          incremented value...). *)
}

(** {1 Queries} *)

module Filter : sig
  type t

  val eq : Field_path.t -> value -> t
  (** [Null] and [Double nan] become the unary [IS_NULL] and [IS_NAN] (an
      equality with them matches nothing). *)

  val ne : Field_path.t -> value -> t
  (** Also matches nothing where the field is absent; [Null] and NaN as
      {!eq}. *)

  val lt : Field_path.t -> value -> t
  val le : Field_path.t -> value -> t
  val gt : Field_path.t -> value -> t
  val ge : Field_path.t -> value -> t
  val array_contains : Field_path.t -> value -> t
  val array_contains_any : Field_path.t -> value list -> t
  val in_ : Field_path.t -> value list -> t
  val not_in : Field_path.t -> value list -> t
  val is_null : Field_path.t -> t
  val is_not_null : Field_path.t -> t
  val is_nan : Field_path.t -> t
  val is_not_nan : Field_path.t -> t
  val and_ : t list -> t

  val or_ : t list -> t
  (** Firestore allows at most 30 disjunctions once the filter is in
      disjunctive normal form ([in_] and [array_contains_any] count one per
      value). *)
end

type direction = Ascending | Descending

module Query : sig
  type t
  (** A structured query: what to read and how; run it with
      {!S.run_query}, {!S.fold_query}, {!S.aggregate}. *)

  val collection : collection -> t
  (** The documents of a collection. *)

  val collection_group : ?parent:doc -> database -> string -> t
  (** The documents of every collection with this id in the database (under
      [parent] only, with it). *)

  val where : Filter.t -> t -> t
  (** Added to the query's filter (and). *)

  val order_by : ?direction:direction -> Field_path.t -> t -> t
  (** Added after the query's orders; [Ascending] by default. A document
      without the field is not a result. *)

  val select : Field_path.t list -> t -> t
  (** Only these fields in the results ([[]]: none, the names only). *)

  val limit : int -> t -> t

  val limit_to_last : int -> t -> t
  (** The last results: the query runs with its orders reversed and its
      cursors swapped, and the results are reversed back (as the official
      clients do). Needs an order. *)

  val offset : int -> t -> t

  (** Cursors: positions by the values of the query's orders, in order (a
      prefix of them). *)

  val start_at : value list -> t -> t
  val start_after : value list -> t -> t
  val end_at : value list -> t -> t
  val end_before : value list -> t -> t

  val start_after_document : document -> t -> t
  (** The cursor of a document: its values of the query's orders, and its
      name. The orders are completed as Firestore (Standard edition)
      completes them (StructuredQuery's [orderBy]): after the orders given,
      the fields of inequality filters not among them, in the order of
      their paths, then the document's name, all in the direction of the
      last order given (ascending without one). The completed orders are
      sent with the cursor. *)

  val start_at_document : document -> t -> t
  val end_at_document : document -> t -> t
  val end_before_document : document -> t -> t

  val parent : t -> string
  (** The API's parent ([projects/P/databases/D/documents] or a document's
      name). *)

  val database : t -> database

  val to_raw : t -> V1.Structured_query.t
  (** Raises [Invalid_argument] for [limit_to_last] without order. *)
end

(** {1 Aggregations} *)

type aggregation =
  | Count of int64 option  (** With an upper bound ([up_to]) or not. *)
  | Sum of Field_path.t
      (** Of the numbers only; [Int] unless a double was summed or it overflows. *)
  | Avg of Field_path.t  (** A [Double], [Null] without numbers. *)

(** {1 Errors} *)

val is_not_found : exn -> bool
(** [NOT_FOUND]: an update of a missing document, a missing database. *)

val is_already_exists : exn -> bool
(** [ALREADY_EXISTS]: a create of a document that exists. *)

val is_aborted : exn -> bool
(** [ABORTED] (HTTP 409): a transaction's conflict, or a write that waited
    too long for a transaction's lock ("Too much contention"). *)

val is_failed_precondition : exn -> bool
(** [FAILED_PRECONDITION]: an {!Update_time} precondition that does not hold,
    a query that needs an index (its message has the link to create it). *)

(** {1 Runners} *)

module type RUNNER = Gcloud_services_runner.RUNNER
(** What the layer needs from a runner: [Gcloud_lwt.Runner] and the like,
    the client's default project, and a way to clean up after a failure
    whatever it is, cancellation included
    ({!Gcloud_services_runner.RUNNER}). *)

type transaction_mode =
  | Optimistic
      (** Reads take no lock; the commit fails with [ABORTED] if a document
          read was written since. *)
  | Pessimistic
      (** Reads lock the documents (the default of Native databases): a
          concurrent write waits (up to about 20 s, then [ABORTED]:
          measured live). *)

module type S = sig
  type 'a io
  type client

  val database : ?project:string -> ?database:string -> client -> database io
  (** The client's project ({!Gcloud_firestore.RUNNER.default_project}) unless [project]. *)

  (** {1 Reading documents} *)

  val get :
    ?mask:Field_path.t list ->
    ?read_time:Ptime.t ->
    client ->
    doc ->
    document option io
  (** The document, [None] if it does not exist. [mask]: these fields only.
      [read_time]: as it was then (within the past hour, to the
      microsecond; further back with point-in-time recovery). *)

  val exists : client -> doc -> bool io

  val get_all :
    ?mask:Field_path.t list ->
    ?read_time:Ptime.t ->
    client ->
    doc list ->
    (doc * document option) list io
  (** Several documents of one database in one request ([batchGet]), in the
      order asked, a document asked twice read once. Raises
      [Invalid_argument] for documents of several databases. *)

  val fold_documents :
    ?page_size:int ->
    ?mask:Field_path.t list ->
    ?read_time:Ptime.t ->
    ?show_missing:bool ->
    client ->
    collection ->
    ('a -> document -> 'a io) ->
    'a ->
    'a io
  (** The documents of a collection, by id, a page at a time
      ([listDocuments]). [show_missing]: also the documents that do not
      exist but have subcollections (no fields, no times). *)

  val list_documents_op :
    ?page_size:int ->
    ?mask:Field_path.t list ->
    ?read_time:Ptime.t ->
    ?show_missing:bool ->
    collection ->
    (V1.List_documents_response.t, V1.Document.t) Gcloud_runtime.Page.t
    Gcloud_runtime.op
  (** The first page's request, for the runners' [items] (the instances'
      streams). *)

  val fold_collection_ids :
    ?page_size:int ->
    ?read_time:Ptime.t ->
    client ->
    [ `Root of database | `Doc of doc ] ->
    ('a -> string -> 'a io) ->
    'a ->
    'a io
  (** The ids of the collections at the top of a database, or under a
      document. *)

  (** {1 Writing documents}

      Each is a commit of one write ({!commit}); none is retried but after
      rate limits. *)

  val create :
    ?transforms:(Field_path.t * transform) list ->
    client ->
    doc ->
    fields ->
    write_result io
  (** Fails with [ALREADY_EXISTS] ({!Gcloud_firestore.is_already_exists}) if it exists. *)

  val set :
    ?merge:merge ->
    ?transforms:(Field_path.t * transform) list ->
    client ->
    doc ->
    fields ->
    write_result io

  val update :
    ?precondition:precondition ->
    client ->
    doc ->
    (Field_path.t * change) list ->
    write_result io
  (** Fails with [NOT_FOUND] if it does not exist (unless [precondition]),
      [FAILED_PRECONDITION] if an {!Gcloud_firestore.Update_time} does not hold. *)

  val delete : ?precondition:precondition -> client -> doc -> unit io

  val commit :
    client -> database -> Write.t list -> (Ptime.t * write_result list) io
  (** Atomically: all the writes or none; the commit time and a result per
      write. There is no limit on the number of writes (since 2023), but a
      request is at most 10 MiB, and a document takes at most 500 field
      transforms per commit. Raises [Invalid_argument] for a write in
      another database. *)

  val batch_write :
    client ->
    database ->
    Write.t list ->
    (write_result, Gcloud_runtime.api_error) result list io
  (** Not atomically ([batchWrite]): each write succeeds or fails on its
      own, in any order; a result per write. A document may be written once
      per call. Fails (an unexpected response) unless the answer has one
      status and one result per write. *)

  (** {1 Queries} *)

  val run_query : ?read_time:Ptime.t -> client -> Query.t -> document list io
  (** All the results, in one response, held in memory: give the query a
      limit, or use {!fold_query}. *)

  val fold_query :
    ?page_size:int ->
    ?read_time:Ptime.t ->
    client ->
    Query.t ->
    ('a -> document -> 'a io) ->
    'a ->
    'a io
  (** The results, [page_size] at a time (default 500): each page a query
      starting after the last document of the previous one
      ({!Gcloud_firestore.Query.start_after_document}), so that only a page is held at a
      time; each page, the first included, sent with the orders
      completed (as {!Gcloud_firestore.Query.start_after_document}
      completes them), so that the pages follow one order. Without [read_time], each page reads the latest
      data (a
      document changed in between may be skipped or seen twice: give a
      [read_time] for a snapshot, within the past hour). The query's own
      limit and offset are kept; [limit_to_last] is refused
      ([Invalid_argument]). With [select], the fields of the orders are
      read too, for the cursors, and taken away from the documents given
      to [f]. *)

  val aggregate :
    ?read_time:Ptime.t ->
    client ->
    Query.t ->
    (string * aggregation) list ->
    (string * value) list io
  (** At most 5 aggregations, by alias (letters, digits, [_], not starting
      with a digit), in the order given. The query's limit applies (the
      count of at most the first N). With a [Sum] or an [Avg], every
      aggregation of the call counts only the documents that have the
      fields summed or averaged (checked live: [Count] with [Sum] of a
      field that one document lacks counts one less): ask for a count
      alone for all of them. *)

  val count :
    ?up_to:int64 -> ?read_time:Ptime.t -> client -> Query.t -> int64 io

  (** {1 Transactions} *)

  type transaction
  (** Reads in a transaction, and writes buffered until it commits. *)

  val run_transaction :
    ?max_attempts:int ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    ?mode:transaction_mode ->
    client ->
    database ->
    (transaction -> 'a io) ->
    'a io
  (** [run_transaction client db f]: begins a read-write transaction, runs
      [f] (its reads, then its writes: a read after a write raises
      [Invalid_argument]), then commits [f]'s writes. If [f] or the commit
      fails with [ABORTED] (a conflict), the transaction is rolled back and
      the whole runs again, at most [max_attempts] times in all (default 5,
      as Google's clients), the next transaction naming the previous one
      ([retry_transaction], which keeps its priority), after a random delay
      up to [backoff] (default 1 s, times 2 each attempt, at most 30 s: Go's
      client's). After the last attempt, the last [ABORTED] error. Any other
      failure (of [f], a read, the commit), and a cancellation, rolls the
      transaction back and goes on: [f] may run several times, so it should
      have no other effect. The rollback, which runs protected from
      cancellation, is one attempt (not retried, not even after a 429) of at
      most 10 s, plus a token refresh if one is due; its failure is
      ignored (the transaction expires). A commit whose answer is lost is not retried
      (it may have been applied). [mode]: the database's by default
      ([Pessimistic] for Native databases). Limits: 270 s per
      transaction, 60 s idle.

      The handle belongs to [f]'s run: once [f] has returned or failed
      (before the commit or the rollback is sent), any use of it raises
      [Invalid_argument] (a read fails with it), rather than a write being
      dropped. Other fibres may use it while [f] runs (reads run
      concurrently in the transaction; writes are buffered in the order
      made), but only until [f] returns: a fibre that outlives [f] gets
      [Invalid_argument]. A transaction begun inside [f] is another one, not
      nested: it does not see [f]'s writes, and it may wait on the locks
      [f]'s transaction holds, which cannot be released before [f] returns:
      do not. *)

  val run_read_only :
    ?read_time:Ptime.t -> client -> database -> (transaction -> 'a io) -> 'a io
  (** A read-only transaction: consistent reads (at [read_time] if given),
      no writes ([Invalid_argument]), no locks, run once. The handle is
      usable while [f] runs only, as {!run_transaction}'s. *)

  module Tx : sig
    val get :
      ?mask:Field_path.t list -> transaction -> doc -> document option io

    val get_all :
      ?mask:Field_path.t list ->
      transaction ->
      doc list ->
      (doc * document option) list io

    val run_query : transaction -> Query.t -> document list io

    val aggregate :
      transaction ->
      Query.t ->
      (string * aggregation) list ->
      (string * value) list io

    val write : transaction -> Write.t -> unit
    (** Buffered, sent with the commit. *)

    val create :
      ?transforms:(Field_path.t * transform) list ->
      transaction ->
      doc ->
      fields ->
      unit

    val set :
      ?merge:merge ->
      ?transforms:(Field_path.t * transform) list ->
      transaction ->
      doc ->
      fields ->
      unit

    val update :
      ?precondition:precondition ->
      transaction ->
      doc ->
      (Field_path.t * change) list ->
      unit

    val delete : ?precondition:precondition -> transaction -> doc -> unit

    val id : transaction -> string
    (** The API's transaction id (bytes), for the generated layer. *)
  end
end

module Make (R : RUNNER) :
  S with type 'a io = 'a R.io and type client = R.client

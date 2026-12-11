(** BigQuery: queries, typed rows, datasets and tables, loading data and
    jobs, over the generated API ([gcloud-api-bigquery.v2],
    {!Gcloud_bigquery_v2}).

    The pure part (types, values, rows, parameters, schemas) is here; the
    operations are {!S}, implemented once over a runner by {!Make}, with
    instances [Gcloud_bigquery_lwt], [Gcloud_bigquery_eio] and
    [Gcloud_bigquery_async].

    Everything here goes through the REST API ([jobs.query],
    [jobs.getQueryResults], [tabledata.list]: rows as JSON), one page at a
    time. The BigQuery Storage Read API, gRPC only, reads a table's rows
    in parallel streams of Avro blocks: its reader is
    [Gcloud_bigquery_storage] ([gcloud-bigquery-storage], with an
    instance per runner), which gives the same {!Row.t}s and {!Value.t}s
    as this module ({!Schema.of_avro}). The Storage Write API is not
    covered: loading is by [insertAll] or load jobs.

    Failures are {!Gcloud_runtime.Error} (API errors, timeouts), except a
    job that ends with an error: {!Gcloud_bigquery.exception-Job_failed}. *)

module V2 = Gcloud_bigquery_v2

(** {1 Types} *)

(** GoogleSQL types. *)
module Type : sig
  type t =
    | Bool
    | Int64
    | Float64
    | Numeric
    | Bignumeric
    | String
    | Bytes
    | Timestamp
    | Date
    | Time
    | Datetime
    | Geography
    | Json
    | Interval
    | Range of t  (** [RANGE<DATE>], [RANGE<DATETIME>], [RANGE<TIMESTAMP>]. *)
    | Array of t  (** A [REPEATED] field in a schema. *)
    | Struct of field list  (** A [RECORD] in a schema. *)
    | Other of string
        (** A type not known here, as the API names it: values of this type
            are read as {!Value.String} when the API sends a string. *)

  and field = {
    name : string;
    type_ : t;
    required : bool;
        (** Mode [REQUIRED] (else [NULLABLE], or [REPEATED] for an [Array]). *)
    description : string option;
  }

  val field : ?required:bool -> ?description:string -> string -> t -> field

  val to_string : t -> string
  (** As in GoogleSQL: [ARRAY<STRUCT<a INT64, b STRING>>]. *)

  val of_name : string -> t
  (** A scalar type from its name in schemas, legacy names included
      ([INTEGER], [FLOAT], [BOOLEAN]; [BIGDECIMAL], [DECIMAL]); [RECORD] and
      [STRUCT] are [Struct []]; unknown names are [Other]. *)

  val equal : t -> t -> bool
  val pp : Format.formatter -> t -> unit
end

(** Table and result schemas. *)
module Schema : sig
  type t = Type.field list

  val of_raw : V2.Table_schema.t -> t
  (** Mode [REPEATED] becomes [Array]; legacy type names are read
      ({!Type.of_name}); a [RANGE]'s element type is its
      [rangeElementType]. *)

  val to_raw : t -> V2.Table_schema.t
  (** Standard names ([INT64], [FLOAT64], [BOOL], [STRUCT]). Raises
      [Invalid_argument] for what a table cannot hold: an array of arrays,
      an [Other] type. For members not here (policy tags, [maxLength],
      precision, collation, default values), edit the result. *)

  val of_avro : string -> (t, string) result
  (** The columns of BigQuery's Avro schema of rows (its JSON text), as
      the Storage Read API ([gcloud-bigquery-storage]) and Avro
      exports give it: a record whose fields are the columns. A union with
      ["null"] is a nullable column; [long] is INT64, [double] FLOAT64,
      [boolean] BOOL, [bytes] BYTES, [string] STRING; logical types
      [timestamp-micros] (TIMESTAMP), [time-micros] (TIME), [date] (DATE),
      [datetime] on a string and [local-timestamp-micros] (DATETIME),
      [decimal] (NUMERIC up to precision 38 and scale 9, BIGNUMERIC
      beyond, or as its [sqlType] says); strings of [sqlType] [GEOGRAPHY]
      and [JSON]; the record [google.sqlType.INTERVAL] (fields [months],
      [days], [microseconds]) is an INTERVAL, a record of [sqlType]
      [RANGE] (fields [start] and [end]) a RANGE, another record a STRUCT,
      an array an ARRAY (a REPEATED column). A field's [displayName], when given, is its
      column's name (else its [name]), its [doc] the description. Named
      types are resolved. *)

  val pp : Format.formatter -> t -> unit
end

(** {1 Values} *)

module Value : sig
  type time = { hour : int; minute : int; second : int; nanosecond : int }
  (** A time of day (TIME: microseconds in practice). *)

  type datetime = { date : Ptime.date; time : time }
  (** A civil date and time, without time zone (DATETIME). *)

  type interval = {
    months : int;  (** Years and months. *)
    days : int;
    seconds : int64;  (** The time part, whole seconds... *)
    nanoseconds : int;  (** ...and the rest, of the same sign. *)
  }
  (** An INTERVAL: its three independently signed parts (years and months,
      days, and time), as BigQuery keeps them. *)

  type t =
    | Null
    | Bool of bool
    | Int64 of int64
    | Float of float  (** FLOAT64, NaN and infinities included. *)
    | Numeric of string  (** NUMERIC and BIGNUMERIC: exact decimal text. *)
    | String of string
    | Bytes of string  (** Decoded bytes. *)
    | Timestamp of Ptime.t
    | Date of Ptime.date
    | Time of time
    | Datetime of datetime
    | Geography of string  (** Well-known text ([POINT(1 2)]). *)
    | Json of string  (** JSON text, as BigQuery prints it. *)
    | Interval of interval
    | Range of { start : t; end_ : t }  (** [Null] for an unbounded end. *)
    | Array of t list
    | Struct of (string * t) list

  val equal : t -> t -> bool
  val pp : Format.formatter -> t -> unit

  val of_json : Type.t -> Jsont.json option -> (t, string) result
  (** A cell of a row in BigQuery's JSON format ([v] of [{"f":[{"v":...}]}],
      [None] or [null] for NULL), as [jobs.query], [jobs.getQueryResults]
      and [tabledata.list] send it: scalars as strings; INT64 in decimal;
      FLOAT64 also [NaN], [Infinity], [-Infinity]; BYTES in base64;
      TIMESTAMP in microseconds since the epoch ([formatOptions.useInt64Timestamp],
      which this module's requests set), in seconds as a decimal or
      scientific number (the default form, read exactly, without going
      through a float), or in RFC 3339 ([ISO8601_STRING]); DATE
      [2024-01-02]; TIME [03:04:05.123456]; DATETIME [2024-01-02T03:04:05.123456];
      INTERVAL [1-2 3 4:5:6.789]; RANGE [\[2024-01-01, UNBOUNDED)]; arrays as
      [[{"v":...}]]; structs as [{"f":[...]}]. *)

  val to_json : t -> Jsont.json
  (** The JSON of a value in a row of [insertAll] (and of a line of a
      newline-delimited JSON load): INT64 and NUMERIC as strings (exact),
      FLOAT64 as a number ([NaN] and infinities as strings), BYTES in
      base64, TIMESTAMP in RFC 3339 (microseconds, [Z]), DATE, TIME,
      DATETIME, INTERVAL as their text, a RANGE as [{"start","end"}],
      arrays and structs as JSON arrays and objects, NULL as [null].
      Checked live through [insertAll] for INT64, STRING, FLOAT64,
      TIMESTAMP, ARRAY and STRUCT columns (and DATE, TIMESTAMP, NUMERIC...
      as parameters, which use their own text forms, {!Param.to_raw}); the
      other forms are BigQuery's documented ones, not checked. *)

  val of_string : Type.t -> string -> (t, string) result
  (** A scalar of this type from its text in BigQuery's JSON rows, as
      {!of_json} reads a string cell ([of_string Timestamp "1704164645123456"]
      is a TIMESTAMP in microseconds since the epoch). An ARRAY or a STRUCT
      is an error. *)

  val time_of_string : string -> (time, string) result
  (** [HH:MM:SS], with up to 9 fractional digits. *)

  val time_to_string : time -> string
  (** [HH:MM:SS], with 6 fractional digits if not whole. *)

  val datetime_of_string : string -> (datetime, string) result
  (** [YYYY-MM-DD], [T] or a space, then a time. *)

  val datetime_to_string : datetime -> string
  (** [YYYY-MM-DDTHH:MM:SS\[.ffffff\]]. *)

  val interval_of_string : string -> (interval, string) result
  (** The canonical form [\[-\]Y-M \[-\]D \[-\]H:M:S\[.F\]]. *)

  val interval_to_string : interval -> string
  (** The canonical form. *)

  val timestamp_to_string : Ptime.t -> string
  (** [YYYY-MM-DD HH:MM:SS.ffffff+00:00]: a TIMESTAMP literal, truncated to
      the microsecond. *)
end

(** {1 Rows} *)

(** Rows of results, and decoders from rows to OCaml values. *)
module Row : sig
  type t
  (** A row: its values and their column names. *)

  val of_raw : Schema.t -> V2.Table_row.t -> (t, string) result
  (** A row in BigQuery's JSON format, decoded against its schema
      ({!Value.of_json}). *)

  val of_list : (string * Value.t) list -> t
  (** A row of these columns and values, in order. *)

  val columns : t -> string list
  val values : t -> Value.t list
  val to_list : t -> (string * Value.t) list

  val get : t -> string -> Value.t option
  (** The value of the column of this name (the first one, if several have
      it). *)

  val nth : t -> int -> Value.t option
  (** The value at a position, from 0. *)

  val pp : Format.formatter -> t -> unit

  (** {2 Decoders}

      A decoder reads a row into an OCaml value: columns by name or
      position, each value with a {!type-field} decoder:

      {[
        let person =
          Row.(
            let+ name = col "name" string
            and+ age = col "age" (option int)
            and+ tags = col "tags" (list string) in
            { name; age; tags })

        let people = List.map (Row.decode_exn person) page.rows
      ]}

      Errors name the column and the path into it:
      [column "address.lines\[2\]": expected STRING, got INT64 42]. *)

  type 'a decoder
  (** Reads a row (or a STRUCT's fields). *)

  type 'a field
  (** Reads one value. *)

  val decode : 'a decoder -> t -> ('a, string) result

  val decode_exn : 'a decoder -> t -> 'a
  (** Raises [Failure] with {!decode}'s message. *)

  val col : string -> 'a field -> 'a decoder
  (** The column of this name (an error if there is none). *)

  val pos : int -> 'a field -> 'a decoder
  (** The column at this position, from 0. *)

  val return : 'a -> 'a decoder
  val map : ('a -> 'b) -> 'a decoder -> 'b decoder
  val both : 'a decoder -> 'b decoder -> ('a * 'b) decoder
  val ( let+ ) : 'a decoder -> ('a -> 'b) -> 'b decoder
  val ( and+ ) : 'a decoder -> 'b decoder -> ('a * 'b) decoder

  (** {3 Values}

      Each accepts its type only, and fails on NULL, unless wrapped in
      {!option}. *)

  val value : Value.t field
  (** Any value, NULL included. *)

  val bool : bool field
  val int64 : int64 field

  val int : int field
  (** An INT64 that fits in an [int] (31 bits with wasm_of_ocaml, 32 with
      js_of_ocaml). *)

  val float : float field
  (** FLOAT64. *)

  val numeric : string field
  (** NUMERIC or BIGNUMERIC, as decimal text. *)

  val string : string field
  val bytes : string field
  val timestamp : Ptime.t field
  val date : Ptime.date field
  val time : Value.time field
  val datetime : Value.datetime field
  val geography : string field
  val json : string field
  val interval : Value.interval field

  val range : 'a field -> ('a option * 'a option) field
  (** The bounds of a RANGE, [None] where unbounded. *)

  val option : 'a field -> 'a option field
  (** [None] for NULL. *)

  val list : 'a field -> 'a list field
  (** An ARRAY. *)

  val struct_ : 'a decoder -> 'a field
  (** A STRUCT, its fields read by name or position as a row's columns. *)

  val custom : string -> (Value.t -> 'a option) -> 'a field
  (** [custom expected f]: [f]'s value, an error naming [expected] when it
      gives [None]. *)
end

(** {1 Query parameters} *)

(** Values with their types: a NULL and an empty array need a declared
    type. *)
module Param : sig
  type t = private { type_ : Type.t; value : Value.t }

  val v : Type.t -> Value.t -> t
  (** Raises [Invalid_argument] if the value is not of the type. *)

  val null : Type.t -> t
  val bool : bool -> t
  val int64 : int64 -> t
  val int : int -> t
  val float : float -> t
  val numeric : string -> t
  val bignumeric : string -> t
  val string : string -> t
  val bytes : string -> t
  val timestamp : Ptime.t -> t
  val date : Ptime.date -> t
  val time : Value.time -> t
  val datetime : Value.datetime -> t
  val geography : string -> t
  val json : string -> t
  val interval : Value.interval -> t

  val range : Type.t -> Value.t -> Value.t -> t
  (** [range elt start end_]: a RANGE of DATE, DATETIME or TIMESTAMP;
      [Null] for an unbounded end. *)

  val array : Type.t -> t list -> t
  (** [array elt l]: an array of [elt]s. Raises [Invalid_argument] if an
      element is not of type [elt], or is NULL. *)

  val struct_ : (string * t) list -> t

  val to_raw : ?name:string -> t -> V2.Query_parameter.t
  (** As [jobs.query] takes it: scalars as strings (FLOAT64 with 17
      significant digits, [NaN], [Infinity]; BYTES in base64; TIMESTAMP as
      {!Value.timestamp_to_string}; DATETIME with a space), arrays and
      structs nested, NULL as a [parameterValue] without value. *)
end

type params =
  [ `Named of (string * Param.t) list  (** [\@name] in the query. *)
  | `Positional of Param.t list  (** [?] in the query. *) ]

(** {1 Jobs} *)

type job_ref = { project : string; job_id : string; location : string option }

val job_ref_of_raw : V2.Job_reference.t -> job_ref option
(** [None] without project or job id (a dry run's). *)

val job_ref_to_raw : job_ref -> V2.Job_reference.t
val pp_job_ref : Format.formatter -> job_ref -> unit

type job_failure = {
  job : job_ref;
  error : V2.Error_proto.t;  (** The job's [status.errorResult]. *)
  errors : V2.Error_proto.t list;
      (** All the errors the job reports ([status.errors]). *)
}

exception Job_failed of job_failure
(** A job ended with an error ([status.errorResult]): a query, load or
    other job, after it was accepted. Requests refused before a job starts
    (a syntax error answered by [jobs.query], a missing table) are
    {!Gcloud_runtime.Error}. *)

val pp_job_failure : Format.formatter -> job_failure -> unit

val job_failure : exn -> job_failure option
(** The failure, if the exception is {!Gcloud_bigquery.exception-Job_failed}. *)

val is_not_found : exn -> bool
(** A {!Gcloud_runtime.Error} with HTTP status 404. *)

(** {1 Results} *)

type cursor
(** Where the next page of a result is: a query job's results or a
    table's rows, and a page token. *)

type page = {
  schema : Schema.t;
  rows : Row.t list;  (** The rows of this page. *)
  total_rows : int64 option;  (** In the whole result. *)
  next : cursor option;  (** [None] on the last page. *)
}

type query_result = {
  page : page;  (** The first page. *)
  job : job_ref option;
      (** The query job, if one was created (with [JOB_CREATION_OPTIONAL],
          small results may come without one). *)
  bytes_processed : int64 option;
  bytes_billed : int64 option;
  cache_hit : bool;
  dml_affected_rows : int64 option;  (** For DML statements. *)
  statement_type : string option;  (** [SELECT], [INSERT], [CREATE_TABLE]... *)
  warnings : V2.Error_proto.t list;
      (** Errors the job reported that did not make it fail. *)
}

type estimate = {
  bytes_processed : int64;  (** What the query would read. *)
  schema : Schema.t;  (** The schema of its result. *)
  statement_type : string option;
  raw : V2.Query_response.t;
}
(** A dry run's answer. *)

(** {1 Loading} *)

type insert_row = { insert_id : string option; json : Jsont.json }
(** A row of [insertAll]: a JSON object whose members are columns, and an
    insert id with which BigQuery drops duplicates (best effort, for a
    short while: BigQuery's documentation; not measured here). *)

val insert_row : ?insert_id:string -> (string * Value.t) list -> insert_row
(** A row from values ({!Value.to_json}). *)

type insert_error = {
  index : int;  (** Of the row in the request, from 0. *)
  errors : V2.Error_proto.t list;
}
(** A row [insertAll] did not insert. *)

type format = Csv | Ndjson | Avro | Parquet | Orc

type write_disposition =
  | Append  (** [WRITE_APPEND] (the default of load jobs). *)
  | Truncate  (** [WRITE_TRUNCATE]. *)
  | Empty  (** [WRITE_EMPTY]: fail unless the table is empty. *)

(** {1 Operations} *)

(** What {!Make} takes: a runner ([Gcloud_lwt.Runner], ...), its media
    uploads, and the project of its client's credentials. *)
module type RUNNER = sig
  include Gcloud_runtime.RUNNER
  module Media : Gcloud_media.S with type 'a io = 'a io and type client = client

  val project_id : client -> string option io
  (** The client's default project, if it knows one: the instances give
      [Gcloud_lwt.Client.project] and the like. *)
end

module type S = sig
  type 'a io
  type client

  type t
  (** A client and a default project and location. *)

  val v : ?project:string -> ?location:string -> client -> t
  (** [project]: the default project (billed for queries, owner of datasets
      and jobs), else the runner's ({!Gcloud_bigquery.RUNNER.project_id}:
      the client's [~project], else the credentials' project, from
      [GOOGLE_CLOUD_PROJECT], gcloud's configuration or the metadata
      server, else their quota project); [location]: of new
      datasets and jobs (default: BigQuery's, [US]). *)

  val client : t -> client

  val project : t -> string io
  (** The default project. Fails with [Invalid_argument] if there is none. *)

  (** {2 Queries}

      [jobs.query], then, if the job is not done within [timeout] seconds,
      [jobs.getQueryResults] until it is, each waiting [timeout] seconds on
      the server. Both are retried after failures that may have been
      performed: the request carries a [requestId], which makes
      [jobs.query] idempotent; polls are reads. GoogleSQL
      ([useLegacySql = false]) unless [use_legacy_sql]. *)

  val query :
    ?params:params ->
    ?default_dataset:string ->
    ?maximum_bytes_billed:int64 ->
    ?labels:(string * string) list ->
    ?use_legacy_sql:bool ->
    ?use_query_cache:bool ->
    ?location:string ->
    ?page_size:int ->
    ?timeout:float ->
    ?deadline:float ->
    ?request:(V2.Query_request.t -> V2.Query_request.t) ->
    t ->
    string ->
    query_result io
  (** [query t sql]: run a query, wait for it, and return the first page
      of its result ([page_size] rows at most; the rest with {!next_page},
      {!fold_rows}, or the instances' streams).
      - [default_dataset]: [dataset] or [project.dataset], for unqualified
        table names;
      - [maximum_bytes_billed]: the job fails (bytesBilledLimitExceeded)
        rather than bill more;
      - [timeout]: seconds each request waits on the server (default 10);
      - [deadline]: seconds to wait for the job in all (default 3600),
        then [Gcloud_runtime.Error (Operation_timeout _)] (the job goes on:
        {!cancel_job});
      - [request]: changes to the request before it is sent (any other
        member of [jobs.query]'s).
      Fails with {!Gcloud_bigquery.exception-Job_failed} if the job fails after it started. *)

  val dry_run :
    ?params:params ->
    ?default_dataset:string ->
    ?use_legacy_sql:bool ->
    ?location:string ->
    ?request:(V2.Query_request.t -> V2.Query_request.t) ->
    t ->
    string ->
    estimate io
  (** Validate a query and estimate the bytes it would process, without
      running it (free). *)

  val next_page : t -> page -> page option io
  (** The page after this one, [None] after the last. Fails with
      [Page_cycle] if the API sends back the token it was given. *)

  val fold_rows : t -> ('a -> Row.t -> 'a io) -> 'a -> page -> 'a io
  (** The rows of this page and the following ones, a page in memory at a
      time. *)

  val all_rows : t -> page -> Row.t list io
  (** The rows of this page and the following ones, all in memory. *)

  (** {2 Datasets}

      Reads ([get_dataset], [list_datasets]) and [delete_dataset] are
      retried after transport errors, 408 and 5xx (GET, DELETE); a retried
      deletion can then answer 404 although the first attempt succeeded.
      [create_dataset] is not retried (POST). *)

  val create_dataset :
    ?project:string ->
    ?location:string ->
    ?description:string ->
    ?labels:(string * string) list ->
    ?default_table_expiration:float ->
    ?raw:V2.Dataset.t ->
    t ->
    string ->
    V2.Dataset.t io
  (** [datasets.insert] (not retried: [POST]). [default_table_expiration]
      in seconds; [raw]: a dataset whose other members are sent too.
      Dataset ids are letters, digits and underscores. *)

  val get_dataset : ?project:string -> t -> string -> V2.Dataset.t option io
  (** [None] if there is no such dataset. *)

  val list_datasets :
    ?project:string ->
    ?filter:string ->
    t ->
    V2.Dataset_list_datasets_item.t list io
  (** All the datasets (all pages, in memory). [filter]: on labels
      ([labels.env:prod]). *)

  val delete_dataset :
    ?project:string -> ?delete_contents:bool -> t -> string -> unit io
  (** [delete_contents] (default [false]): its tables too, else a dataset
      that is not empty is not deleted (400). *)

  (** {2 Tables}

      Retries as for datasets: reads and [delete_table] are retried,
      [create_table] is not. *)

  val create_table :
    ?project:string ->
    ?description:string ->
    ?labels:(string * string) list ->
    ?expiration:Ptime.t ->
    ?raw:V2.Table.t ->
    t ->
    dataset:string ->
    schema:Schema.t ->
    string ->
    V2.Table.t io
  (** [tables.insert] (not retried). [raw]: a table whose other members are
      sent too (partitioning, clustering...). *)

  val get_table :
    ?project:string -> t -> dataset:string -> string -> V2.Table.t option io

  val list_tables :
    ?project:string ->
    t ->
    dataset:string ->
    V2.Table_list_tables_item.t list io
  (** All the tables of a dataset (all pages, in memory). *)

  val delete_table : ?project:string -> t -> dataset:string -> string -> unit io

  val list_rows :
    ?project:string ->
    ?page_size:int ->
    ?start_index:int64 ->
    ?selected_fields:string list ->
    t ->
    dataset:string ->
    string ->
    page io
  (** The first page of a table's rows ([tables.get] for its schema, then
      [tabledata.list]); the rest as for a query's. [selected_fields]:
      top-level columns only, given in the table's order. Rows streamed
      recently may not be listed yet. *)

  (** {2 Loading data} *)

  val insert_all :
    ?project:string ->
    ?skip_invalid_rows:bool ->
    ?ignore_unknown_values:bool ->
    ?template_suffix:string ->
    t ->
    dataset:string ->
    string ->
    insert_row list ->
    insert_error list io
  (** Streaming inserts ([tabledata.insertAll]): the rows that were not
      inserted ([[]] if all were). Without [skip_invalid_rows], one invalid
      row fails the request: every row is reported, the valid ones with
      reason [stopped]. Retried after a failure that may have been
      performed only if every row has an insert id. Streaming inserts are
      billed (by the byte, not in the free tier). *)

  type source =
    | Uris of string list  (** [gs://bucket/path] (wildcards allowed). *)
    | String of string  (** Data, uploaded (held in memory). *)
    | Stream of { read : unit -> string option io; length : int64 option }
        (** Data as it comes, uploaded in resumable chunks. *)

  val load :
    ?project:string ->
    ?format:format ->
    ?schema:Schema.t ->
    ?autodetect:bool ->
    ?write:write_disposition ->
    ?create:bool ->
    ?skip_leading_rows:int ->
    ?max_bad_records:int ->
    ?labels:(string * string) list ->
    ?job_id:string ->
    ?location:string ->
    ?deadline:float ->
    ?configure:(V2.Job_configuration_load.t -> V2.Job_configuration_load.t) ->
    t ->
    dataset:string ->
    string ->
    source ->
    V2.Job.t io
  (** A load job into a table, waited for ({!wait_job}): from Cloud Storage
      ([jobs.insert]) or from data ([jobs.insert] with media: multipart up
      to 8 MiB, resumable beyond). [format] defaults to [Csv] (BigQuery's);
      [create] (default [true]): create the table if needed
      ([CREATE_IF_NEEDED]; it then needs [schema] or [autodetect]);
      [job_id] (default: a random [gcloud_ocaml_...] one, new at each
      call): chosen by the client, so that the insertion is retried
      safely: with the default, a job id found taken (409) after a retry
      is the job of the call's first attempt, read back (it must load this
      table); a [job_id] given that is taken fails with the 409, whoever
      took it (an earlier job, or this call's first attempt whose answer
      was lost: {!get_job} tells); [configure]: other members of the load
      configuration. Fails with {!Gcloud_bigquery.exception-Job_failed} if the job fails. *)

  (** {2 Jobs}

      Extract and copy jobs (and anything else) are started with the
      generated [Gcloud_bigquery_v2.Jobs.insert] and waited for here.
      [get_job] and {!wait_job}'s polls are retried (GET); [cancel_job] is
      retried too (cancelling twice is harmless). *)

  val job_ref : V2.Job.t -> job_ref
  (** Raises [Invalid_argument] if the job has no reference. *)

  val get_job : t -> job_ref -> V2.Job.t io

  val wait_job :
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    t ->
    job_ref ->
    V2.Job.t io
  (** Poll [jobs.get] ([backoff], default
      {!Gcloud_runtime.Operation.default_backoff}) until the job is [DONE],
      and return it. Fails with {!Gcloud_bigquery.exception-Job_failed} if it ended with an error,
      [Gcloud_runtime.Error (Operation_timeout _)] after [deadline] seconds
      (default 3600). *)

  val cancel_job : t -> job_ref -> unit io
  (** Ask for the job to be cancelled ([jobs.cancel]); it then ends with
      reason [stopped], or completes if it was about to. *)
end

module Make (R : RUNNER) :
  S with type 'a io = 'a R.io and type client = R.client

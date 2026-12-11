(** Rows in BigQuery's Avro format, as {!Gcloud_bigquery}'s rows and values.

    The BigQuery Storage Read API sends a table's rows as blocks of Avro
    records, one per row, concatenated without the header of an Avro file
    (and without compression), and the Avro schema of a row once (its JSON
    text, in the read session). This module decodes them with
    {{:https://github.com/tmcgilchrist/avro-simple}avro-simple} into the
    same {!Gcloud_bigquery.Value.t}s as the REST layer gives for the same
    rows from [tabledata.list] or a query's results.

    {[
      match Gcloud_bigquery_storage.Avro.of_schema avro_schema with
      | Error e -> failwith e
      | Ok t -> (
          match Gcloud_bigquery_storage.Avro.decode ~rows t block with
          | Ok rows -> List.iter (Format.printf "%a@." Gcloud_bigquery.Row.pp) rows
          | Error e -> failwith e)
    ]}

    {b Types.} As {!Gcloud_bigquery.Schema.of_avro} reads them: a union with
    [null] is a nullable column ([Null]); [boolean]: [Bool]; [long]:
    [Int64]; [double]: [Float]; [bytes]: [Bytes]; [string]: [String];
    [timestamp-micros]: [Timestamp]; [time-micros]: [Time]; [date]:
    [Date]; a [datetime] string or [local-timestamp-micros]: [Datetime];
    [decimal] (NUMERIC, BIGNUMERIC): [Numeric], the decimal text of the
    unscaled integer at the schema's scale, without trailing zeros in the
    fraction nor a point when there is none (["-123.456"], ["0"]), as
    [tabledata.list] gives it; strings of [sqlType] [GEOGRAPHY]
    (well-known text) and [JSON]: [Geography], [Json]; the record
    [google.sqlType.INTERVAL] ([months], [days], [microseconds]):
    [Interval]; a record of [sqlType] [RANGE]: [Range] ([Null] for an
    unbounded end); another record: [Struct]; an array: [Array]. Columns are named by their [displayName] when the
    schema has one (BigQuery adds it when asked to,
    [enable_display_name_attribute]: column names that are not valid Avro
    names), else by their Avro name. Other Avro types (enums, maps, fixed,
    [float], unions of other than [null] and a type) are not part of
    BigQuery's mapping: the schema is refused.

    {b Untrusted input.} The rows are checked against the schema before
    avro-simple reads them: every length within the bytes left (a string,
    bytes, an array block's items, at least one byte each), integers of at
    most 10 bytes, union indexes, decimals of at most 64 bytes, the bytes
    used up by the rows. Malformed rows are an [Error], never an exception
    nor an allocation larger than the block. Array blocks of negative
    count (followed by their size, which BigQuery does not send) are
    refused. *)

type t
(** A compiled schema. *)

val of_schema : string -> (t, string) result
(** The Avro schema of a row (JSON text), compiled: a record whose fields
    are the columns. *)

val schema : t -> Gcloud_bigquery.Schema.t
(** Its columns, {!Gcloud_bigquery.Schema.of_avro}. *)

val decode :
  ?rows:int -> t -> string -> (Gcloud_bigquery.Row.t list, string) result
(** The rows of a block: Avro records, concatenated. [rows]: how many it
    holds ([ReadRowsResponse.row_count]); then any other number is an
    error. *)

val fold :
  ?rows:int ->
  t ->
  string ->
  ('a -> Gcloud_bigquery.Row.t -> 'a) ->
  'a ->
  ('a, string) result
(** The rows of a block, one at a time (exceptions of the function are
    not caught). *)

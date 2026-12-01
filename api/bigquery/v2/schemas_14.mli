(** Schemas (part 14): see {!Gcloud_bigquery_v2}. *)

(** Options for external data sources.

@canonical Gcloud_bigquery_v2.Avro_options *)
module Avro_options : sig
  type t = {
    use_avro_logical_types : bool option;
        [@ocaml.doc
          "Optional. If sourceFormat is set to \"AVRO\", indicates whether to \
           interpret logical types as the corresponding BigQuery data type \
           (for example, TIMESTAMP), instead of using the raw type (for \
           example, INTEGER)."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?use_avro_logical_types:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Information related to a Bigtable protobuf column.

@canonical Gcloud_bigquery_v2.Bigtable_proto_config *)
module Bigtable_proto_config : sig
  type t = {
    proto_message_name : string option;
        [@ocaml.doc
          "Optional. The fully qualified proto message name of the protobuf. \
           In the format of \"foo.bar.Message\"."]
    schema_bundle_id : string option;
        (** Optional. The ID of the Bigtable SchemaBundle resource associated with this protobuf. The ID should be referred to within the parent table, e.g., [foo] rather than [projects/{project}/instances/{instance}/tables/{table}/schemaBundles/foo]. See {{:https://docs.cloud.google.com/bigtable/docs/create-manage-protobuf-schemas} more details on Bigtable SchemaBundles}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?proto_message_name:string -> ?schema_bundle_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Information related to a Bigtable column.

@canonical Gcloud_bigquery_v2.Bigtable_column *)
module Bigtable_column : sig
  type t = {
    encoding : string option;
        (** Optional. The encoding of the values when the type is not STRING. Acceptable encoding values are: TEXT - indicates values are alphanumeric text strings. BINARY - indicates values are encoded using HBase Bytes.toBytes family of functions. PROTO_BINARY - indicates values are encoded using serialized proto messages. This can only be used in combination with JSON type. 'encoding' can also be set at the column family level. However, the setting at this level takes precedence if 'encoding' is set at both levels. *)
    field_name : string option;
        (** Optional. If the qualifier is not a valid BigQuery field identifier i.e. does not match a-zA-Z*, a valid identifier must be provided as the column field name and is used as field name in queries. *)
    only_read_latest : bool option;
        (** Optional. If this is set, only the latest version of value in this column are exposed. 'onlyReadLatest' can also be set at the column family level. However, the setting at this level takes precedence if 'onlyReadLatest' is set at both levels. *)
    proto_config : Bigtable_proto_config.t option;
        (** Optional. Protobuf-specific configurations, only takes effect when the encoding is PROTO_BINARY. *)
    qualifier_encoded : string option;
        (** \[Required\] Qualifier of the column. Columns in the parent column family that has this exact qualifier are exposed as [.] field. If the qualifier is valid UTF-8 string, it can be specified in the qualifier_string field. Otherwise, a base-64 encoded value must be set to qualifier_encoded. The column field name is the same as the column qualifier. However, if the qualifier is not a valid BigQuery field identifier i.e. does not match a-zA-Z*, a valid identifier must be provided as field_name. *)
    qualifier_string : string option;  (** Qualifier string. *)
    type_ : string option;
        (** Optional. The type to convert the value in cells of this column. The values are expected to be encoded using HBase Bytes.toBytes function when using the BINARY encoding value. Following BigQuery types are allowed (case-sensitive): * BYTES * STRING * INTEGER * FLOAT * BOOLEAN * JSON Default type is BYTES. 'type' can also be set at the column family level. However, the setting at this level takes precedence if 'type' is set at both levels. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?encoding:string ->
    ?field_name:string ->
    ?only_read_latest:bool ->
    ?proto_config:Bigtable_proto_config.t ->
    ?qualifier_encoded:string ->
    ?qualifier_string:string ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Information related to a Bigtable column family.

@canonical Gcloud_bigquery_v2.Bigtable_column_family *)
module Bigtable_column_family : sig
  type t = {
    columns : Bigtable_column.t list option;
        (** Optional. Lists of columns that should be exposed as individual fields as opposed to a list of (column name, value) pairs. All columns whose qualifier matches a qualifier in this list can be accessed as [.]. Other columns can be accessed as a list through the [.Column] field. *)
    encoding : string option;
        (** Optional. The encoding of the values when the type is not STRING. Acceptable encoding values are: TEXT - indicates values are alphanumeric text strings. BINARY - indicates values are encoded using HBase Bytes.toBytes family of functions. PROTO_BINARY - indicates values are encoded using serialized proto messages. This can only be used in combination with JSON type. This can be overridden for a specific column by listing that column in 'columns' and specifying an encoding for it. *)
    family_id : string option;  (** Identifier of the column family. *)
    only_read_latest : bool option;
        (** Optional. If this is set only the latest version of value are exposed for all columns in this column family. This can be overridden for a specific column by listing that column in 'columns' and specifying a different setting for that column. *)
    proto_config : Bigtable_proto_config.t option;
        (** Optional. Protobuf-specific configurations, only takes effect when the encoding is PROTO_BINARY. *)
    type_ : string option;
        (** Optional. The type to convert the value in cells of this column family. The values are expected to be encoded using HBase Bytes.toBytes function when using the BINARY encoding value. Following BigQuery types are allowed (case-sensitive): * BYTES * STRING * INTEGER * FLOAT * BOOLEAN * JSON Default type is BYTES. This can be overridden for a specific column by listing that column in 'columns' and specifying a type for it. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?columns:Bigtable_column.t list ->
    ?encoding:string ->
    ?family_id:string ->
    ?only_read_latest:bool ->
    ?proto_config:Bigtable_proto_config.t ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Options specific to Google Cloud Bigtable data sources.

@canonical Gcloud_bigquery_v2.Bigtable_options *)
module Bigtable_options : sig
  type t = {
    column_families : Bigtable_column_family.t list option;
        (** Optional. List of column families to expose in the table schema along with their types. This list restricts the column families that can be referenced in queries and specifies their value types. You can use this list to do type conversions - see the 'type' field for more details. If you leave this list empty, all column families are present in the table schema and their values are read as BYTES. During a query only the column families referenced in that query are read from Bigtable. *)
    ignore_unspecified_column_families : bool option;
        (** Optional. If field is true, then the column families that are not specified in columnFamilies list are not exposed in the table schema. Otherwise, they are read with BYTES type values. The default value is false. *)
    output_column_families_as_json : bool option;
        (** Optional. If field is true, then each column family will be read as a single JSON column. Otherwise they are read as a repeated cell structure containing timestamp/value tuples. The default value is false. *)
    read_rowkey_as_string : bool option;
        (** Optional. If field is true, then the rowkey column families will be read and converted to string. Otherwise they are read with BYTES type values and users need to manually cast them with CAST if necessary. The default value is false. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?column_families:Bigtable_column_family.t list ->
    ?ignore_unspecified_column_families:bool ->
    ?output_column_families_as_json:bool ->
    ?read_rowkey_as_string:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configures table clustering.

@canonical Gcloud_bigquery_v2.Clustering *)
module Clustering : sig
  type t = {
    fields : string list option;
        (** One or more fields on which data should be clustered. Only top-level, non-repeated, simple-type fields are supported. The ordering of the clustering fields should be prioritized from most to least important for filtering purposes. For additional information, see {{:https://cloud.google.com/bigquery/docs/clustered-tables#limitations} Introduction to clustered tables}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?fields:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Information related to a CSV data source.

@canonical Gcloud_bigquery_v2.Csv_options *)
module Csv_options : sig
  type t = {
    allow_jagged_rows : bool option;
        (** Optional. Indicates if BigQuery should accept rows that are missing trailing optional columns. If true, BigQuery treats missing trailing columns as null values. If false, records with missing trailing columns are treated as bad records, and if there are too many bad records, an invalid error is returned in the job result. The default value is false. *)
    allow_quoted_newlines : bool option;
        (** Optional. Indicates if BigQuery should allow quoted data sections that contain newline characters in a CSV file. The default value is false. *)
    encoding : string option;
        (** Optional. The character encoding of the data. The supported values are UTF-8, ISO-8859-1, UTF-16BE, UTF-16LE, UTF-32BE, and UTF-32LE. The default value is UTF-8. BigQuery decodes the data after the raw, binary data has been split using the values of the quote and fieldDelimiter properties. *)
    field_delimiter : string option;
        [@ocaml.doc
          "Optional. The separator character for fields in a CSV file. The \
           separator is interpreted as a single byte. For files encoded in \
           ISO-8859-1, any single character can be used as a separator. For \
           files encoded in UTF-8, characters represented in decimal range \
           1-127 (U+0001-U+007F) can be used without any modification. UTF-8 \
           characters encoded with multiple bytes (i.e. U+0080 and above) will \
           have only the first byte used for separating fields. The remaining \
           bytes will be treated as a part of the field. BigQuery also \
           supports the escape sequence \"\\\\t\" (U+0009) to specify a tab \
           separator. The default value is comma (\",\", U+002C)."]
    null_marker : string option;
        [@ocaml.doc
          "Optional. Specifies a string that represents a null value in a CSV \
           file. For example, if you specify \"\\\\N\", BigQuery interprets \
           \"\\\\N\" as a null value when querying a CSV file. The default \
           value is the empty string. If you set this property to a custom \
           value, BigQuery throws an error if an empty string is present for \
           all data types except for STRING and BYTE. For STRING and BYTE \
           columns, BigQuery interprets the empty string as an empty value."]
    null_markers : string list option;
        (** Optional. A list of strings represented as SQL NULL value in a CSV file. null_marker and null_markers can't be set at the same time. If null_marker is set, null_markers has to be not set. If null_markers is set, null_marker has to be not set. If both null_marker and null_markers are set at the same time, a user error would be thrown. Any strings listed in null_markers, including empty string would be interpreted as SQL NULL. This applies to all column types. *)
    preserve_ascii_control_characters : bool option;
        (** Optional. Indicates if the embedded ASCII control characters (the first 32 characters in the ASCII-table, from '\\x00' to '\\x1F') are preserved. *)
    quote : string option;
        [@ocaml.doc
          "Optional. The value that is used to quote data sections in a CSV \
           file. BigQuery converts the string to ISO-8859-1 encoding, and then \
           uses the first byte of the encoded string to split the data in its \
           raw, binary state. The default value is a double-quote (\"). If \
           your data does not contain quoted sections, set the property value \
           to an empty string. If your data contains quoted newline \
           characters, you must also set the allowQuotedNewlines property to \
           true. To include the specific quote character within a quoted \
           value, precede it with an additional matching quote character. For \
           example, if you want to escape the default character ' \" ', use ' \
           \"\" '. Default: [\"]. Pattern: [.?]."]
    skip_leading_rows : int64 option;
        (** Optional. The number of rows at the top of a CSV file that BigQuery will skip when reading the data. The default value is 0. This property is useful if you have header rows in the file that should be skipped. When autodetect is on, the behavior is the following: * skipLeadingRows unspecified - Autodetect tries to detect headers in the first row. If they are not detected, the row is read as data. Otherwise data is read starting from the second row. * skipLeadingRows is 0 - Instructs autodetect that there are no headers and data should be read starting from the first row. * skipLeadingRows = N > 0 - Autodetect skips N-1 rows and tries to detect headers in row N. If headers are not detected, row N is just skipped. Otherwise row N is used to extract column names for the detected schema. *)
    source_column_match : string option;
        (** Optional. Controls the strategy used to match loaded columns to the schema. If not set, a sensible default is chosen based on how the schema is provided. If autodetect is used, then columns are matched by name. Otherwise, columns are matched by position. This is done to keep the behavior backward-compatible. Acceptable values are: POSITION - matches by position. This assumes that the columns are ordered the same way as the schema. NAME - matches by name. This reads the header row as column names and reorders columns to match the field names in the schema. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allow_jagged_rows:bool ->
    ?allow_quoted_newlines:bool ->
    ?encoding:string ->
    ?field_delimiter:string ->
    ?null_marker:string ->
    ?null_markers:string list ->
    ?preserve_ascii_control_characters:bool ->
    ?quote:string ->
    ?skip_leading_rows:int64 ->
    ?source_column_match:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Data policy option. For more information, see {{:https://docs.cloud.google.com/bigquery/docs/column-data-masking#data-policies-on-column} Mask data by applying data policies to a column}.

@canonical Gcloud_bigquery_v2.Data_policy_option *)
module Data_policy_option : sig
  type t = {
    name : string option;
        (** Data policy resource name in the form of projects/project_id/locations/location_id/dataPolicies/data_policy_id. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A list of data policy options. For more information, see {{:https://docs.cloud.google.com/bigquery/docs/column-data-masking#data-policies-on-column} Mask data by applying data policies to a column}.

@canonical Gcloud_bigquery_v2.Data_policy_list *)
module Data_policy_list : sig
  type t = {
    data_policies : Data_policy_option.t list option;
        (** Contains a list of data policy options. At most 9 data policies are allowed per field. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?data_policies:Data_policy_option.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [decimalTargetTypes] member of {!Gcloud_bigquery_v2.External_data_configuration.t}.

@canonical Gcloud_bigquery_v2.External_data_configuration_decimal_target_types_item *)
module External_data_configuration_decimal_target_types_item : sig
  type t =
    | DECIMAL_TARGET_TYPE_UNSPECIFIED  (** Invalid type. *)
    | NUMERIC  (** Decimal values could be converted to NUMERIC type. *)
    | BIGNUMERIC  (** Decimal values could be converted to BIGNUMERIC type. *)
    | STRING  (** Decimal values could be converted to STRING type. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. Specifies how source URIs are interpreted for constructing the file set to load. By default source URIs are expanded against the underlying storage. Other options include specifying manifest files. Only applicable to object storage systems.

@canonical Gcloud_bigquery_v2.External_data_configuration_file_set_spec_type *)
module External_data_configuration_file_set_spec_type : sig
  type t =
    | FILE_SET_SPEC_TYPE_FILE_SYSTEM_MATCH
        (** This option expands source URIs by listing files from the object store. It is the default behavior if FileSetSpecType is not set. *)
    | FILE_SET_SPEC_TYPE_NEW_LINE_DELIMITED_MANIFEST
        (** This option indicates that the provided URIs are newline-delimited manifest files, with one URI per line. Wildcard URIs are not supported. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Options specific to Google Sheets data sources.

@canonical Gcloud_bigquery_v2.Google_sheets_options *)
module Google_sheets_options : sig
  type t = {
    range : string option;
        (** Optional. Range of a sheet to query from. Only used when non-empty. Typical format: sheet_name!top_left_cell_id:bottom_right_cell_id For example: sheet1!A1:B20 *)
    skip_leading_rows : int64 option;
        (** Optional. The number of rows at the top of a sheet that BigQuery will skip when reading the data. The default value is 0. This property is useful if you have header rows that should be skipped. When autodetect is on, the behavior is the following: * skipLeadingRows unspecified - Autodetect tries to detect headers in the first row. If they are not detected, the row is read as data. Otherwise data is read starting from the second row. * skipLeadingRows is 0 - Instructs autodetect that there are no headers and data should be read starting from the first row. * skipLeadingRows = N > 0 - Autodetect skips N-1 rows and tries to detect headers in row N. If headers are not detected, row N is just skipped. Otherwise row N is used to extract column names for the detected schema. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?range:string -> ?skip_leading_rows:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Options for configuring hive partitioning detect.

@canonical Gcloud_bigquery_v2.Hive_partitioning_options *)
module Hive_partitioning_options : sig
  type t = {
    fields : string list option;
        (** Output only. For permanent external tables, this field is populated with the hive partition keys in the order they were inferred. The types of the partition keys can be deduced by checking the table schema (which will include the partition keys). Not every API will populate this field in the output. For example, Tables.Get will populate it, but Tables.List will not contain this field. *)
    mode : string option;
        (** Optional. When set, what mode of hive partitioning to use when reading data. The following modes are supported: * AUTO: automatically infer partition key name(s) and type(s). * STRINGS: automatically infer partition key name(s). All types are strings. * CUSTOM: partition key schema is encoded in the source URI prefix. Not all storage formats support hive partitioning. Requesting hive partitioning on an unsupported format will lead to an error. Currently supported formats are: JSON, CSV, ORC, Avro and Parquet. *)
    require_partition_filter : bool option;
        (** Optional. If set to true, queries over this table require a partition filter that can be used for partition elimination to be specified. Note that this field should only be true when creating a permanent external table or querying a temporary external table. Hive-partitioned loads with require_partition_filter explicitly set to true will fail. Default: [false]. *)
    source_uri_prefix : string option;
        (** Optional. When hive partition detection is requested, a common prefix for all source uris must be required. The prefix must end immediately before the partition key encoding begins. For example, consider files following this data layout: gs://bucket/path_to_table/dt=2019-06-01/country=USA/id=7/file.avro gs://bucket/path_to_table/dt=2019-05-31/country=CA/id=3/file.avro When hive partitioning is requested with either AUTO or STRINGS detection, the common prefix can be either of gs://bucket/path_to_table or gs://bucket/path_to_table/. CUSTOM detection requires encoding the partitioning schema immediately after the common prefix. For CUSTOM, any of * gs://bucket/path_to_table/\{dt:DATE\}/\{country:STRING\}/\{id:INTEGER\} * gs://bucket/path_to_table/\{dt:STRING\}/\{country:STRING\}/\{id:INTEGER\} * gs://bucket/path_to_table/\{dt:DATE\}/\{country:STRING\}/\{id:STRING\} would all be valid source URI prefixes. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?fields:string list ->
    ?mode:string ->
    ?require_partition_filter:bool ->
    ?source_uri_prefix:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Load option to be used together with source_format newline-delimited JSON to indicate that a variant of JSON is being loaded. To load newline-delimited GeoJSON, specify GEOJSON (and source_format must be set to NEWLINE_DELIMITED_JSON).

@canonical Gcloud_bigquery_v2.External_data_configuration_json_extension *)
module External_data_configuration_json_extension : sig
  type t =
    | JSON_EXTENSION_UNSPECIFIED
        (** The default if provided value is not one included in the enum, or the value is not specified. The source format is parsed without any modification. *)
    | GEOJSON
        (** Use GeoJSON variant of JSON. See https://tools.ietf.org/html/rfc7946. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Json Options for load and make external tables.

@canonical Gcloud_bigquery_v2.Json_options *)
module Json_options : sig
  type t = {
    encoding : string option;
        (** Optional. The character encoding of the data. The supported values are UTF-8, UTF-16BE, UTF-16LE, UTF-32BE, and UTF-32LE. The default value is UTF-8. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?encoding:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Metadata Cache Mode for the table. Set this to enable caching of metadata from external data source.

@canonical Gcloud_bigquery_v2.External_data_configuration_metadata_cache_mode *)
module External_data_configuration_metadata_cache_mode : sig
  type t =
    | METADATA_CACHE_MODE_UNSPECIFIED  (** Unspecified metadata cache mode. *)
    | AUTOMATIC
        (** Set this mode to trigger automatic background refresh of metadata cache from the external source. Queries will use the latest available cache version within the table's maxStaleness interval. *)
    | MANUAL
        (** Set this mode to enable triggering manual refresh of the metadata cache from external source. Queries will use the latest manually triggered cache version within the table's maxStaleness interval. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. ObjectMetadata is used to create Object Tables. Object Tables contain a listing of objects (with their metadata) found at the source_uris. If ObjectMetadata is set, source_format should be omitted. Currently SIMPLE is the only supported Object Metadata type.

@canonical Gcloud_bigquery_v2.External_data_configuration_object_metadata *)
module External_data_configuration_object_metadata : sig
  type t =
    | OBJECT_METADATA_UNSPECIFIED  (** Unspecified by default. *)
    | DIRECTORY  (** A synonym for [SIMPLE]. *)
    | SIMPLE  (** Directory listing of objects. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. Indicates how to represent a Parquet map if present.

@canonical Gcloud_bigquery_v2.Parquet_options_map_target_type *)
module Parquet_options_map_target_type : sig
  type t =
    | MAP_TARGET_TYPE_UNSPECIFIED
        (** In this mode, the map will have the following schema: struct map_field_name \{ repeated struct key_value \{ key value \} \}. *)
    | ARRAY_OF_STRUCT
        (** In this mode, the map will have the following schema: repeated struct map_field_name \{ key value \}. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Parquet Options for load and make external tables.

@canonical Gcloud_bigquery_v2.Parquet_options *)
module Parquet_options : sig
  type t = {
    enable_list_inference : bool option;
        (** Optional. Indicates whether to use schema inference specifically for Parquet LIST logical type. *)
    enum_as_string : bool option;
        (** Optional. Indicates whether to infer Parquet ENUM logical type as STRING instead of BYTES by default. *)
    map_target_type : Parquet_options_map_target_type.t option;
        (** Optional. Indicates how to represent a Parquet map if present. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enable_list_inference:bool ->
    ?enum_as_string:bool ->
    ?map_target_type:Parquet_options_map_target_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Deprecated.

@canonical Gcloud_bigquery_v2.Table_field_schema_categories *)
module Table_field_schema_categories : sig
  type t = { names : string list option  (** Deprecated. *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?names:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Specifies the data governance tags on this field. This field works with other column-level security fields as follows: * {b Precedence}: If a data governance tag is attached to a column, it takes precedence over the policy tag attached to the column. However, if a data policy is attached to a column, it takes precedence over the data governance tag. * {b Patching behavior}: Describes how this field behaves during a [Table.patch] schema update: * {b Unset}: If the [data_governance_tags_info] field is omitted from the update request, the existing tags on the column are preserved. * {b Empty Field}: To clear data governance tags from a column, send the [data_governance_tags_info] field as an empty object. This removes all tags from the column. * {b Updating tags}: To replace an existing tag, send the field with the new tag.

@canonical Gcloud_bigquery_v2.Table_field_schema_data_governance_tags_info *)
module Table_field_schema_data_governance_tags_info : sig
  type t = {
    data_governance_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. The data governance tags added to this field are used for \
           field-level access control. Only one data governance tag is \
           currently supported on a field. Tag keys are globally unique. Tag \
           key is expected to be in the namespaced format, for example \
           \"parent-id/pii\" where parent-id is the ID of the parent \
           organization or project resource for this tag key. Tag value is \
           expected to be the short name, for example \"sensitive\". See \
           {{:https://cloud.google.com/iam/docs/tags-access-control#definitions} \
           Tag definitions} for more details. For example: \"parent-id/pii\": \
           \"sensitive\", \"myProject/cost_center\": \"sales\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?data_governance_tags:string Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Definition of the expression used to generate the field.

@canonical Gcloud_bigquery_v2.Generated_expression_info *)
module Generated_expression_info : sig
  type t = {
    asynchronous : bool option;
        (** Optional. Whether the column generation is done asynchronously. *)
    generation_expression : string option;
        (** Optional. The generation expression (e.g. AI.EMBED(...)) used to generate the field. *)
    stored : bool option;
        (** Optional. Whether the generated column is stored in the table. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?asynchronous:bool ->
    ?generation_expression:string ->
    ?stored:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Dictates when system generated values are used to populate the field.

@canonical Gcloud_bigquery_v2.Generated_column_generated_mode *)
module Generated_column_generated_mode : sig
  type t =
    | GENERATED_MODE_UNSPECIFIED
        (** Unspecified GeneratedMode will default to GENERATED_ALWAYS. *)
    | GENERATED_ALWAYS
        (** Field can only have system generated values. Users cannot manually insert values into the field. *)
    | GENERATED_BY_DEFAULT
        (** Use system generated values only if the user does not explicitly provide a value. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. Definition of how values are generated for the field. Only valid for top-level schema fields (not nested fields).

@canonical Gcloud_bigquery_v2.Generated_column *)
module Generated_column : sig
  type t = {
    generated_expression_info : Generated_expression_info.t option;
        (** Definition of the expression used to generate the field. *)
    generated_mode : Generated_column_generated_mode.t option;
        (** Optional. Dictates when system generated values are used to populate the field. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?generated_expression_info:Generated_expression_info.t ->
    ?generated_mode:Generated_column_generated_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The policy tags attached to this field, used for field-level access control. If not set, defaults to empty policy_tags.

@canonical Gcloud_bigquery_v2.Table_field_schema_policy_tags *)
module Table_field_schema_policy_tags : sig
  type t = {
    names : string list option;
        [@ocaml.doc
          "A list of policy tag resource names. For example, \
           \"projects/1/locations/eu/taxonomies/2/policyTags/3\". At most 1 \
           policy tag is currently allowed."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?names:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents the type of a field element.

@canonical Gcloud_bigquery_v2.Table_field_schema_range_element_type *)
module Table_field_schema_range_element_type : sig
  type t = {
    type_ : string option;
        (** Required. The type of a field element. For more information, see TableFieldSchema.type. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?type_:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Specifies the rounding mode to be used when storing values of NUMERIC and BIGNUMERIC type.

@canonical Gcloud_bigquery_v2.Table_field_schema_rounding_mode *)
module Table_field_schema_rounding_mode : sig
  type t =
    | ROUNDING_MODE_UNSPECIFIED
        (** Unspecified will default to using ROUND_HALF_AWAY_FROM_ZERO. *)
    | ROUND_HALF_AWAY_FROM_ZERO
        (** ROUND_HALF_AWAY_FROM_ZERO rounds half values away from zero when applying precision and scale upon writing of NUMERIC and BIGNUMERIC values. For Scale: 0 1.1, 1.2, 1.3, 1.4 => 1 1.5, 1.6, 1.7, 1.8, 1.9 => 2 *)
    | ROUND_HALF_EVEN
        (** ROUND_HALF_EVEN rounds half values to the nearest even value when applying precision and scale upon writing of NUMERIC and BIGNUMERIC values. For Scale: 0 1.1, 1.2, 1.3, 1.4 => 1 1.5 => 2 1.6, 1.7, 1.8, 1.9 => 2 2.5 => 2 *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A field in TableSchema

@canonical Gcloud_bigquery_v2.Table_field_schema *)
module Table_field_schema : sig
  type t = {
    categories : Table_field_schema_categories.t option;  (** Deprecated. *)
    collation : string option;
        (** Optional. Field collation can be set only when the type of field is STRING. The following values are supported: * 'und:ci': undetermined locale, case insensitive. * '': empty string. Default to case-sensitive behavior. *)
    data_governance_tags_info :
      Table_field_schema_data_governance_tags_info.t option;
        (** Optional. Specifies the data governance tags on this field. This field works with other column-level security fields as follows: * {b Precedence}: If a data governance tag is attached to a column, it takes precedence over the policy tag attached to the column. However, if a data policy is attached to a column, it takes precedence over the data governance tag. * {b Patching behavior}: Describes how this field behaves during a [Table.patch] schema update: * {b Unset}: If the [data_governance_tags_info] field is omitted from the update request, the existing tags on the column are preserved. * {b Empty Field}: To clear data governance tags from a column, send the [data_governance_tags_info] field as an empty object. This removes all tags from the column. * {b Updating tags}: To replace an existing tag, send the field with the new tag. *)
    data_policies : Data_policy_option.t list option;
        (** Optional. Data policies attached to this field, used for field-level access control. *)
    data_policy_list : Data_policy_list.t option;
        (** Optional. Specifies data policies attached to this field, used for field-level access control. When set, this will be the source of truth for data policy information. *)
    default_value_expression : string option;
        (** Optional. A SQL expression to specify the \[default value\] (https://cloud.google.com/bigquery/docs/default-values) for this field. *)
    description : string option;
        (** Optional. The field description. The maximum length is 1,024 characters. *)
    fields : t list option;
        (** Optional. Describes the nested schema fields if the type property is set to RECORD. *)
    foreign_type_definition : string option;
        (** Optional. Definition of the foreign data type. Only valid for top-level schema fields (not nested fields). If the type is FOREIGN, this field is required. *)
    generated_column : Generated_column.t option;
        (** Optional. Definition of how values are generated for the field. Only valid for top-level schema fields (not nested fields). *)
    max_length : int64 option;
        [@ocaml.doc
          "Optional. Maximum length of values of this field for STRINGS or \
           BYTES. If max_length is not specified, no maximum length constraint \
           is imposed on this field. If type = \"STRING\", then max_length \
           represents the maximum UTF-8 length of strings in this field. If \
           type = \"BYTES\", then max_length represents the maximum number of \
           bytes in this field. It is invalid to set this field if type \
           \226\137\160 \"STRING\" and \226\137\160 \"BYTES\"."]
    mode : string option;
        (** Optional. The field mode. Possible values include NULLABLE, REQUIRED and REPEATED. The default value is NULLABLE. *)
    name : string option;
        (** Required. The field name. The name must contain only letters (a-z, A-Z), numbers (0-9), or underscores (_), and must start with a letter or underscore. The maximum length is 300 characters. *)
    policy_tags : Table_field_schema_policy_tags.t option;
        (** Optional. The policy tags attached to this field, used for field-level access control. If not set, defaults to empty policy_tags. *)
    precision : int64 option;
        [@ocaml.doc
          "Optional. Precision (maximum number of total digits in base 10) and \
           scale (maximum number of digits in the fractional part in base 10) \
           constraints for values of this field for NUMERIC or BIGNUMERIC. It \
           is invalid to set precision or scale if type \226\137\160 \
           \"NUMERIC\" and \226\137\160 \"BIGNUMERIC\". If precision and scale \
           are not specified, no value range constraint is imposed on this \
           field insofar as values are permitted by the type. Values of this \
           NUMERIC or BIGNUMERIC field must be in this range when: * Precision \
           (P) and scale (S) are specified: \\[-10P-S + 10-S, 10P-S - 10-S\\] \
           * Precision (P) is specified but not scale (and thus scale is \
           interpreted to be equal to zero): \\[-10P + 1, 10P - 1\\]. \
           Acceptable values for precision and scale if both are specified: * \
           If type = \"NUMERIC\": 1 \226\137\164 precision - scale \
           \226\137\164 29 and 0 \226\137\164 scale \226\137\164 9. * If type \
           = \"BIGNUMERIC\": 1 \226\137\164 precision - scale \226\137\164 38 \
           and 0 \226\137\164 scale \226\137\164 38. Acceptable values for \
           precision if only precision is specified but not scale (and thus \
           scale is interpreted to be equal to zero): * If type = \"NUMERIC\": \
           1 \226\137\164 precision \226\137\164 29. * If type = \
           \"BIGNUMERIC\": 1 \226\137\164 precision \226\137\164 38. If scale \
           is specified but not precision, then it is invalid."]
    range_element_type : Table_field_schema_range_element_type.t option;
        (** Represents the type of a field element. *)
    rounding_mode : Table_field_schema_rounding_mode.t option;
        (** Optional. Specifies the rounding mode to be used when storing values of NUMERIC and BIGNUMERIC type. *)
    scale : int64 option;  (** Optional. See documentation for precision. *)
    timestamp_precision : int64 option;
        (** Optional. Precision (maximum number of total digits in base 10) for seconds of TIMESTAMP type. Possible values include: * 6 (Default, for TIMESTAMP type with microsecond precision) * 12 (For TIMESTAMP type with picosecond precision) Default: [6]. *)
    type_ : string option;
        (** Required. The field data type. Possible values include: * STRING * BYTES * INTEGER (or INT64) * FLOAT (or FLOAT64) * BOOLEAN (or BOOL) * TIMESTAMP * DATE * TIME * DATETIME * GEOGRAPHY * NUMERIC * BIGNUMERIC * JSON * RECORD (or STRUCT) * RANGE Use of RECORD/STRUCT indicates that the field contains a nested schema. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?categories:Table_field_schema_categories.t ->
    ?collation:string ->
    ?data_governance_tags_info:Table_field_schema_data_governance_tags_info.t ->
    ?data_policies:Data_policy_option.t list ->
    ?data_policy_list:Data_policy_list.t ->
    ?default_value_expression:string ->
    ?description:string ->
    ?fields:t list ->
    ?foreign_type_definition:string ->
    ?generated_column:Generated_column.t ->
    ?max_length:int64 ->
    ?mode:string ->
    ?name:string ->
    ?policy_tags:Table_field_schema_policy_tags.t ->
    ?precision:int64 ->
    ?range_element_type:Table_field_schema_range_element_type.t ->
    ?rounding_mode:Table_field_schema_rounding_mode.t ->
    ?scale:int64 ->
    ?timestamp_precision:int64 ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Required. Specifies the system which defines the foreign data type.

@canonical Gcloud_bigquery_v2.Foreign_type_info_type_system *)
module Foreign_type_info_type_system : sig
  type t =
    | TYPE_SYSTEM_UNSPECIFIED  (** TypeSystem not specified. *)
    | HIVE  (** Represents Hive data types. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Metadata about the foreign data type definition such as the system in which the type is defined.

@canonical Gcloud_bigquery_v2.Foreign_type_info *)
module Foreign_type_info : sig
  type t = {
    type_system : Foreign_type_info_type_system.t option;
        (** Required. Specifies the system which defines the foreign data type. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?type_system:Foreign_type_info_type_system.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schema of a table

@canonical Gcloud_bigquery_v2.Table_schema *)
module Table_schema : sig
  type t = {
    fields : Table_field_schema.t list option;
        (** Describes the fields in a table. *)
    foreign_type_info : Foreign_type_info.t option;
        (** Optional. Specifies metadata of the foreign data type definition in field schema (TableFieldSchema.foreign_type_definition). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?fields:Table_field_schema.t list ->
    ?foreign_type_info:Foreign_type_info.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [tableDefinitions] member of {!Gcloud_bigquery_v2.Job_configuration_query.t}.

@canonical Gcloud_bigquery_v2.External_data_configuration *)
module External_data_configuration : sig
  type t = {
    autodetect : bool option;
        (** Try to detect schema and format options automatically. Any option specified explicitly will be honored. *)
    avro_options : Avro_options.t option;
        (** Optional. Additional properties to set if sourceFormat is set to AVRO. *)
    bigtable_options : Bigtable_options.t option;
        (** Optional. Additional options if sourceFormat is set to BIGTABLE. *)
    compression : string option;
        (** Optional. The compression type of the data source. Possible values include GZIP and NONE. The default value is NONE. This setting is ignored for Google Cloud Bigtable, Google Cloud Datastore backups, Avro, ORC and Parquet formats. An empty string is an invalid value. *)
    connection_id : string option;
        (** Optional. The connection specifying the credentials to be used to read external storage, such as Azure Blob, Cloud Storage, or S3. The connection_id can have the form [{project_id}.{location_id};{connection_id}] or [projects/{project_id}/locations/{location_id}/connections/{connection_id}]. *)
    csv_options : Csv_options.t option;
        (** Optional. Additional properties to set if sourceFormat is set to CSV. *)
    date_format : string option;
        (** Optional. Format used to parse DATE values. Supports C-style and SQL-style values. *)
    datetime_format : string option;
        (** Optional. Format used to parse DATETIME values. Supports C-style and SQL-style values. *)
    decimal_target_types :
      External_data_configuration_decimal_target_types_item.t list option;
        [@ocaml.doc
          "Defines the list of possible SQL data types to which the source \
           decimal values are converted. This list and the precision and the \
           scale parameters of the decimal field determine the target type. In \
           the order of NUMERIC, BIGNUMERIC, and STRING, a type is picked if \
           it is in the specified list and if it supports the precision and \
           the scale. STRING supports all precision and scale values. If none \
           of the listed types supports the precision and the scale, the type \
           supporting the widest range in the specified list is picked, and if \
           a value exceeds the supported range when reading the data, an error \
           will be thrown. Example: Suppose the value of this field is \
           \\[\"NUMERIC\", \"BIGNUMERIC\"\\]. If (precision,scale) is: * \
           (38,9) -> NUMERIC; * (39,9) -> BIGNUMERIC (NUMERIC cannot hold 30 \
           integer digits); * (38,10) -> BIGNUMERIC (NUMERIC cannot hold 10 \
           fractional digits); * (76,38) -> BIGNUMERIC; * (77,38) -> \
           BIGNUMERIC (error if value exceeds supported range). This field \
           cannot contain duplicate types. The order of the types in this \
           field is ignored. For example, \\[\"BIGNUMERIC\", \"NUMERIC\"\\] is \
           the same as \\[\"NUMERIC\", \"BIGNUMERIC\"\\] and NUMERIC always \
           takes precedence over BIGNUMERIC. Defaults to \\[\"NUMERIC\", \
           \"STRING\"\\] for ORC and \\[\"NUMERIC\"\\] for the other file \
           formats."]
    file_set_spec_type :
      External_data_configuration_file_set_spec_type.t option;
        (** Optional. Specifies how source URIs are interpreted for constructing the file set to load. By default source URIs are expanded against the underlying storage. Other options include specifying manifest files. Only applicable to object storage systems. *)
    google_sheets_options : Google_sheets_options.t option;
        (** Optional. Additional options if sourceFormat is set to GOOGLE_SHEETS. *)
    hive_partitioning_options : Hive_partitioning_options.t option;
        (** Optional. When set, configures hive partitioning support. Not all storage formats support hive partitioning -- requesting hive partitioning on an unsupported format will lead to an error, as will providing an invalid specification. *)
    ignore_unknown_values : bool option;
        (** Optional. Indicates if BigQuery should allow extra values that are not represented in the table schema. If true, the extra values are ignored. If false, records with extra columns are treated as bad records, and if there are too many bad records, an invalid error is returned in the job result. The default value is false. The sourceFormat property determines what BigQuery treats as an extra value: CSV: Trailing columns JSON: Named values that don't match any column names Google Cloud Bigtable: This setting is ignored. Google Cloud Datastore backups: This setting is ignored. Avro: This setting is ignored. ORC: This setting is ignored. Parquet: This setting is ignored. *)
    json_extension : External_data_configuration_json_extension.t option;
        (** Optional. Load option to be used together with source_format newline-delimited JSON to indicate that a variant of JSON is being loaded. To load newline-delimited GeoJSON, specify GEOJSON (and source_format must be set to NEWLINE_DELIMITED_JSON). *)
    json_options : Json_options.t option;
        (** Optional. Additional properties to set if sourceFormat is set to JSON. *)
    max_bad_records : int option;
        (** Optional. The maximum number of bad records that BigQuery can ignore when reading data. If the number of bad records exceeds this value, an invalid error is returned in the job result. The default value is 0, which requires that all records are valid. This setting is ignored for Google Cloud Bigtable, Google Cloud Datastore backups, Avro, ORC and Parquet formats. *)
    metadata_cache_mode :
      External_data_configuration_metadata_cache_mode.t option;
        (** Optional. Metadata Cache Mode for the table. Set this to enable caching of metadata from external data source. *)
    object_metadata : External_data_configuration_object_metadata.t option;
        (** Optional. ObjectMetadata is used to create Object Tables. Object Tables contain a listing of objects (with their metadata) found at the source_uris. If ObjectMetadata is set, source_format should be omitted. Currently SIMPLE is the only supported Object Metadata type. *)
    parquet_options : Parquet_options.t option;
        (** Optional. Additional properties to set if sourceFormat is set to PARQUET. *)
    reference_file_schema_uri : string option;
        (** Optional. When creating an external table, the user can provide a reference file with the table schema. This is enabled for the following formats: AVRO, PARQUET, ORC. *)
    schema : Table_schema.t option;
        (** Optional. The schema for the data. Schema is required for CSV and JSON formats if autodetect is not on. Schema is disallowed for Google Cloud Bigtable, Cloud Datastore backups, Avro, ORC and Parquet formats. *)
    source_format : string option;
        [@ocaml.doc
          "\\[Required\\] The data format. For CSV files, specify \"CSV\". For \
           Google sheets, specify \"GOOGLE_SHEETS\". For newline-delimited \
           JSON, specify \"NEWLINE_DELIMITED_JSON\". For Avro files, specify \
           \"AVRO\". For Google Cloud Datastore backups, specify \
           \"DATASTORE_BACKUP\". For Apache Iceberg tables, specify \
           \"ICEBERG\". For ORC files, specify \"ORC\". For Parquet files, \
           specify \"PARQUET\". \\[Beta\\] For Google Cloud Bigtable, specify \
           \"BIGTABLE\"."]
    source_uris : string list option;
        (** \[Required\] The fully-qualified URIs that point to your data in Google Cloud. For Google Cloud Storage URIs: Each URI can contain one '{e ' wildcard character and it must come after the 'bucket' name. Size limits related to load jobs apply to external data sources. For Google Cloud Bigtable URIs: Exactly one URI can be specified and it has be a fully specified and valid HTTPS URL for a Google Cloud Bigtable table. For Google Cloud Datastore backups, exactly one URI can be specified. Also, the '}' wildcard character is not allowed. *)
    time_format : string option;
        (** Optional. Format used to parse TIME values. Supports C-style and SQL-style values. *)
    time_zone : string option;
        (** Optional. Time zone used when parsing timestamp values that do not have specific time zone information (e.g. 2024-04-20 12:34:56). The expected format is a IANA timezone string (e.g. America/Los_Angeles). *)
    timestamp_format : string option;
        (** Optional. Format used to parse TIMESTAMP values. Supports C-style and SQL-style values. *)
    timestamp_target_precision : int list option;
        (** Precisions (maximum number of total digits in base 10) for seconds of TIMESTAMP types that are allowed to the destination table for autodetection mode. Available for the formats: CSV, PARQUET, AVRO, and Iceberg External Table. Possible values include: Not Specified, \[\], or \[6\]: timestamp(6) for all auto detected TIMESTAMP columns \[6, 12\]: timestamp(6) for all auto detected TIMESTAMP columns that have less than 6 digits of subseconds. timestamp(12) for all auto detected TIMESTAMP columns that have more than 6 digits of subseconds. \[12\]: timestamp(12) for all auto detected TIMESTAMP columns. The order of the elements in this array is ignored. Inputs that have higher precision than the highest target precision in this array will be truncated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?autodetect:bool ->
    ?avro_options:Avro_options.t ->
    ?bigtable_options:Bigtable_options.t ->
    ?compression:string ->
    ?connection_id:string ->
    ?csv_options:Csv_options.t ->
    ?date_format:string ->
    ?datetime_format:string ->
    ?decimal_target_types:
      External_data_configuration_decimal_target_types_item.t list ->
    ?file_set_spec_type:External_data_configuration_file_set_spec_type.t ->
    ?google_sheets_options:Google_sheets_options.t ->
    ?hive_partitioning_options:Hive_partitioning_options.t ->
    ?ignore_unknown_values:bool ->
    ?json_extension:External_data_configuration_json_extension.t ->
    ?json_options:Json_options.t ->
    ?max_bad_records:int ->
    ?metadata_cache_mode:External_data_configuration_metadata_cache_mode.t ->
    ?object_metadata:External_data_configuration_object_metadata.t ->
    ?parquet_options:Parquet_options.t ->
    ?reference_file_schema_uri:string ->
    ?schema:Table_schema.t ->
    ?source_format:string ->
    ?source_uris:string list ->
    ?time_format:string ->
    ?time_zone:string ->
    ?timestamp_format:string ->
    ?timestamp_target_precision:int list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Experimental\] Defines the ranges for range partitioning.

@canonical Gcloud_bigquery_v2.Range_partitioning_range *)
module Range_partitioning_range : sig
  type t = {
    end_ : int64 option;
        (** \[Experimental\] The end of range partitioning, exclusive. *)
    interval : int64 option;
        (** \[Experimental\] The width of each interval. *)
    start : int64 option;
        (** \[Experimental\] The start of range partitioning, inclusive. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?end_:int64 -> ?interval:int64 -> ?start:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [rangePartitioning] member of {!Gcloud_bigquery_v2.Job_configuration_load.t}.

@canonical Gcloud_bigquery_v2.Range_partitioning *)
module Range_partitioning : sig
  type t = {
    field : string option;
        (** Required. The name of the column to partition the table on. It must be a top-level, INT64 column whose mode is NULLABLE or REQUIRED. *)
    range : Range_partitioning_range.t option;
        (** \[Experimental\] Defines the ranges for range partitioning. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?field:string -> ?range:Range_partitioning_range.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [timePartitioning] member of {!Gcloud_bigquery_v2.Job_configuration_load.t}.

@canonical Gcloud_bigquery_v2.Time_partitioning *)
module Time_partitioning : sig
  type t = {
    expiration_ms : int64 option;
        (** Optional. Number of milliseconds for which to keep the storage for a partition. A wrapper is used here because 0 is an invalid value. *)
    field : string option;
        (** Optional. If not set, the table is partitioned by pseudo column '_PARTITIONTIME'; if set, the table is partitioned by this field. The field must be a top-level TIMESTAMP or DATE field. Its mode must be NULLABLE or REQUIRED. A wrapper is used here because an empty string is an invalid value. *)
    require_partition_filter : bool option;
        (** If set to true, queries over this table require a partition filter that can be used for partition elimination to be specified. This field is deprecated; please set the field with the same name on the table itself instead. This field needs a wrapper because we want to output the default value, false, if the user explicitly set it. Default: [false].

{b Deprecated.} *)
    type_ : string option;
        (** Required. The supported types are DAY, HOUR, MONTH, and YEAR, which will generate one partition per day, hour, month, and year, respectively. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?expiration_ms:int64 ->
    ?field:string ->
    ?require_partition_filter:bool ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** This is used for defining User Defined Function (UDF) resources only when using legacy SQL. Users of GoogleSQL should leverage either DDL (e.g. CREATE \[TEMPORARY\] FUNCTION ... ) or the Routines API to define UDF resources. For additional information on migrating, see: https://cloud.google.com/bigquery/docs/reference/standard-sql/migrating-from-legacy-sql#differences_in_user-defined_javascript_functions

@canonical Gcloud_bigquery_v2.User_defined_function_resource *)
module User_defined_function_resource : sig
  type t = {
    inline_code : string option;
        (** \[Pick one\] An inline resource that contains code for a user-defined function (UDF). Providing a inline code resource is equivalent to providing a URI for a file containing the same code. *)
    resource_uri : string option;
        (** \[Pick one\] A code resource to load from a Google Cloud Storage URI (gs://bucket/path). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?inline_code:string -> ?resource_uri:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

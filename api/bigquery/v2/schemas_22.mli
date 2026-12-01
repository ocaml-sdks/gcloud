(** Schemas (part 22): see {!Gcloud_bigquery_v2}. *)

(**/**)

module Clustering = Schemas_14.Clustering
module Encryption_configuration = Schemas_3.Encryption_configuration
module Error_proto = Schemas_11.Error_proto
module External_data_configuration = Schemas_14.External_data_configuration
module Range_partitioning = Schemas_14.Range_partitioning
module Restriction_config = Schemas_6.Restriction_config
module Table_reference = Schemas_3.Table_reference
module Table_schema = Schemas_14.Table_schema
module Time_partitioning = Schemas_14.Time_partitioning

module User_defined_function_resource =
  Schemas_14.User_defined_function_resource

(**/**)

module Aggregation_threshold_policy : sig
  type t = {
    privacy_unit_columns : string list option;
        [@ocaml.doc
          "Optional. The privacy unit column(s) associated with this policy. \
           For now, only one column per data source object (table, view) is \
           allowed as a privacy unit column. Representing as a repeated field \
           in metadata for extensibility to multiple columns in future. \
           Duplicates and Repeated struct fields are not allowed. For nested \
           fields, use dot notation (\"outer.inner\")"]
    threshold : int64 option;
        [@ocaml.doc
          "Optional. The threshold for the \"aggregation threshold\" policy."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?privacy_unit_columns:string list -> ?threshold:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Represents privacy policy associated with \"aggregation threshold\" method.\n\n\
   @canonical Gcloud_bigquery_v2.Aggregation_threshold_policy"]

(** Optional. The file format the table data is stored in.

@canonical Gcloud_bigquery_v2.Big_lake_configuration_file_format *)
module Big_lake_configuration_file_format : sig
  type t =
    | FILE_FORMAT_UNSPECIFIED  (** Default Value. *)
    | PARQUET  (** Apache Parquet format. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. The type of Metadata Export for BigLake Managed Tables.

@canonical Gcloud_bigquery_v2.Big_lake_configuration_metadata_export_mode *)
module Big_lake_configuration_metadata_export_mode : sig
  type t =
    | METADATA_EXPORT_MODE_UNSPECIFIED
        (** No export type specified. This will default to ASYNC. *)
    | ASYNC  (** Async export mode. *)
    | MANUAL  (** Manual metadata export. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. The table format the metadata only snapshots are stored in.

@canonical Gcloud_bigquery_v2.Big_lake_configuration_table_format *)
module Big_lake_configuration_table_format : sig
  type t =
    | TABLE_FORMAT_UNSPECIFIED  (** Default Value. *)
    | ICEBERG  (** Apache Iceberg format. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for BigQuery tables for Apache Iceberg (formerly BigLake managed tables.)

@canonical Gcloud_bigquery_v2.Big_lake_configuration *)
module Big_lake_configuration : sig
  type t = {
    connection_id : string option;
        [@ocaml.doc
          "Optional. The connection specifying the credentials to be used to \
           read and write to external storage, such as Cloud Storage. The \
           connection_id can have the form \
           [{project}.{location}.{connection_id}] or \
           `projects/\\{project\\}/locations/\\{location\\}/connections/\\{connection_id\\}\"."]
    file_format : Big_lake_configuration_file_format.t option;
        (** Optional. The file format the table data is stored in. *)
    metadata_export_mode : Big_lake_configuration_metadata_export_mode.t option;
        (** Optional. The type of Metadata Export for BigLake Managed Tables. *)
    storage_uri : string option;
        (** Optional. The fully qualified location prefix of the external folder where table data is stored. The '*' wildcard character is not allowed. The URI should be in the format [gs://bucket/path_to_table/] *)
    table_format : Big_lake_configuration_table_format.t option;
        (** Optional. The table format the metadata only snapshots are stored in. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?connection_id:string ->
    ?file_format:Big_lake_configuration_file_format.t ->
    ?metadata_export_mode:Big_lake_configuration_metadata_export_mode.t ->
    ?storage_uri:string ->
    ?table_format:Big_lake_configuration_table_format.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [iterationResults] member of {!Gcloud_bigquery_v2.Bqml_training_run.t}.

@canonical Gcloud_bigquery_v2.Bqml_iteration_result *)
module Bqml_iteration_result : sig
  type t = {
    duration_ms : int64 option;  (** Deprecated. *)
    eval_loss : float option;  (** Deprecated. *)
    index : int option;  (** Deprecated. *)
    learn_rate : float option;  (** Deprecated. *)
    training_loss : float option;  (** Deprecated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?duration_ms:int64 ->
    ?eval_loss:float ->
    ?index:int ->
    ?learn_rate:float ->
    ?training_loss:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Deprecated.

@canonical Gcloud_bigquery_v2.Bqml_training_run_training_options *)
module Bqml_training_run_training_options : sig
  type t = {
    early_stop : bool option;
    l1_reg : float option;
    l2_reg : float option;
    learn_rate : float option;
    learn_rate_strategy : string option;
    line_search_init_learn_rate : float option;
    max_iteration : int64 option;
    min_rel_progress : float option;
    warm_start : bool option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?early_stop:bool ->
    ?l1_reg:float ->
    ?l2_reg:float ->
    ?learn_rate:float ->
    ?learn_rate_strategy:string ->
    ?line_search_init_learn_rate:float ->
    ?max_iteration:int64 ->
    ?min_rel_progress:float ->
    ?warm_start:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [trainingRuns] member of {!Gcloud_bigquery_v2.Model_definition.t}.

@canonical Gcloud_bigquery_v2.Bqml_training_run *)
module Bqml_training_run : sig
  type t = {
    iteration_results : Bqml_iteration_result.t list option;  (** Deprecated. *)
    start_time : string option;  (** Deprecated. *)
    state : string option;  (** Deprecated. *)
    training_options : Bqml_training_run_training_options.t option;
        (** Deprecated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?iteration_results:Bqml_iteration_result.t list ->
    ?start_time:string ->
    ?state:string ->
    ?training_options:Bqml_training_run_training_options.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Information about base table and clone time of a table clone.

@canonical Gcloud_bigquery_v2.Clone_definition *)
module Clone_definition : sig
  type t = {
    base_table_reference : Table_reference.t option;
        (** Required. Reference describing the ID of the table that was cloned. *)
    clone_time : string option;
        (** Required. The time at which the base table was cloned. This value is reported in the JSON response using RFC3339 format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base_table_reference:Table_reference.t -> ?clone_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

module Differential_privacy_policy : sig
  type t = {
    delta_budget : float option;
        (** Optional. The total delta budget for all queries against the privacy-protected view. Each subscriber query against this view charges the amount of delta that is pre-defined by the contributor through the privacy policy delta_per_query field. If there is sufficient budget, then the subscriber query attempts to complete. It might still fail due to other reasons, in which case the charge is refunded. If there is insufficient budget the query is rejected. There might be multiple charge attempts if a single query references multiple views. In this case there must be sufficient budget for all charges or the query is rejected and charges are refunded in best effort. The budget does not have a refresh policy and can only be updated via ALTER VIEW or circumvented by creating a new view that can be queried with a fresh budget. *)
    delta_budget_remaining : float option;
        (** Output only. The delta budget remaining. If budget is exhausted, no more queries are allowed. Note that the budget for queries that are in progress is deducted before the query executes. If the query fails or is cancelled then the budget is refunded. In this case the amount of budget remaining can increase. *)
    delta_per_query : float option;
        (** Optional. The delta value that is used per query. Delta represents the probability that any row will fail to be epsilon differentially private. Indicates the risk associated with exposing aggregate rows in the result of a query. *)
    epsilon_budget : float option;
        (** Optional. The total epsilon budget for all queries against the privacy-protected view. Each subscriber query against this view charges the amount of epsilon they request in their query. If there is sufficient budget, then the subscriber query attempts to complete. It might still fail due to other reasons, in which case the charge is refunded. If there is insufficient budget the query is rejected. There might be multiple charge attempts if a single query references multiple views. In this case there must be sufficient budget for all charges or the query is rejected and charges are refunded in best effort. The budget does not have a refresh policy and can only be updated via ALTER VIEW or circumvented by creating a new view that can be queried with a fresh budget. *)
    epsilon_budget_remaining : float option;
        (** Output only. The epsilon budget remaining. If budget is exhausted, no more queries are allowed. Note that the budget for queries that are in progress is deducted before the query executes. If the query fails or is cancelled then the budget is refunded. In this case the amount of budget remaining can increase. *)
    max_epsilon_per_query : float option;
        (** Optional. The maximum epsilon value that a query can consume. If the subscriber specifies epsilon as a parameter in a SELECT query, it must be less than or equal to this value. The epsilon parameter controls the amount of noise that is added to the groups — a higher epsilon means less noise. *)
    max_groups_contributed : int64 option;
        (** Optional. The maximum groups contributed value that is used per query. Represents the maximum number of groups to which each protected entity can contribute. Changing this value does not improve or worsen privacy. The best value for accuracy and utility depends on the query and data. *)
    privacy_unit_column : string option;
        (** Optional. The privacy unit column associated with this policy. Differential privacy policies can only have one privacy unit column per data source object (table, view). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?delta_budget:float ->
    ?delta_budget_remaining:float ->
    ?delta_per_query:float ->
    ?epsilon_budget:float ->
    ?epsilon_budget_remaining:float ->
    ?max_epsilon_per_query:float ->
    ?max_groups_contributed:int64 ->
    ?privacy_unit_column:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Represents privacy policy associated with \"differential privacy\" method.\n\n\
   @canonical Gcloud_bigquery_v2.Differential_privacy_policy"]

(** Serializer and deserializer information.

@canonical Gcloud_bigquery_v2.Ser_de_info *)
module Ser_de_info : sig
  type t = {
    name : string option;
        (** Optional. Name of the SerDe. The maximum length is 256 characters. *)
    parameters : string Gcloud_runtime.String_map.t option;
        (** Optional. Key-value pairs that define the initialization parameters for the serialization library. Maximum size 10 Kib. *)
    serialization_library : string option;
        (** Required. Specifies a fully-qualified class name of the serialization library that is responsible for the translation of data between table representation and the underlying low-level input and output format structures. The maximum length is 256 characters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string ->
    ?parameters:string Gcloud_runtime.String_map.t ->
    ?serialization_library:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains information about how a table's data is stored and accessed by open source query engines.

@canonical Gcloud_bigquery_v2.Storage_descriptor *)
module Storage_descriptor : sig
  type t = {
    input_format : string option;
        [@ocaml.doc
          "Optional. Specifies the fully qualified class name of the \
           InputFormat (e.g. \
           \"org.apache.hadoop.hive.ql.io.orc.OrcInputFormat\"). The maximum \
           length is 128 characters."]
    location_uri : string option;
        (** Optional. The physical location of the table (e.g. [gs://spark-dataproc-data/pangea-data/case_sensitive/] or [gs://spark-dataproc-data/pangea-data/*]). The maximum length is 2056 bytes. *)
    output_format : string option;
        [@ocaml.doc
          "Optional. Specifies the fully qualified class name of the \
           OutputFormat (e.g. \
           \"org.apache.hadoop.hive.ql.io.orc.OrcOutputFormat\"). The maximum \
           length is 128 characters."]
    serde_info : Ser_de_info.t option;
        (** Optional. Serializer and deserializer information. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?input_format:string ->
    ?location_uri:string ->
    ?output_format:string ->
    ?serde_info:Ser_de_info.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Metadata about open source compatible table. The fields contained in these options correspond to Hive metastore's table-level properties.

@canonical Gcloud_bigquery_v2.External_catalog_table_options *)
module External_catalog_table_options : sig
  type t = {
    connection_id : string option;
        (** Optional. A connection ID that specifies the credentials to be used to read external storage, such as Azure Blob, Cloud Storage, or Amazon S3. This connection is needed to read the open source table from BigQuery. The connection_id format must be either [..] or [projects//locations//connections/]. *)
    parameters : string Gcloud_runtime.String_map.t option;
        (** Optional. A map of the key-value pairs defining the parameters and properties of the open source table. Corresponds with Hive metastore table parameters. Maximum size of 4MiB. *)
    storage_descriptor : Storage_descriptor.t option;
        (** Optional. A storage descriptor containing information about the physical storage of this table. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?connection_id:string ->
    ?parameters:string Gcloud_runtime.String_map.t ->
    ?storage_descriptor:Storage_descriptor.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A view can be represented in multiple ways. Each representation has its own dialect. This message stores the metadata required for these representations.

@canonical Gcloud_bigquery_v2.Foreign_view_definition *)
module Foreign_view_definition : sig
  type t = {
    dialect : string option;
        (** Optional. Represents the dialect of the query. *)
    query : string option;  (** Required. The query that defines the view. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?dialect:string -> ?query:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Specifies if a join is required or not on queries for the view. Default is JOIN_CONDITION_UNSPECIFIED.

@canonical Gcloud_bigquery_v2.Join_restriction_policy_join_condition *)
module Join_restriction_policy_join_condition : sig
  type t =
    | JOIN_CONDITION_UNSPECIFIED
        (** A join is neither required nor restricted on any column. Default value. *)
    | JOIN_ANY
        (** A join is required on at least one of the specified columns. *)
    | JOIN_ALL  (** A join is required on all specified columns. *)
    | JOIN_NOT_REQUIRED
        (** A join is not required, but if present it is only permitted on 'join_allowed_columns' *)
    | JOIN_BLOCKED  (** Joins are blocked for all queries. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

module Join_restriction_policy : sig
  type t = {
    join_allowed_columns : string list option;
        (** Optional. The only columns that joins are allowed on. This field is must be specified for join_conditions JOIN_ANY and JOIN_ALL and it cannot be set for JOIN_BLOCKED. *)
    join_condition : Join_restriction_policy_join_condition.t option;
        (** Optional. Specifies if a join is required or not on queries for the view. Default is JOIN_CONDITION_UNSPECIFIED. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?join_allowed_columns:string list ->
    ?join_condition:Join_restriction_policy_join_condition.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Represents privacy policy associated with \"join restrictions\". Join \
   restriction gives data providers the ability to enforce joins on the \
   'join_allowed_columns' when data is queried from a privacy protected view.\n\n\
   @canonical Gcloud_bigquery_v2.Join_restriction_policy"]

(** Definition and configuration of a materialized view.

@canonical Gcloud_bigquery_v2.Materialized_view_definition *)
module Materialized_view_definition : sig
  type t = {
    allow_non_incremental_definition : bool option;
        (** Optional. This option declares the intention to construct a materialized view that isn't refreshed incrementally. Non-incremental materialized views support an expanded range of SQL queries. The [allow_non_incremental_definition] option can't be changed after the materialized view is created. *)
    enable_refresh : bool option;
        [@ocaml.doc
          "Optional. Enable automatic refresh of the materialized view when \
           the base table is updated. The default value is \"true\"."]
    last_refresh_time : int64 option;
        (** Output only. The time when this materialized view was last refreshed, in milliseconds since the epoch. *)
    max_staleness : string option;
        (** \[Optional\] Max staleness of data that could be returned when materizlized view is queried (formatted as Google SQL Interval type). *)
    query : string option;
        (** Required. A query whose results are persisted. *)
    refresh_interval_ms : int64 option;
        [@ocaml.doc
          "Optional. The maximum frequency at which this materialized view \
           will be refreshed. The default value is \"1800000\" (30 minutes)."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allow_non_incremental_definition:bool ->
    ?enable_refresh:bool ->
    ?last_refresh_time:int64 ->
    ?max_staleness:string ->
    ?query:string ->
    ?refresh_interval_ms:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Status of a materialized view. The last refresh timestamp status is omitted here, but is present in the MaterializedViewDefinition message.

@canonical Gcloud_bigquery_v2.Materialized_view_status *)
module Materialized_view_status : sig
  type t = {
    last_refresh_status : Error_proto.t option;
        (** Output only. Error result of the last automatic refresh. If present, indicates that the last automatic refresh was unsuccessful. *)
    refresh_watermark : string option;
        (** Output only. Refresh watermark of materialized view. The base tables' data were collected into the materialized view cache until this time. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?last_refresh_status:Error_proto.t -> ?refresh_watermark:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Deprecated.

@canonical Gcloud_bigquery_v2.Model_definition_model_options *)
module Model_definition_model_options : sig
  type t = {
    labels : string list option;
    loss_type : string option;
    model_type : string option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?labels:string list -> ?loss_type:string -> ?model_type:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [model] member of {!Gcloud_bigquery_v2.Table.t}.

@canonical Gcloud_bigquery_v2.Model_definition *)
module Model_definition : sig
  type t = {
    model_options : Model_definition_model_options.t option;  (** Deprecated. *)
    training_runs : Bqml_training_run.t list option;  (** Deprecated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?model_options:Model_definition_model_options.t ->
    ?training_runs:Bqml_training_run.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The partitioning column information.

@canonical Gcloud_bigquery_v2.Partitioned_column *)
module Partitioned_column : sig
  type t = {
    field : string option;  (** Required. The name of the partition column. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?field:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The partitioning information, which includes managed table, external table and metastore partitioned table partition information.

@canonical Gcloud_bigquery_v2.Partitioning_definition *)
module Partitioning_definition : sig
  type t = {
    partitioned_column : Partitioned_column.t list option;
        (** Optional. Details about each partitioning column. This field is output only for all partitioning types other than metastore partitioned tables. BigQuery native tables only support 1 partitioning column. Other table types may support 0, 1 or more partitioning columns. For metastore partitioned tables, the order must match the definition order in the Hive Metastore, where it must match the physical layout of the table. For example, CREATE TABLE a_table(id BIGINT, name STRING) PARTITIONED BY (city STRING, state STRING). In this case the values must be \['city', 'state'\] in that order. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?partitioned_column:Partitioned_column.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents privacy policy that contains the privacy requirements specified by the data owner. Currently, this is only supported on views.

@canonical Gcloud_bigquery_v2.Privacy_policy *)
module Privacy_policy : sig
  type t = {
    aggregation_threshold_policy : Aggregation_threshold_policy.t option;
        (** Optional. Policy used for aggregation thresholds. *)
    differential_privacy_policy : Differential_privacy_policy.t option;
        (** Optional. Policy used for differential privacy. *)
    join_restriction_policy : Join_restriction_policy.t option;
        (** Optional. Join restriction policy is outside of the one of policies, since this policy can be set along with other policies. This policy gives data providers the ability to enforce joins on the 'join_allowed_columns' when data is queried from a privacy protected view. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aggregation_threshold_policy:Aggregation_threshold_policy.t ->
    ?differential_privacy_policy:Differential_privacy_policy.t ->
    ?join_restriction_policy:Join_restriction_policy.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output-only policy member strings of a Google Cloud resource's built-in identity.

@canonical Gcloud_bigquery_v2.Resource_policy_member *)
module Resource_policy_member : sig
  type t = {
    iam_policy_name_principal : string option;
        (** Output only. IAM policy binding member referring to a Google Cloud resource by user-assigned name (https://google.aip.dev/122). If a resource is deleted and recreated with the same name, the binding will be applicable to the new resource. Example: [principal://parametermanager.googleapis.com/projects/12345/name/locations/us-central1-a/parameters/my-parameter] *)
    iam_policy_uid_principal : string option;
        (** Output only. IAM policy binding member referring to a Google Cloud resource by system-assigned unique identifier (https://google.aip.dev/148#uid). If a resource is deleted and recreated with the same name, the binding will not be applicable to the new resource Example: [principal://parametermanager.googleapis.com/projects/12345/uid/locations/us-central1-a/parameters/a918fed5] *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?iam_policy_name_principal:string ->
    ?iam_policy_uid_principal:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Information about base table and snapshot time of the snapshot.

@canonical Gcloud_bigquery_v2.Snapshot_definition *)
module Snapshot_definition : sig
  type t = {
    base_table_reference : Table_reference.t option;
        (** Required. Reference describing the ID of the table that was snapshot. *)
    snapshot_time : string option;
        (** Required. The time at which the base table was snapshot. This value is reported in the JSON response using RFC3339 format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base_table_reference:Table_reference.t ->
    ?snapshot_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [streamingBuffer] member of {!Gcloud_bigquery_v2.Table.t}.

@canonical Gcloud_bigquery_v2.Streamingbuffer *)
module Streamingbuffer : sig
  type t = {
    estimated_bytes : int64 option;
        (** Output only. A lower-bound estimate of the number of bytes currently in the streaming buffer. *)
    estimated_rows : int64 option;
        (** Output only. A lower-bound estimate of the number of rows currently in the streaming buffer. *)
    oldest_entry_time : int64 option;
        (** Output only. Contains the timestamp of the oldest entry in the streaming buffer, in milliseconds since the epoch, if the streaming buffer is available. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?estimated_bytes:int64 ->
    ?estimated_rows:int64 ->
    ?oldest_entry_time:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Defines the default rounding mode specification of new decimal fields (NUMERIC OR BIGNUMERIC) in the table. During table creation or update, if a decimal field is added to this table without an explicit rounding mode specified, then the field inherits the table default rounding mode. Changing this field doesn't affect existing fields.

@canonical Gcloud_bigquery_v2.Table_default_rounding_mode *)
module Table_default_rounding_mode : sig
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

(** Optional. If set, overrides the default managed table type configured in the dataset.

@canonical Gcloud_bigquery_v2.Table_managed_table_type *)
module Table_managed_table_type : sig
  type t =
    | MANAGED_TABLE_TYPE_UNSPECIFIED  (** No managed table type specified. *)
    | NATIVE  (** The managed table is a native BigQuery table. *)
    | BIGLAKE
        (** The managed table is a BigLake table for Apache Iceberg in BigQuery. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The pair of the foreign key column and primary key column.

@canonical Gcloud_bigquery_v2.Table_constraints_foreign_keys_item_column_references_item *)
module Table_constraints_foreign_keys_item_column_references_item : sig
  type t = {
    referenced_column : string option;
        (** Required. The column in the primary key that are referenced by the referencing_column. *)
    referencing_column : string option;
        (** Required. The column that composes the foreign key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?referenced_column:string -> ?referencing_column:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [referencedTable] member of {!Gcloud_bigquery_v2.Table_constraints_foreign_keys_item.t}.

@canonical Gcloud_bigquery_v2.Table_constraints_foreign_keys_item_referenced_table *)
module Table_constraints_foreign_keys_item_referenced_table : sig
  type t = {
    dataset_id : string option;
    project_id : string option;
    table_id : string option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dataset_id:string -> ?project_id:string -> ?table_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a foreign key constraint on a table's columns.

@canonical Gcloud_bigquery_v2.Table_constraints_foreign_keys_item *)
module Table_constraints_foreign_keys_item : sig
  type t = {
    column_references :
      Table_constraints_foreign_keys_item_column_references_item.t list option;
        (** Required. The columns that compose the foreign key. *)
    name : string option;
        (** Optional. Set only if the foreign key constraint is named. *)
    referenced_table :
      Table_constraints_foreign_keys_item_referenced_table.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?column_references:
      Table_constraints_foreign_keys_item_column_references_item.t list ->
    ?name:string ->
    ?referenced_table:Table_constraints_foreign_keys_item_referenced_table.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents the primary key constraint on a table's columns.

@canonical Gcloud_bigquery_v2.Table_constraints_primary_key *)
module Table_constraints_primary_key : sig
  type t = {
    columns : string list option;
        (** Required. The columns that are composed of the primary key constraint. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?columns:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The TableConstraints defines the primary key and foreign key.

@canonical Gcloud_bigquery_v2.Table_constraints *)
module Table_constraints : sig
  type t = {
    foreign_keys : Table_constraints_foreign_keys_item.t list option;
        (** Optional. Present only if the table has a foreign key. The foreign key is not enforced. *)
    primary_key : Table_constraints_primary_key.t option;
        (** Represents the primary key constraint on a table's columns. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?foreign_keys:Table_constraints_foreign_keys_item.t list ->
    ?primary_key:Table_constraints_primary_key.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Output only. Replication status of configured replication.

@canonical Gcloud_bigquery_v2.Table_replication_info_replication_status *)
module Table_replication_info_replication_status : sig
  type t =
    | REPLICATION_STATUS_UNSPECIFIED  (** Default value. *)
    | ACTIVE  (** Replication is Active with no errors. *)
    | SOURCE_DELETED  (** Source object is deleted. *)
    | PERMISSION_DENIED  (** Source revoked replication permissions. *)
    | UNSUPPORTED_CONFIGURATION
        (** Source configuration doesn't allow replication. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Replication info of a table created using [AS REPLICA] DDL like: [CREATE MATERIALIZED VIEW mv1 AS REPLICA OF src_mv]

@canonical Gcloud_bigquery_v2.Table_replication_info *)
module Table_replication_info : sig
  type t = {
    replicated_source_last_refresh_time : int64 option;
        (** Optional. Output only. If source is a materialized view, this field signifies the last refresh time of the source. *)
    replication_error : Error_proto.t option;
        (** Optional. Output only. Replication error that will permanently stopped table replication. *)
    replication_interval_ms : int64 option;
        (** Optional. Specifies the interval at which the source table is polled for updates. It's Optional. If not specified, default replication interval would be applied. *)
    replication_status : Table_replication_info_replication_status.t option;
        (** Optional. Output only. Replication status of configured replication. *)
    source_table : Table_reference.t option;
        (** Required. Source table reference that is replicated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?replicated_source_last_refresh_time:int64 ->
    ?replication_error:Error_proto.t ->
    ?replication_interval_ms:int64 ->
    ?replication_status:Table_replication_info_replication_status.t ->
    ?source_table:Table_reference.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Describes the definition of a logical view.

@canonical Gcloud_bigquery_v2.View_definition *)
module View_definition : sig
  type t = {
    foreign_definitions : Foreign_view_definition.t list option;
        (** Optional. Foreign view representations. *)
    privacy_policy : Privacy_policy.t option;
        (** Optional. Specifies the privacy policy for the view. *)
    query : string option;
        (** Required. A query that BigQuery executes when the view is referenced. *)
    use_explicit_column_names : bool option;
        (** True if the column names are explicitly specified. For example by using the 'CREATE VIEW v(c1, c2) AS ...' syntax. Can only be set for GoogleSQL views. *)
    use_legacy_sql : bool option;
        (** Specifies whether to use BigQuery's legacy SQL for this view. The default value is true. If set to false, the view uses BigQuery's {{:https://docs.cloud.google.com/bigquery/docs/introduction-sql} GoogleSQL}. Queries and views that reference this view must use the same flag value. A wrapper is used here because the default value is True. *)
    user_defined_function_resources :
      User_defined_function_resource.t list option;
        (** Describes user-defined function resources used in the query. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?foreign_definitions:Foreign_view_definition.t list ->
    ?privacy_policy:Privacy_policy.t ->
    ?query:string ->
    ?use_explicit_column_names:bool ->
    ?use_legacy_sql:bool ->
    ?user_defined_function_resources:User_defined_function_resource.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_bigquery_v2.Table *)
module Table : sig
  type t = {
    biglake_configuration : Big_lake_configuration.t option;
        (** Optional. Specifies the configuration of a BigQuery table for Apache Iceberg. *)
    clone_definition : Clone_definition.t option;
        (** Output only. Contains information about the clone. This value is set via the clone operation. *)
    clustering : Clustering.t option;
        (** Clustering specification for the table. Must be specified with time-based partitioning, data in the table will be first partitioned and subsequently clustered. *)
    creation_time : int64 option;
        (** Output only. The time when this table was created, in milliseconds since the epoch. *)
    default_collation : string option;
        (** Optional. Defines the default collation specification of new STRING fields in the table. During table creation or update, if a STRING field is added to this table without explicit collation specified, then the table inherits the table default collation. A change to this field affects only fields added afterwards, and does not alter the existing fields. The following values are supported: * 'und:ci': undetermined locale, case insensitive. * '': empty string. Default to case-sensitive behavior. *)
    default_rounding_mode : Table_default_rounding_mode.t option;
        (** Optional. Defines the default rounding mode specification of new decimal fields (NUMERIC OR BIGNUMERIC) in the table. During table creation or update, if a decimal field is added to this table without an explicit rounding mode specified, then the field inherits the table default rounding mode. Changing this field doesn't affect existing fields. *)
    description : string option;
        (** Optional. A user-friendly description of this table. *)
    encryption_configuration : Encryption_configuration.t option;
        (** Custom encryption configuration (e.g., Cloud KMS keys). *)
    etag : string option;  (** Output only. A hash of this resource. *)
    expiration_time : int64 option;
        (** Optional. The time when this table expires, in milliseconds since the epoch. If not present, the table will persist indefinitely. Expired tables will be deleted and their storage reclaimed. The defaultTableExpirationMs property of the encapsulating dataset can be used to set a default expirationTime on newly created tables. *)
    external_catalog_table_options : External_catalog_table_options.t option;
        (** Optional. Options defining open source compatible table. *)
    external_data_configuration : External_data_configuration.t option;
        (** Optional. Describes the data format, location, and other properties of a table stored outside of BigQuery. By defining these properties, the data source can then be queried as if it were a standard BigQuery table. *)
    friendly_name : string option;
        (** Optional. A descriptive name for this table. *)
    id : string option;
        (** Output only. An opaque ID uniquely identifying the table. *)
    kind : string option;
        (** The type of resource ID. Default: [bigquery#table]. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** The labels associated with this table. You can use these to organize and group your tables. Label keys and values can be no longer than 63 characters, can only contain lowercase letters, numeric characters, underscores and dashes. International characters are allowed. Label values are optional. Label keys must start with a letter and each label in the list must have a different key. *)
    last_modified_time : int64 option;
        (** Output only. The time when this table was last modified, in milliseconds since the epoch. *)
    location : string option;
        (** Output only. The geographic location where the table resides. This value is inherited from the dataset. *)
    managed_table_type : Table_managed_table_type.t option;
        (** Optional. If set, overrides the default managed table type configured in the dataset. *)
    materialized_view : Materialized_view_definition.t option;
        (** Optional. The materialized view definition. *)
    materialized_view_status : Materialized_view_status.t option;
        (** Output only. The materialized view status. *)
    max_staleness : string option;
        (** Optional. The maximum staleness of data that could be returned when the table (or stale MV) is queried. Staleness encoded as a string encoding of sql IntervalValue type. *)
    model : Model_definition.t option;  (** Deprecated. *)
    num_active_logical_bytes : int64 option;
        (** Output only. Number of logical bytes that are less than 90 days old. *)
    num_active_physical_bytes : int64 option;
        (** Output only. Number of physical bytes less than 90 days old. This data is not kept in real time, and might be delayed by a few seconds to a few minutes. *)
    num_bytes : int64 option;
        (** Output only. The size of this table in logical bytes, excluding any data in the streaming buffer. *)
    num_current_physical_bytes : int64 option;
        (** Output only. Number of physical bytes used by current live data storage. This data is not kept in real time, and might be delayed by a few seconds to a few minutes. *)
    num_long_term_bytes : int64 option;
        [@ocaml.doc
          "Output only. The number of logical bytes in the table that are \
           considered \"long-term storage\"."]
    num_long_term_logical_bytes : int64 option;
        (** Output only. Number of logical bytes that are more than 90 days old. *)
    num_long_term_physical_bytes : int64 option;
        (** Output only. Number of physical bytes more than 90 days old. This data is not kept in real time, and might be delayed by a few seconds to a few minutes. *)
    num_partitions : int64 option;
        (** Output only. The number of partitions present in the table or materialized view. This data is not kept in real time, and might be delayed by a few seconds to a few minutes. *)
    num_physical_bytes : int64 option;
        (** Output only. The physical size of this table in bytes. This includes storage used for time travel. *)
    num_rows : int64 option;
        (** Output only. The number of rows of data in this table, excluding any data in the streaming buffer. *)
    num_time_travel_physical_bytes : int64 option;
        (** Output only. Number of physical bytes used by time travel storage (deleted or changed data). This data is not kept in real time, and might be delayed by a few seconds to a few minutes. *)
    num_total_logical_bytes : int64 option;
        (** Output only. Total number of logical bytes in the table or materialized view. *)
    num_total_physical_bytes : int64 option;
        (** Output only. The physical size of this table in bytes. This also includes storage used for time travel. This data is not kept in real time, and might be delayed by a few seconds to a few minutes. *)
    partition_definition : Partitioning_definition.t option;
        (** Optional. The partition information for all table formats, including managed partitioned tables, hive partitioned tables, iceberg partitioned, and metastore partitioned tables. This field is only populated for metastore partitioned tables. For other table formats, this is an output only field. *)
    policy_member : Resource_policy_member.t option;
        (** Output only. Contains the resource identity token of the view that users can use to include in their policy bindings for authorization. This should be set only for views. *)
    range_partitioning : Range_partitioning.t option;
        (** If specified, configures range partitioning for this table. *)
    replicas : Table_reference.t list option;
        (** Optional. Output only. Table references of all replicas currently active on the table. *)
    require_partition_filter : bool option;
        (** Optional. If set to true, queries over this table require a partition filter that can be used for partition elimination to be specified. Default: [false]. *)
    resource_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "\\[Optional\\] The tags associated with this table. Tag keys are \
           globally unique. See additional information on \
           {{:https://cloud.google.com/iam/docs/tags-access-control#definitions} \
           tags}. An object containing a list of \"key\": value pairs. The key \
           is the namespaced friendly name of the tag key, e.g. \
           \"12345/environment\" where 12345 is parent id. The value is the \
           friendly short name of the tag value, e.g. \"production\"."]
    restrictions : Restriction_config.t option;
        (** Optional. Output only. Restriction config for table. If set, restrict certain accesses on the table based on the config. See {{:https://cloud.google.com/bigquery/docs/analytics-hub-introduction#data_egress} Data egress} for more details. *)
    schema : Table_schema.t option;
        (** Optional. Describes the schema of this table. *)
    self_link : string option;
        (** Output only. A URL that can be used to access this resource again. *)
    snapshot_definition : Snapshot_definition.t option;
        (** Output only. Contains information about the snapshot. This value is set via snapshot creation. *)
    streaming_buffer : Streamingbuffer.t option;
        (** Output only. Contains information regarding this table's streaming buffer, if one is present. This field will be absent if the table is not being streamed to or if there is no data in the streaming buffer. *)
    table_constraints : Table_constraints.t option;
        (** Optional. Tables Primary Key and Foreign Key information *)
    table_reference : Table_reference.t option;
        (** Required. Reference describing the ID of this table. *)
    table_replication_info : Table_replication_info.t option;
        (** Optional. Table replication info for table created [AS REPLICA] DDL like: [CREATE MATERIALIZED VIEW mv1 AS REPLICA OF src_mv] *)
    time_partitioning : Time_partitioning.t option;
        (** If specified, configures time-based partitioning for this table. *)
    type_ : string option;
        (** Output only. Describes the table type. The following values are supported: * [TABLE]: A normal BigQuery table. * [VIEW]: A virtual table defined by a SQL query. * [EXTERNAL]: A table that references data stored in an external storage system, such as Google Cloud Storage. * [MATERIALIZED_VIEW]: A precomputed view defined by a SQL query. * [SNAPSHOT]: An immutable BigQuery table that preserves the contents of a base table at a particular time. See additional information on {{:https://cloud.google.com/bigquery/docs/table-snapshots-intro} table snapshots}. The default value is [TABLE]. *)
    view : View_definition.t option;  (** Optional. The view definition. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?biglake_configuration:Big_lake_configuration.t ->
    ?clone_definition:Clone_definition.t ->
    ?clustering:Clustering.t ->
    ?creation_time:int64 ->
    ?default_collation:string ->
    ?default_rounding_mode:Table_default_rounding_mode.t ->
    ?description:string ->
    ?encryption_configuration:Encryption_configuration.t ->
    ?etag:string ->
    ?expiration_time:int64 ->
    ?external_catalog_table_options:External_catalog_table_options.t ->
    ?external_data_configuration:External_data_configuration.t ->
    ?friendly_name:string ->
    ?id:string ->
    ?kind:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?last_modified_time:int64 ->
    ?location:string ->
    ?managed_table_type:Table_managed_table_type.t ->
    ?materialized_view:Materialized_view_definition.t ->
    ?materialized_view_status:Materialized_view_status.t ->
    ?max_staleness:string ->
    ?model:Model_definition.t ->
    ?num_active_logical_bytes:int64 ->
    ?num_active_physical_bytes:int64 ->
    ?num_bytes:int64 ->
    ?num_current_physical_bytes:int64 ->
    ?num_long_term_bytes:int64 ->
    ?num_long_term_logical_bytes:int64 ->
    ?num_long_term_physical_bytes:int64 ->
    ?num_partitions:int64 ->
    ?num_physical_bytes:int64 ->
    ?num_rows:int64 ->
    ?num_time_travel_physical_bytes:int64 ->
    ?num_total_logical_bytes:int64 ->
    ?num_total_physical_bytes:int64 ->
    ?partition_definition:Partitioning_definition.t ->
    ?policy_member:Resource_policy_member.t ->
    ?range_partitioning:Range_partitioning.t ->
    ?replicas:Table_reference.t list ->
    ?require_partition_filter:bool ->
    ?resource_tags:string Gcloud_runtime.String_map.t ->
    ?restrictions:Restriction_config.t ->
    ?schema:Table_schema.t ->
    ?self_link:string ->
    ?snapshot_definition:Snapshot_definition.t ->
    ?streaming_buffer:Streamingbuffer.t ->
    ?table_constraints:Table_constraints.t ->
    ?table_reference:Table_reference.t ->
    ?table_replication_info:Table_replication_info.t ->
    ?time_partitioning:Time_partitioning.t ->
    ?type_:string ->
    ?view:View_definition.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Information about a logical view.

@canonical Gcloud_bigquery_v2.Table_list_tables_item_view *)
module Table_list_tables_item_view : sig
  type t = {
    privacy_policy : Privacy_policy.t option;
        (** Specifies the privacy policy for the view. *)
    use_legacy_sql : bool option;
        (** True if view is defined in legacy SQL dialect, false if in GoogleSQL. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?privacy_policy:Privacy_policy.t -> ?use_legacy_sql:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [tables] member of {!Gcloud_bigquery_v2.Table_list.t}.

@canonical Gcloud_bigquery_v2.Table_list_tables_item *)
module Table_list_tables_item : sig
  type t = {
    clustering : Clustering.t option;
        (** Clustering specification for this table, if configured. *)
    creation_time : int64 option;
        (** Output only. The time when this table was created, in milliseconds since the epoch. *)
    expiration_time : int64 option;
        (** The time when this table expires, in milliseconds since the epoch. If not present, the table will persist indefinitely. Expired tables will be deleted and their storage reclaimed. *)
    friendly_name : string option;
        (** The user-friendly name for this table. *)
    id : string option;  (** An opaque ID of the table. *)
    kind : string option;  (** The resource type. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** The labels associated with this table. You can use these to organize and group your tables. *)
    range_partitioning : Range_partitioning.t option;
        (** The range partitioning for this table. *)
    require_partition_filter : bool option;
        (** Optional. If set to true, queries including this table must specify a partition filter. This filter is used for partition elimination. Default: [false]. *)
    table_reference : Table_reference.t option;
        (** A reference uniquely identifying table. *)
    time_partitioning : Time_partitioning.t option;
        (** The time-based partitioning for this table. *)
    type_ : string option;  (** The type of table. *)
    view : Table_list_tables_item_view.t option;
        (** Information about a logical view. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?clustering:Clustering.t ->
    ?creation_time:int64 ->
    ?expiration_time:int64 ->
    ?friendly_name:string ->
    ?id:string ->
    ?kind:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?range_partitioning:Range_partitioning.t ->
    ?require_partition_filter:bool ->
    ?table_reference:Table_reference.t ->
    ?time_partitioning:Time_partitioning.t ->
    ?type_:string ->
    ?view:Table_list_tables_item_view.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Partial projection of the metadata for a given table in a list response.

@canonical Gcloud_bigquery_v2.Table_list *)
module Table_list : sig
  type t = {
    etag : string option;  (** A hash of this page of results. *)
    kind : string option;
        (** The type of list. Default: [bigquery#tableList]. *)
    next_page_token : string option;
        (** A token to request the next page of results. *)
    tables : Table_list_tables_item.t list option;
        (** Tables in the requested dataset. *)
    total_items : int option;  (** The total number of tables in the dataset. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?kind:string ->
    ?next_page_token:string ->
    ?tables:Table_list_tables_item.t list ->
    ?total_items:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

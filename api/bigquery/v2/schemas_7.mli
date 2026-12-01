(** Schemas (part 7): see {!Gcloud_bigquery_v2}. *)

(**/**)

module Clustering = Schemas_14.Clustering
module Dataset_reference = Schemas_2.Dataset_reference
module Encryption_configuration = Schemas_3.Encryption_configuration
module Error_proto = Schemas_11.Error_proto
module External_data_configuration = Schemas_14.External_data_configuration
module Hive_partitioning_options = Schemas_14.Hive_partitioning_options
module Hparam_tuning_trial = Schemas_9.Hparam_tuning_trial
module Iteration_result = Schemas_9.Iteration_result
module Model_reference = Schemas_9.Model_reference
module Parquet_options = Schemas_14.Parquet_options
module Range_partitioning = Schemas_14.Range_partitioning
module Standard_sql_data_type = Schemas_10.Standard_sql_data_type
module Table_reference = Schemas_3.Table_reference
module Table_row = Schemas_13.Table_row
module Table_schema = Schemas_14.Table_schema
module Time_partitioning = Schemas_14.Time_partitioning

module User_defined_function_resource =
  Schemas_14.User_defined_function_resource

(**/**)

(** Arrow RecordBatch. {{:https://cloud.google.com/products/#product-launch-stages} Preview}

@canonical Gcloud_bigquery_v2.Arrow_record_batch *)
module Arrow_record_batch : sig
  type t = {
    serialized_record_batch : string option;
        (** IPC-serialized Arrow RecordBatch. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?serialized_record_batch:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Arrow schema as specified in https://arrow.apache.org/docs/python/api/datatypes.html and serialized to bytes using IPC: https://arrow.apache.org/docs/format/Columnar.html#serialization-and-interprocess-communication-ipc See code samples on how this message can be deserialized. {{:https://cloud.google.com/products/#product-launch-stages} Preview}

@canonical Gcloud_bigquery_v2.Arrow_schema *)
module Arrow_schema : sig
  type t = {
    serialized_schema : string option;  (** IPC serialized Arrow schema. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?serialized_schema:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The compression codec to use for Arrow buffers in serialized record batches.

@canonical Gcloud_bigquery_v2.Arrow_serialization_options_buffer_compression *)
module Arrow_serialization_options_buffer_compression : sig
  type t =
    | COMPRESSION_UNSPECIFIED
        (** If unspecified no compression will be used. *)
    | LZ4_FRAME
        (** {{:https://github.com/lz4/lz4/blob/dev/doc/lz4_Frame_format.md} LZ4 Frame} *)
    | ZSTD  (** Zstandard compression. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. Set timestamp precision option. If not set, the default precision is microseconds.

@canonical Gcloud_bigquery_v2.Arrow_serialization_options_picos_timestamp_precision *)
module Arrow_serialization_options_picos_timestamp_precision : sig
  type t =
    | PICOS_TIMESTAMP_PRECISION_UNSPECIFIED
        (** Unspecified timestamp precision. The default precision is microseconds. *)
    | TIMESTAMP_PRECISION_MICROS
        (** Timestamp values returned in the results will be truncated to microsecond level precision. The value will be encoded as Arrow TIMESTAMP type in a 64 bit integer. *)
    | TIMESTAMP_PRECISION_NANOS
        (** Timestamp values returned in the results will be truncated to nanosecond level precision. The value will be encoded as Arrow TIMESTAMP type in a 64 bit integer. *)
    | TIMESTAMP_PRECISION_PICOS
        (** Timestamp values returned in the results will contain full precision picosecond value. The value will be encoded as a string which conforms to ISO 8601 format. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Contains options specific to Arrow Serialization. {{:https://cloud.google.com/products/#product-launch-stages} Preview}

@canonical Gcloud_bigquery_v2.Arrow_serialization_options *)
module Arrow_serialization_options : sig
  type t = {
    buffer_compression :
      Arrow_serialization_options_buffer_compression.t option;
        (** The compression codec to use for Arrow buffers in serialized record batches. *)
    picos_timestamp_precision :
      Arrow_serialization_options_picos_timestamp_precision.t option;
        (** Optional. Set timestamp precision option. If not set, the default precision is microseconds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?buffer_compression:Arrow_serialization_options_buffer_compression.t ->
    ?picos_timestamp_precision:
      Arrow_serialization_options_picos_timestamp_precision.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. High-level BI Engine reason for partial or disabled acceleration

@canonical Gcloud_bigquery_v2.Bi_engine_reason_code *)
module Bi_engine_reason_code : sig
  type t =
    | CODE_UNSPECIFIED  (** BiEngineReason not specified. *)
    | NO_RESERVATION
        (** No reservation available for BI Engine acceleration. *)
    | INSUFFICIENT_RESERVATION
        (** Not enough memory available for BI Engine acceleration. *)
    | UNSUPPORTED_SQL_TEXT
        (** This particular SQL text is not supported for acceleration by BI Engine. *)
    | INPUT_TOO_LARGE  (** Input too large for acceleration by BI Engine. *)
    | OTHER_REASON
        (** Catch-all code for all other cases for partial or disabled acceleration. *)
    | TABLE_EXCLUDED
        (** One or more tables were not eligible for BI Engine acceleration. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Reason why BI Engine didn't accelerate the query (or sub-query).

@canonical Gcloud_bigquery_v2.Bi_engine_reason *)
module Bi_engine_reason : sig
  type t = {
    code : Bi_engine_reason_code.t option;
        (** Output only. High-level BI Engine reason for partial or disabled acceleration *)
    message : string option;
        (** Output only. Free form human-readable reason for partial or disabled acceleration. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?code:Bi_engine_reason_code.t -> ?message:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Specifies which mode of BI Engine acceleration was performed (if any).

@canonical Gcloud_bigquery_v2.Bi_engine_statistics_acceleration_mode *)
module Bi_engine_statistics_acceleration_mode : sig
  type t =
    | BI_ENGINE_ACCELERATION_MODE_UNSPECIFIED
        (** BiEngineMode type not specified. *)
    | BI_ENGINE_DISABLED
        (** BI Engine acceleration was attempted but disabled. bi_engine_reasons specifies a more detailed reason. *)
    | PARTIAL_INPUT
        (** Some inputs were accelerated using BI Engine. See bi_engine_reasons for why parts of the query were not accelerated. *)
    | FULL_INPUT
        (** All of the query inputs were accelerated using BI Engine. *)
    | FULL_QUERY  (** All of the query was accelerated using BI Engine. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. Specifies which mode of BI Engine acceleration was performed (if any).

@canonical Gcloud_bigquery_v2.Bi_engine_statistics_bi_engine_mode *)
module Bi_engine_statistics_bi_engine_mode : sig
  type t =
    | ACCELERATION_MODE_UNSPECIFIED  (** BiEngineMode type not specified. *)
    | DISABLED
        (** BI Engine disabled the acceleration. bi_engine_reasons specifies a more detailed reason. *)
    | PARTIAL
        (** Part of the query was accelerated using BI Engine. See bi_engine_reasons for why parts of the query were not accelerated. *)
    | FULL  (** All of the query was accelerated using BI Engine. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Statistics for a BI Engine specific query. Populated as part of JobStatistics2

@canonical Gcloud_bigquery_v2.Bi_engine_statistics *)
module Bi_engine_statistics : sig
  type t = {
    acceleration_mode : Bi_engine_statistics_acceleration_mode.t option;
        (** Output only. Specifies which mode of BI Engine acceleration was performed (if any). *)
    bi_engine_mode : Bi_engine_statistics_bi_engine_mode.t option;
        (** Output only. Specifies which mode of BI Engine acceleration was performed (if any). *)
    bi_engine_reasons : Bi_engine_reason.t list option;
        (** In case of DISABLED or PARTIAL bi_engine_mode, these contain the explanatory reasons as to why BI Engine could not accelerate. In case the full query was accelerated, this field is not populated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?acceleration_mode:Bi_engine_statistics_acceleration_mode.t ->
    ?bi_engine_mode:Bi_engine_statistics_bi_engine_mode.t ->
    ?bi_engine_reasons:Bi_engine_reason.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [modelTraining] member of {!Gcloud_bigquery_v2.Job_statistics2.t}.

@canonical Gcloud_bigquery_v2.Big_query_model_training *)
module Big_query_model_training : sig
  type t = {
    current_iteration : int option;  (** Deprecated. *)
    expected_total_iterations : int64 option;  (** Deprecated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?current_iteration:int -> ?expected_total_iterations:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A connection-level property to customize query behavior. Under JDBC, these correspond directly to connection properties passed to the DriverManager. Under ODBC, these correspond to properties in the connection string. Currently supported connection properties: * {b dataset_project_id}: represents the default project for datasets that are used in the query. Setting the system variable [@@dataset_project_id] achieves the same behavior. For more information about system variables, see: https://cloud.google.com/bigquery/docs/reference/system-variables * {b time_zone}: represents the default timezone used to run the query. * {b session_id}: associates the query with a given session. * {b query_label}: associates the query with a given job label. If set, all subsequent queries in a script or session will have this label. For the format in which a you can specify a query label, see labels in the JobConfiguration resource type: https://cloud.google.com/bigquery/docs/reference/rest/v2/Job#jobconfiguration * {b service_account}: indicates the service account to use to run a continuous query. If set, the query job uses the service account to access Google Cloud resources. Service account access is bounded by the IAM permissions that you have granted to the service account. Additional properties are allowed, but ignored. Specifying multiple connection properties with the same key returns an error.

@canonical Gcloud_bigquery_v2.Connection_property *)
module Connection_property : sig
  type t = {
    key : string option;  (** The key of the property to set. *)
    value : string option;  (** The value of the property to set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The API output format for a timestamp. This offers more explicit control over the timestamp output format as compared to the existing [use_int64_timestamp] option.

@canonical Gcloud_bigquery_v2.Data_format_options_timestamp_output_format *)
module Data_format_options_timestamp_output_format : sig
  type t =
    | TIMESTAMP_OUTPUT_FORMAT_UNSPECIFIED
        (** Corresponds to default API output behavior, which is FLOAT64. *)
    | FLOAT64  (** Timestamp is output as float64 seconds since Unix epoch. *)
    | INT64  (** Timestamp is output as int64 microseconds since Unix epoch. *)
    | ISO8601_STRING
        [@ocaml.doc
          "Timestamp is output as ISO 8601 String \
           (\"YYYY-MM-DDTHH:MM:SS.FFFFFFFFFFFFZ\")."]
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Options for data format adjustments.

@canonical Gcloud_bigquery_v2.Data_format_options *)
module Data_format_options : sig
  type t = {
    timestamp_output_format :
      Data_format_options_timestamp_output_format.t option;
        (** Optional. The API output format for a timestamp. This offers more explicit control over the timestamp output format as compared to the existing [use_int64_timestamp] option. *)
    use_int64_timestamp : bool option;
        (** Optional. Output timestamp as usec int64. Default is false. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?timestamp_output_format:Data_format_options_timestamp_output_format.t ->
    ?use_int64_timestamp:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for data-masking.

@canonical Gcloud_bigquery_v2.Data_masking_statistics *)
module Data_masking_statistics : sig
  type t = {
    data_masking_applied : bool option;
        (** Whether any accessed data was protected by the data masking. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?data_masking_applied:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Properties for the destination table.

@canonical Gcloud_bigquery_v2.Destination_table_properties *)
module Destination_table_properties : sig
  type t = {
    description : string option;
        (** Optional. The description for the destination table. This will only be used if the destination table is newly created. If the table already exists and a value different than the current description is provided, the job will fail. *)
    expiration_time : string option;  (** Internal use only. *)
    friendly_name : string option;
        (** Optional. Friendly name for the destination table. If the table already exists, it should be same as the existing friendly name. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. The labels associated with this table. You can use these to organize and group your tables. This will only be used if the destination table is newly created. If the table already exists and labels are different than the current labels are provided, the job will fail. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?expiration_time:string ->
    ?friendly_name:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. DML mode used.

@canonical Gcloud_bigquery_v2.Dml_statistics_dml_mode *)
module Dml_statistics_dml_mode : sig
  type t =
    | DML_MODE_UNSPECIFIED  (** Default value. This value is unused. *)
    | COARSE_GRAINED_DML  (** Coarse-grained DML was used. *)
    | FINE_GRAINED_DML  (** Fine-grained DML was used. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. Reason for disabling fine-grained DML if applicable.

@canonical Gcloud_bigquery_v2.Dml_statistics_fine_grained_dml_unused_reason *)
module Dml_statistics_fine_grained_dml_unused_reason : sig
  type t =
    | FINE_GRAINED_DML_UNUSED_REASON_UNSPECIFIED
        (** Default value. This value is unused. *)
    | MAX_PARTITION_SIZE_EXCEEDED
        (** Max partition size threshold exceeded. \[Fine-grained DML Limitations\] (https://docs.cloud.google.com/bigquery/docs/data-manipulation-language#fine-grained-dml-limitations) *)
    | TABLE_NOT_ENROLLED  (** The table is not enrolled for fine-grained DML. *)
    | DML_IN_MULTI_STATEMENT_TRANSACTION
        (** The DML statement is part of a multi-statement transaction. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Detailed statistics for DML statements

@canonical Gcloud_bigquery_v2.Dml_statistics *)
module Dml_statistics : sig
  type t = {
    deleted_row_count : int64 option;
        (** Output only. Number of deleted Rows. populated by DML DELETE, MERGE and TRUNCATE statements. *)
    dml_mode : Dml_statistics_dml_mode.t option;
        (** Output only. DML mode used. *)
    fine_grained_dml_unused_reason :
      Dml_statistics_fine_grained_dml_unused_reason.t option;
        (** Output only. Reason for disabling fine-grained DML if applicable. *)
    inserted_row_count : int64 option;
        (** Output only. Number of inserted Rows. Populated by DML INSERT and MERGE statements *)
    updated_row_count : int64 option;
        (** Output only. Number of updated Rows. Populated by DML UPDATE and MERGE statements. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?deleted_row_count:int64 ->
    ?dml_mode:Dml_statistics_dml_mode.t ->
    ?fine_grained_dml_unused_reason:
      Dml_statistics_fine_grained_dml_unused_reason.t ->
    ?inserted_row_count:int64 ->
    ?updated_row_count:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Compute mode for this stage.

@canonical Gcloud_bigquery_v2.Explain_query_stage_compute_mode *)
module Explain_query_stage_compute_mode : sig
  type t =
    | COMPUTE_MODE_UNSPECIFIED  (** ComputeMode type not specified. *)
    | BIGQUERY  (** This stage was processed using BigQuery slots. *)
    | BI_ENGINE  (** This stage was processed using BI Engine compute. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** An operation within a stage.

@canonical Gcloud_bigquery_v2.Explain_query_step *)
module Explain_query_step : sig
  type t = {
    kind : string option;  (** Machine-readable operation type. *)
    substeps : string list option;
        (** Human-readable description of the step(s). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?kind:string -> ?substeps:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A single stage of query execution.

@canonical Gcloud_bigquery_v2.Explain_query_stage *)
module Explain_query_stage : sig
  type t = {
    completed_parallel_inputs : int64 option;
        (** Number of parallel input segments completed. *)
    compute_mode : Explain_query_stage_compute_mode.t option;
        (** Output only. Compute mode for this stage. *)
    compute_ms_avg : int64 option;
        (** Milliseconds the average shard spent on CPU-bound tasks. *)
    compute_ms_max : int64 option;
        (** Milliseconds the slowest shard spent on CPU-bound tasks. *)
    compute_ratio_avg : float option;
        (** Relative amount of time the average shard spent on CPU-bound tasks. *)
    compute_ratio_max : float option;
        (** Relative amount of time the slowest shard spent on CPU-bound tasks. *)
    end_ms : int64 option;
        (** Stage end time represented as milliseconds since the epoch. *)
    id : int64 option;  (** Unique ID for the stage within the plan. *)
    input_stages : int64 list option;
        (** IDs for stages that are inputs to this stage. *)
    name : string option;  (** Human-readable name for the stage. *)
    parallel_inputs : int64 option;
        (** Number of parallel input segments to be processed *)
    read_ms_avg : int64 option;
        (** Milliseconds the average shard spent reading input. *)
    read_ms_max : int64 option;
        (** Milliseconds the slowest shard spent reading input. *)
    read_ratio_avg : float option;
        (** Relative amount of time the average shard spent reading input. *)
    read_ratio_max : float option;
        (** Relative amount of time the slowest shard spent reading input. *)
    records_read : int64 option;  (** Number of records read into the stage. *)
    records_written : int64 option;
        (** Number of records written by the stage. *)
    shuffle_output_bytes : int64 option;
        (** Total number of bytes written to shuffle. *)
    shuffle_output_bytes_spilled : int64 option;
        (** Total number of bytes written to shuffle and spilled to disk. *)
    slot_ms : int64 option;  (** Slot-milliseconds used by the stage. *)
    start_ms : int64 option;
        (** Stage start time represented as milliseconds since the epoch. *)
    status : string option;  (** Current status for this stage. *)
    steps : Explain_query_step.t list option;
        (** List of operations within the stage in dependency order (approximately chronological). *)
    wait_ms_avg : int64 option;
        (** Milliseconds the average shard spent waiting to be scheduled. *)
    wait_ms_max : int64 option;
        (** Milliseconds the slowest shard spent waiting to be scheduled. *)
    wait_ratio_avg : float option;
        (** Relative amount of time the average shard spent waiting to be scheduled. *)
    wait_ratio_max : float option;
        (** Relative amount of time the slowest shard spent waiting to be scheduled. *)
    write_ms_avg : int64 option;
        (** Milliseconds the average shard spent on writing output. *)
    write_ms_max : int64 option;
        (** Milliseconds the slowest shard spent on writing output. *)
    write_ratio_avg : float option;
        (** Relative amount of time the average shard spent on writing output. *)
    write_ratio_max : float option;
        (** Relative amount of time the slowest shard spent on writing output. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?completed_parallel_inputs:int64 ->
    ?compute_mode:Explain_query_stage_compute_mode.t ->
    ?compute_ms_avg:int64 ->
    ?compute_ms_max:int64 ->
    ?compute_ratio_avg:float ->
    ?compute_ratio_max:float ->
    ?end_ms:int64 ->
    ?id:int64 ->
    ?input_stages:int64 list ->
    ?name:string ->
    ?parallel_inputs:int64 ->
    ?read_ms_avg:int64 ->
    ?read_ms_max:int64 ->
    ?read_ratio_avg:float ->
    ?read_ratio_max:float ->
    ?records_read:int64 ->
    ?records_written:int64 ->
    ?shuffle_output_bytes:int64 ->
    ?shuffle_output_bytes_spilled:int64 ->
    ?slot_ms:int64 ->
    ?start_ms:int64 ->
    ?status:string ->
    ?steps:Explain_query_step.t list ->
    ?wait_ms_avg:int64 ->
    ?wait_ms_max:int64 ->
    ?wait_ratio_avg:float ->
    ?wait_ratio_max:float ->
    ?write_ms_avg:int64 ->
    ?write_ms_max:int64 ->
    ?write_ratio_avg:float ->
    ?write_ratio_max:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for the EXPORT DATA statement as part of Query Job. EXTRACT JOB statistics are populated in JobStatistics4.

@canonical Gcloud_bigquery_v2.Export_data_statistics *)
module Export_data_statistics : sig
  type t = {
    file_count : int64 option;
        (** Number of destination files generated in case of EXPORT DATA statement only. *)
    row_count : int64 option;
        (** \[Alpha\] Number of destination rows generated in case of EXPORT DATA statement only. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?file_count:int64 -> ?row_count:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The external service cost is a portion of the total cost, these costs are not additive with total_bytes_billed. Moreover, this field only track external service costs that will show up as BigQuery costs (e.g. training BigQuery ML job with google cloud CAIP or Automl Tables services), not other costs which may be accrued by running the query (e.g. reading from Bigtable or Cloud Storage). The external service costs with different billing sku (e.g. CAIP job is charged based on VM usage) are converted to BigQuery billed_bytes and slot_ms with equivalent amount of US dollars. Services may not directly correlate to these metrics, but these are the equivalents for billing purposes. Output only.

@canonical Gcloud_bigquery_v2.External_service_cost *)
module External_service_cost : sig
  type t = {
    billing_method : string option;
        (** The billing method used for the external job. This field, set to [SERVICES_SKU], is only used when billing under the services SKU. Otherwise, it is unspecified for backward compatibility. *)
    bytes_billed : int64 option;
        (** External service cost in terms of bigquery bytes billed. *)
    bytes_processed : int64 option;
        (** External service cost in terms of bigquery bytes processed. *)
    external_service : string option;  (** External service name. *)
    reserved_slot_count : int64 option;
        (** Non-preemptable reserved slots used for external job. For example, reserved slots for Cloua AI Platform job are the VM usages converted to BigQuery slot with equivalent mount of price. *)
    slot_ms : int64 option;
        (** External service cost in terms of bigquery slot milliseconds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?billing_method:string ->
    ?bytes_billed:int64 ->
    ?bytes_processed:int64 ->
    ?external_service:string ->
    ?reserved_slot_count:int64 ->
    ?slot_ms:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Provides error statistics for the query job across all AI function calls.

@canonical Gcloud_bigquery_v2.Gen_ai_error_stats *)
module Gen_ai_error_stats : sig
  type t = {
    errors : string list option;
        (** A list of unique errors at query level (up to 5, truncated to 100 chars) *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?errors:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Provides cache statistics for a GenAi function call.

@canonical Gcloud_bigquery_v2.Gen_ai_function_cache_stats *)
module Gen_ai_function_cache_stats : sig
  type t = {
    num_cache_hit_rows : int64 option;  (** Number of rows served from cache. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?num_cache_hit_rows:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Provides cost optimization statistics for a GenAi function call.

@canonical Gcloud_bigquery_v2.Gen_ai_function_cost_optimization_stats *)
module Gen_ai_function_cost_optimization_stats : sig
  type t = {
    message : string option;
        (** System generated message to provide insights into cost optimization state. *)
    num_cost_optimized_rows : int64 option;
        (** Number of rows inferred via cost optimized workflow. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?message:string -> ?num_cost_optimized_rows:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Provides error statistics for a GenAi function call.

@canonical Gcloud_bigquery_v2.Gen_ai_function_error_stats *)
module Gen_ai_function_error_stats : sig
  type t = {
    errors : string list option;
        (** A list of unique errors at function level (up to 5, truncated to 100 chars). *)
    num_failed_rows : int64 option;
        (** Number of failed rows processed by the function *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?errors:string list -> ?num_failed_rows:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Provides statistics for each Ai function call within a query.

@canonical Gcloud_bigquery_v2.Gen_ai_function_stats *)
module Gen_ai_function_stats : sig
  type t = {
    cache_stats : Gen_ai_function_cache_stats.t option;
        (** Cache stats for the function. *)
    cost_optimization_stats : Gen_ai_function_cost_optimization_stats.t option;
        (** Cost optimization stats if applied on the rows processed by the function. *)
    error_stats : Gen_ai_function_error_stats.t option;
        (** Error stats for the function. *)
    function_name : string option;  (** Name of the function. *)
    num_processed_rows : int64 option;
        (** Number of rows processed by this GenAi function. This includes all cost_optimized, llm_inferred and failed_rows. *)
    prompt : string option;
        (** User input prompt of the function (truncated to 20 chars). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cache_stats:Gen_ai_function_cache_stats.t ->
    ?cost_optimization_stats:Gen_ai_function_cost_optimization_stats.t ->
    ?error_stats:Gen_ai_function_error_stats.t ->
    ?function_name:string ->
    ?num_processed_rows:int64 ->
    ?prompt:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** GenAi stats for the query job.

@canonical Gcloud_bigquery_v2.Gen_ai_stats *)
module Gen_ai_stats : sig
  type t = {
    error_stats : Gen_ai_error_stats.t option;
        (** Job level error stats across all GenAi functions *)
    function_stats : Gen_ai_function_stats.t list option;
        (** Function level stats for GenAI Functions. For more information, see {{:https://docs.cloud.google.com/bigquery/docs/generative-ai-overview} Generative AI overview}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error_stats:Gen_ai_error_stats.t ->
    ?function_stats:Gen_ai_function_stats.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A job reference is a fully qualified identifier for referring to a job.

@canonical Gcloud_bigquery_v2.Job_reference *)
module Job_reference : sig
  type t = {
    job_id : string option;
        (** Required. The ID of the job. The ID must contain only letters (a-z, A-Z), numbers (0-9), underscores (_), or dashes (-). The maximum length is 1,024 characters. *)
    location : string option;
        (** Optional. The geographic location of the job. The default value is US. For more information about BigQuery locations, see: https://cloud.google.com/bigquery/docs/locations *)
    project_id : string option;
        (** Required. The ID of the project containing this job. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?job_id:string -> ?location:string -> ?project_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response object of GetQueryResults.

@canonical Gcloud_bigquery_v2.Get_query_results_response *)
module Get_query_results_response : sig
  type t = {
    cache_hit : bool option;
        (** Whether the query result was fetched from the query cache. *)
    errors : Error_proto.t list option;
        (** Output only. The first errors or warnings encountered during the running of the job. The final message includes the number of errors that caused the process to stop. Errors here do not necessarily mean that the job has completed or was unsuccessful. For more information about error messages, see {{:https://cloud.google.com/bigquery/docs/error-messages} Error messages}. *)
    etag : string option;  (** A hash of this response. *)
    job_complete : bool option;
        (** Whether the query has completed or not. If rows or totalRows are present, this will always be true. If this is false, totalRows will not be available. *)
    job_reference : Job_reference.t option;
        (** Reference to the BigQuery Job that was created to run the query. This field will be present even if the original request timed out, in which case GetQueryResults can be used to read the results once the query has completed. Since this API only returns the first page of results, subsequent pages can be fetched via the same mechanism (GetQueryResults). *)
    kind : string option;
        (** The resource type of the response. Default: [bigquery#getQueryResultsResponse]. *)
    num_dml_affected_rows : int64 option;
        (** Output only. The number of rows affected by a DML statement. Present only for DML statements INSERT, UPDATE or DELETE. *)
    page_token : string option;
        (** A token used for paging results. When this token is non-empty, it indicates additional results are available. *)
    rows : Table_row.t list option;
        (** An object with as many results as can be contained within the maximum permitted reply size. To get any additional rows, you can call GetQueryResults and specify the jobReference returned above. Present only when the query completes successfully. The REST-based representation of this data leverages a series of JSON f,v objects for indicating fields and values. *)
    schema : Table_schema.t option;
        (** The schema of the results. Present only when the query completes successfully. *)
    total_bytes_processed : int64 option;
        (** The total number of bytes processed for this query. *)
    total_rows : int64 option;
        (** The total number of rows in the complete query result set, which can be more than the number of rows in this single page of results. Present only when the query completes successfully. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cache_hit:bool ->
    ?errors:Error_proto.t list ->
    ?etag:string ->
    ?job_complete:bool ->
    ?job_reference:Job_reference.t ->
    ?kind:string ->
    ?num_dml_affected_rows:int64 ->
    ?page_token:string ->
    ?rows:Table_row.t list ->
    ?schema:Table_schema.t ->
    ?total_bytes_processed:int64 ->
    ?total_rows:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** High cardinality join detailed information.

@canonical Gcloud_bigquery_v2.High_cardinality_join *)
module High_cardinality_join : sig
  type t = {
    left_rows : int64 option;  (** Output only. Count of left input rows. *)
    output_rows : int64 option;  (** Output only. Count of the output rows. *)
    right_rows : int64 option;  (** Output only. Count of right input rows. *)
    step_index : int option;
        (** Output only. The index of the join operator in the ExplainQueryStep lists. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?left_rows:int64 ->
    ?output_rows:int64 ->
    ?right_rows:int64 ->
    ?step_index:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Reason why incremental query results are/were not written by the query.

@canonical Gcloud_bigquery_v2.Incremental_result_stats_disabled_reason *)
module Incremental_result_stats_disabled_reason : sig
  type t =
    | DISABLED_REASON_UNSPECIFIED  (** Disabled reason not specified. *)
    | OTHER
        (** Incremental results are/were disabled for reasons not covered by the other enum values, e.g. runtime issues. *)
    | UNSUPPORTED_OPERATOR
        (** Query includes an operation that is not supported. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Statistics related to Incremental Query Results. Populated as part of JobStatistics2. This feature is not yet available.

@canonical Gcloud_bigquery_v2.Incremental_result_stats *)
module Incremental_result_stats : sig
  type t = {
    disabled_reason : Incremental_result_stats_disabled_reason.t option;
        (** Output only. Reason why incremental query results are/were not written by the query. *)
    disabled_reason_details : string option;
        (** Output only. Additional human-readable clarification, if available, for DisabledReason. *)
    first_incremental_row_time : string option;
        (** Output only. The time at which the first incremental result was written. If the query needed to restart internally, this only describes the final attempt. *)
    incremental_row_count : int64 option;
        (** Output only. Number of rows that were in the latest result set before query completion. *)
    last_incremental_row_time : string option;
        (** Output only. The time at which the last incremental result was written. Does not include the final result written after query completion. *)
    result_set_last_modify_time : string option;
        (** Output only. The time at which the result table's contents were modified. May be absent if no results have been written or the query has completed. *)
    result_set_last_replace_time : string option;
        (** Output only. The time at which the result table's contents were completely replaced. May be absent if no results have been written or the query has completed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disabled_reason:Incremental_result_stats_disabled_reason.t ->
    ?disabled_reason_details:string ->
    ?first_incremental_row_time:string ->
    ?incremental_row_count:int64 ->
    ?last_incremental_row_time:string ->
    ?result_set_last_modify_time:string ->
    ?result_set_last_replace_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for index pruning.

@canonical Gcloud_bigquery_v2.Index_pruning_stats *)
module Index_pruning_stats : sig
  type t = {
    base_table : Table_reference.t option;  (** The base table reference. *)
    index_id : string option;  (** The index id. *)
    post_index_pruning_parallel_input_count : int64 option;
        (** The number of parallel inputs after index pruning. *)
    pre_index_pruning_parallel_input_count : int64 option;
        (** The number of parallel inputs before index pruning. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base_table:Table_reference.t ->
    ?index_id:string ->
    ?post_index_pruning_parallel_input_count:int64 ->
    ?pre_index_pruning_parallel_input_count:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the high-level reason for the scenario when no search index was used.

@canonical Gcloud_bigquery_v2.Index_unused_reason_code *)
module Index_unused_reason_code : sig
  type t =
    | CODE_UNSPECIFIED  (** Code not specified. *)
    | INDEX_CONFIG_NOT_AVAILABLE
        (** Indicates the search index configuration has not been created. *)
    | PENDING_INDEX_CREATION
        (** Indicates the search index creation has not been completed. *)
    | BASE_TABLE_TRUNCATED
        (** Indicates the base table has been truncated (rows have been removed from table with TRUNCATE TABLE statement) since the last time the search index was refreshed. *)
    | INDEX_CONFIG_MODIFIED
        (** Indicates the search index configuration has been changed since the last time the search index was refreshed. *)
    | TIME_TRAVEL_QUERY
        (** Indicates the search query accesses data at a timestamp before the last time the search index was refreshed. *)
    | NO_PRUNING_POWER
        (** Indicates the usage of search index will not contribute to any pruning improvement for the search function, e.g. when the search predicate is in a disjunction with other non-search predicates. *)
    | UNINDEXED_SEARCH_FIELDS
        (** Indicates the search index does not cover all fields in the search function. *)
    | UNSUPPORTED_SEARCH_PATTERN
        (** Indicates the search index does not support the given search query pattern. *)
    | OPTIMIZED_WITH_MATERIALIZED_VIEW
        (** Indicates the query has been optimized by using a materialized view. *)
    | SECURED_BY_DATA_MASKING
        (** Indicates the query has been secured by data masking, and thus search indexes are not applicable. *)
    | MISMATCHED_TEXT_ANALYZER
        (** Indicates that the search index and the search function call do not have the same text analyzer. *)
    | BASE_TABLE_TOO_SMALL
        (** Indicates the base table is too small (below a certain threshold). The index does not provide noticeable search performance gains when the base table is too small. *)
    | BASE_TABLE_TOO_LARGE
        (** Indicates that the total size of indexed base tables in your organization exceeds your region's limit and the index is not used in the query. To index larger base tables, you can use your own reservation for index-management jobs. *)
    | ESTIMATED_PERFORMANCE_GAIN_TOO_LOW
        (** Indicates that the estimated performance gain from using the search index is too low for the given search query. *)
    | COLUMN_METADATA_INDEX_NOT_USED
        (** Indicates that the column metadata index (which the search index depends on) is not used. User can refer to the {{:https://cloud.google.com/bigquery/docs/metadata-indexing-managed-tables#view_column_metadata_index_usage} column metadata index usage} for more details on why it was not used. *)
    | NOT_SUPPORTED_IN_STANDARD_EDITION
        (** Indicates that search indexes can not be used for search query with STANDARD edition. *)
    | INDEX_SUPPRESSED_BY_FUNCTION_OPTION
        (** Indicates that an option in the search function that cannot make use of the index has been selected. *)
    | QUERY_CACHE_HIT
        (** Indicates that the query was cached, and thus the search index was not used. *)
    | STALE_INDEX
        (** The index cannot be used in the search query because it is stale. *)
    | INTERNAL_ERROR
        (** Indicates an internal error that causes the search index to be unused. *)
    | OTHER_REASON
        (** Indicates that the reason search indexes cannot be used in the query is not covered by any of the other IndexUnusedReason options. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Reason about why no search index was used in the search query (or sub-query).

@canonical Gcloud_bigquery_v2.Index_unused_reason *)
module Index_unused_reason : sig
  type t = {
    base_table : Table_reference.t option;
        (** Specifies the base table involved in the reason that no search index was used. *)
    code : Index_unused_reason_code.t option;
        (** Specifies the high-level reason for the scenario when no search index was used. *)
    index_name : string option;
        (** Specifies the name of the unused search index, if available. *)
    message : string option;
        (** Free form human-readable reason for the scenario when no search index was used. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base_table:Table_reference.t ->
    ?code:Index_unused_reason_code.t ->
    ?index_name:string ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Details about the input data change insight.

@canonical Gcloud_bigquery_v2.Input_data_change *)
module Input_data_change : sig
  type t = {
    records_read_diff_percentage : float option;
        (** Output only. Records read difference percentage compared to a previous run. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?records_read_diff_percentage:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Supported operation types in table copy job.

@canonical Gcloud_bigquery_v2.Job_configuration_table_copy_operation_type *)
module Job_configuration_table_copy_operation_type : sig
  type t =
    | OPERATION_TYPE_UNSPECIFIED  (** Unspecified operation type. *)
    | COPY  (** The source and destination table have the same table type. *)
    | SNAPSHOT
        (** The source table type is TABLE and the destination table type is SNAPSHOT. *)
    | RESTORE
        (** The source table type is SNAPSHOT and the destination table type is TABLE. *)
    | CLONE
        (** The source and destination table have the same table type, but only bill for unique data. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** JobConfigurationTableCopy configures a job that copies data from one table to another. For more information on copying tables, see {{:https://cloud.google.com/bigquery/docs/managing-tables#copy-table} Copy a table}.

@canonical Gcloud_bigquery_v2.Job_configuration_table_copy *)
module Job_configuration_table_copy : sig
  type t = {
    create_disposition : string option;
        (** Optional. Specifies whether the job is allowed to create new tables. The following values are supported: * CREATE_IF_NEEDED: If the table does not exist, BigQuery creates the table. * CREATE_NEVER: The table must already exist. If it does not, a 'notFound' error is returned in the job result. The default value is CREATE_IF_NEEDED. Creation, truncation and append actions occur as one atomic update upon job completion. *)
    destination_encryption_configuration : Encryption_configuration.t option;
        (** Custom encryption configuration (e.g., Cloud KMS keys). *)
    destination_expiration_time : string option;
        (** Optional. The time when the destination table expires. Expired tables will be deleted and their storage reclaimed. *)
    destination_table : Table_reference.t option;
        (** \[Required\] The destination table. *)
    operation_type : Job_configuration_table_copy_operation_type.t option;
        (** Optional. Supported operation types in table copy job. *)
    source_table : Table_reference.t option;
        (** \[Pick one\] Source table to copy. *)
    source_tables : Table_reference.t list option;
        (** \[Pick one\] Source tables to copy. *)
    write_disposition : string option;
        (** Optional. Specifies the action that occurs if the destination table already exists. The following values are supported: * WRITE_TRUNCATE: If the table already exists, BigQuery overwrites the table data and uses the schema and table constraints from the source table. * WRITE_APPEND: If the table already exists, BigQuery appends the data to the table. * WRITE_EMPTY: If the table already exists and contains data, a 'duplicate' error is returned in the job result. The default value is WRITE_EMPTY. Each action is atomic and only occurs if BigQuery is able to complete the job successfully. Creation, truncation and append actions occur as one atomic update upon job completion. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_disposition:string ->
    ?destination_encryption_configuration:Encryption_configuration.t ->
    ?destination_expiration_time:string ->
    ?destination_table:Table_reference.t ->
    ?operation_type:Job_configuration_table_copy_operation_type.t ->
    ?source_table:Table_reference.t ->
    ?source_tables:Table_reference.t list ->
    ?write_disposition:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Options related to model extraction.

@canonical Gcloud_bigquery_v2.Model_extract_options *)
module Model_extract_options : sig
  type t = {
    trial_id : int64 option;
        (** The 1-based ID of the trial to be exported from a hyperparameter tuning model. If not specified, the trial with id = {{:https://cloud.google.com/bigquery/docs/reference/rest/v2/models#resource:-model} Model}.defaultTrialId is exported. This field is ignored for models not trained with hyperparameter tuning. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?trial_id:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A set of key-value pairs representing the secure context.

@canonical Gcloud_bigquery_v2.Secure_context *)
module Secure_context : sig
  type t = {
    secure_parameter_entries : Jsont.json Gcloud_runtime.String_map.t option;
        (** Optional. A set of key-value pairs representing the secure parameter values. They can be retrieved via the SECURE_CONTEXT() function and used to modify the run-time behavior of a query. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?secure_parameter_entries:Jsont.json Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** JobConfigurationExtract configures a job that exports data from a BigQuery table into Google Cloud Storage.

@canonical Gcloud_bigquery_v2.Job_configuration_extract *)
module Job_configuration_extract : sig
  type t = {
    compression : string option;
        (** Optional. The compression type to use for exported files. Possible values include DEFLATE, GZIP, NONE, SNAPPY, and ZSTD. The default value is NONE. Not all compression formats are support for all file formats. DEFLATE is only supported for Avro. ZSTD is only supported for Parquet. Not applicable when extracting models. *)
    destination_format : string option;
        (** Optional. The exported file format. Possible values include CSV, NEWLINE_DELIMITED_JSON, PARQUET, or AVRO for tables and ML_TF_SAVED_MODEL or ML_XGBOOST_BOOSTER for models. The default value for tables is CSV. Tables with nested or repeated fields cannot be exported as CSV. The default value for models is ML_TF_SAVED_MODEL. *)
    destination_uri : string option;
        (** \[Pick one\] DEPRECATED: Use destinationUris instead, passing only one URI as necessary. The fully-qualified Google Cloud Storage URI where the extracted table should be written. *)
    destination_uris : string list option;
        (** \[Pick one\] A list of fully-qualified Google Cloud Storage URIs where the extracted table should be written. *)
    field_delimiter : string option;
        (** Optional. When extracting data in CSV format, this defines the delimiter to use between fields in the exported data. Default is ','. Not applicable when extracting models. *)
    model_extract_options : Model_extract_options.t option;
        (** Optional. Model extract options only applicable when extracting models. *)
    native_geography_export_enabled : bool option;
        (** Optional. Applicable to formats: PARQUET. If enabled, BigQuery to Parquet export will write the native Parquet Geography type instead of the default GeoParquet type. *)
    print_header : bool option;
        (** Optional. Whether to print out a header row in the results. Default is true. Not applicable when extracting models. Default: [true]. *)
    secure_context : Secure_context.t option;
        (** Optional. A set of key-value pairs representing the secure context. This can be used to pass sensitive or context-specific information. They can be retrieved via the SECURE_CONTEXT() function and used to modify the run-time behavior of an extract job on tables with row access policies. *)
    source_model : Model_reference.t option;
        (** A reference to the model being exported. *)
    source_table : Table_reference.t option;
        (** A reference to the table being exported. *)
    use_avro_logical_types : bool option;
        (** Whether to use logical types when extracting to AVRO format. Not applicable when extracting models. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?compression:string ->
    ?destination_format:string ->
    ?destination_uri:string ->
    ?destination_uris:string list ->
    ?field_delimiter:string ->
    ?model_extract_options:Model_extract_options.t ->
    ?native_geography_export_enabled:bool ->
    ?print_header:bool ->
    ?secure_context:Secure_context.t ->
    ?source_model:Model_reference.t ->
    ?source_table:Table_reference.t ->
    ?use_avro_logical_types:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Character map supported for column names in CSV/Parquet loads. Defaults to STRICT and can be overridden by Project Config Service. Using this option with unsupporting load formats will result in an error.

@canonical Gcloud_bigquery_v2.Job_configuration_load_column_name_character_map *)
module Job_configuration_load_column_name_character_map : sig
  type t =
    | COLUMN_NAME_CHARACTER_MAP_UNSPECIFIED
        (** Unspecified column name character map. *)
    | STRICT
        (** Support flexible column name and reject invalid column names. *)
    | V1
        (** Support alphanumeric + underscore characters and names must start with a letter or underscore. Invalid column names will be normalized. *)
    | V2
        (** Support flexible column name. Invalid column names will be normalized. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [decimalTargetTypes] member of {!Gcloud_bigquery_v2.Job_configuration_load.t}.

@canonical Gcloud_bigquery_v2.Job_configuration_load_decimal_target_types_item *)
module Job_configuration_load_decimal_target_types_item : sig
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

(** Optional. Specifies how source URIs are interpreted for constructing the file set to load. By default, source URIs are expanded against the underlying storage. You can also specify manifest files to control how the file set is constructed. This option is only applicable to object storage systems.

@canonical Gcloud_bigquery_v2.Job_configuration_load_file_set_spec_type *)
module Job_configuration_load_file_set_spec_type : sig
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

(** Optional. Load option to be used together with source_format newline-delimited JSON to indicate that a variant of JSON is being loaded. To load newline-delimited GeoJSON, specify GEOJSON (and source_format must be set to NEWLINE_DELIMITED_JSON).

@canonical Gcloud_bigquery_v2.Job_configuration_load_json_extension *)
module Job_configuration_load_json_extension : sig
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

(** Optional. Controls the strategy used to match loaded columns to the schema. If not set, a sensible default is chosen based on how the schema is provided. If autodetect is used, then columns are matched by name. Otherwise, columns are matched by position. This is done to keep the behavior backward-compatible.

@canonical Gcloud_bigquery_v2.Job_configuration_load_source_column_match *)
module Job_configuration_load_source_column_match : sig
  type t =
    | SOURCE_COLUMN_MATCH_UNSPECIFIED
        (** Uses sensible defaults based on how the schema is provided. If autodetect is used, then columns are matched by name. Otherwise, columns are matched by position. This is done to keep the behavior backward-compatible. *)
    | POSITION
        (** Matches by position. This assumes that the columns are ordered the same way as the schema. *)
    | NAME
        (** Matches by name. This reads the header row as column names and reorders columns to match the field names in the schema. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** JobConfigurationLoad contains the configuration properties for loading data into a destination table.

@canonical Gcloud_bigquery_v2.Job_configuration_load *)
module Job_configuration_load : sig
  type t = {
    allow_jagged_rows : bool option;
        (** Optional. Accept rows that are missing trailing optional columns. The missing values are treated as nulls. If false, records with missing trailing columns are treated as bad records, and if there are too many bad records, an invalid error is returned in the job result. The default value is false. Only applicable to CSV, ignored for other formats. *)
    allow_quoted_newlines : bool option;
        (** Indicates if BigQuery should allow quoted data sections that contain newline characters in a CSV file. The default value is false. *)
    autodetect : bool option;
        (** Optional. Indicates if we should automatically infer the options and schema for CSV and JSON sources. *)
    clustering : Clustering.t option;
        (** Clustering specification for the destination table. *)
    column_name_character_map :
      Job_configuration_load_column_name_character_map.t option;
        (** Optional. Character map supported for column names in CSV/Parquet loads. Defaults to STRICT and can be overridden by Project Config Service. Using this option with unsupporting load formats will result in an error. *)
    connection_properties : Connection_property.t list option;
        (** Optional. Connection properties which can modify the load job behavior. Currently, only the 'session_id' connection property is supported, and is used to resolve _SESSION appearing as the dataset id. *)
    copy_files_only : bool option;
        (** Optional. \[Experimental\] Configures the load job to copy files directly to the destination BigLake managed table, bypassing file content reading and rewriting. Copying files only is supported when all the following are true: * [source_uris] are located in the same Cloud Storage location as the destination table's [storage_uri] location. * [source_format] is [PARQUET]. * [destination_table] is an existing BigLake managed table. The table's schema does not have flexible column names. The table's columns do not have type parameters other than precision and scale. * No options other than the above are specified. *)
    create_disposition : string option;
        (** Optional. Specifies whether the job is allowed to create new tables. The following values are supported: * CREATE_IF_NEEDED: If the table does not exist, BigQuery creates the table. * CREATE_NEVER: The table must already exist. If it does not, a 'notFound' error is returned in the job result. The default value is CREATE_IF_NEEDED. Creation, truncation and append actions occur as one atomic update upon job completion. *)
    create_session : bool option;
        (** Optional. If this property is true, the job creates a new session using a randomly generated session_id. To continue using a created session with subsequent queries, pass the existing session identifier as a [ConnectionProperty] value. The session identifier is returned as part of the [SessionInfo] message within the query statistics. The new session's location will be set to [Job.JobReference.location] if it is present, otherwise it's set to the default location based on existing routing logic. *)
    date_format : string option;
        (** Optional. Date format used for parsing DATE values. *)
    datetime_format : string option;
        (** Optional. Date format used for parsing DATETIME values. *)
    decimal_target_types :
      Job_configuration_load_decimal_target_types_item.t list option;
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
    destination_encryption_configuration : Encryption_configuration.t option;
        (** Custom encryption configuration (e.g., Cloud KMS keys) *)
    destination_table : Table_reference.t option;
        (** \[Required\] The destination table to load the data into. *)
    destination_table_properties : Destination_table_properties.t option;
        (** Optional. \[Experimental\] Properties with which to create the destination table if it is new. *)
    encoding : string option;
        (** Optional. The character encoding of the data. The supported values are UTF-8, ISO-8859-1, UTF-16BE, UTF-16LE, UTF-32BE, and UTF-32LE. The default value is UTF-8. BigQuery decodes the data after the raw, binary data has been split using the values of the [quote] and [fieldDelimiter] properties. If you don't specify an encoding, or if you specify a UTF-8 encoding when the CSV file is not UTF-8 encoded, BigQuery attempts to convert the data to UTF-8. Generally, your data loads successfully, but it may not match byte-for-byte what you expect. To avoid this, specify the correct encoding by using the [--encoding] flag. If BigQuery can't convert a character other than the ASCII [0] character, BigQuery converts the character to the standard Unicode replacement character: �. *)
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
    file_set_spec_type : Job_configuration_load_file_set_spec_type.t option;
        (** Optional. Specifies how source URIs are interpreted for constructing the file set to load. By default, source URIs are expanded against the underlying storage. You can also specify manifest files to control how the file set is constructed. This option is only applicable to object storage systems. *)
    hive_partitioning_options : Hive_partitioning_options.t option;
        (** Optional. When set, configures hive partitioning support. Not all storage formats support hive partitioning -- requesting hive partitioning on an unsupported format will lead to an error, as will providing an invalid specification. *)
    ignore_unknown_values : bool option;
        (** Optional. Indicates if BigQuery should allow extra values that are not represented in the table schema. If true, the extra values are ignored. If false, records with extra columns are treated as bad records, and if there are too many bad records, an invalid error is returned in the job result. The default value is false. The sourceFormat property determines what BigQuery treats as an extra value: CSV: Trailing columns JSON: Named values that don't match any column names in the table schema Avro, Parquet, ORC: Fields in the file schema that don't exist in the table schema. *)
    json_extension : Job_configuration_load_json_extension.t option;
        (** Optional. Load option to be used together with source_format newline-delimited JSON to indicate that a variant of JSON is being loaded. To load newline-delimited GeoJSON, specify GEOJSON (and source_format must be set to NEWLINE_DELIMITED_JSON). *)
    max_bad_records : int option;
        (** Optional. The maximum number of bad records that BigQuery can ignore when running the job. If the number of bad records exceeds this value, an invalid error is returned in the job result. The default value is 0, which requires that all records are valid. This is only supported for CSV and NEWLINE_DELIMITED_JSON file formats. *)
    null_marker : string option;
        [@ocaml.doc
          "Optional. Specifies a string that represents a null value in a CSV \
           file. For example, if you specify \"\\\\N\", BigQuery interprets \
           \"\\\\N\" as a null value when loading a CSV file. The default \
           value is the empty string. If you set this property to a custom \
           value, BigQuery throws an error if an empty string is present for \
           all data types except for STRING and BYTE. For STRING and BYTE \
           columns, BigQuery interprets the empty string as an empty value."]
    null_markers : string list option;
        (** Optional. A list of strings represented as SQL NULL value in a CSV file. null_marker and null_markers can't be set at the same time. If null_marker is set, null_markers has to be not set. If null_markers is set, null_marker has to be not set. If both null_marker and null_markers are set at the same time, a user error would be thrown. Any strings listed in null_markers, including empty string would be interpreted as SQL NULL. This applies to all column types. *)
    parquet_options : Parquet_options.t option;
        (** Optional. Additional properties to set if sourceFormat is set to PARQUET. *)
    preserve_ascii_control_characters : bool option;
        [@ocaml.doc
          "Optional. When sourceFormat is set to \"CSV\", this indicates \
           whether the embedded ASCII control characters (the first 32 \
           characters in the ASCII-table, from '\\\\x00' to '\\\\x1F') are \
           preserved."]
    projection_fields : string list option;
        [@ocaml.doc
          "If sourceFormat is set to \"DATASTORE_BACKUP\", indicates which \
           entity properties to load into BigQuery from a Cloud Datastore \
           backup. Property names are case sensitive and must be top-level \
           properties. If no properties are specified, BigQuery loads all \
           properties. If any named property isn't found in the Cloud \
           Datastore backup, an invalid error is returned in the job result."]
    quote : string option;
        [@ocaml.doc
          "Optional. The value that is used to quote data sections in a CSV \
           file. BigQuery converts the string to ISO-8859-1 encoding, and then \
           uses the first byte of the encoded string to split the data in its \
           raw, binary state. The default value is a double-quote ('\"'). If \
           your data does not contain quoted sections, set the property value \
           to an empty string. If your data contains quoted newline \
           characters, you must also set the allowQuotedNewlines property to \
           true. To include the specific quote character within a quoted \
           value, precede it with an additional matching quote character. For \
           example, if you want to escape the default character ' \" ', use ' \
           \"\" '. \\@default \" Default: [\"]. Pattern: [.?]."]
    range_partitioning : Range_partitioning.t option;
        (** Range partitioning specification for the destination table. Only one of timePartitioning and rangePartitioning should be specified. *)
    reference_file_schema_uri : string option;
        (** Optional. The user can provide a reference file with the reader schema. This file is only loaded if it is part of source URIs, but is not loaded otherwise. It is enabled for the following formats: AVRO, PARQUET, ORC. *)
    schema : Table_schema.t option;
        (** Optional. The schema for the destination table. The schema can be omitted if the destination table already exists, or if you're loading data from Google Cloud Datastore. *)
    schema_inline : string option;
        [@ocaml.doc
          "\\[Deprecated\\] The inline schema. For CSV schemas, specify as \
           \"Field1:Type1\\[,Field2:Type2\\]*\". For example, \"foo:STRING, \
           bar:INTEGER, baz:FLOAT\"."]
    schema_inline_format : string option;
        (** \[Deprecated\] The format of the schemaInline property. *)
    schema_update_options : string list option;
        (** Allows the schema of the destination table to be updated as a side effect of the load job if a schema is autodetected or supplied in the job configuration. Schema update options are supported in three cases: when writeDisposition is WRITE_APPEND; when writeDisposition is WRITE_TRUNCATE_DATA; when writeDisposition is WRITE_TRUNCATE and the destination table is a partition of a table, specified by partition decorators. For normal tables, WRITE_TRUNCATE will always overwrite the schema. One or more of the following values are specified: * ALLOW_FIELD_ADDITION: allow adding a nullable field to the schema. * ALLOW_FIELD_RELAXATION: allow relaxing a required field in the original schema to nullable. *)
    skip_leading_rows : int option;
        (** Optional. The number of rows at the top of a CSV file that BigQuery will skip when loading the data. The default value is 0. This property is useful if you have header rows in the file that should be skipped. When autodetect is on, the behavior is the following: * skipLeadingRows unspecified - Autodetect tries to detect headers in the first row. If they are not detected, the row is read as data. Otherwise data is read starting from the second row. * skipLeadingRows is 0 - Instructs autodetect that there are no headers and data should be read starting from the first row. * skipLeadingRows = N > 0 - Autodetect skips N-1 rows and tries to detect headers in row N. If headers are not detected, row N is just skipped. Otherwise row N is used to extract column names for the detected schema. *)
    source_column_match : Job_configuration_load_source_column_match.t option;
        (** Optional. Controls the strategy used to match loaded columns to the schema. If not set, a sensible default is chosen based on how the schema is provided. If autodetect is used, then columns are matched by name. Otherwise, columns are matched by position. This is done to keep the behavior backward-compatible. *)
    source_format : string option;
        [@ocaml.doc
          "Optional. The format of the data files. For CSV files, specify \
           \"CSV\". For datastore backups, specify \"DATASTORE_BACKUP\". For \
           newline-delimited JSON, specify \"NEWLINE_DELIMITED_JSON\". For \
           Avro, specify \"AVRO\". For parquet, specify \"PARQUET\". For orc, \
           specify \"ORC\". The default value is CSV."]
    source_uris : string list option;
        (** \[Required\] The fully-qualified URIs that point to your data in Google Cloud. For Google Cloud Storage URIs: Each URI can contain one '{e ' wildcard character and it must come after the 'bucket' name. Size limits related to load jobs apply to external data sources. For Google Cloud Bigtable URIs: Exactly one URI can be specified and it has be a fully specified and valid HTTPS URL for a Google Cloud Bigtable table. For Google Cloud Datastore backups: Exactly one URI can be specified. Also, the '}' wildcard character is not allowed. *)
    time_format : string option;
        (** Optional. Date format used for parsing TIME values. *)
    time_partitioning : Time_partitioning.t option;
        (** Time-based partitioning specification for the destination table. Only one of timePartitioning and rangePartitioning should be specified. *)
    time_zone : string option;
        (** Optional. Default time zone that will apply when parsing timestamp values that have no specific time zone. *)
    timestamp_format : string option;
        (** Optional. Date format used for parsing TIMESTAMP values. *)
    timestamp_target_precision : int list option;
        (** Precisions (maximum number of total digits in base 10) for seconds of TIMESTAMP types that are allowed to the destination table for autodetection mode. Available for the formats: CSV, PARQUET, AVRO, and Iceberg External Table. Possible values include: Not Specified, \[\], or \[6\]: timestamp(6) for all auto detected TIMESTAMP columns \[6, 12\]: timestamp(6) for all auto detected TIMESTAMP columns that have less than 6 digits of subseconds. timestamp(12) for all auto detected TIMESTAMP columns that have more than 6 digits of subseconds. \[12\]: timestamp(12) for all auto detected TIMESTAMP columns. The order of the elements in this array is ignored. Inputs that have higher precision than the highest target precision in this array will be truncated. *)
    use_avro_logical_types : bool option;
        [@ocaml.doc
          "Optional. If sourceFormat is set to \"AVRO\", indicates whether to \
           interpret logical types as the corresponding BigQuery data type \
           (for example, TIMESTAMP), instead of using the raw type (for \
           example, INTEGER)."]
    write_disposition : string option;
        (** Optional. Specifies the action that occurs if the destination table already exists. The following values are supported: * WRITE_TRUNCATE: If the table already exists, BigQuery overwrites the data, removes the constraints and uses the schema from the load job. * WRITE_TRUNCATE_DATA: If the table already exists, BigQuery overwrites the data, but keeps the constraints and schema of the existing table. * WRITE_APPEND: If the table already exists, BigQuery appends the data to the table. * WRITE_EMPTY: If the table already exists and contains data, a 'duplicate' error is returned in the job result. The default value is WRITE_APPEND. Each action is atomic and only occurs if BigQuery is able to complete the job successfully. Creation, truncation and append actions occur as one atomic update upon job completion. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allow_jagged_rows:bool ->
    ?allow_quoted_newlines:bool ->
    ?autodetect:bool ->
    ?clustering:Clustering.t ->
    ?column_name_character_map:
      Job_configuration_load_column_name_character_map.t ->
    ?connection_properties:Connection_property.t list ->
    ?copy_files_only:bool ->
    ?create_disposition:string ->
    ?create_session:bool ->
    ?date_format:string ->
    ?datetime_format:string ->
    ?decimal_target_types:
      Job_configuration_load_decimal_target_types_item.t list ->
    ?destination_encryption_configuration:Encryption_configuration.t ->
    ?destination_table:Table_reference.t ->
    ?destination_table_properties:Destination_table_properties.t ->
    ?encoding:string ->
    ?field_delimiter:string ->
    ?file_set_spec_type:Job_configuration_load_file_set_spec_type.t ->
    ?hive_partitioning_options:Hive_partitioning_options.t ->
    ?ignore_unknown_values:bool ->
    ?json_extension:Job_configuration_load_json_extension.t ->
    ?max_bad_records:int ->
    ?null_marker:string ->
    ?null_markers:string list ->
    ?parquet_options:Parquet_options.t ->
    ?preserve_ascii_control_characters:bool ->
    ?projection_fields:string list ->
    ?quote:string ->
    ?range_partitioning:Range_partitioning.t ->
    ?reference_file_schema_uri:string ->
    ?schema:Table_schema.t ->
    ?schema_inline:string ->
    ?schema_inline_format:string ->
    ?schema_update_options:string list ->
    ?skip_leading_rows:int ->
    ?source_column_match:Job_configuration_load_source_column_match.t ->
    ?source_format:string ->
    ?source_uris:string list ->
    ?time_format:string ->
    ?time_partitioning:Time_partitioning.t ->
    ?time_zone:string ->
    ?timestamp_format:string ->
    ?timestamp_target_precision:int list ->
    ?use_avro_logical_types:bool ->
    ?write_disposition:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The type of a struct parameter.

@canonical Gcloud_bigquery_v2.Query_parameter_type_struct_types_item *)
module rec Query_parameter_type_struct_types_item : sig
  type t = {
    description : string option;
        (** Optional. Human-oriented description of the field. *)
    name : string option;  (** Optional. The name of this field. *)
    type_ : Query_parameter_type.t option;
        (** Required. The type of this field. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?name:string ->
    ?type_:Query_parameter_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The type of a query parameter.

@canonical Gcloud_bigquery_v2.Query_parameter_type *)
and Query_parameter_type : sig
  type t = {
    array_type : t option;
        (** Optional. The type of the array's elements, if this is an array. *)
    range_element_type : t option;
        (** Optional. The element type of the range, if this is a range. *)
    struct_types : Query_parameter_type_struct_types_item.t list option;
        (** Optional. The types of the fields of this struct, in order, if this is a struct. *)
    timestamp_precision : int64 option;
        (** Optional. Precision (maximum number of total digits in base 10) for seconds of TIMESTAMP type. Possible values include: * 6 (Default, for TIMESTAMP type with microsecond precision) * 12 (For TIMESTAMP type with picosecond precision) Default: [6]. *)
    type_ : string option;  (** Required. The top level type of this field. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?array_type:t ->
    ?range_element_type:t ->
    ?struct_types:Query_parameter_type_struct_types_item.t list ->
    ?timestamp_precision:int64 ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents the value of a range.

@canonical Gcloud_bigquery_v2.Range_value *)
module rec Range_value : sig
  type t = {
    end_ : Query_parameter_value.t option;
        (** Optional. The end value of the range. A missing value represents an unbounded end. *)
    start : Query_parameter_value.t option;
        (** Optional. The start value of the range. A missing value represents an unbounded start. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?end_:Query_parameter_value.t -> ?start:Query_parameter_value.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The value of a query parameter.

@canonical Gcloud_bigquery_v2.Query_parameter_value *)
and Query_parameter_value : sig
  type t = {
    array_values : t list option;
        (** Optional. The array values, if this is an array type. *)
    range_value : Range_value.t option;
        (** Optional. The range value, if this is a range type. *)
    struct_values : t Gcloud_runtime.String_map.t option;
        (** The struct field values. *)
    value : string option;
        (** Optional. The value of this value, if a simple scalar type. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?array_values:t list ->
    ?range_value:Range_value.t ->
    ?struct_values:t Gcloud_runtime.String_map.t ->
    ?value:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A parameter given to a query.

@canonical Gcloud_bigquery_v2.Query_parameter *)
module Query_parameter : sig
  type t = {
    name : string option;
        (** Optional. If unset, this is a positional parameter. Otherwise, should be unique within a query. *)
    parameter_type : Query_parameter_type.t option;
        (** Required. The type of this parameter. *)
    parameter_value : Query_parameter_value.t option;
        (** Required. The value of this parameter. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string ->
    ?parameter_type:Query_parameter_type.t ->
    ?parameter_value:Query_parameter_value.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

module Script_options_key_result_statement : sig
  type t =
    | KEY_RESULT_STATEMENT_KIND_UNSPECIFIED  (** Default value. *)
    | LAST  (** The last result determines the key result. *)
    | FIRST_SELECT  (** The first SELECT statement determines the key result. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "Determines which statement in the script represents the \"key result\", \
   used to populate the schema and query results of the script job. Default is \
   LAST.\n\n\
   @canonical Gcloud_bigquery_v2.Script_options_key_result_statement"]

(** Options related to script execution.

@canonical Gcloud_bigquery_v2.Script_options *)
module Script_options : sig
  type t = {
    key_result_statement : Script_options_key_result_statement.t option;
        [@ocaml.doc
          "Determines which statement in the script represents the \"key \
           result\", used to populate the schema and query results of the \
           script job. Default is LAST."]
    statement_byte_budget : int64 option;
        (** Limit on the number of bytes billed per statement. Exceeding this budget results in an error. *)
    statement_timeout_ms : int64 option;
        (** Timeout period for each statement in a script. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?key_result_statement:Script_options_key_result_statement.t ->
    ?statement_byte_budget:int64 ->
    ?statement_timeout_ms:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** System variables given to a query.

@canonical Gcloud_bigquery_v2.System_variables *)
module System_variables : sig
  type t = {
    types : Standard_sql_data_type.t Gcloud_runtime.String_map.t option;
        (** Output only. Data type for each system variable. *)
    values : Jsont.json Gcloud_runtime.String_map.t option;
        (** Output only. Value for each system variable. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?types:Standard_sql_data_type.t Gcloud_runtime.String_map.t ->
    ?values:Jsont.json Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** JobConfigurationQuery configures a BigQuery query job.

@canonical Gcloud_bigquery_v2.Job_configuration_query *)
module Job_configuration_query : sig
  type t = {
    allow_large_results : bool option;
        (** Optional. If true and query uses legacy SQL dialect, allows the query to produce arbitrarily large result tables at a slight cost in performance. Requires destinationTable to be set. For GoogleSQL queries, this flag is ignored and large results are always allowed. However, you must still set destinationTable when result size exceeds the allowed maximum response size. Default: [false]. *)
    clustering : Clustering.t option;
        (** Clustering specification for the destination table. *)
    connection_properties : Connection_property.t list option;
        (** Connection properties which can modify the query behavior. *)
    continuous : bool option;
        (** \[Optional\] Specifies whether the query should be executed as a continuous query. The default value is false. *)
    create_disposition : string option;
        (** Optional. Specifies whether the job is allowed to create new tables. The following values are supported: * CREATE_IF_NEEDED: If the table does not exist, BigQuery creates the table. * CREATE_NEVER: The table must already exist. If it does not, a 'notFound' error is returned in the job result. The default value is CREATE_IF_NEEDED. Creation, truncation and append actions occur as one atomic update upon job completion. *)
    create_session : bool option;
        (** If this property is true, the job creates a new session using a randomly generated session_id. To continue using a created session with subsequent queries, pass the existing session identifier as a [ConnectionProperty] value. The session identifier is returned as part of the [SessionInfo] message within the query statistics. The new session's location will be set to [Job.JobReference.location] if it is present, otherwise it's set to the default location based on existing routing logic. *)
    default_dataset : Dataset_reference.t option;
        (** Optional. Specifies the default dataset to use for unqualified table names in the query. This setting does not alter behavior of unqualified dataset names. Setting the system variable [@@dataset_id] achieves the same behavior. See https://cloud.google.com/bigquery/docs/reference/system-variables for more information on system variables. *)
    destination_encryption_configuration : Encryption_configuration.t option;
        (** Custom encryption configuration (e.g., Cloud KMS keys) *)
    destination_table : Table_reference.t option;
        (** Optional. Describes the table where the query results should be stored. This property must be set for large results that exceed the maximum response size. For queries that produce anonymous (cached) results, this field will be populated by BigQuery. *)
    flatten_results : bool option;
        (** Optional. If true and query uses legacy SQL dialect, flattens all nested and repeated fields in the query results. allowLargeResults must be true if this is set to false. For GoogleSQL queries, this flag is ignored and results are never flattened. Default: [true]. *)
    maximum_billing_tier : int option;
        (** Optional. \[Deprecated\] Maximum billing tier allowed for this query. The billing tier controls the amount of compute resources allotted to the query, and multiplies the on-demand cost of the query accordingly. A query that runs within its allotted resources will succeed and indicate its billing tier in statistics.query.billingTier, but if the query exceeds its allotted resources, it will fail with billingTierLimitExceeded. WARNING: The billed byte amount can be multiplied by an amount up to this number! Most users should not need to alter this setting, and we recommend that you avoid introducing new uses of it. Default: [1]. *)
    maximum_bytes_billed : int64 option;
        (** Limits the bytes billed for this job. Queries that will have bytes billed beyond this limit will fail (without incurring a charge). If unspecified, this will be set to your project default. *)
    parameter_mode : string option;
        (** GoogleSQL only. Set to POSITIONAL to use positional (?) query parameters or to NAMED to use named (\@myparam) query parameters in this query. *)
    preserve_nulls : bool option;
        (** \[Deprecated\] This property is deprecated. *)
    priority : string option;
        (** Optional. Specifies a priority for the query. Possible values include INTERACTIVE and BATCH. The default value is INTERACTIVE. *)
    query : string option;
        (** \[Required\] SQL query text to execute. The useLegacySql field can be used to indicate whether the query uses legacy SQL or GoogleSQL. *)
    query_parameters : Query_parameter.t list option;
        (** Query parameters for GoogleSQL queries. *)
    range_partitioning : Range_partitioning.t option;
        (** Range partitioning specification for the destination table. Only one of timePartitioning and rangePartitioning should be specified. *)
    schema_update_options : string list option;
        (** Allows the schema of the destination table to be updated as a side effect of the query job. Schema update options are supported in three cases: when writeDisposition is WRITE_APPEND; when writeDisposition is WRITE_TRUNCATE_DATA; when writeDisposition is WRITE_TRUNCATE and the destination table is a partition of a table, specified by partition decorators. For normal tables, WRITE_TRUNCATE will always overwrite the schema. One or more of the following values are specified: * ALLOW_FIELD_ADDITION: allow adding a nullable field to the schema. * ALLOW_FIELD_RELAXATION: allow relaxing a required field in the original schema to nullable. *)
    script_options : Script_options.t option;
        (** Options controlling the execution of scripts. *)
    secure_context : Secure_context.t option;
        (** Optional. A set of key-value pairs representing the secure context. This can be used to pass sensitive or context-specific information. They can be retrieved via the SECURE_CONTEXT() function and used to modify the run-time behavior of a query. *)
    system_variables : System_variables.t option;
        [@ocaml.doc
          "Output only. System variables for GoogleSQL queries. A system \
           variable is output if the variable is settable and its value \
           differs from the system default. \"\\@\\@\" prefix is not included \
           in the name of the System variables."]
    table_definitions :
      External_data_configuration.t Gcloud_runtime.String_map.t option;
        (** Optional. You can specify external table definitions, which operate as ephemeral tables that can be queried. These definitions are configured using a JSON map, where the string key represents the table identifier, and the value is the corresponding external data configuration object. *)
    time_partitioning : Time_partitioning.t option;
        (** Time-based partitioning specification for the destination table. Only one of timePartitioning and rangePartitioning should be specified. *)
    use_legacy_sql : bool option;
        (** Optional. Specifies whether to use BigQuery's legacy SQL dialect for this query. The default value is true. If set to false, the query uses BigQuery's {{:https://docs.cloud.google.com/bigquery/docs/introduction-sql} GoogleSQL}. When useLegacySql is set to false, the value of flattenResults is ignored; query will be run as if flattenResults is false. Default: [true]. *)
    use_query_cache : bool option;
        (** Optional. Whether to look for the result in the query cache. The query cache is a best-effort cache that will be flushed whenever tables in the query are modified. Moreover, the query cache is only available when a query does not have a destination table specified. The default value is true. Default: [true]. *)
    user_defined_function_resources :
      User_defined_function_resource.t list option;
        (** Describes user-defined function resources used in the query. *)
    write_disposition : string option;
        (** Optional. Specifies the action that occurs if the destination table already exists. The following values are supported: * WRITE_TRUNCATE: If the table already exists, BigQuery overwrites the data, removes the constraints, and uses the schema from the query result. * WRITE_TRUNCATE_DATA: If the table already exists, BigQuery overwrites the data, but keeps the constraints and schema of the existing table. * WRITE_APPEND: If the table already exists, BigQuery appends the data to the table. * WRITE_EMPTY: If the table already exists and contains data, a 'duplicate' error is returned in the job result. The default value is WRITE_EMPTY. Each action is atomic and only occurs if BigQuery is able to complete the job successfully. Creation, truncation and append actions occur as one atomic update upon job completion. *)
    write_incremental_results : bool option;
        (** Optional. This is only supported for a SELECT query using a temporary table. If set, the query is allowed to write results incrementally to the temporary result table. This may incur a performance penalty. This option cannot be used with Legacy SQL. This feature is not yet available. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allow_large_results:bool ->
    ?clustering:Clustering.t ->
    ?connection_properties:Connection_property.t list ->
    ?continuous:bool ->
    ?create_disposition:string ->
    ?create_session:bool ->
    ?default_dataset:Dataset_reference.t ->
    ?destination_encryption_configuration:Encryption_configuration.t ->
    ?destination_table:Table_reference.t ->
    ?flatten_results:bool ->
    ?maximum_billing_tier:int ->
    ?maximum_bytes_billed:int64 ->
    ?parameter_mode:string ->
    ?preserve_nulls:bool ->
    ?priority:string ->
    ?query:string ->
    ?query_parameters:Query_parameter.t list ->
    ?range_partitioning:Range_partitioning.t ->
    ?schema_update_options:string list ->
    ?script_options:Script_options.t ->
    ?secure_context:Secure_context.t ->
    ?system_variables:System_variables.t ->
    ?table_definitions:External_data_configuration.t Gcloud_runtime.String_map.t ->
    ?time_partitioning:Time_partitioning.t ->
    ?use_legacy_sql:bool ->
    ?use_query_cache:bool ->
    ?user_defined_function_resources:User_defined_function_resource.t list ->
    ?write_disposition:string ->
    ?write_incremental_results:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [configuration] member of {!Gcloud_bigquery_v2.Job.t}.

@canonical Gcloud_bigquery_v2.Job_configuration *)
module Job_configuration : sig
  type t = {
    copy : Job_configuration_table_copy.t option;
        (** \[Pick one\] Copies a table. *)
    dry_run : bool option;
        (** Optional. If set, don't actually run this job. A valid query will return a mostly empty response with some processing statistics, while an invalid query will return the same error it would if it wasn't a dry run. Behavior of non-query jobs is undefined. *)
    extract : Job_configuration_extract.t option;
        (** \[Pick one\] Configures an extract job. *)
    job_timeout_ms : int64 option;
        (** Optional. Job timeout in milliseconds relative to the job creation time. If this time limit is exceeded, BigQuery attempts to stop the job, but might not always succeed in canceling it before the job completes. For example, a job that takes more than 60 seconds to complete has a better chance of being stopped than a job that takes 10 seconds to complete. *)
    job_type : string option;
        (** Output only. The type of the job. Can be QUERY, LOAD, EXTRACT, COPY or UNKNOWN. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** The labels associated with this job. You can use these to organize and group your jobs. Label keys and values can be no longer than 63 characters, can only contain lowercase letters, numeric characters, underscores and dashes. International characters are allowed. Label values are optional. Label keys must start with a letter and each label in the list must have a different key. *)
    load : Job_configuration_load.t option;
        (** \[Pick one\] Configures a load job. *)
    max_slots : int option;
        (** Optional. A target limit on the rate of slot consumption by this job. If set to a value > 0, BigQuery will attempt to limit the rate of slot consumption by this job to keep it below the configured limit, even if the job is eligible for more slots based on fair scheduling. The unused slots will be available for other jobs and queries to use. Note: This feature is not yet generally available. *)
    query : Job_configuration_query.t option;
        (** \[Pick one\] Configures a query job. *)
    reservation : string option;
        (** Optional. The reservation that job would use. User can specify a reservation to execute the job. If reservation is not set, reservation is determined based on the rules defined by the reservation assignments. The expected format is [projects/{project}/locations/{location}/reservations/{reservation}]. Forces the query to use on-demand billing when set to [none], which requires the project or organization to have [reservation_override_mode] set to [ALLOW_ANY_OVERRIDE]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?copy:Job_configuration_table_copy.t ->
    ?dry_run:bool ->
    ?extract:Job_configuration_extract.t ->
    ?job_timeout_ms:int64 ->
    ?job_type:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?load:Job_configuration_load.t ->
    ?max_slots:int ->
    ?query:Job_configuration_query.t ->
    ?reservation:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Specifies the high level reason why a Job was created.

@canonical Gcloud_bigquery_v2.Job_creation_reason_code *)
module Job_creation_reason_code : sig
  type t =
    | CODE_UNSPECIFIED  (** Reason is not specified. *)
    | REQUESTED  (** Job creation was requested. *)
    | LONG_RUNNING
        (** The query request ran beyond a system defined timeout specified by the {{:https://cloud.google.com/bigquery/docs/reference/rest/v2/jobs/query#queryrequest} timeoutMs field in the QueryRequest}. As a result it was considered a long running operation for which a job was created. *)
    | LARGE_RESULTS
        (** The results from the query cannot fit in the response. *)
    | OTHER
        (** BigQuery has determined that the query needs to be executed as a Job. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Reason about why a Job was created from a {{:https://cloud.google.com/bigquery/docs/reference/rest/v2/jobs/query} [jobs.query]} method when used with [JOB_CREATION_OPTIONAL] Job creation mode. For {{:https://cloud.google.com/bigquery/docs/reference/rest/v2/jobs/insert} [jobs.insert]} method calls it will always be [REQUESTED].

@canonical Gcloud_bigquery_v2.Job_creation_reason *)
module Job_creation_reason : sig
  type t = {
    code : Job_creation_reason_code.t option;
        (** Output only. Specifies the high level reason why a Job was created. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?code:Job_creation_reason_code.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for a copy job.

@canonical Gcloud_bigquery_v2.Job_statistics5 *)
module Job_statistics5 : sig
  type t = {
    copied_logical_bytes : int64 option;
        (** Output only. Number of logical bytes copied to the destination table. *)
    copied_rows : int64 option;
        (** Output only. Number of rows copied to the destination table. *)
    remote_destination_region : string option;
        (** Output only. Destination region for a cross-region copy job. Not set for in-region copy jobs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?copied_logical_bytes:int64 ->
    ?copied_rows:int64 ->
    ?remote_destination_region:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Name of edition corresponding to the reservation for this job at the time of this update.

@canonical Gcloud_bigquery_v2.Job_statistics_edition *)
module Job_statistics_edition : sig
  type t =
    | RESERVATION_EDITION_UNSPECIFIED
        (** Default value, which will be treated as ENTERPRISE. *)
    | STANDARD  (** Standard edition. *)
    | ENTERPRISE  (** Enterprise edition. *)
    | ENTERPRISE_PLUS  (** Enterprise Plus edition. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Summary of the state of query execution at a given time.

@canonical Gcloud_bigquery_v2.Query_timeline_sample *)
module Query_timeline_sample : sig
  type t = {
    active_units : int64 option;
        (** Total number of active workers. This does not correspond directly to slot usage. This is the largest value observed since the last sample. *)
    completed_units : int64 option;
        (** Total parallel units of work completed by this query. *)
    elapsed_ms : int64 option;
        (** Milliseconds elapsed since the start of query execution. *)
    estimated_runnable_units : int64 option;
        (** Units of work that can be scheduled immediately. Providing additional slots for these units of work will accelerate the query, if no other query in the reservation needs additional slots. *)
    pending_units : int64 option;
        (** Total units of work remaining for the query. This number can be revised (increased or decreased) while the query is running. *)
    shuffle_ram_usage_ratio : float option;
        (** Total shuffle usage ratio in shuffle RAM per reservation of this query. This will be provided for reservation customers only. *)
    total_slot_ms : int64 option;
        (** Cumulative slot-ms consumed by the query. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?active_units:int64 ->
    ?completed_units:int64 ->
    ?elapsed_ms:int64 ->
    ?estimated_runnable_units:int64 ->
    ?pending_units:int64 ->
    ?shuffle_ram_usage_ratio:float ->
    ?total_slot_ms:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for an extract job.

@canonical Gcloud_bigquery_v2.Job_statistics4 *)
module Job_statistics4 : sig
  type t = {
    destination_uri_file_counts : int64 list option;
        (** Output only. Number of files per destination URI or URI pattern specified in the extract configuration. These values will be in the same order as the URIs specified in the 'destinationUris' field. *)
    input_bytes : int64 option;
        (** Output only. Number of user bytes extracted into the result. This is the byte count as computed by BigQuery for billing purposes and doesn't have any relationship with the number of actual result bytes extracted in the desired format. *)
    timeline : Query_timeline_sample.t list option;
        (** Output only. Describes a timeline of job execution. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?destination_uri_file_counts:int64 list ->
    ?input_bytes:int64 ->
    ?timeline:Query_timeline_sample.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for a load job.

@canonical Gcloud_bigquery_v2.Job_statistics3 *)
module Job_statistics3 : sig
  type t = {
    bad_records : int64 option;
        (** Output only. The number of bad records encountered. Note that if the job has failed because of more bad records encountered than the maximum allowed in the load job configuration, then this number can be less than the total number of bad records present in the input data. *)
    input_file_bytes : int64 option;
        (** Output only. Number of bytes of source data in a load job. *)
    input_files : int64 option;
        (** Output only. Number of source files in a load job. *)
    output_bytes : int64 option;
        (** Output only. Size of the loaded data in bytes. Note that while a load job is in the running state, this value may change. *)
    output_rows : int64 option;
        (** Output only. Number of rows imported in a load job. Note that while an import job is in the running state, this value may change. *)
    timeline : Query_timeline_sample.t list option;
        (** Output only. Describes a timeline of job execution. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bad_records:int64 ->
    ?input_file_bytes:int64 ->
    ?input_files:int64 ->
    ?output_bytes:int64 ->
    ?output_rows:int64 ->
    ?timeline:Query_timeline_sample.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for a LOAD query.

@canonical Gcloud_bigquery_v2.Load_query_statistics *)
module Load_query_statistics : sig
  type t = {
    bad_records : int64 option;
        (** Output only. The number of bad records encountered while processing a LOAD query. Note that if the job has failed because of more bad records encountered than the maximum allowed in the load job configuration, then this number can be less than the total number of bad records present in the input data. *)
    bytes_transferred : int64 option;
        (** Output only. This field is deprecated. The number of bytes of source data copied over the network for a [LOAD] query. [transferred_bytes] has the canonical value for physical transferred bytes, which is used for BigQuery Omni billing.

{b Deprecated.} *)
    input_file_bytes : int64 option;
        (** Output only. Number of bytes of source data in a LOAD query. *)
    input_files : int64 option;
        (** Output only. Number of source files in a LOAD query. *)
    output_bytes : int64 option;
        (** Output only. Size of the loaded data in bytes. Note that while a LOAD query is in the running state, this value may change. *)
    output_rows : int64 option;
        (** Output only. Number of rows imported in a LOAD query. Note that while a LOAD query is in the running state, this value may change. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bad_records:int64 ->
    ?bytes_transferred:int64 ->
    ?input_file_bytes:int64 ->
    ?input_files:int64 ->
    ?output_bytes:int64 ->
    ?output_rows:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** If present, specifies the reason why the materialized view was not chosen for the query.

@canonical Gcloud_bigquery_v2.Materialized_view_rejected_reason *)
module Materialized_view_rejected_reason : sig
  type t =
    | REJECTED_REASON_UNSPECIFIED  (** Default unspecified value. *)
    | NO_DATA  (** View has no cached data because it has not refreshed yet. *)
    | COST
        (** The estimated cost of the view is more expensive than another view or the base table. Note: The estimate cost might not match the billed cost. *)
    | BASE_TABLE_TRUNCATED
        (** View has no cached data because a base table is truncated. *)
    | BASE_TABLE_DATA_CHANGE
        (** View is invalidated because of a data change in one or more base tables. It could be any recent change if the {{:https://cloud.google.com/bigquery/docs/reference/rest/v2/tables#Table.FIELDS.max_staleness} [maxStaleness]} option is not set for the view, or otherwise any change outside of the staleness window. *)
    | BASE_TABLE_PARTITION_EXPIRATION_CHANGE
        (** View is invalidated because a base table's partition expiration has changed. *)
    | BASE_TABLE_EXPIRED_PARTITION
        (** View is invalidated because a base table's partition has expired. *)
    | BASE_TABLE_INCOMPATIBLE_METADATA_CHANGE
        (** View is invalidated because a base table has an incompatible metadata change. *)
    | TIME_ZONE
        (** View is invalidated because it was refreshed with a time zone other than that of the current job. *)
    | OUT_OF_TIME_TRAVEL_WINDOW  (** View is outside the time travel window. *)
    | BASE_TABLE_FINE_GRAINED_SECURITY_POLICY
        (** View is inaccessible to the user because of a fine-grained security policy on one of its base tables. *)
    | BASE_TABLE_TOO_STALE
        (** One of the view's base tables is too stale. For example, the cached metadata of a BigLake external table needs to be updated. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A materialized view considered for a query job.

@canonical Gcloud_bigquery_v2.Materialized_view *)
module Materialized_view : sig
  type t = {
    chosen : bool option;
        (** Whether the materialized view is chosen for the query. A materialized view can be chosen to rewrite multiple parts of the same query. If a materialized view is chosen to rewrite any part of the query, then this field is true, even if the materialized view was not chosen to rewrite others parts. *)
    estimated_bytes_saved : int64 option;
        (** If present, specifies a best-effort estimation of the bytes saved by using the materialized view rather than its base tables. *)
    rejected_reason : Materialized_view_rejected_reason.t option;
        (** If present, specifies the reason why the materialized view was not chosen for the query. *)
    table_reference : Table_reference.t option;
        (** The candidate materialized view. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?chosen:bool ->
    ?estimated_bytes_saved:int64 ->
    ?rejected_reason:Materialized_view_rejected_reason.t ->
    ?table_reference:Table_reference.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Statistics of materialized views considered in a query job.

@canonical Gcloud_bigquery_v2.Materialized_view_statistics *)
module Materialized_view_statistics : sig
  type t = {
    materialized_view : Materialized_view.t list option;
        (** Materialized views considered for the query job. Only certain materialized views are used. For a detailed list, see the child message. If many materialized views are considered, then the list might be incomplete. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?materialized_view:Materialized_view.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The column metadata index pruning statistics.

@canonical Gcloud_bigquery_v2.Pruning_stats *)
module Pruning_stats : sig
  type t = {
    post_cmeta_pruning_parallel_input_count : int64 option;
        (** The number of parallel inputs matched. *)
    post_cmeta_pruning_partition_count : int64 option;
        (** The number of partitions matched. *)
    pre_cmeta_pruning_parallel_input_count : int64 option;
        (** The number of parallel inputs scanned. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?post_cmeta_pruning_parallel_input_count:int64 ->
    ?post_cmeta_pruning_partition_count:int64 ->
    ?pre_cmeta_pruning_parallel_input_count:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Reason for not using metadata caching for the table.

@canonical Gcloud_bigquery_v2.Table_metadata_cache_usage_unused_reason *)
module Table_metadata_cache_usage_unused_reason : sig
  type t =
    | UNUSED_REASON_UNSPECIFIED  (** Unused reasons not specified. *)
    | EXCEEDED_MAX_STALENESS
        (** Metadata cache was outside the table's maxStaleness. *)
    | METADATA_CACHING_NOT_ENABLED
        (** Metadata caching feature is not enabled. \[Update BigLake tables\] (/bigquery/docs/create-cloud-storage-table-biglake#update-biglake-tables) to enable the metadata caching. *)
    | OTHER_REASON  (** Other unknown reason. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Table level detail on the usage of metadata caching. Only set for Metadata caching eligible tables referenced in the query.

@canonical Gcloud_bigquery_v2.Table_metadata_cache_usage *)
module Table_metadata_cache_usage : sig
  type t = {
    explanation : string option;
        (** Free form human-readable reason metadata caching was unused for the job. *)
    pruning_stats : Pruning_stats.t option;
        (** The column metadata index pruning statistics. *)
    staleness : string option;
        (** Duration since last refresh as of this job for managed tables (indicates metadata cache staleness as seen by this job). *)
    table_reference : Table_reference.t option;
        (** Metadata caching eligible table referenced in the query. *)
    table_type : string option;
        (** {{:https://cloud.google.com/bigquery/docs/reference/rest/v2/tables#Table.FIELDS.type} Table type}. *)
    unused_reason : Table_metadata_cache_usage_unused_reason.t option;
        (** Reason for not using metadata caching for the table. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?explanation:string ->
    ?pruning_stats:Pruning_stats.t ->
    ?staleness:string ->
    ?table_reference:Table_reference.t ->
    ?table_type:string ->
    ?unused_reason:Table_metadata_cache_usage_unused_reason.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for metadata caching in queried tables.

@canonical Gcloud_bigquery_v2.Metadata_cache_statistics *)
module Metadata_cache_statistics : sig
  type t = {
    table_metadata_cache_usage : Table_metadata_cache_usage.t list option;
        (** Set for the Metadata caching eligible tables referenced in the query. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?table_metadata_cache_usage:Table_metadata_cache_usage.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The type of the model that is being trained.

@canonical Gcloud_bigquery_v2.Ml_statistics_model_type *)
module Ml_statistics_model_type : sig
  type t =
    | MODEL_TYPE_UNSPECIFIED  (** Default value. *)
    | LINEAR_REGRESSION  (** Linear regression model. *)
    | LOGISTIC_REGRESSION
        (** Logistic regression based classification model. *)
    | KMEANS  (** K-means clustering model. *)
    | MATRIX_FACTORIZATION  (** Matrix factorization model. *)
    | DNN_CLASSIFIER  (** DNN classifier model. *)
    | TENSORFLOW  (** An imported TensorFlow model. *)
    | DNN_REGRESSOR  (** DNN regressor model. *)
    | XGBOOST  (** An imported XGBoost model. *)
    | BOOSTED_TREE_REGRESSOR  (** Boosted tree regressor model. *)
    | BOOSTED_TREE_CLASSIFIER  (** Boosted tree classifier model. *)
    | ARIMA  (** ARIMA model. *)
    | AUTOML_REGRESSOR  (** AutoML Tables regression model. *)
    | AUTOML_CLASSIFIER  (** AutoML Tables classification model. *)
    | PCA  (** Prinpical Component Analysis model. *)
    | DNN_LINEAR_COMBINED_CLASSIFIER  (** Wide-and-deep classifier model. *)
    | DNN_LINEAR_COMBINED_REGRESSOR  (** Wide-and-deep regressor model. *)
    | AUTOENCODER  (** Autoencoder model. *)
    | ARIMA_PLUS  (** New name for the ARIMA model. *)
    | ARIMA_PLUS_XREG  (** ARIMA with external regressors. *)
    | RANDOM_FOREST_REGRESSOR  (** Random forest regressor model. *)
    | RANDOM_FOREST_CLASSIFIER  (** Random forest classifier model. *)
    | TENSORFLOW_LITE  (** An imported TensorFlow Lite model. *)
    | ONNX  (** An imported ONNX model. *)
    | TRANSFORM_ONLY
        (** Model to capture the columns and logic in the TRANSFORM clause along with statistics useful for ML analytic functions. *)
    | CONTRIBUTION_ANALYSIS  (** The contribution analysis model. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. Training type of the job.

@canonical Gcloud_bigquery_v2.Ml_statistics_training_type *)
module Ml_statistics_training_type : sig
  type t =
    | TRAINING_TYPE_UNSPECIFIED  (** Unspecified training type. *)
    | SINGLE_TRAINING  (** Single training with fixed parameter space. *)
    | HPARAM_TUNING
        (** {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-hp-tuning-overview} Hyperparameter tuning training}. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Job statistics specific to a BigQuery ML training job.

@canonical Gcloud_bigquery_v2.Ml_statistics *)
module Ml_statistics : sig
  type t = {
    hparam_trials : Hparam_tuning_trial.t list option;
        (** Output only. Trials of a {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-hp-tuning-overview} hyperparameter tuning job} sorted by trial_id. *)
    iteration_results : Iteration_result.t list option;
        (** Results for all completed iterations. Empty for {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-hp-tuning-overview} hyperparameter tuning jobs}. *)
    max_iterations : int64 option;
        (** Output only. Maximum number of iterations specified as max_iterations in the 'CREATE MODEL' query. The actual number of iterations may be less than this number due to early stop. *)
    model_type : Ml_statistics_model_type.t option;
        (** Output only. The type of the model that is being trained. *)
    training_type : Ml_statistics_training_type.t option;
        (** Output only. Training type of the job. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?hparam_trials:Hparam_tuning_trial.t list ->
    ?iteration_results:Iteration_result.t list ->
    ?max_iterations:int64 ->
    ?model_type:Ml_statistics_model_type.t ->
    ?training_type:Ml_statistics_training_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The cloud provider for this block of statistics.

@canonical Gcloud_bigquery_v2.Object_storage_stats_cloud_provider *)
module Object_storage_stats_cloud_provider : sig
  type t =
    | CLOUD_PROVIDER_UNSPECIFIED  (** Unspecified cloud provider. *)
    | GCP  (** Google Cloud Platform. *)
    | AWS  (** Amazon Web Services. *)
    | AZURE  (** Microsoft Azure. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Storage and caching statistics for object storage.

@canonical Gcloud_bigquery_v2.Object_storage_stats *)
module Object_storage_stats : sig
  type t = {
    cache_bytes_read : int64 option;
        (** Total bytes read from the GCP Lakehouse-internal cache, avoiding an object storage read. *)
    cloud_provider : Object_storage_stats_cloud_provider.t option;
        (** The cloud provider for this block of statistics. *)
    object_storage_bytes_read : int64 option;
        (** Total bytes read directly from the cloud provider's storage. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cache_bytes_read:int64 ->
    ?cloud_provider:Object_storage_stats_cloud_provider.t ->
    ?object_storage_bytes_read:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Performance insights compared to the previous executions for a specific stage.

@canonical Gcloud_bigquery_v2.Stage_performance_change_insight *)
module Stage_performance_change_insight : sig
  type t = {
    input_data_change : Input_data_change.t option;
        (** Output only. Input data change insight of the query stage. *)
    stage_id : int64 option;
        (** Output only. The stage id that the insight mapped to. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?input_data_change:Input_data_change.t -> ?stage_id:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Details about source stages which produce skewed data.

@canonical Gcloud_bigquery_v2.Skew_source *)
module Skew_source : sig
  type t = {
    output_bytes_max : int64 option;
        (** Output only. Max partition output size (in bytes) for this stage. *)
    output_bytes_median : int64 option;
        (** Output only. Median partition output size (in bytes) for this stage. *)
    output_bytes_p95 : int64 option;
        (** Output only. 95-th percentile of partition output size (in bytes) for this stage. *)
    stage_id : int64 option;
        (** Output only. Stage id of the skew source stage. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?output_bytes_max:int64 ->
    ?output_bytes_median:int64 ->
    ?output_bytes_p95:int64 ->
    ?stage_id:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Partition skew detailed information.

@canonical Gcloud_bigquery_v2.Partition_skew *)
module Partition_skew : sig
  type t = {
    skew_sources : Skew_source.t list option;
        (** Output only. Source stages which produce skewed data. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?skew_sources:Skew_source.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Standalone performance insights for a specific stage.

@canonical Gcloud_bigquery_v2.Stage_performance_standalone_insight *)
module Stage_performance_standalone_insight : sig
  type t = {
    bi_engine_reasons : Bi_engine_reason.t list option;
        (** Output only. If present, the stage had the following reasons for being disqualified from BI Engine execution. *)
    high_cardinality_joins : High_cardinality_join.t list option;
        (** Output only. High cardinality joins in the stage. *)
    insufficient_shuffle_quota : bool option;
        (** Output only. True if the stage has insufficient shuffle quota. *)
    partition_skew : Partition_skew.t option;
        (** Output only. Partition skew in the stage. *)
    slot_contention : bool option;
        (** Output only. True if the stage has a slot contention issue. *)
    stage_id : int64 option;
        (** Output only. The stage id that the insight mapped to. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bi_engine_reasons:Bi_engine_reason.t list ->
    ?high_cardinality_joins:High_cardinality_join.t list ->
    ?insufficient_shuffle_quota:bool ->
    ?partition_skew:Partition_skew.t ->
    ?slot_contention:bool ->
    ?stage_id:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Column Metadata Index staleness detailed infnormation.

@canonical Gcloud_bigquery_v2.Metadata_cache_staleness_insight *)
module Metadata_cache_staleness_insight : sig
  type t = {
    avg_previous_staleness_ms : string option;
        (** Output only. Average column metadata index staleness of previous runs with the same query hash. *)
    staleness_percentage_increase : float option;
        (** Output only. The percent increase in staleness between the current job and the average staleness of previous jobs with the same query hash. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?avg_previous_staleness_ms:string ->
    ?staleness_percentage_increase:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Table-level performance insights compared to previous runs. These insights don't apply to specific query stages, rather they apply to the whole table.

@canonical Gcloud_bigquery_v2.Table_change_insight *)
module Table_change_insight : sig
  type t = {
    metadata_cache_not_used_but_used_previously : bool option;
        (** Output only. True if the table's column metadata index was not used in the current job, but was used in a previous job with the same query hash. *)
    metadata_cache_staleness_insight :
      Metadata_cache_staleness_insight.t option;
        (** Output only. If present, indicates that the table's metadata column index staleness has increased significantly compared to previous jobs with the same query hash. *)
    table_reference : Table_reference.t option;
        (** Output only. The table that was queried. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?metadata_cache_not_used_but_used_previously:bool ->
    ?metadata_cache_staleness_insight:Metadata_cache_staleness_insight.t ->
    ?table_reference:Table_reference.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Performance insights for the job.

@canonical Gcloud_bigquery_v2.Performance_insights *)
module Performance_insights : sig
  type t = {
    avg_previous_execution_ms : int64 option;
        (** Output only. Average execution ms of previous runs. Indicates the job ran slow compared to previous executions. To find previous executions, use INFORMATION_SCHEMA tables and filter jobs with same query hash. *)
    stage_performance_change_insights :
      Stage_performance_change_insight.t list option;
        (** Output only. Query stage performance insights compared to previous runs, for diagnosing performance regression. *)
    stage_performance_standalone_insights :
      Stage_performance_standalone_insight.t list option;
        (** Output only. Standalone query stage performance insights, for exploring potential improvements. *)
    table_change_insights : Table_change_insight.t list option;
        (** Output only. Performance insights for table-level attributes that changed compared to previous runs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?avg_previous_execution_ms:int64 ->
    ?stage_performance_change_insights:Stage_performance_change_insight.t list ->
    ?stage_performance_standalone_insights:
      Stage_performance_standalone_insight.t list ->
    ?table_change_insights:Table_change_insight.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Query optimization information for a QUERY job.

@canonical Gcloud_bigquery_v2.Query_info *)
module Query_info : sig
  type t = {
    optimization_details : Jsont.json Gcloud_runtime.String_map.t option;
        (** Output only. Information about query optimizations. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?optimization_details:Jsont.json Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Id path of a property graph.

@canonical Gcloud_bigquery_v2.Property_graph_reference *)
module Property_graph_reference : sig
  type t = {
    dataset_id : string option;
        (** Required. The ID of the dataset containing this property graph. *)
    project_id : string option;
        (** Required. The ID of the project containing this property graph. *)
    property_graph_id : string option;
        (** Required. The ID of the property graph. The ID must contain only letters (a-z, A-Z), numbers (0-9), or underscores (_). The maximum length is 256 characters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dataset_id:string ->
    ?project_id:string ->
    ?property_graph_id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Job resource usage breakdown by reservation.

@canonical Gcloud_bigquery_v2.Job_statistics2_reservation_usage_item *)
module Job_statistics2_reservation_usage_item : sig
  type t = {
    name : string option;
        [@ocaml.doc
          "Reservation name or \"unreserved\" for on-demand resource usage and \
           multi-statement queries."]
    slot_ms : int64 option;
        (** Total slot milliseconds used by the reservation for a particular job. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?slot_ms:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for a search indexing job. Populated as part of JobStatistics2.

@canonical Gcloud_bigquery_v2.Search_indexing_stats *)
module Search_indexing_stats : sig
  type t = {
    base_table : Table_reference.t option;
        (** Output only. The base table for which the search index is being created or refreshed. *)
    index_name : string option;
        (** Output only. The name of the search index. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?base_table:Table_reference.t -> ?index_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the index usage mode for the query.

@canonical Gcloud_bigquery_v2.Search_statistics_index_usage_mode *)
module Search_statistics_index_usage_mode : sig
  type t =
    | INDEX_USAGE_MODE_UNSPECIFIED  (** Index usage mode not specified. *)
    | UNUSED
        (** No search indexes were used in the search query. See \[[indexUnusedReasons]\] (/bigquery/docs/reference/rest/v2/Job#IndexUnusedReason) for detailed reasons. *)
    | PARTIALLY_USED
        (** Part of the search query used search indexes. See \[[indexUnusedReasons]\] (/bigquery/docs/reference/rest/v2/Job#IndexUnusedReason) for why other parts of the query did not use search indexes. *)
    | FULLY_USED  (** The entire search query used search indexes. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Statistics for a search query. Populated as part of JobStatistics2.

@canonical Gcloud_bigquery_v2.Search_statistics *)
module Search_statistics : sig
  type t = {
    index_pruning_stats : Index_pruning_stats.t list option;
        (** Search index pruning statistics, one for each base table that has a search index. If a base table does not have a search index or the index does not help with pruning on the base table, then there is no pruning statistics for that table. *)
    index_unused_reasons : Index_unused_reason.t list option;
        (** When [indexUsageMode] is [UNUSED] or [PARTIALLY_USED], this field explains why indexes were not used in all or part of the search query. If [indexUsageMode] is [FULLY_USED], this field is not populated. *)
    index_usage_mode : Search_statistics_index_usage_mode.t option;
        (** Specifies the index usage mode for the query. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?index_pruning_stats:Index_pruning_stats.t list ->
    ?index_unused_reasons:Index_unused_reason.t list ->
    ?index_usage_mode:Search_statistics_index_usage_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Spark job logs can be filtered by these fields in Cloud Logging.

@canonical Gcloud_bigquery_v2.Spark_logging_info *)
module Spark_logging_info : sig
  type t = {
    project_id : string option;
        (** Output only. Project ID where the Spark logs were written. *)
    resource_type : string option;
        (** Output only. Resource type used for logging. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?project_id:string -> ?resource_type:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for a BigSpark query. Populated as part of JobStatistics2

@canonical Gcloud_bigquery_v2.Spark_statistics *)
module Spark_statistics : sig
  type t = {
    endpoints : string Gcloud_runtime.String_map.t option;
        (** Output only. Endpoints returned from Dataproc. Key list: - history_server_endpoint: A link to Spark job UI. *)
    gcs_staging_bucket : string option;
        (** Output only. The Google Cloud Storage bucket that is used as the default file system by the Spark application. This field is only filled when the Spark procedure uses the invoker security mode. The [gcsStagingBucket] bucket is inferred from the [@@spark_proc_properties.staging_bucket] system variable (if it is provided). Otherwise, BigQuery creates a default staging bucket for the job and returns the bucket name in this field. Example: * [gs://[bucket_name]] *)
    kms_key_name : string option;
        (** Output only. The Cloud KMS encryption key that is used to protect the resources created by the Spark job. If the Spark procedure uses the invoker security mode, the Cloud KMS encryption key is either inferred from the provided system variable, [@@spark_proc_properties.kms_key_name], or the default key of the BigQuery job's project (if the CMEK organization policy is enforced). Otherwise, the Cloud KMS key is either inferred from the Spark connection associated with the procedure (if it is provided), or from the default key of the Spark connection's project if the CMEK organization policy is enforced. Example: * [projects/[kms_project_id]/locations/[region]/keyRings/[key_region]/cryptoKeys/[key]] *)
    logging_info : Spark_logging_info.t option;
        (** Output only. Logging info is used to generate a link to Cloud Logging. *)
    spark_job_id : string option;
        (** Output only. Spark job ID if a Spark job is created successfully. *)
    spark_job_location : string option;
        (** Output only. Location where the Spark job is executed. A location is selected by BigQueury for jobs configured to run in a multi-region. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?endpoints:string Gcloud_runtime.String_map.t ->
    ?gcs_staging_bucket:string ->
    ?kms_key_name:string ->
    ?logging_info:Spark_logging_info.t ->
    ?spark_job_id:string ->
    ?spark_job_location:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for a vector search indexing job. Populated as part of JobStatistics2.

@canonical Gcloud_bigquery_v2.Vector_search_indexing_stats *)
module Vector_search_indexing_stats : sig
  type t = {
    base_table : Table_reference.t option;
        (** Output only. The base table for which the vector index is being created or refreshed. *)
    index_name : string option;
        (** Output only. The name of the vector index. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?base_table:Table_reference.t -> ?index_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the index usage mode for the query.

@canonical Gcloud_bigquery_v2.Vector_search_statistics_index_usage_mode *)
module Vector_search_statistics_index_usage_mode : sig
  type t =
    | INDEX_USAGE_MODE_UNSPECIFIED  (** Index usage mode not specified. *)
    | UNUSED
        (** No vector indexes were used in the vector search query. See \[[indexUnusedReasons]\] (/bigquery/docs/reference/rest/v2/Job#IndexUnusedReason) for detailed reasons. *)
    | PARTIALLY_USED
        (** Part of the vector search query used vector indexes. See \[[indexUnusedReasons]\] (/bigquery/docs/reference/rest/v2/Job#IndexUnusedReason) for why other parts of the query did not use vector indexes. *)
    | FULLY_USED  (** The entire vector search query used vector indexes. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the high-level reason for the unused scenario, each reason must have a code associated.

@canonical Gcloud_bigquery_v2.Stored_columns_unused_reason_code *)
module Stored_columns_unused_reason_code : sig
  type t =
    | CODE_UNSPECIFIED  (** Default value. *)
    | STORED_COLUMNS_COVER_INSUFFICIENT
        (** If stored columns do not fully cover the columns. *)
    | BASE_TABLE_HAS_RLS  (** If the base table has RLS (Row Level Security). *)
    | BASE_TABLE_HAS_CLS
        (** If the base table has CLS (Column Level Security). *)
    | UNSUPPORTED_PREFILTER  (** If the provided prefilter is not supported. *)
    | INTERNAL_ERROR
        (** If an internal error is preventing stored columns from being used. *)
    | OTHER_REASON
        (** Indicates that the reason stored columns cannot be used in the query is not covered by any of the other StoredColumnsUnusedReason options. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** If the stored column was not used, explain why.

@canonical Gcloud_bigquery_v2.Stored_columns_unused_reason *)
module Stored_columns_unused_reason : sig
  type t = {
    code : Stored_columns_unused_reason_code.t option;
        (** Specifies the high-level reason for the unused scenario, each reason must have a code associated. *)
    message : string option;
        (** Specifies the detailed description for the scenario. *)
    uncovered_columns : string list option;
        (** Specifies which columns were not covered by the stored columns for the specified code up to 20 columns. This is populated when the code is STORED_COLUMNS_COVER_INSUFFICIENT and BASE_TABLE_HAS_CLS. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:Stored_columns_unused_reason_code.t ->
    ?message:string ->
    ?uncovered_columns:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Indicates the stored columns usage in the query.

@canonical Gcloud_bigquery_v2.Stored_columns_usage *)
module Stored_columns_usage : sig
  type t = {
    base_table : Table_reference.t option;  (** Specifies the base table. *)
    is_query_accelerated : bool option;
        (** Specifies whether the query was accelerated with stored columns. *)
    stored_columns_unused_reasons : Stored_columns_unused_reason.t list option;
        (** If stored columns were not used, explain why. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base_table:Table_reference.t ->
    ?is_query_accelerated:bool ->
    ?stored_columns_unused_reasons:Stored_columns_unused_reason.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

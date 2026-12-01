(** Schemas (part 8): see {!Gcloud_bigquery_v2}. *)

(**/**)

module Arrow_record_batch = Schemas_7.Arrow_record_batch
module Arrow_schema = Schemas_7.Arrow_schema
module Arrow_serialization_options = Schemas_7.Arrow_serialization_options
module Bi_engine_statistics = Schemas_7.Bi_engine_statistics
module Big_query_model_training = Schemas_7.Big_query_model_training
module Connection_property = Schemas_7.Connection_property
module Data_format_options = Schemas_7.Data_format_options
module Data_masking_statistics = Schemas_7.Data_masking_statistics
module Dataset_reference = Schemas_2.Dataset_reference
module Dml_statistics = Schemas_7.Dml_statistics
module Encryption_configuration = Schemas_3.Encryption_configuration
module Error_proto = Schemas_11.Error_proto
module Explain_query_stage = Schemas_7.Explain_query_stage
module Export_data_statistics = Schemas_7.Export_data_statistics
module External_service_cost = Schemas_7.External_service_cost
module Gen_ai_stats = Schemas_7.Gen_ai_stats
module Incremental_result_stats = Schemas_7.Incremental_result_stats
module Index_unused_reason = Schemas_7.Index_unused_reason
module Job_configuration = Schemas_7.Job_configuration
module Job_creation_reason = Schemas_7.Job_creation_reason
module Job_reference = Schemas_7.Job_reference

module Job_statistics2_reservation_usage_item =
  Schemas_7.Job_statistics2_reservation_usage_item

module Job_statistics3 = Schemas_7.Job_statistics3
module Job_statistics4 = Schemas_7.Job_statistics4
module Job_statistics5 = Schemas_7.Job_statistics5
module Job_statistics_edition = Schemas_7.Job_statistics_edition
module Load_query_statistics = Schemas_7.Load_query_statistics
module Materialized_view_statistics = Schemas_7.Materialized_view_statistics
module Metadata_cache_statistics = Schemas_7.Metadata_cache_statistics
module Ml_statistics = Schemas_7.Ml_statistics
module Object_storage_stats = Schemas_7.Object_storage_stats
module Performance_insights = Schemas_7.Performance_insights
module Property_graph_reference = Schemas_7.Property_graph_reference
module Query_info = Schemas_7.Query_info
module Query_parameter = Schemas_7.Query_parameter
module Query_timeline_sample = Schemas_7.Query_timeline_sample
module Routine_reference = Schemas_4.Routine_reference
module Row_access_policy_reference = Schemas_12.Row_access_policy_reference
module Search_indexing_stats = Schemas_7.Search_indexing_stats
module Search_statistics = Schemas_7.Search_statistics
module Secure_context = Schemas_7.Secure_context
module Spark_statistics = Schemas_7.Spark_statistics
module Stored_columns_usage = Schemas_7.Stored_columns_usage
module Table_reference = Schemas_3.Table_reference
module Table_row = Schemas_13.Table_row
module Table_schema = Schemas_14.Table_schema
module Vector_search_indexing_stats = Schemas_7.Vector_search_indexing_stats

module Vector_search_statistics_index_usage_mode =
  Schemas_7.Vector_search_statistics_index_usage_mode

(**/**)

(** Statistics for a vector search query. Populated as part of JobStatistics2.

@canonical Gcloud_bigquery_v2.Vector_search_statistics *)
module Vector_search_statistics : sig
  type t = {
    index_unused_reasons : Index_unused_reason.t list option;
        (** When [indexUsageMode] is [UNUSED] or [PARTIALLY_USED], this field explains why indexes were not used in all or part of the vector search query. If [indexUsageMode] is [FULLY_USED], this field is not populated. *)
    index_usage_mode : Vector_search_statistics_index_usage_mode.t option;
        (** Specifies the index usage mode for the query. *)
    stored_columns_usages : Stored_columns_usage.t list option;
        (** Specifies the usage of stored columns in the query when stored columns are used in the query. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?index_unused_reasons:Index_unused_reason.t list ->
    ?index_usage_mode:Vector_search_statistics_index_usage_mode.t ->
    ?stored_columns_usages:Stored_columns_usage.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for a query job.

@canonical Gcloud_bigquery_v2.Job_statistics2 *)
module Job_statistics2 : sig
  type t = {
    bi_engine_statistics : Bi_engine_statistics.t option;
        (** Output only. BI Engine specific Statistics. *)
    billing_tier : int option;
        [@ocaml.doc
          "Output only. Billing tier for the job. This is a BigQuery-specific \
           concept which is not related to the Google Cloud notion of \"free \
           tier\". The value here is a measure of the query's resource \
           consumption relative to the amount of data scanned. For on-demand \
           queries, the limit is 100, and all queries within this limit are \
           billed at the standard on-demand rates. On-demand queries that \
           exceed this limit will fail with a billingTierLimitExceeded error."]
    cache_hit : bool option;
        (** Output only. Whether the query result was fetched from the query cache. *)
    dcl_target_dataset : Dataset_reference.t option;
        (** Output only. Referenced dataset for DCL statement. *)
    dcl_target_table : Table_reference.t option;
        (** Output only. Referenced table for DCL statement. *)
    dcl_target_view : Table_reference.t option;
        (** Output only. Referenced view for DCL statement. *)
    ddl_affected_row_access_policy_count : int64 option;
        (** Output only. The number of row access policies affected by a DDL statement. Present only for DROP ALL ROW ACCESS POLICIES queries. *)
    ddl_destination_table : Table_reference.t option;
        (** Output only. The table after rename. Present only for ALTER TABLE RENAME TO query. *)
    ddl_operation_performed : string option;
        (** Output only. The DDL operation performed, possibly dependent on the pre-existence of the DDL target. *)
    ddl_target_dataset : Dataset_reference.t option;
        (** Output only. The DDL target dataset. Present only for CREATE/ALTER/DROP SCHEMA(dataset) queries. *)
    ddl_target_routine : Routine_reference.t option;
        (** Output only. \[Beta\] The DDL target routine. Present only for CREATE/DROP FUNCTION/PROCEDURE queries. *)
    ddl_target_row_access_policy : Row_access_policy_reference.t option;
        (** Output only. The DDL target row access policy. Present only for CREATE/DROP ROW ACCESS POLICY queries. *)
    ddl_target_table : Table_reference.t option;
        (** Output only. The DDL target table. Present only for CREATE/DROP TABLE/VIEW and DROP ALL ROW ACCESS POLICIES queries. *)
    dml_stats : Dml_statistics.t option;
        (** Output only. Detailed statistics for DML statements INSERT, UPDATE, DELETE, MERGE or TRUNCATE. *)
    estimated_bytes_processed : int64 option;
        (** Output only. The original estimate of bytes processed for the job. *)
    export_data_statistics : Export_data_statistics.t option;
        (** Output only. Stats for EXPORT DATA statement. *)
    external_service_costs : External_service_cost.t list option;
        (** Output only. Job cost breakdown as bigquery internal cost and external service costs. *)
    gen_ai_stats : Gen_ai_stats.t option;
        (** Output only. Statistics related to GenAI usage in the query. *)
    incremental_result_stats : Incremental_result_stats.t option;
        (** Output only. Statistics related to incremental query results, if enabled for the query. This feature is not yet available. *)
    load_query_statistics : Load_query_statistics.t option;
        (** Output only. Statistics for a LOAD query. *)
    materialized_view_statistics : Materialized_view_statistics.t option;
        (** Output only. Statistics of materialized views of a query job. *)
    metadata_cache_statistics : Metadata_cache_statistics.t option;
        (** Output only. Statistics of metadata cache usage in a query for BigLake tables. *)
    ml_statistics : Ml_statistics.t option;
        (** Output only. Statistics of a BigQuery ML training job. *)
    model_training : Big_query_model_training.t option;  (** Deprecated. *)
    model_training_current_iteration : int option;  (** Deprecated. *)
    model_training_expected_total_iteration : int64 option;  (** Deprecated. *)
    num_dml_affected_rows : int64 option;
        (** Output only. The number of rows affected by a DML statement. Present only for DML statements INSERT, UPDATE or DELETE. *)
    object_storage_stats : Object_storage_stats.t list option;
        (** Output only. Storage and caching statistics per cloud provider for queries over object storage. *)
    performance_insights : Performance_insights.t option;
        (** Output only. Performance insights. *)
    query_info : Query_info.t option;
        (** Output only. Query optimization information for a QUERY job. *)
    query_plan : Explain_query_stage.t list option;
        (** Output only. Describes execution plan for the query. *)
    referenced_logical_views : Table_reference.t list option;
        (** Output only. Referenced logical views for the job. *)
    referenced_property_graphs : Property_graph_reference.t list option;
        (** Output only. Referenced property graphs for the job. Queries that reference more than 50 property graphs will not have a complete list. *)
    referenced_routines : Routine_reference.t list option;
        (** Output only. Referenced routines for the job. *)
    referenced_tables : Table_reference.t list option;
        (** Output only. Referenced tables for the job. *)
    reservation_usage : Job_statistics2_reservation_usage_item.t list option;
        (** Output only. Job resource usage breakdown by reservation. This field reported misleading information and will no longer be populated.

{b Deprecated.} *)
    schema : Table_schema.t option;
        (** Output only. The schema of the results. Present only for successful dry run of non-legacy SQL queries. *)
    search_indexing_stats : Search_indexing_stats.t option;
        (** Output only. Search indexing specific statistics. *)
    search_statistics : Search_statistics.t option;
        (** Output only. Search query specific statistics. *)
    spark_statistics : Spark_statistics.t option;
        (** Output only. Statistics of a Spark procedure job. *)
    statement_type : string option;
        (** Output only. The type of query statement, if valid. Possible values: * [SELECT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/query-syntax#select_list} [SELECT]} statement. * [ASSERT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/debugging-statements#assert} [ASSERT]} statement. * [INSERT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/dml-syntax#insert_statement} [INSERT]} statement. * [UPDATE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/dml-syntax#update_statement} [UPDATE]} statement. * [DELETE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-manipulation-language} [DELETE]} statement. * [MERGE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-manipulation-language} [MERGE]} statement. * [TRUNCATE_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/dml-syntax#truncate_table_statement} [TRUNCATE TABLE]} statement. * [CREATE_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_table_statement} [CREATE TABLE]} statement, without [AS SELECT]. * [CREATE_TABLE_AS_SELECT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_table_statement} [CREATE TABLE AS SELECT]} statement. * [CREATE_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_view_statement} [CREATE VIEW]} statement. * [CREATE_MODEL]: {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-create#create_model_statement} [CREATE MODEL]} statement. * [CREATE_MATERIALIZED_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_materialized_view_statement} [CREATE MATERIALIZED VIEW]} statement. * [CREATE_FUNCTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_function_statement} [CREATE FUNCTION]} statement. * [CREATE_TABLE_FUNCTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_table_function_statement} [CREATE TABLE FUNCTION]} statement. * [CREATE_PROCEDURE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_procedure} [CREATE PROCEDURE]} statement. * [CREATE_ROW_ACCESS_POLICY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_row_access_policy_statement} [CREATE ROW ACCESS POLICY]} statement. * [CREATE_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_schema_statement} [CREATE SCHEMA]} statement. * [CREATE_EXTERNAL_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_external_schema_statement} [CREATE EXTERNAL SCHEMA]} statement. * [CREATE_EXTERNAL_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_external_table_statement} [CREATE EXTERNAL TABLE]} statement. * [CREATE_SNAPSHOT_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_snapshot_table_statement} [CREATE SNAPSHOT TABLE]} statement. * [CREATE_SEARCH_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_search_index_statement} [CREATE SEARCH INDEX]} statement. * [CREATE_VECTOR_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_vector_index_statement} [CREATE VECTOR INDEX]} statement. * [CREATE_CONNECTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_connection_statement} [CREATE CONNECTION]} statement. * [CREATE_DATA_POLICY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_data_policy_statement} [CREATE DATA_POLICY]} statement. * [CREATE_PROPERTY_GRAPH]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/graph-schema-statements#gql_create_graph} [CREATE PROPERTY GRAPH]} statement. * [CREATE_CAPACITY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_capacity_statement} [CREATE CAPACITY]} statement. * [CREATE_RESERVATION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_reservation_statement} [CREATE RESERVATION]} statement. * [CREATE_ASSIGNMENT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_assignment_statement} [CREATE ASSIGNMENT]} statement. * [DROP_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_table_statement} [DROP TABLE]} statement. * [DROP_EXTERNAL_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_external_table_statement} [DROP EXTERNAL TABLE]} statement. * [DROP_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_view_statement} [DROP VIEW]} statement. * [DROP_MODEL]: {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-drop-model} [DROP MODEL]} statement. * [DROP_MATERIALIZED_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_materialized_view_statement} [DROP MATERIALIZED VIEW]} statement. * [DROP_FUNCTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_function_statement} [DROP FUNCTION]} statement. * [DROP_TABLE_FUNCTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_table_function} [DROP TABLE FUNCTION]} statement. * [DROP_PROCEDURE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_procedure_statement} [DROP PROCEDURE]} statement. * [DROP_SEARCH_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_search_index} [DROP SEARCH INDEX]} statement. * [DROP_VECTOR_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_vector_index} [DROP VECTOR INDEX]} statement. * [DROP_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_schema_statement} [DROP SCHEMA]} statement. * [UNDROP_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#undrop_schema_statement} [UNDROP SCHEMA]} statement. * [DROP_SNAPSHOT_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_snapshot_table_statement} [DROP SNAPSHOT TABLE]} statement. * [DROP_ROW_ACCESS_POLICY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_row_access_policy_statement} [DROP [ALL] ROW ACCESS POLICY|POLICIES]} statement. * [DROP_CONNECTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_connection_statement} [DROP CONNECTION]} statement. * [DROP_DATA_POLICY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_data_policy} [DROP DATA_POLICY]} statement. * [DROP_PROPERTY_GRAPH]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/graph-schema-statements#gql_drop_graph} [DROP PROPERTY GRAPH]} statement. * [DROP_CAPACITY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_capacity_statement} [DROP CAPACITY]} statement. * [DROP_RESERVATION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_reservation_statement} [DROP RESERVATION]} statement. * [DROP_ASSIGNMENT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_assignment_statement} [DROP ASSIGNMENT]} statement. * [ALTER_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_table_set_options_statement} [ALTER TABLE]} statement. * [ALTER_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_view_set_options_statement} [ALTER VIEW]} statement. * [ALTER_MATERIALIZED_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_materialized_view_set_options_statement} [ALTER MATERIALIZED VIEW]} statement. * [ALTER_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_schema_set_options_statement} [ALTER SCHEMA]} statement. * [ALTER_MODEL]: {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-alter-model} [ALTER MODEL]} statement. * [ALTER_SEARCH_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_search_index_statement} [ALTER SEARCH INDEX]} statement. * [ALTER_VECTOR_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_vector_index_rebuild_statement} [ALTER VECTOR INDEX]} statement. * [ALTER_CONNECTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_connection_set_options_statement} [ALTER CONNECTION]} statement. * [ALTER_DATA_POLICY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_data_policy_statement} [ALTER DATA_POLICY]} statement. * [ALTER_PROJECT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_project_set_options_statement} [ALTER PROJECT]} statement. * [ALTER_ORGANIZATION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_organization_set_options_statement} [ALTER ORGANIZATION]} statement. * [ALTER_BI_CAPACITY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_bi_capacity_set_options_statement} [ALTER BI_CAPACITY]} statement. * [ALTER_CAPACITY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_capacity_set_options_statement} [ALTER CAPACITY]} statement. * [ALTER_RESERVATION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_reservation_set_options_statement} [ALTER RESERVATION]} statement. * [SCRIPT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/procedural-language} [SCRIPT]} statement. * [CALL]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/procedural-language#call} [CALL]} statement. * [BEGIN_TRANSACTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/procedural-language#begin_transaction} [BEGIN TRANSACTION]} statement. * [COMMIT_TRANSACTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/procedural-language#commit_transaction} [COMMIT TRANSACTION]} statement. * [ROLLBACK_TRANSACTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/procedural-language#rollback_transaction} [ROLLBACK TRANSACTION]} statement. * [EXPORT_DATA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/export-statements#export_data_statement} [EXPORT DATA]} statement. * [EXPORT_MODEL]: {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-export-model} [EXPORT MODEL]} statement. * [EXPORT_METADATA]: {{:https://cloud.google.com/bigquery/docs/biglake-iceberg-tables-in-bigquery} [EXPORT TABLE METADATA]} statement, for BigLake Iceberg tables. * [LOAD_DATA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/load-statements#load_data_statement} [LOAD DATA]} statement. * [GRANT_ON_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#grant_statement} [GRANT ... ON SCHEMA]} statement. * [GRANT_ON_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#grant_statement} [GRANT ... ON TABLE]} statement. Also used for [GRANT ... ON EXTERNAL TABLE]. * [GRANT_ON_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#grant_statement} [GRANT ... ON VIEW]} statement. * [GRANT_ON_PROJECT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#grant_statement} [GRANT ... ON PROJECT]} statement. * [REVOKE_ON_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#revoke_statement} [REVOKE ... ON SCHEMA]} statement. * [REVOKE_ON_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#revoke_statement} [REVOKE ... ON TABLE]} statement. Also used for [REVOKE ... ON EXTERNAL TABLE]. * [REVOKE_ON_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#revoke_statement} [REVOKE ... ON VIEW]} statement. * [REVOKE_ON_PROJECT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#revoke_statement} [REVOKE ... ON PROJECT]} statement. *)
    timeline : Query_timeline_sample.t list option;
        (** Output only. Describes a timeline of job execution. *)
    total_bytes_billed : int64 option;
        (** Output only. If the project is configured to use on-demand pricing, then this field contains the total bytes billed for the job. If the project is configured to use flat-rate pricing, then you are not billed for bytes and this field is informational only. *)
    total_bytes_processed : int64 option;
        (** Output only. Total bytes processed for the job. *)
    total_bytes_processed_accuracy : string option;
        (** Output only. For dry-run jobs, totalBytesProcessed is an estimate and this field specifies the accuracy of the estimate. Possible values can be: UNKNOWN: accuracy of the estimate is unknown. PRECISE: estimate is precise. LOWER_BOUND: estimate is lower bound of what the query would cost. UPPER_BOUND: estimate is upper bound of what the query would cost. *)
    total_partitions_processed : int64 option;
        (** Output only. Total number of partitions processed from all partitioned tables referenced in the job. *)
    total_services_sku_slot_ms : int64 option;
        [@ocaml.doc
          "Output only. Total slot milliseconds for the job that ran on \
           external services and billed on the services SKU. This field is \
           only populated for jobs that have external service costs, and is \
           the total of the usage for costs whose billing method is \
           [\"SERVICES_SKU\"]."]
    total_slot_ms : int64 option;
        (** Output only. Slot-milliseconds for the job. *)
    transferred_bytes : int64 option;
        (** Output only. Total bytes transferred for BigQuery Omni queries from the remote cloud back to Google Cloud. This tracks data movement over Google-managed connections (like query results). It doesn't include input data read from the external data lake (for example, S3) because that data stays within the remote cloud. *)
    undeclared_query_parameters : Query_parameter.t list option;
        (** Output only. GoogleSQL only: list of undeclared query parameters detected during a dry run validation. *)
    vector_search_indexing_stats : Vector_search_indexing_stats.t option;
        (** Output only. Vector Search indexing specific statistics. *)
    vector_search_statistics : Vector_search_statistics.t option;
        (** Output only. Vector Search query specific statistics. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bi_engine_statistics:Bi_engine_statistics.t ->
    ?billing_tier:int ->
    ?cache_hit:bool ->
    ?dcl_target_dataset:Dataset_reference.t ->
    ?dcl_target_table:Table_reference.t ->
    ?dcl_target_view:Table_reference.t ->
    ?ddl_affected_row_access_policy_count:int64 ->
    ?ddl_destination_table:Table_reference.t ->
    ?ddl_operation_performed:string ->
    ?ddl_target_dataset:Dataset_reference.t ->
    ?ddl_target_routine:Routine_reference.t ->
    ?ddl_target_row_access_policy:Row_access_policy_reference.t ->
    ?ddl_target_table:Table_reference.t ->
    ?dml_stats:Dml_statistics.t ->
    ?estimated_bytes_processed:int64 ->
    ?export_data_statistics:Export_data_statistics.t ->
    ?external_service_costs:External_service_cost.t list ->
    ?gen_ai_stats:Gen_ai_stats.t ->
    ?incremental_result_stats:Incremental_result_stats.t ->
    ?load_query_statistics:Load_query_statistics.t ->
    ?materialized_view_statistics:Materialized_view_statistics.t ->
    ?metadata_cache_statistics:Metadata_cache_statistics.t ->
    ?ml_statistics:Ml_statistics.t ->
    ?model_training:Big_query_model_training.t ->
    ?model_training_current_iteration:int ->
    ?model_training_expected_total_iteration:int64 ->
    ?num_dml_affected_rows:int64 ->
    ?object_storage_stats:Object_storage_stats.t list ->
    ?performance_insights:Performance_insights.t ->
    ?query_info:Query_info.t ->
    ?query_plan:Explain_query_stage.t list ->
    ?referenced_logical_views:Table_reference.t list ->
    ?referenced_property_graphs:Property_graph_reference.t list ->
    ?referenced_routines:Routine_reference.t list ->
    ?referenced_tables:Table_reference.t list ->
    ?reservation_usage:Job_statistics2_reservation_usage_item.t list ->
    ?schema:Table_schema.t ->
    ?search_indexing_stats:Search_indexing_stats.t ->
    ?search_statistics:Search_statistics.t ->
    ?spark_statistics:Spark_statistics.t ->
    ?statement_type:string ->
    ?timeline:Query_timeline_sample.t list ->
    ?total_bytes_billed:int64 ->
    ?total_bytes_processed:int64 ->
    ?total_bytes_processed_accuracy:string ->
    ?total_partitions_processed:int64 ->
    ?total_services_sku_slot_ms:int64 ->
    ?total_slot_ms:int64 ->
    ?transferred_bytes:int64 ->
    ?undeclared_query_parameters:Query_parameter.t list ->
    ?vector_search_indexing_stats:Vector_search_indexing_stats.t ->
    ?vector_search_statistics:Vector_search_statistics.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Job resource usage breakdown by reservation.

@canonical Gcloud_bigquery_v2.Job_statistics_reservation_usage_item *)
module Job_statistics_reservation_usage_item : sig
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

(** Statistics for row-level security.

@canonical Gcloud_bigquery_v2.Row_level_security_statistics *)
module Row_level_security_statistics : sig
  type t = {
    row_level_security_applied : bool option;
        (** Whether any accessed data was protected by row access policies. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?row_level_security_applied:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Whether this child job was a statement or expression.

@canonical Gcloud_bigquery_v2.Script_statistics_evaluation_kind *)
module Script_statistics_evaluation_kind : sig
  type t =
    | EVALUATION_KIND_UNSPECIFIED  (** Default value. *)
    | STATEMENT  (** The statement appears directly in the script. *)
    | EXPRESSION
        (** The statement evaluates an expression that appears in the script. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

module Script_stack_frame : sig
  type t = {
    end_column : int option;  (** Output only. One-based end column. *)
    end_line : int option;  (** Output only. One-based end line. *)
    procedure_id : string option;
        (** Output only. Name of the active procedure, empty if in a top-level script. *)
    start_column : int option;  (** Output only. One-based start column. *)
    start_line : int option;  (** Output only. One-based start line. *)
    text : string option;
        (** Output only. Text of the current statement/expression. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?end_column:int ->
    ?end_line:int ->
    ?procedure_id:string ->
    ?start_column:int ->
    ?start_line:int ->
    ?text:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Represents the location of the statement/expression being evaluated. Line \
   and column numbers are defined as follows: - Line and column numbers start \
   with one. That is, line 1 column 1 denotes the start of the script. - When \
   inside a stored procedure, all line/column numbers are relative to the \
   procedure body, not the script in which the procedure was defined. - \
   Start/end positions exclude leading/trailing comments and whitespace. The \
   end position always ends with a \";\", when present. - Multi-byte Unicode \
   characters are treated as just one column. - If the original script (or \
   procedure definition) contains TAB characters, a tab \"snaps\" the \
   indentation forward to the nearest multiple of 8 characters, plus 1. For \
   example, a TAB on column 1, 2, 3, 4, 5, 6 , or 8 will advance the next \
   character to column 9. A TAB on column 9, 10, 11, 12, 13, 14, 15, or 16 \
   will advance the next character to column 17.\n\n\
   @canonical Gcloud_bigquery_v2.Script_stack_frame"]

(** Job statistics specific to the child job of a script.

@canonical Gcloud_bigquery_v2.Script_statistics *)
module Script_statistics : sig
  type t = {
    evaluation_kind : Script_statistics_evaluation_kind.t option;
        (** Whether this child job was a statement or expression. *)
    stack_frames : Script_stack_frame.t list option;
        (** Stack trace showing the line/column/procedure name of each frame on the stack at the point where the current evaluation happened. The leaf frame is first, the primary script is last. Never empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?evaluation_kind:Script_statistics_evaluation_kind.t ->
    ?stack_frames:Script_stack_frame.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Preview\] Information related to sessions.

@canonical Gcloud_bigquery_v2.Session_info *)
module Session_info : sig
  type t = {
    session_id : string option;  (** Output only. The id of the session. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?session_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Alpha\] Information of a multi-statement transaction.

@canonical Gcloud_bigquery_v2.Transaction_info *)
module Transaction_info : sig
  type t = {
    transaction_id : string option;
        (** Output only. \[Alpha\] Id of the transaction. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?transaction_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Statistics for a single job execution.

@canonical Gcloud_bigquery_v2.Job_statistics *)
module Job_statistics : sig
  type t = {
    completion_ratio : float option;
        (** Output only. \[TrustedTester\] Job progress (0.0 -> 1.0) for LOAD and EXTRACT jobs. *)
    copy : Job_statistics5.t option;
        (** Output only. Statistics for a copy job. *)
    creation_time : int64 option;
        (** Output only. Creation time of this job, in milliseconds since the epoch. This field will be present on all jobs. *)
    data_masking_statistics : Data_masking_statistics.t option;
        (** Output only. Statistics for data-masking. Present only for query and extract jobs. *)
    edition : Job_statistics_edition.t option;
        (** Output only. Name of edition corresponding to the reservation for this job at the time of this update. *)
    end_time : int64 option;
        (** Output only. End time of this job, in milliseconds since the epoch. This field will be present whenever a job is in the DONE state. *)
    extract : Job_statistics4.t option;
        (** Output only. Statistics for an extract job. *)
    final_execution_duration_ms : int64 option;
        (** Output only. The duration in milliseconds of the execution of the final attempt of this job, as BigQuery may internally re-attempt to execute the job. *)
    global_query_remote_regions : string list option;
        (** Output only. The list of remote regions from which a global query accesses data. This field is populated only for parent global query jobs in the primary execution region. It is empty for child global query jobs and single-region queries. For more information, see {{:https://cloud.google.com/bigquery/docs/global-queries} Global queries}. *)
    load : Job_statistics3.t option;
        (** Output only. Statistics for a load job. *)
    num_child_jobs : int64 option;
        (** Output only. Number of child jobs executed. *)
    parent_global_query_job : Job_reference.t option;
        (** Output only. Reference to the parent global query job, if this is a child global query job. This field is populated only for child global query jobs (remote subqueries or cross-region table copy jobs) executed in remote regions on behalf of a global query. It contains the project ID, job ID, and location of the parent global query job. It is unset for parent global query jobs and single-region queries. For more information, see {{:https://cloud.google.com/bigquery/docs/global-queries} Global queries}. *)
    parent_job_id : string option;
        (** Output only. If this is a child job, specifies the job ID of the parent. *)
    query : Job_statistics2.t option;
        (** Output only. Statistics for a query job. *)
    quota_deferments : string list option;
        (** Output only. Quotas which delayed this job's start time. *)
    reservation_group_path : string list option;
        (** Output only. The reservation group path of the reservation assigned to this job. This field has a limit of 10 nested reservation groups. This is to maintain consistency between reservations info schema and jobs info schema. The first reservation group is the root reservation group and the last is the leaf or lowest level reservation group. *)
    reservation_usage : Job_statistics_reservation_usage_item.t list option;
        (** Output only. Job resource usage breakdown by reservation. This field reported misleading information and will no longer be populated.

{b Deprecated.} *)
    reservation_id : string option;
        (** Output only. Name of the primary reservation assigned to this job. Note that this could be different than reservations reported in the reservation usage field if parent reservations were used to execute this job. *)
    row_level_security_statistics : Row_level_security_statistics.t option;
        (** Output only. Statistics for row-level security. Present only for query and extract jobs. *)
    script_statistics : Script_statistics.t option;
        (** Output only. If this a child job of a script, specifies information about the context of this job within the script. *)
    session_info : Session_info.t option;
        (** Output only. Information of the session if this job is part of one. *)
    start_time : int64 option;
        (** Output only. Start time of this job, in milliseconds since the epoch. This field will be present when the job transitions from the PENDING state to either RUNNING or DONE. *)
    total_bytes_processed : int64 option;
        (** Output only. Total bytes processed for the job. *)
    total_slot_ms : int64 option;
        (** Output only. Slot-milliseconds for the job. *)
    transaction_info : Transaction_info.t option;
        (** Output only. \[Alpha\] Information of the multi-statement transaction if this job is part of one. This property is only expected on a child job or a job that is in a session. A script parent job is not part of the transaction started in the script. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?completion_ratio:float ->
    ?copy:Job_statistics5.t ->
    ?creation_time:int64 ->
    ?data_masking_statistics:Data_masking_statistics.t ->
    ?edition:Job_statistics_edition.t ->
    ?end_time:int64 ->
    ?extract:Job_statistics4.t ->
    ?final_execution_duration_ms:int64 ->
    ?global_query_remote_regions:string list ->
    ?load:Job_statistics3.t ->
    ?num_child_jobs:int64 ->
    ?parent_global_query_job:Job_reference.t ->
    ?parent_job_id:string ->
    ?query:Job_statistics2.t ->
    ?quota_deferments:string list ->
    ?reservation_group_path:string list ->
    ?reservation_usage:Job_statistics_reservation_usage_item.t list ->
    ?reservation_id:string ->
    ?row_level_security_statistics:Row_level_security_statistics.t ->
    ?script_statistics:Script_statistics.t ->
    ?session_info:Session_info.t ->
    ?start_time:int64 ->
    ?total_bytes_processed:int64 ->
    ?total_slot_ms:int64 ->
    ?transaction_info:Transaction_info.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [status] member of {!Gcloud_bigquery_v2.Job.t}.

@canonical Gcloud_bigquery_v2.Job_status *)
module Job_status : sig
  type t = {
    error_result : Error_proto.t option;
        (** Output only. Final error result of the job. If present, indicates that the job has completed and was unsuccessful. *)
    errors : Error_proto.t list option;
        (** Output only. The first errors encountered during the running of the job. The final message includes the number of errors that caused the process to stop. Errors here do not necessarily mean that the job has not completed or was unsuccessful. *)
    state : string option;
        (** Output only. Running state of the job. Valid states include 'PENDING', 'RUNNING', and 'DONE'. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error_result:Error_proto.t ->
    ?errors:Error_proto.t list ->
    ?state:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [job] member of {!Gcloud_bigquery_v2.Job_cancel_response.t}.

@canonical Gcloud_bigquery_v2.Job *)
module Job : sig
  type t = {
    configuration : Job_configuration.t option;
        (** Required. Describes the job configuration. *)
    etag : string option;  (** Output only. A hash of this resource. *)
    id : string option;  (** Output only. Opaque ID field of the job. *)
    job_creation_reason : Job_creation_reason.t option;
        (** Output only. The reason why a Job was created. *)
    job_reference : Job_reference.t option;
        (** Optional. Reference describing the unique-per-user name of the job. *)
    kind : string option;
        (** Output only. The type of the resource. Default: [bigquery#job]. *)
    principal_subject : string option;
        (** Output only. \[Full-projection-only\] String representation of identity of requesting party. Populated for both first- and third-party identities. Only present for APIs that support third-party identities. *)
    self_link : string option;
        (** Output only. A URL that can be used to access the resource again. *)
    statistics : Job_statistics.t option;
        (** Output only. Information about the job, including starting time and ending time of the job. *)
    status : Job_status.t option;
        (** Output only. The status of this job. Examine this value when polling an asynchronous job to see if the job is complete. *)
    user_email : string option;
        (** Output only. Email address of the user who ran the job. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?configuration:Job_configuration.t ->
    ?etag:string ->
    ?id:string ->
    ?job_creation_reason:Job_creation_reason.t ->
    ?job_reference:Job_reference.t ->
    ?kind:string ->
    ?principal_subject:string ->
    ?self_link:string ->
    ?statistics:Job_statistics.t ->
    ?status:Job_status.t ->
    ?user_email:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Describes format of a jobs cancellation response.

@canonical Gcloud_bigquery_v2.Job_cancel_response *)
module Job_cancel_response : sig
  type t = {
    job : Job.t option;  (** The final state of the job. *)
    kind : string option;
        (** The resource type of the response. Default: [bigquery#jobCancelResponse]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?job:Job.t -> ?kind:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** ListFormatJob is a partial projection of job information returned as part of a jobs.list response.

@canonical Gcloud_bigquery_v2.Job_list_jobs_item *)
module Job_list_jobs_item : sig
  type t = {
    configuration : Job_configuration.t option;
        (** Required. Describes the job configuration. *)
    error_result : Error_proto.t option;
        (** A result object that will be present only if the job has failed. *)
    id : string option;  (** Unique opaque ID of the job. *)
    job_reference : Job_reference.t option;  (** Unique opaque ID of the job. *)
    kind : string option;  (** The resource type. *)
    principal_subject : string option;
        (** \[Full-projection-only\] String representation of identity of requesting party. Populated for both first- and third-party identities. Only present for APIs that support third-party identities. *)
    state : string option;
        (** Running state of the job. When the state is DONE, errorResult can be checked to determine whether the job succeeded or failed. *)
    statistics : Job_statistics.t option;
        (** Output only. Information about the job, including starting time and ending time of the job. *)
    status : Job_status.t option;
        (** \[Full-projection-only\] Describes the status of this job. *)
    user_email : string option;
        (** \[Full-projection-only\] Email address of the user who ran the job. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?configuration:Job_configuration.t ->
    ?error_result:Error_proto.t ->
    ?id:string ->
    ?job_reference:Job_reference.t ->
    ?kind:string ->
    ?principal_subject:string ->
    ?state:string ->
    ?statistics:Job_statistics.t ->
    ?status:Job_status.t ->
    ?user_email:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** JobList is the response format for a jobs.list call.

@canonical Gcloud_bigquery_v2.Job_list *)
module Job_list : sig
  type t = {
    etag : string option;  (** A hash of this page of results. *)
    jobs : Job_list_jobs_item.t list option;
        (** List of jobs that were requested. *)
    kind : string option;
        (** The resource type of the response. Default: [bigquery#jobList]. *)
    next_page_token : string option;
        (** A token to request the next page of results. *)
    unreachable : string list option;
        [@ocaml.doc
          "A list of skipped locations that were unreachable. For more \
           information about BigQuery locations, see: \
           https://cloud.google.com/bigquery/docs/locations. Example: \
           \"europe-west5\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?jobs:Job_list_jobs_item.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?unreachable:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. If not set, jobs are always required. If set, the query request will follow the behavior described JobCreationMode.

@canonical Gcloud_bigquery_v2.Query_request_job_creation_mode *)
module Query_request_job_creation_mode : sig
  type t =
    | JOB_CREATION_MODE_UNSPECIFIED
        (** If unspecified JOB_CREATION_REQUIRED is the default. *)
    | JOB_CREATION_REQUIRED  (** Default. Job creation is always required. *)
    | JOB_CREATION_OPTIONAL
        (** Job creation is optional. Returning immediate results is prioritized. BigQuery will automatically determine if a Job needs to be created. The conditions under which BigQuery can decide to not create a Job are subject to change. If Job creation is required, JOB_CREATION_REQUIRED mode should be used, which is the default. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. The query results format. If the value is anything other than [STRUCT_ENCODING] or unspecified: * The schema of the results is provided in the [QueryResponse.results_schema] field. * The results of the first page are provided in the [QueryResponse.results] field. * The [QueryResponse.rows] is not populated. * The [QueryResponse.schema] for [QueryResponse.rows] is not populated since it is the schema of the [QueryResponse.rows]. {{:https://cloud.google.com/products/#product-launch-stages} Preview}

@canonical Gcloud_bigquery_v2.Query_request_query_results_format *)
module Query_request_query_results_format : sig
  type t =
    | QUERY_RESULTS_FORMAT_UNSPECIFIED
        (** If unspecified it will default to struct [QueryResponse.rows] ([STRUCT_ENCODING]) *)
    | STRUCT_ENCODING
        (** Default encoding of results as struct in [QueryResponse.rows] *)
    | ARROW
        (** Arrow is a standard open source column-based message format. See the Apache Arrow documentation for more details. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Describes the format of the jobs.query request.

@canonical Gcloud_bigquery_v2.Query_request *)
module Query_request : sig
  type t = {
    arrow_serialization_options : Arrow_serialization_options.t option;
        (** Optional. Options specific to the Apache Arrow output format. *)
    connection_properties : Connection_property.t list option;
        (** Optional. Connection properties which can modify the query behavior. *)
    continuous : bool option;
        (** \[Optional\] Specifies whether the query should be executed as a continuous query. The default value is false. *)
    create_session : bool option;
        (** Optional. If true, creates a new session using a randomly generated session_id. If false, runs query with an existing session_id passed in ConnectionProperty, otherwise runs query in non-session mode. The session location will be set to QueryRequest.location if it is present, otherwise it's set to the default location based on existing routing logic. *)
    default_dataset : Dataset_reference.t option;
        (** Optional. Specifies the default datasetId and projectId to assume for any unqualified table names in the query. If not set, all table names in the query string must be qualified in the format 'datasetId.tableId'. *)
    destination_encryption_configuration : Encryption_configuration.t option;
        (** Optional. Custom encryption configuration (e.g., Cloud KMS keys) *)
    dry_run : bool option;
        (** Optional. If set to true, BigQuery doesn't run the job. Instead, if the query is valid, BigQuery returns statistics about the job such as how many bytes would be processed. If the query is invalid, an error returns. The default value is false. *)
    format_options : Data_format_options.t option;
        (** Optional. Output format adjustments. *)
    job_creation_mode : Query_request_job_creation_mode.t option;
        (** Optional. If not set, jobs are always required. If set, the query request will follow the behavior described JobCreationMode. *)
    job_timeout_ms : int64 option;
        (** Optional. Job timeout in milliseconds. If this time limit is exceeded, BigQuery will attempt to stop a longer job, but may not always succeed in canceling it before the job completes. For example, a job that takes more than 60 seconds to complete has a better chance of being stopped than a job that takes 10 seconds to complete. This timeout applies to the query even if a job does not need to be created. *)
    kind : string option;
        (** The resource type of the request. Default: [bigquery#queryRequest]. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. The labels associated with this query. Labels can be used to organize and group query jobs. Label keys and values can be no longer than 63 characters, can only contain lowercase letters, numeric characters, underscores and dashes. International characters are allowed. Label keys must start with a letter and each label in the list must have a different key. *)
    location : string option;
        (** The geographic location where the job should run. For more information, see how to {{:https://cloud.google.com/bigquery/docs/locations#specify_locations} specify locations}. *)
    max_results : int option;
        (** Optional. The maximum number of rows of data to return per page of results. Setting this flag to a small value such as 1000 and then paging through results might improve reliability when the query result set is large. In addition to this limit, responses are also limited to 10 MB. By default, there is no maximum row count, and only the byte limit applies. *)
    max_slots : int option;
        (** Optional. A target limit on the rate of slot consumption by this query. If set to a value > 0, BigQuery will attempt to limit the rate of slot consumption by this query to keep it below the configured limit, even if the query is eligible for more slots based on fair scheduling. The unused slots will be available for other jobs and queries to use. Note: This feature is not yet generally available. *)
    maximum_bytes_billed : int64 option;
        (** Optional. Limits the bytes billed for this query. Queries with bytes billed above this limit will fail (without incurring a charge). If unspecified, the project default is used. *)
    parameter_mode : string option;
        (** GoogleSQL only. Set to POSITIONAL to use positional (?) query parameters or to NAMED to use named (\@myparam) query parameters in this query. *)
    preserve_nulls : bool option;
        (** This property is deprecated.

{b Deprecated.} *)
    query : string option;
        [@ocaml.doc
          "Required. A query string to execute, using Google Standard SQL or \
           legacy SQL syntax. Example: \"SELECT COUNT(f1) FROM \
           myProjectId.myDatasetId.myTableId\"."]
    query_parameters : Query_parameter.t list option;
        (** Query parameters for GoogleSQL queries. *)
    query_results_format : Query_request_query_results_format.t option;
        (** Optional. The query results format. If the value is anything other than [STRUCT_ENCODING] or unspecified: * The schema of the results is provided in the [QueryResponse.results_schema] field. * The results of the first page are provided in the [QueryResponse.results] field. * The [QueryResponse.rows] is not populated. * The [QueryResponse.schema] for [QueryResponse.rows] is not populated since it is the schema of the [QueryResponse.rows]. {{:https://cloud.google.com/products/#product-launch-stages} Preview} *)
    request_id : string option;
        (** Optional. A unique user provided identifier to ensure idempotent behavior for queries. Note that this is different from the job_id. It has the following properties: 1. It is case-sensitive, limited to up to 36 ASCII characters. A UUID is recommended. 2. Read only queries can ignore this token since they are nullipotent by definition. 3. For the purposes of idempotency ensured by the request_id, a request is considered duplicate of another only if they have the same request_id and are actually duplicates. When determining whether a request is a duplicate of another request, all parameters in the request that may affect the result are considered. For example, query, connection_properties, query_parameters, use_legacy_sql are parameters that affect the result and are considered when determining whether a request is a duplicate, but properties like timeout_ms don't affect the result and are thus not considered. Dry run query requests are never considered duplicate of another request. 4. When a duplicate mutating query request is detected, it returns: a. the results of the mutation if it completes successfully within the timeout. b. the running operation if it is still in progress at the end of the timeout. 5. Its lifetime is limited to 15 minutes. In other words, if two requests are sent with the same request_id, but more than 15 minutes apart, idempotency is not guaranteed. *)
    reservation : string option;
        (** Optional. The reservation that jobs.query request would use. User can specify a reservation to execute the job.query. The expected format is [projects/{project}/locations/{location}/reservations/{reservation}]. Forces the query to use on-demand billing when set to [none]. This requires the project or organization to have [reservation_override_mode] set to [ALLOW_ANY_OVERRIDE]. *)
    secure_context : Secure_context.t option;
        (** Optional. A set of key-value pairs representing the secure context. This can be used to pass sensitive or context-specific information. They can be retrieved via the SECURE_CONTEXT() function and used to modify the run-time behavior of a query. *)
    timeout_ms : int option;
        (** Optional. Optional: Specifies the maximum amount of time, in milliseconds, that the client is willing to wait for the query to complete. By default, this limit is 10 seconds (10,000 milliseconds). If the query is complete, the jobComplete field in the response is true. If the query has not yet completed, jobComplete is false. You can request a longer timeout period in the timeoutMs field. However, the call is not guaranteed to wait for the specified timeout; it typically returns after around 200 seconds (200,000 milliseconds), even if the query is not complete. If jobComplete is false, you can continue to wait for the query to complete by calling the getQueryResults method until the jobComplete field in the getQueryResults response is true. *)
    use_legacy_sql : bool option;
        (** Specifies whether to use BigQuery's legacy SQL dialect for this query. The default value is true. If set to false, the query uses BigQuery's {{:https://docs.cloud.google.com/bigquery/docs/introduction-sql} GoogleSQL}. When useLegacySql is set to false, the value of flattenResults is ignored; query will be run as if flattenResults is false. Default: [true]. *)
    use_query_cache : bool option;
        (** Optional. Whether to look for the result in the query cache. The query cache is a best-effort cache that will be flushed whenever tables in the query are modified. The default value is true. Default: [true]. *)
    write_incremental_results : bool option;
        (** Optional. This is only supported for SELECT query. If set, the query is allowed to write results incrementally to the temporary result table. This may incur a performance penalty. This option cannot be used with Legacy SQL. This feature is not yet available. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arrow_serialization_options:Arrow_serialization_options.t ->
    ?connection_properties:Connection_property.t list ->
    ?continuous:bool ->
    ?create_session:bool ->
    ?default_dataset:Dataset_reference.t ->
    ?destination_encryption_configuration:Encryption_configuration.t ->
    ?dry_run:bool ->
    ?format_options:Data_format_options.t ->
    ?job_creation_mode:Query_request_job_creation_mode.t ->
    ?job_timeout_ms:int64 ->
    ?kind:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?location:string ->
    ?max_results:int ->
    ?max_slots:int ->
    ?maximum_bytes_billed:int64 ->
    ?parameter_mode:string ->
    ?preserve_nulls:bool ->
    ?query:string ->
    ?query_parameters:Query_parameter.t list ->
    ?query_results_format:Query_request_query_results_format.t ->
    ?request_id:string ->
    ?reservation:string ->
    ?secure_context:Secure_context.t ->
    ?timeout_ms:int ->
    ?use_legacy_sql:bool ->
    ?use_query_cache:bool ->
    ?write_incremental_results:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_bigquery_v2.Query_response *)
module Query_response : sig
  type t = {
    arrow_record_batch : Arrow_record_batch.t option;
        (** Output only. Serialized row data in Arrow RecordBatch format. *)
    arrow_schema : Arrow_schema.t option;  (** Output only. Arrow schema *)
    cache_hit : bool option;
        (** Whether the query result was fetched from the query cache. *)
    creation_time : int64 option;
        (** Output only. Creation time of this query, in milliseconds since the epoch. This field will be present on all queries. *)
    dml_stats : Dml_statistics.t option;
        (** Output only. Detailed statistics for DML statements INSERT, UPDATE, DELETE, MERGE or TRUNCATE. *)
    end_time : int64 option;
        (** Output only. End time of this query, in milliseconds since the epoch. This field will be present whenever a query job is in the DONE state. *)
    errors : Error_proto.t list option;
        (** Output only. The first errors or warnings encountered during the running of the job. The final message includes the number of errors that caused the process to stop. Errors here do not necessarily mean that the job has completed or was unsuccessful. For more information about error messages, see {{:https://cloud.google.com/bigquery/docs/error-messages} Error messages}. *)
    job_complete : bool option;
        (** Whether the query has completed or not. If rows or totalRows are present, this will always be true. If this is false, totalRows will not be available. *)
    job_creation_reason : Job_creation_reason.t option;
        (** Optional. The reason why a Job was created. Only relevant when a job_reference is present in the response. If job_reference is not present it will always be unset. *)
    job_reference : Job_reference.t option;
        (** Reference to the Job that was created to run the query. This field will be present even if the original request timed out, in which case GetQueryResults can be used to read the results once the query has completed. Since this API only returns the first page of results, subsequent pages can be fetched via the same mechanism (GetQueryResults). If job_creation_mode was set to [JOB_CREATION_OPTIONAL] and the query completes without creating a job, this field will be empty. *)
    kind : string option;
        (** The resource type. Default: [bigquery#queryResponse]. *)
    location : string option;
        (** Output only. The geographic location of the query. For more information about BigQuery locations, see: https://cloud.google.com/bigquery/docs/locations *)
    num_dml_affected_rows : int64 option;
        (** Output only. The number of rows affected by a DML statement. Present only for DML statements INSERT, UPDATE or DELETE. *)
    page_row_count : int64 option;
        (** Output only. The number of rows out of [total_rows] returned in this response. {{:https://cloud.google.com/products/#product-launch-stages} Preview} *)
    page_token : string option;
        (** A token used for paging results. A non-empty token indicates that additional results are available. To see additional results, query the {{:https://cloud.google.com/bigquery/docs/reference/rest/v2/jobs/getQueryResults} [jobs.getQueryResults]} method. For more information, see {{:https://cloud.google.com/bigquery/docs/paging-results} Paging through table data}. *)
    query_id : string option;  (** Auto-generated ID for the query. *)
    rows : Table_row.t list option;
        (** An object with as many results as can be contained within the maximum permitted reply size. To get any additional rows, you can call GetQueryResults and specify the jobReference returned above. *)
    schema : Table_schema.t option;
        (** The schema of the results. Present only when the query completes successfully. *)
    session_info : Session_info.t option;
        (** Output only. Information of the session if this job is part of one. *)
    start_time : int64 option;
        (** Output only. Start time of this query, in milliseconds since the epoch. This field will be present when the query job transitions from the PENDING state to either RUNNING or DONE. *)
    statement_type : string option;
        (** Output only. The type of query statement, if valid. Possible values: * [SELECT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/query-syntax#select_list} [SELECT]} statement. * [ASSERT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/debugging-statements#assert} [ASSERT]} statement. * [INSERT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/dml-syntax#insert_statement} [INSERT]} statement. * [UPDATE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/dml-syntax#update_statement} [UPDATE]} statement. * [DELETE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-manipulation-language} [DELETE]} statement. * [MERGE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-manipulation-language} [MERGE]} statement. * [TRUNCATE_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/dml-syntax#truncate_table_statement} [TRUNCATE TABLE]} statement. * [CREATE_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_table_statement} [CREATE TABLE]} statement, without [AS SELECT]. * [CREATE_TABLE_AS_SELECT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_table_statement} [CREATE TABLE AS SELECT]} statement. * [CREATE_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_view_statement} [CREATE VIEW]} statement. * [CREATE_MODEL]: {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-create#create_model_statement} [CREATE MODEL]} statement. * [CREATE_MATERIALIZED_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_materialized_view_statement} [CREATE MATERIALIZED VIEW]} statement. * [CREATE_FUNCTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_function_statement} [CREATE FUNCTION]} statement. * [CREATE_TABLE_FUNCTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_table_function_statement} [CREATE TABLE FUNCTION]} statement. * [CREATE_PROCEDURE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_procedure} [CREATE PROCEDURE]} statement. * [CREATE_ROW_ACCESS_POLICY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_row_access_policy_statement} [CREATE ROW ACCESS POLICY]} statement. * [CREATE_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_schema_statement} [CREATE SCHEMA]} statement. * [CREATE_EXTERNAL_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_external_schema_statement} [CREATE EXTERNAL SCHEMA]} statement. * [CREATE_EXTERNAL_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_external_table_statement} [CREATE EXTERNAL TABLE]} statement. * [CREATE_SNAPSHOT_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_snapshot_table_statement} [CREATE SNAPSHOT TABLE]} statement. * [CREATE_SEARCH_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_search_index_statement} [CREATE SEARCH INDEX]} statement. * [CREATE_VECTOR_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_vector_index_statement} [CREATE VECTOR INDEX]} statement. * [CREATE_CONNECTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_connection_statement} [CREATE CONNECTION]} statement. * [CREATE_DATA_POLICY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_data_policy_statement} [CREATE DATA_POLICY]} statement. * [CREATE_PROPERTY_GRAPH]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/graph-schema-statements#gql_create_graph} [CREATE PROPERTY GRAPH]} statement. * [CREATE_CAPACITY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_capacity_statement} [CREATE CAPACITY]} statement. * [CREATE_RESERVATION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_reservation_statement} [CREATE RESERVATION]} statement. * [CREATE_ASSIGNMENT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#create_assignment_statement} [CREATE ASSIGNMENT]} statement. * [DROP_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_table_statement} [DROP TABLE]} statement. * [DROP_EXTERNAL_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_external_table_statement} [DROP EXTERNAL TABLE]} statement. * [DROP_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_view_statement} [DROP VIEW]} statement. * [DROP_MODEL]: {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-drop-model} [DROP MODEL]} statement. * [DROP_MATERIALIZED_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_materialized_view_statement} [DROP MATERIALIZED VIEW]} statement. * [DROP_FUNCTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_function_statement} [DROP FUNCTION]} statement. * [DROP_TABLE_FUNCTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_table_function} [DROP TABLE FUNCTION]} statement. * [DROP_PROCEDURE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_procedure_statement} [DROP PROCEDURE]} statement. * [DROP_SEARCH_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_search_index} [DROP SEARCH INDEX]} statement. * [DROP_VECTOR_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_vector_index} [DROP VECTOR INDEX]} statement. * [DROP_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_schema_statement} [DROP SCHEMA]} statement. * [UNDROP_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#undrop_schema_statement} [UNDROP SCHEMA]} statement. * [DROP_SNAPSHOT_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_snapshot_table_statement} [DROP SNAPSHOT TABLE]} statement. * [DROP_ROW_ACCESS_POLICY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_row_access_policy_statement} [DROP [ALL] ROW ACCESS POLICY|POLICIES]} statement. * [DROP_CONNECTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_connection_statement} [DROP CONNECTION]} statement. * [DROP_DATA_POLICY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_data_policy} [DROP DATA_POLICY]} statement. * [DROP_PROPERTY_GRAPH]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/graph-schema-statements#gql_drop_graph} [DROP PROPERTY GRAPH]} statement. * [DROP_CAPACITY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_capacity_statement} [DROP CAPACITY]} statement. * [DROP_RESERVATION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_reservation_statement} [DROP RESERVATION]} statement. * [DROP_ASSIGNMENT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#drop_assignment_statement} [DROP ASSIGNMENT]} statement. * [ALTER_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_table_set_options_statement} [ALTER TABLE]} statement. * [ALTER_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_view_set_options_statement} [ALTER VIEW]} statement. * [ALTER_MATERIALIZED_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_materialized_view_set_options_statement} [ALTER MATERIALIZED VIEW]} statement. * [ALTER_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_schema_set_options_statement} [ALTER SCHEMA]} statement. * [ALTER_MODEL]: {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-alter-model} [ALTER MODEL]} statement. * [ALTER_SEARCH_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_search_index_statement} [ALTER SEARCH INDEX]} statement. * [ALTER_VECTOR_INDEX]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_vector_index_rebuild_statement} [ALTER VECTOR INDEX]} statement. * [ALTER_CONNECTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_connection_set_options_statement} [ALTER CONNECTION]} statement. * [ALTER_DATA_POLICY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_data_policy_statement} [ALTER DATA_POLICY]} statement. * [ALTER_PROJECT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_project_set_options_statement} [ALTER PROJECT]} statement. * [ALTER_ORGANIZATION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_organization_set_options_statement} [ALTER ORGANIZATION]} statement. * [ALTER_BI_CAPACITY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_bi_capacity_set_options_statement} [ALTER BI_CAPACITY]} statement. * [ALTER_CAPACITY]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_capacity_set_options_statement} [ALTER CAPACITY]} statement. * [ALTER_RESERVATION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#alter_reservation_set_options_statement} [ALTER RESERVATION]} statement. * [SCRIPT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/procedural-language} [SCRIPT]} statement. * [CALL]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/procedural-language#call} [CALL]} statement. * [BEGIN_TRANSACTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/procedural-language#begin_transaction} [BEGIN TRANSACTION]} statement. * [COMMIT_TRANSACTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/procedural-language#commit_transaction} [COMMIT TRANSACTION]} statement. * [ROLLBACK_TRANSACTION]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/procedural-language#rollback_transaction} [ROLLBACK TRANSACTION]} statement. * [EXPORT_DATA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/export-statements#export_data_statement} [EXPORT DATA]} statement. * [EXPORT_MODEL]: {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-export-model} [EXPORT MODEL]} statement. * [EXPORT_METADATA]: {{:https://cloud.google.com/bigquery/docs/biglake-iceberg-tables-in-bigquery} [EXPORT TABLE METADATA]} statement, for BigLake Iceberg tables. * [LOAD_DATA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/load-statements#load_data_statement} [LOAD DATA]} statement. * [GRANT_ON_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#grant_statement} [GRANT ... ON SCHEMA]} statement. * [GRANT_ON_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#grant_statement} [GRANT ... ON TABLE]} statement. Also used for [GRANT ... ON EXTERNAL TABLE]. * [GRANT_ON_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#grant_statement} [GRANT ... ON VIEW]} statement. * [GRANT_ON_PROJECT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#grant_statement} [GRANT ... ON PROJECT]} statement. * [REVOKE_ON_SCHEMA]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#revoke_statement} [REVOKE ... ON SCHEMA]} statement. * [REVOKE_ON_TABLE]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#revoke_statement} [REVOKE ... ON TABLE]} statement. Also used for [REVOKE ... ON EXTERNAL TABLE]. * [REVOKE_ON_VIEW]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#revoke_statement} [REVOKE ... ON VIEW]} statement. * [REVOKE_ON_PROJECT]: {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-control-language#revoke_statement} [REVOKE ... ON PROJECT]} statement. *)
    total_bytes_billed : int64 option;
        (** Output only. If the project is configured to use on-demand pricing, then this field contains the total bytes billed for the job. If the project is configured to use flat-rate pricing, then you are not billed for bytes and this field is informational only. *)
    total_bytes_processed : int64 option;
        (** The total number of bytes processed for this query. If this query was a dry run, this is the number of bytes that would be processed if the query were run. *)
    total_rows : int64 option;
        (** The total number of rows in the complete query result set, which can be more than the number of rows in this single page of results. *)
    total_slot_ms : int64 option;
        (** Output only. Number of slot ms the user is actually billed for. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arrow_record_batch:Arrow_record_batch.t ->
    ?arrow_schema:Arrow_schema.t ->
    ?cache_hit:bool ->
    ?creation_time:int64 ->
    ?dml_stats:Dml_statistics.t ->
    ?end_time:int64 ->
    ?errors:Error_proto.t list ->
    ?job_complete:bool ->
    ?job_creation_reason:Job_creation_reason.t ->
    ?job_reference:Job_reference.t ->
    ?kind:string ->
    ?location:string ->
    ?num_dml_affected_rows:int64 ->
    ?page_row_count:int64 ->
    ?page_token:string ->
    ?query_id:string ->
    ?rows:Table_row.t list ->
    ?schema:Table_schema.t ->
    ?session_info:Session_info.t ->
    ?start_time:int64 ->
    ?statement_type:string ->
    ?total_bytes_billed:int64 ->
    ?total_bytes_processed:int64 ->
    ?total_rows:int64 ->
    ?total_slot_ms:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

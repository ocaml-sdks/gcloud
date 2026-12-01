(** Schemas (part 21): see {!Gcloud_logging_v2}. *)

(** Specifies the role of this field (direct selection, grouping, or aggregation).

@canonical Gcloud_logging_v2.Projected_field_operation *)
module Projected_field_operation : sig
  type t =
    | FIELD_OPERATION_UNSPECIFIED
        (** Invalid value. Operation must be specified. *)
    | NO_SETTING
        (** Select the field directly without grouping or aggregation. Corresponds to including the raw field (potentially with cast, regex, or alias) in the SELECT list. *)
    | GROUP_BY
        (** Group the query results by the distinct values of this field. Corresponds to including the field (potentially truncated) in the GROUP BY clause. *)
    | AGGREGATE
        (** Apply an aggregation function to this field across grouped results. Corresponds to applying a function like COUNT, SUM, AVG in the SELECT list. Requires sql_aggregation_function to be set. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines the aggregation function to apply to this field. This message is used only when operation is set to AGGREGATE.

@canonical Gcloud_logging_v2.Function_application *)
module Function_application : sig
  type t = {
    parameters : Jsont.json list option;
        (** Optional. Parameters to be applied to the aggregation. Aggregations that support or require parameters are listed above. *)
    type_ : string option;
        [@ocaml.doc
          "Required. Specifies the aggregation function. Use one of the \
           following string identifiers: \"average\": Computes the average \
           (AVG). Applies only to numeric values. \"count\": Counts the number \
           of values (COUNT). \"count-distinct\": Counts the number of \
           distinct values (COUNT DISTINCT). \"count-distinct-approx\": \
           Approximates the count of distinct values (APPROX_COUNT_DISTINCT). \
           \"max\": Finds the maximum value (MAX). Applies only to numeric \
           values. \"min\": Finds the minimum value (MIN). Applies only to \
           numeric values. \"sum\": Computes the sum (SUM). Applies only to \
           numeric values."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?parameters:Jsont.json list -> ?type_:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Required. The type of the virtual field.

@canonical Gcloud_logging_v2.Virtual_field_virtual_field_type *)
module Virtual_field_virtual_field_type : sig
  type t =
    | VIRTUAL_FIELD_TYPE_UNSPECIFIED  (** Invalid value, do not use. *)
    | COALESCE
        (** Creates a virtual field by selecting the first non-null value from the list of fields specified in underlying_field_sources, similar to a COALESCE function in SQL. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A virtual field is a field that is not physically present in the underlying data schema, but is created through specific operations within the query builder model based on other fields in the schema.

@canonical Gcloud_logging_v2.Virtual_field *)
module rec Virtual_field : sig
  type t = {
    underlying_field_sources : Field_source.t list option;
        (** The field sources that will be used to create the virtual field, based on the semantics of the virtual field type.The field sources must follow these rules, based on the virtual field type: - For VIRTUAL_FIELD_TYPE_UNSPECIFIED, this field must be empty. - For COALESCE, this field must be non-empty and include a minimum of two field sources. The underlying field sources must be actual projected fields that represent actual schema fields and that must not be transformed and aggregated in any way, except for casting. The type of all the underlying field sources must be equivalent so that picking one of them would result in the same value type. *)
    virtual_field_type : Virtual_field_virtual_field_type.t option;
        (** Required. The type of the virtual field. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?underlying_field_sources:Field_source.t list ->
    ?virtual_field_type:Virtual_field_virtual_field_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a field selected in the query, analogous to an item in a SQL SELECT clause. It specifies the source field and optionally applies transformations like aggregation, casting, regex extraction, or assigns an alias. Use ProjectedField when you need more than just the raw source field name (for which you might use FieldSource directly in QueryBuilderConfig's field_sources list if no transformations or specific operation type are needed).A ProjectedField can represent either a field present in the data schema (specified via the field property) or a virtual field that is computed from other fields (specified via the virtual_field property).

@canonical Gcloud_logging_v2.Projected_field *)
and Projected_field : sig
  type t = {
    alias : string option;
        [@ocaml.doc
          "The alias name for the field. Valid alias examples are: - single \
           word alias: TestAlias - numbers in an alias: Alias123 - multi word \
           alias should be enclosed in quotes: \"Test Alias\" Invalid alias \
           examples are: - alias containing keywords: WHERE, SELECT, FROM, \
           etc. - alias starting with a number: 1stAlias"]
    cast : string option;
        (** The cast for the field. This can any SQL cast type. Examples: - STRING - CHAR - DATE - TIMESTAMP - DATETIME - INT - FLOAT *)
    field : string option;
        (** Optional. The field name. This will be the field that is selected using the dot notation to display the drill down value. *)
    operation : Projected_field_operation.t option;
        (** Specifies the role of this field (direct selection, grouping, or aggregation). *)
    regex_extraction : string option;
        [@ocaml.doc
          "The re2 extraction for the field. This will be used to extract the \
           value from the field using REGEXP_EXTRACT. More information on re2 \
           can be found here: https://github.com/google/re2/wiki/Syntax. Meta \
           characters like +?()| will need to be escaped. Examples: - \
           \".(autoscaler.*)[\" will be converted to \
           REGEXP_EXTRACT(JSON_VALUE(field),\"request(.*(autoscaler.*)])\")in \
           SQL. - \"(test_value)[\" will be converted to \
           REGEXP_EXTRACT(JSON_VALUE(field),\"request(\\\\(test_value\\\\)])\") \
           in SQL."]
    sql_aggregation_function : Function_application.t option;
        (** The function to apply to the field. *)
    truncation_granularity : string option;
        (** The truncation granularity when grouping by a time/date field. This will be used to truncate the field to the granularity specified. This can be either a date or a time granularity found at https://cloud.google.com/bigquery/docs/reference/standard-sql/timestamp_functions#timestamp_trunc_granularity_date and https://cloud.google.com/bigquery/docs/reference/standard-sql/timestamp_functions#timestamp_trunc_granularity_time respectively. *)
    virtual_field : Virtual_field.t option;
        (** Optional. A virtual field definition, used in place of field to define a field that is computed from other fields rather than being directly present in the data schema.For example, a virtual field can be defined using COALESCE to select the first non-null value from a list of fields.If virtual_field is set, field must not be set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?alias:string ->
    ?cast:string ->
    ?field:string ->
    ?operation:Projected_field_operation.t ->
    ?regex_extraction:string ->
    ?sql_aggregation_function:Function_application.t ->
    ?truncation_granularity:string ->
    ?virtual_field:Virtual_field.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

and Field_source : sig
  type t = {
    alias_ref : string option;
        (** The alias name for a field that has already been aliased within a different ProjectedField type elsewhere in the query model. The alias must be defined in the QueryBuilderConfig's field_sources list, otherwise the model is invalid. *)
    column_type : string option;
        (** The type of the selected field. This comes from the schema. Can be one of the BigQuery data types: - STRING - INT64 - FLOAT64 - BOOL - TIMESTAMP - DATE - RECORD - JSON *)
    field : string option;
        (** The fully qualified, dot-delimited path to the selected atomic field (the leaf value). This path is used for primary selection and actions like drill-down or projection.The path components should match the exact field names or keys as they appear in the underlying data schema. For JSON fields, this means respecting the original casing (e.g., camelCase or snake_case as present in the JSON).To reference field names containing special characters (e.g., hyphens, spaces), enclose the individual path segment in backticks ([).Examples: * json_payload.labels.message * json_payload.request_id * httpRequest.status * json_payload.\\my-custom-field].value *jsonPayload.[my key with spaces].data` *)
    is_json : bool option;
        (** Whether the field is a JSON field, or has a parent that is a JSON field. This value is used to determine JSON extractions in generated SQL queries. Note that this is_json flag may be true when the column_type is not JSON if the parent is a JSON field. Ex: - A json_payload.message field might have is_json=true, since the 'json_payload' parent is of type JSON, and columnType='STRING' if the 'message' field is of type STRING. *)
    parent_path : string option;
        (** The dot-delimited path of the parent container that holds the target field.This path defines the structural hierarchy and is essential for correctly generating SQL when field keys contain special characters (e.g., dots or brackets).Example: json_payload.labels (This points to the 'labels' object). This is an empty string if the target field is at the root level. *)
    projected_field : Projected_field.t option;
        (** A projected field option for when a user wants to use a field with some additional transformations such as casting or extractions. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?alias_ref:string ->
    ?column_type:string ->
    ?field:string ->
    ?is_json:bool ->
    ?parent_path:string ->
    ?projected_field:Projected_field.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "A source that can be used to represent a \"field of data\" within various \
   parts of a structured query, such as in SELECT, WHERE, or ORDER BY clauses. \
   The term \"field of data\" is used here because it is not limited to \
   literal fields in the underlying data schema.\n\n\
   @canonical Gcloud_logging_v2.Field_source"]

(** The comparison type to use for the filter.

@canonical Gcloud_logging_v2.Filter_expression_comparator *)
module Filter_expression_comparator : sig
  type t =
    | COMPARATOR_UNSPECIFIED  (** Invalid value, do not use. *)
    | EQUALS  (** The value is equal to the inputted value. *)
    | MATCHES_REGEXP  (** The value is equal to the inputted regex value. *)
    | GREATER_THAN  (** The value is greater than the inputted value. *)
    | LESS_THAN  (** The value is less than the inputted value. *)
    | GREATER_THAN_EQUALS
        (** The value is greater than or equal to the inputted value. *)
    | LESS_THAN_EQUALS
        (** The value is less than or equal to the inputted value. *)
    | IS_NULL
        (** Requires the filter_value to be a Value type with null_value set to true. *)
    | IN  (** The value is in the inputted array value. *)
    | LIKE  (** The value is like the inputted value. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** This is a leaf of the FilterPredicate. Ex: \{ field: json_payload.message.error_code, filter_value: \{numeric_value: 400\}, comparator: EQUAL_TO\} The field will be schema field that is selected using the . annotation to display the drill down value. The value will be the user inputted text that the filter is comparing against.

@canonical Gcloud_logging_v2.Filter_expression *)
module Filter_expression : sig
  type t = {
    comparator : Filter_expression_comparator.t option;
        (** The comparison type to use for the filter. *)
    field_source : Field_source.t option;
        (** Can be one of the FieldSource types: field name, alias ref, variable ref, or a literal value. *)
    field_source_value : Field_source.t option;
        (** The field. This will be the field that is set as the Right Hand Side of the filter. *)
    is_negation : bool option;
        (** Determines if the NOT flag should be added to the comparator. *)
    literal_value : Jsont.json option;
        (** The Value will be used to hold user defined constants set as the Right Hand Side of the filter. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?comparator:Filter_expression_comparator.t ->
    ?field_source:Field_source.t ->
    ?field_source_value:Field_source.t ->
    ?is_negation:bool ->
    ?literal_value:Jsont.json ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The operator type for the filter. Currently there is no support for multiple levels of nesting, so this will be a single value with no joining of different operator types

@canonical Gcloud_logging_v2.Filter_predicate_operator_type *)
module Filter_predicate_operator_type : sig
  type t =
    | OPERATOR_TYPE_UNSPECIFIED  (** Invalid value, do not use. *)
    | AND  (** AND will be the default operator type. *)
    | OR  (** OR operator type. *)
    | LEAF  (** LEAF operator type. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A filter for a query. This equates to the WHERE clause in SQL.

@canonical Gcloud_logging_v2.Filter_predicate *)
module Filter_predicate : sig
  type t = {
    child_predicates : t list option;
        (** The children of the filter predicate. This equates to the branches of the filter predicate that could contain further nested leaves. *)
    leaf_predicate : Filter_expression.t option;
        (** The leaves of the filter predicate. This equates to the last leaves of the filter predicate associated with an operator. *)
    operator_type : Filter_predicate_operator_type.t option;
        (** The operator type for the filter. Currently there is no support for multiple levels of nesting, so this will be a single value with no joining of different operator types *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?child_predicates:t list ->
    ?leaf_predicate:Filter_expression.t ->
    ?operator_type:Filter_predicate_operator_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A field from the LogEntry that is added to the summary line (https://docs.cloud.google.com/logging/docs/view/logs-explorer-interface#preferences) for a query in the Logs Explorer.

@canonical Gcloud_logging_v2.Summary_field *)
module Summary_field : sig
  type t = {
    field : string option;
        (** Optional. The field from the LogEntry to include in the summary line, for example resource.type or jsonPayload.name. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?field:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Describes a Cloud Logging query that can be run in Logs Explorer UI or via the logging API.In addition to the query itself, additional information may be stored to capture the display configuration and other UI state used in association with analysis of query results.

@canonical Gcloud_logging_v2.Logging_query *)
module Logging_query : sig
  type t = {
    filter : string option;
        (** Required. An advanced query using the Logging Query Language (https://docs.cloud.google.com/logging/docs/view/logging-query-language). The maximum length of the filter is 20000 characters. *)
    summary_field_end : int option;
        (** Characters will be counted from the end of the string. *)
    summary_field_start : int option;
        (** Characters will be counted from the start of the string. *)
    summary_fields : Summary_field.t list option;
        (** Optional. The set of summary fields to display for this saved query. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?filter:string ->
    ?summary_field_end:int ->
    ?summary_field_start:int ->
    ?summary_fields:Summary_field.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The sort order to use for the query.

@canonical Gcloud_logging_v2.Sort_order_parameter_sort_order_direction *)
module Sort_order_parameter_sort_order_direction : sig
  type t =
    | SORT_ORDER_UNSPECIFIED  (** Invalid value, do not use. *)
    | SORT_ORDER_NONE
        (** No sorting will be applied. This is used to determine if the query is in pass thru mode. To correctly chart a query in pass thru mode, NONE will need to be sent *)
    | SORT_ORDER_ASCENDING  (** The lowest-valued entries will be selected. *)
    | SORT_ORDER_DESCENDING  (** The highest-valued entries will be selected. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A sort order for a query based on a column.

@canonical Gcloud_logging_v2.Sort_order_parameter *)
module Sort_order_parameter : sig
  type t = {
    field_source : Field_source.t option;
        (** The field to sort on. Can be one of the FieldSource types: field name, alias ref, variable ref, or a literal value. *)
    sort_order_direction : Sort_order_parameter_sort_order_direction.t option;
        (** The sort order to use for the query. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?field_source:Field_source.t ->
    ?sort_order_direction:Sort_order_parameter_sort_order_direction.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Defines a structured query configuration that can be used instead of writing raw SQL. This configuration represents the components of a SQL query (FROM, SELECT, WHERE, ORDER BY, LIMIT) and is typically converted into an executable query (e.g., BigQuery SQL) by the backend service to retrieve data for analysis or visualization.

@canonical Gcloud_logging_v2.Query_builder_config *)
module Query_builder_config : sig
  type t = {
    field_sources : Field_source.t list option;
        (** Defines the items to include in the query result, analogous to a SQL SELECT clause. *)
    filter : Filter_predicate.t option;
        (** The filter to use for the query. This equates to the WHERE clause in SQL. *)
    limit : int64 option;
        (** The limit to use for the query. This equates to the LIMIT clause in SQL. A limit of 0 will be treated as not enabled. *)
    order_bys : Sort_order_parameter.t list option;
        (** The sort orders to use for the query. This equates to the ORDER BY clause in SQL. *)
    resource_names : string list option;
        [@ocaml.doc
          "Required. The view/resource to query. For now only a single \
           view/resource will be sent, but there are plans to allow multiple \
           views in the future. Marking as repeated for that purpose. Example: \
           - \"projects/123/locations/global/buckets/456/views/_Default\" - \
           \"projects/123/locations/global/metricBuckets/456/views/_Default\""]
    search_term : string option;
        (** The plain text search to use for the query. There is no support for multiple search terms. This uses the SEARCH functionality in BigQuery. For example, a search_term = 'ERROR' would result in the following SQL:SELECT * FROM resource WHERE SEARCH(resource, 'ERROR') LIMIT 100 *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?field_sources:Field_source.t list ->
    ?filter:Filter_predicate.t ->
    ?limit:int64 ->
    ?order_bys:Sort_order_parameter.t list ->
    ?resource_names:string list ->
    ?search_term:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Describes a query that can be run in Log Analytics.

@canonical Gcloud_logging_v2.Ops_analytics_query *)
module Ops_analytics_query : sig
  type t = {
    query_builder : Query_builder_config.t option;
        (** Optional. A query builder configuration used in Log Analytics.If both query_builder and sql_query_text fields are set, then the sql_query_text will be used, if its non-empty. At least one of the two fields must be set. *)
    sql_query_text : string option;
        (** Optional. A Log Analytics SQL query in text format.If both sql_query_text and query_builder fields are set, then the sql_query_text will be used, if its non-empty. At least one of the two fields must be set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?query_builder:Query_builder_config.t -> ?sql_query_text:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

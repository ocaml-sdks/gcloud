(** Schemas (part 6): see {!Gcloud_logging_v2}. *)

(**/**)

module Log_exclusion = Schemas_1.Log_exclusion

(**/**)

(** Options that change functionality of a sink exporting data to BigQuery.

@canonical Gcloud_logging_v2.Big_query_options *)
module Big_query_options : sig
  type t = {
    use_partitioned_tables : bool option;
        (** Optional. Whether to use BigQuery's partition tables (https://docs.cloud.google.com/bigquery/docs/partitioned-tables). By default, Cloud Logging creates dated tables based on the log entries' timestamps, e.g. syslog_20170523. With partitioned tables the date suffix is no longer present and special query syntax (https://docs.cloud.google.com/bigquery/docs/querying-partitioned-tables) has to be used instead. In both cases, tables are sharded based on UTC timezone. *)
    uses_timestamp_column_partitioning : bool option;
        (** Output only. True if new timestamp column based partitioning is in use, false if legacy ingress-time partitioning is in use.All new sinks will have this field set true and will use timestamp column based partitioning. If use_partitioned_tables is false, this value has no meaning and will be false. Legacy sinks using partitioned tables will have this field set to false. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?use_partitioned_tables:bool ->
    ?uses_timestamp_column_partitioning:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Deprecated. This field is unused.

@canonical Gcloud_logging_v2.Log_sink_output_version_format *)
module Log_sink_output_version_format : sig
  type t =
    | VERSION_FORMAT_UNSPECIFIED
        (** An unspecified format version that will default to V2. *)
    | V2  (** LogEntry version 2 format. *)
    | V1  (** LogEntry version 1 format. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Describes a sink used to export log entries to one of the following destinations: a Cloud Logging log bucket, a Cloud Storage bucket, a BigQuery dataset, a Pub/Sub topic, a Cloud project.A logs filter controls which log entries are exported. The sink must be created within a project, organization, billing account, or folder.

@canonical Gcloud_logging_v2.Log_sink *)
module Log_sink : sig
  type t = {
    bigquery_options : Big_query_options.t option;
        (** Optional. Options that affect sinks exporting data to BigQuery. *)
    create_time : string option;
        (** Output only. The creation timestamp of the sink.This field may not be present for older sinks. *)
    description : string option;
        (** Optional. A description of this sink.The maximum length of the description is 8000 characters. *)
    destination : string option;
        [@ocaml.doc
          "Required. The export destination: \
           \"storage.googleapis.com/\\[GCS_BUCKET\\]\" \
           \"bigquery.googleapis.com/projects/\\[PROJECT_ID\\]/datasets/\\[DATASET\\]\" \
           \"pubsub.googleapis.com/projects/\\[PROJECT_ID\\]/topics/\\[TOPIC_ID\\]\" \
           \"logging.googleapis.com/projects/\\[PROJECT_ID\\]\" \
           \"logging.googleapis.com/projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]\" \
           The sink's writer_identity, set when the sink is created, must have \
           permission to write to the destination or else the log entries are \
           not exported. For more information, see Route logs to supported \
           destinations \
           (https://docs.cloud.google.com/logging/docs/export/configure_export_v2)."]
    disabled : bool option;
        (** Optional. If set to true, then this sink is disabled and it does not export any log entries. *)
    exclusions : Log_exclusion.t list option;
        (** Optional. Log entries that match any of these exclusion filters will not be exported.If a log entry is matched by both filter and one of exclusions it will not be exported. *)
    filter : string option;
        [@ocaml.doc
          "Optional. An advanced logs filter \
           (https://docs.cloud.google.com/logging/docs/view/building-queries#queries-by-expression). \
           The only exported log entries are those that are in the resource \
           owning the sink and that match the filter.For \
           example:logName=\"projects/\\[PROJECT_ID\\]/logs/\\[LOG_ID\\]\" AND \
           severity>=ERROR"]
    include_children : bool option;
        [@ocaml.doc
          "Optional. This field applies only to sinks owned by organizations \
           and folders. If the field is false, the default, only the logs \
           owned by the sink's parent resource are available for export. If \
           the field is true, then log entries from all the projects, folders, \
           and billing accounts contained in the sink's parent resource are \
           also available for export. Whether a particular log entry from the \
           children is exported depends on the sink's filter expression.For \
           example, if this field is true, then the filter \
           resource.type=gce_instance would export all Compute Engine VM \
           instance log entries from all projects in the sink's parent.To only \
           export entries from certain child projects, filter on the project \
           part of the log name:logName:(\"projects/test-project1/\" OR \
           \"projects/test-project2/\") AND resource.type=gce_instance"]
    intercept_children : bool option;
        [@ocaml.doc
          "Optional. This field applies only to sinks owned by organizations \
           and folders.When the value of 'intercept_children' is true, the \
           following restrictions apply: The sink must have the \
           include_children flag set to true. The sink destination must be a \
           Cloud project.Also, the following behaviors apply: Any logs matched \
           by the sink won't be included by non-_Required sinks owned by child \
           resources. The sink appears in the results of a ListSinks call from \
           a child resource if the value of the filter field in its request is \
           either 'in_scope(\"ALL\")' or 'in_scope(\"ANCESTOR\")'."]
    name : string option;
        [@ocaml.doc
          "Optional. The client-assigned sink identifier, unique within the \
           project.For example: \"my-syslog-errors-to-pubsub\".Sink \
           identifiers are limited to 100 characters and can include only the \
           following characters: upper and lower-case alphanumeric characters, \
           underscores, hyphens, periods.First character has to be \
           alphanumeric."]
    output_version_format : Log_sink_output_version_format.t option;
        (** Deprecated. This field is unused.

{b Deprecated.} *)
    resource_name : string option;
        [@ocaml.doc
          "Output only. The resource name of the sink. \
           \"projects/\\[PROJECT_ID\\]/sinks/\\[SINK_NAME\\] \
           \"organizations/\\[ORGANIZATION_ID\\]/sinks/\\[SINK_NAME\\] \
           \"billingAccounts/\\[BILLING_ACCOUNT_ID\\]/sinks/\\[SINK_NAME\\] \
           \"folders/\\[FOLDER_ID\\]/sinks/\\[SINK_NAME\\] For example: \
           projects/my_project/sinks/SINK_NAME"]
    update_time : string option;
        (** Output only. The last update timestamp of the sink.This field may not be present for older sinks. *)
    writer_identity : string option;
        (** Output only. An IAM identity—a service account or group—under which Cloud Logging writes the exported log entries to the sink's destination. This field is either set by specifying custom_writer_identity or set automatically by sinks.create and sinks.update based on the value of unique_writer_identity in those methods.Until you grant this identity write-access to the destination, log entry exports from this sink will fail. For more information, see Manage access to projects, folders, and organizations (https://docs.cloud.google.com/iam/docs/granting-roles-to-service-accounts#granting_access_to_a_service_account_for_a_resource). Consult the destination service's documentation to determine the appropriate IAM roles to assign to the identity.Sinks that have a destination that is a log bucket in the same project as the sink cannot have a writer_identity and no additional permissions are required. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bigquery_options:Big_query_options.t ->
    ?create_time:string ->
    ?description:string ->
    ?destination:string ->
    ?disabled:bool ->
    ?exclusions:Log_exclusion.t list ->
    ?filter:string ->
    ?include_children:bool ->
    ?intercept_children:bool ->
    ?name:string ->
    ?output_version_format:Log_sink_output_version_format.t ->
    ?resource_name:string ->
    ?update_time:string ->
    ?writer_identity:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Result returned from ListSinks.

@canonical Gcloud_logging_v2.List_sinks_response *)
module List_sinks_response : sig
  type t = {
    next_page_token : string option;
        (** If there might be more results than appear in this response, then nextPageToken is included. To get the next set of results, call the same method again using the value of nextPageToken as pageToken. *)
    sinks : Log_sink.t list option;  (** A list of sinks. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?sinks:Log_sink.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

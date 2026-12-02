(** Schemas (part 7): see {!Gcloud_logging_v2}. *)

(** Resource identifiers associated with an AppHub application AppHub resources are of the form projects//locations//applications/ projects//locations//applications//services/ projects//locations//applications//workloads/ These resources can be reconstructed from the components below.

@canonical Gcloud_logging_v2.App_hub_application *)
module App_hub_application : sig
  type t = {
    container : string option;
        [@ocaml.doc
          "Resource container that owns the application. Example: \
           \"projects/management_project\""]
    id : string option; [@ocaml.doc "Application Id. Example: \"my-app\""]
    location : string option;
        [@ocaml.doc
          "Location associated with the Application. Example: \"us-east1\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?container:string -> ?id:string -> ?location:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Metadata associated with an App Hub service.

@canonical Gcloud_logging_v2.App_hub_service *)
module App_hub_service : sig
  type t = {
    criticality_type : string option;
        [@ocaml.doc "Service criticality type Example: \"CRITICAL\""]
    environment_type : string option;
        [@ocaml.doc "Service environment type Example: \"DEV\""]
    id : string option; [@ocaml.doc "Service Id. Example: \"my-service\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?criticality_type:string ->
    ?environment_type:string ->
    ?id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Metadata associated with an App Hub workload.

@canonical Gcloud_logging_v2.App_hub_workload *)
module App_hub_workload : sig
  type t = {
    criticality_type : string option;
        [@ocaml.doc "Workload criticality type Example: \"CRITICAL\""]
    environment_type : string option;
        [@ocaml.doc "Workload environment type Example: \"DEV\""]
    id : string option; [@ocaml.doc "Workload Id. Example: \"my-workload\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?criticality_type:string ->
    ?environment_type:string ->
    ?id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Metadata associated with App Hub.

@canonical Gcloud_logging_v2.App_hub *)
module App_hub : sig
  type t = {
    application : App_hub_application.t option;
        (** Metadata associated with the application. *)
    service : App_hub_service.t option;
        (** Metadata associated with the service. *)
    workload : App_hub_workload.t option;
        (** Metadata associated with the workload. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?application:App_hub_application.t ->
    ?service:App_hub_service.t ->
    ?workload:App_hub_workload.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The parameters to CopyLogEntries.

@canonical Gcloud_logging_v2.Copy_log_entries_request *)
module Copy_log_entries_request : sig
  type t = {
    destination : string option;
        [@ocaml.doc
          "Required. Destination to which to copy log entries. For example: \
           \"storage.googleapis.com/GCS_BUCKET\""]
    filter : string option;
        (** Optional. A filter specifying which log entries to copy. The filter must be no more than 20k characters. An empty filter matches all log entries. *)
    name : string option;
        [@ocaml.doc
          "Required. Log bucket from which to copy log entries.For \
           example:\"projects/my-project/locations/global/buckets/my-source-bucket\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?destination:string -> ?filter:string -> ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response type for CopyLogEntries long running operations.

@canonical Gcloud_logging_v2.Copy_log_entries_response *)
module Copy_log_entries_response : sig
  type t = {
    log_entries_copied_count : int64 option;
        (** Number of log entries copied. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?log_entries_copied_count:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A common proto for logging HTTP requests. Only contains semantics defined by the HTTP specification. Product-specific logging information MUST be defined in a separate message.

@canonical Gcloud_logging_v2.Http_request *)
module Http_request : sig
  type t = {
    cache_fill_bytes : int64 option;
        (** The number of HTTP response bytes inserted into cache. Set only when a cache fill was attempted. *)
    cache_hit : bool option;
        (** Whether or not an entity was served from cache (with or without validation). *)
    cache_lookup : bool option;
        (** Whether or not a cache lookup was attempted. *)
    cache_validated_with_origin_server : bool option;
        (** Whether or not the response was validated with the origin server before being served from cache. This field is only meaningful if cache_hit is True. *)
    latency : string option;
        (** The request processing latency on the server, from the time the request was received until the response was sent. For WebSocket connections, this field refers to the entire time duration of the connection. *)
    protocol : string option;
        [@ocaml.doc
          "Protocol used for the request. Examples: \"HTTP/1.1\", \"HTTP/2\""]
    referer : string option;
        (** The referer URL of the request, as defined in HTTP/1.1 Header Field Definitions (https://datatracker.ietf.org/doc/html/rfc2616#section-14.36). *)
    remote_ip : string option;
        [@ocaml.doc
          "The IP address (IPv4 or IPv6) of the client that issued the HTTP \
           request. This field can include port information. Examples: \
           \"192.168.1.1\", \"10.0.0.1:80\", \"FE80::0202:B3FF:FE1E:8329\"."]
    request_method : string option;
        [@ocaml.doc
          "The request method. Examples: \"GET\", \"HEAD\", \"PUT\", \"POST\"."]
    request_size : int64 option;
        (** The size of the HTTP request message in bytes, including the request headers and the request body. *)
    request_url : string option;
        [@ocaml.doc
          "The scheme (http, https), the host name, the path and the query \
           portion of the URL that was requested. Example: \
           \"http://example.com/some/info?color=red\"."]
    response_size : int64 option;
        (** The size of the HTTP response message sent back to the client, in bytes, including the response headers and the response body. *)
    server_ip : string option;
        [@ocaml.doc
          "The IP address (IPv4 or IPv6) of the origin server that the request \
           was sent to. This field can include port information. Examples: \
           \"192.168.1.1\", \"10.0.0.1:80\", \"FE80::0202:B3FF:FE1E:8329\"."]
    status : int option;
        (** The response code indicating the status of response. Examples: 200, 404. *)
    user_agent : string option;
        [@ocaml.doc
          "The user agent sent by the client. Example: \"Mozilla/4.0 \
           (compatible; MSIE 6.0; Windows 98; Q312461; .NET CLR 1.0.3705)\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cache_fill_bytes:int64 ->
    ?cache_hit:bool ->
    ?cache_lookup:bool ->
    ?cache_validated_with_origin_server:bool ->
    ?latency:string ->
    ?protocol:string ->
    ?referer:string ->
    ?remote_ip:string ->
    ?request_method:string ->
    ?request_size:int64 ->
    ?request_url:string ->
    ?response_size:int64 ->
    ?server_ip:string ->
    ?status:int ->
    ?user_agent:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The parameters to ListLogEntries.

@canonical Gcloud_logging_v2.List_log_entries_request *)
module List_log_entries_request : sig
  type t = {
    filter : string option;
        (** Optional. A filter that chooses which log entries to return. For more information, see Logging query language (https://docs.cloud.google.com/logging/docs/view/logging-query-language).Only log entries that match the filter are returned. An empty filter matches all log entries in the resources listed in resource_names. Referencing a parent resource that is not listed in resource_names will cause the filter to return no results. The maximum length of a filter is 20,000 characters.To make queries faster, you can make the filter more selective by using restrictions on indexed fields (https://docs.cloud.google.com/logging/docs/view/logging-query-language#indexed-fields) as well as limit the time range of the query by adding range restrictions on the timestamp field. *)
    order_by : string option;
        [@ocaml.doc
          "Optional. How the results should be sorted. Presently, the only \
           permitted values are \"timestamp asc\" (default) and \"timestamp \
           desc\". The first option returns entries in order of increasing \
           values of LogEntry.timestamp (oldest first), and the second option \
           returns entries in order of decreasing timestamps (newest first). \
           Entries with equal timestamps are returned in order of their \
           insert_id values.We recommend setting the order_by field to \
           \"timestamp desc\" when listing recently ingested log entries. If \
           not set, the default value of \"timestamp asc\" may take a long \
           time to fetch matching logs that are only recently ingested."]
    page_size : int option;
        (** Optional. The maximum number of results to return from this request. Default is 50. If the value is negative, the request is rejected.The presence of next_page_token in the response indicates that more results might be available. *)
    page_token : string option;
        (** Optional. If present, then retrieve the next batch of results from the preceding call to this method. page_token must be the value of next_page_token from the previous response. The values of other method parameters should be identical to those in the previous call. *)
    project_ids : string list option;
        [@ocaml.doc
          "Optional. Deprecated. Use resource_names instead. One or more \
           project identifiers or project numbers from which to retrieve log \
           entries. Example: \"my-project-1A\".\n\n\
           {b Deprecated.}"]
    resource_names : string list option;
        (** Required. Names of one or more parent resources from which to retrieve log entries. Resources may either be resource containers or specific LogViews. For the case of resource containers, all logs ingested into that container will be returned regardless of which LogBuckets they are actually stored in - i.e. these queries may fan out to multiple regions. In the event of region unavailability, specify a specific set of LogViews that do not include the unavailable region. projects/\[PROJECT_ID\] organizations/\[ORGANIZATION_ID\] billingAccounts/\[BILLING_ACCOUNT_ID\] folders/\[FOLDER_ID\] projects/\[PROJECT_ID\]/locations/\[LOCATION_ID\]/buckets/\[BUCKET_ID\]/views/\[VIEW_ID\] organizations/\[ORGANIZATION_ID\]/locations/\[LOCATION_ID\]/buckets/\[BUCKET_ID\]/views/\[VIEW_ID\] billingAccounts/\[BILLING_ACCOUNT_ID\]/locations/\[LOCATION_ID\]/buckets/\[BUCKET_ID\]/views/\[VIEW_ID\] folders/\[FOLDER_ID\]/locations/\[LOCATION_ID\]/buckets/\[BUCKET_ID\]/views/\[VIEW_ID\]Projects listed in the project_ids field are added to this list. A maximum of 100 resources may be specified in a single request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?filter:string ->
    ?order_by:string ->
    ?page_size:int ->
    ?page_token:string ->
    ?project_ids:string list ->
    ?resource_names:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains metadata that associates the LogEntry to Error Reporting error groups.

@canonical Gcloud_logging_v2.Log_error_group *)
module Log_error_group : sig
  type t = {
    id : string option;
        [@ocaml.doc
          "The id is a unique identifier for a particular error group; it is \
           the last part of the error group resource name: \
           /project/\\[PROJECT_ID\\]/errors/\\[ERROR_GROUP_ID\\]. Example: \
           COShysOX0r_51QE.This field can be used to search for log entries \
           belonging to a specific error group in Logs Explorer (e.g., \
           error_groups.id = \"ID\") or Observability Analytics.The id is \
           derived from key parts of the error-log content and is treated as \
           Service Data. For information about how Service Data is handled, \
           see Google Cloud Privacy Notice \
           (https://cloud.google.com/terms/cloud-privacy-notice)."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Auxiliary metadata for a MonitoredResource object. MonitoredResource objects contain the minimum set of information to uniquely identify a monitored resource instance. There is some other useful auxiliary metadata. Monitoring and Logging use an ingestion pipeline to extract metadata for cloud resources of all types, and store the metadata in this message.

@canonical Gcloud_logging_v2.Monitored_resource_metadata *)
module Monitored_resource_metadata : sig
  type t = {
    system_labels : Jsont.json Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Output only. Values for predefined system metadata labels. System \
           labels are a kind of metadata extracted by Google, including \
           \"machine_image\", \"vpc\", \"subnet_id\", \"security_group\", \
           \"name\", etc. System label values can be only strings, Boolean \
           values, or a list of strings. For example: \\{ \"name\": \
           \"my-test-instance\", \"security_group\": \\[\"a\", \"b\", \
           \"c\"\\], \"spot_instance\": false \\}"]
    user_labels : string Gcloud_runtime.String_map.t option;
        (** Output only. A map of user-defined metadata labels. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?system_labels:Jsont.json Gcloud_runtime.String_map.t ->
    ?user_labels:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Additional information about a potentially long-running operation with which a log entry is associated.

@canonical Gcloud_logging_v2.Log_entry_operation *)
module Log_entry_operation : sig
  type t = {
    first : bool option;
        (** Optional. Set this to True if this is the first log entry in the operation. *)
    id : string option;
        (** Optional. An arbitrary operation identifier. Log entries with the same identifier are assumed to be part of the same operation. *)
    last : bool option;
        (** Optional. Set this to True if this is the last log entry in the operation. *)
    producer : string option;
        [@ocaml.doc
          "Optional. An arbitrary producer identifier. The combination of id \
           and producer must be globally unique. Examples for producer: \
           \"MyDivision.MyBigCompany.com\", \
           \"github.com/MyProject/MyApplication\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?first:bool -> ?id:string -> ?last:bool -> ?producer:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

module Monitored_resource : sig
  type t = {
    labels : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Required. Values for all of the labels listed in the associated \
           monitored resource descriptor. For example, Compute Engine VM \
           instances use the labels \"project_id\", \"instance_id\", and \
           \"zone\"."]
    type_ : string option;
        (** Required. The monitored resource type. This field must match the type field of a MonitoredResourceDescriptor object. For example, the type of a Compute Engine VM instance is gce_instance. Some descriptors include the service name in the type; for example, the type of a Datastream stream is datastream.googleapis.com/Stream. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?labels:string Gcloud_runtime.String_map.t -> ?type_:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "An object representing a resource that can be used for monitoring, logging, \
   billing, or other purposes. Examples include virtual machine instances, \
   databases, and storage devices such as disks. The type field identifies a \
   MonitoredResourceDescriptor object that describes the resource's schema. \
   Information in the labels field identifies the actual resource and its \
   attributes according to the schema. For example, a particular Compute \
   Engine VM instance could be represented by the following object, because \
   the MonitoredResourceDescriptor for \"gce_instance\" has labels \
   \"project_id\", \"instance_id\" and \"zone\": \\{ \"type\": \
   \"gce_instance\", \"labels\": \\{ \"project_id\": \"my-project\", \
   \"instance_id\": \"12345678901234\", \"zone\": \"us-central1-a\" \\}\\}\n\n\
   @canonical Gcloud_logging_v2.Monitored_resource"]

(** Optional. The severity of the log entry. The default value is LogSeverity.DEFAULT.

@canonical Gcloud_logging_v2.Log_entry_severity *)
module Log_entry_severity : sig
  type t =
    | DEFAULT  (** (0) The log entry has no assigned severity level. *)
    | DEBUG  (** (100) Debug or trace information. *)
    | INFO
        (** (200) Routine information, such as ongoing status or performance. *)
    | NOTICE
        (** (300) Normal but significant events, such as start up, shut down, or a configuration change. *)
    | WARNING  (** (400) Warning events might cause problems. *)
    | ERROR  (** (500) Error events are likely to cause problems. *)
    | CRITICAL
        (** (600) Critical events cause more severe problems or outages. *)
    | ALERT  (** (700) A person must take an action immediately. *)
    | EMERGENCY  (** (800) One or more systems are unusable. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Additional information about the source code location that produced the log entry.

@canonical Gcloud_logging_v2.Log_entry_source_location *)
module Log_entry_source_location : sig
  type t = {
    file : string option;
        (** Optional. Source file name. Depending on the runtime environment, this might be a simple name or a fully-qualified name. *)
    function_ : string option;
        (** Optional. Human-readable name of the function or method being invoked, with optional context such as the class or package name. This information may be used in contexts such as the logs viewer, where a file and line number are less meaningful. The format can vary by language. For example: qual.if.ied.Class.method (Java), dir/package.func (Go), function (Python). *)
    line : int64 option;
        (** Optional. Line within the source file. 1-based; 0 indicates no line number available. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?file:string -> ?function_:string -> ?line:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Additional information used to correlate multiple log entries. Used when a single LogEntry would exceed the Google Cloud Logging size limit and is split across multiple log entries.

@canonical Gcloud_logging_v2.Log_split *)
module Log_split : sig
  type t = {
    index : int option;
        (** The index of this LogEntry in the sequence of split log entries. Log entries are given |index| values 0, 1, ..., n-1 for a sequence of n log entries. *)
    total_splits : int option;
        (** The total number of log entries that the original LogEntry was split into. *)
    uid : string option;
        (** A globally unique identifier for all log entries in a sequence of split log entries. All log entries with the same |LogSplit.uid| are assumed to be part of the same sequence of split log entries. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?index:int -> ?total_splits:int -> ?uid:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An individual entry in a log.

@canonical Gcloud_logging_v2.Log_entry *)
module Log_entry : sig
  type t = {
    apphub : App_hub.t option;
        (** Output only. AppHub application metadata associated with this LogEntry. May be empty if there is no associated AppHub application or multiple associated applications (such as for VPC flow logs) *)
    apphub_destination : App_hub.t option;
        [@ocaml.doc
          "Output only. AppHub application metadata associated with the \
           destination application. This is only populated if the log \
           represented \"edge\"-like data (such as for VPC flow logs) with a \
           destination."]
    apphub_source : App_hub.t option;
        [@ocaml.doc
          "Output only. AppHub application metadata associated with the source \
           application. This is only populated if the log represented \
           \"edge\"-like data (such as for VPC flow logs) with a source."]
    error_groups : Log_error_group.t list option;
        (** Output only. The Error Reporting (https://cloud.google.com/error-reporting) error groups associated with this LogEntry. Error Reporting sets the values for this field during error group creation.This field is populated only when log entries are stored in Cloud Logging storage (Logs Explorer and Observability Analytics). It is not available for use in log sink filters, log-based metrics, or log-based alerts, and it is excluded from log exports (Cloud Storage, BigQuery, and Pub/Sub).For more information, see View error details( https://cloud.google.com/error-reporting/docs/viewing-errors#view_error_details) *)
    http_request : Http_request.t option;
        (** Optional. Information about the HTTP request associated with this log entry, if applicable. *)
    insert_id : string option;
        (** Optional. A unique identifier for the log entry. If you provide a value, then Logging considers other log entries in the same project, with the same timestamp, and with the same insert_id to be duplicates which are removed in a single query result. However, there are no guarantees of de-duplication in the export of logs.If the insert_id is omitted when writing a log entry, the Logging API assigns its own unique identifier in this field.In queries, the insert_id is also used to order log entries that have the same log_name and timestamp values. *)
    json_payload : Jsont.json Gcloud_runtime.String_map.t option;
        (** The log entry payload, represented as a structure that is expressed as a JSON object. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. A map of key, value pairs that provides additional information about the log entry. The labels can be user-defined or system-defined.User-defined labels are arbitrary key, value pairs that you can use to classify logs.System-defined labels are defined by cloud services for platform logs. They have two components - a service namespace component and the attribute name. For example: compute.googleapis.com/resource_name.Cloud Logging truncates label keys that exceed 512 B and label values that exceed 64 KB upon their associated log entry being written. The truncation is indicated by an ellipsis at the end of the character string. *)
    log_name : string option;
        [@ocaml.doc
          "Required. The resource name of the log to which this log entry \
           belongs: \"projects/\\[PROJECT_ID\\]/logs/\\[LOG_ID\\]\" \
           \"organizations/\\[ORGANIZATION_ID\\]/logs/\\[LOG_ID\\]\" \
           \"billingAccounts/\\[BILLING_ACCOUNT_ID\\]/logs/\\[LOG_ID\\]\" \
           \"folders/\\[FOLDER_ID\\]/logs/\\[LOG_ID\\]\" A project number may \
           be used in place of PROJECT_ID. The project number is translated to \
           its corresponding PROJECT_ID internally and the log_name field will \
           contain PROJECT_ID in queries and exports.\\[LOG_ID\\] must be \
           URL-encoded within log_name. Example: \
           \"organizations/1234567890/logs/cloudresourcemanager.googleapis.com%2Factivity\".\\[LOG_ID\\] \
           must be less than 512 characters long and can only include the \
           following characters: upper and lower case alphanumeric characters, \
           forward-slash, underscore, hyphen, and period.For backward \
           compatibility, if log_name begins with a forward-slash, such as \
           /projects/..., then the log entry is processed as usual, but the \
           forward-slash is removed. Listing the log entry will not show the \
           leading slash and filtering for a log name with a leading slash \
           will never return any results."]
    metadata : Monitored_resource_metadata.t option;
        (** Output only. Deprecated. This field is not used by Logging. Any value written to it is cleared.

{b Deprecated.} *)
    operation : Log_entry_operation.t option;
        (** Optional. Information about an operation associated with the log entry, if applicable. *)
    otel : Jsont.json Gcloud_runtime.String_map.t option;
        (** Optional. The structured OpenTelemetry protocol payload. Contains the OpenTelemetry Resource, Instrumentation Scope, and Entities attributes for this log as they are defined in the OTLP specification, and any other fields that do not have a direct analog in the LogEntry. See https://opentelemetry.io/docs/specs/otel/logs/data-model/ *)
    proto_payload : Jsont.json Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "The log entry payload, represented as a protocol buffer. Some \
           Google Cloud Platform services use this field for their log entry \
           payloads.The following protocol buffer types are supported; \
           user-defined types are not \
           supported:\"type.googleapis.com/google.cloud.audit.AuditLog\" \
           \"type.googleapis.com/google.appengine.logging.v1.RequestLog\""]
    receive_timestamp : string option;
        (** Output only. The time the log entry was received by Logging. *)
    resource : Monitored_resource.t option;
        (** Required. The monitored resource that produced this log entry.Example: a log entry that reports a database error would be associated with the monitored resource designating the particular database that reported the error. *)
    severity : Log_entry_severity.t option;
        (** Optional. The severity of the log entry. The default value is LogSeverity.DEFAULT. *)
    source_location : Log_entry_source_location.t option;
        (** Optional. Source code location information associated with the log entry, if any. *)
    span_id : string option;
        (** Optional. The ID of the Cloud Trace (https://docs.cloud.google.com/trace/docs) span associated with the current operation in which the log is being written.A Span (https://docs.cloud.google.com/trace/docs/reference/v2/rest/v2/projects.traces/batchWrite#Span) represents a single operation within a trace. Whereas a trace may involve multiple different microservices running on multiple different machines, a span generally corresponds to a single logical operation being performed in a single instance of a microservice on one specific machine. Spans are the nodes within the tree that is a trace.Applications that are instrumented for tracing (https://docs.cloud.google.com/trace/docs/setup) will generally assign a new, unique span ID on each incoming request. It is also common to create and record additional spans corresponding to internal processing elements as well as issuing requests to dependencies.The span ID is expected to be a 16-character, hexadecimal encoding of an 8-byte array and should not be zero. It should be unique within the trace and should, ideally, be generated in a manner that is uniformly random.Example values: 000000000000004a 7a2190356c3fc94b 0000f00300090021 d39223e101960076 *)
    split : Log_split.t option;
        (** Optional. Information indicating this LogEntry is part of a sequence of multiple log entries split from a single LogEntry. *)
    text_payload : string option;
        (** The log entry payload, represented as a Unicode string (UTF-8). *)
    timestamp : string option;
        (** Optional. The time the event described by the log entry occurred. This time is used to compute the log entry's age and to enforce the logs retention period. If this field is omitted in a new log entry, then Logging assigns it the current time. Timestamps have nanosecond accuracy, but trailing zeros in the fractional seconds might be omitted when the timestamp is displayed. *)
    trace : string option;
        [@ocaml.doc
          "Optional. The trace ID being written to Cloud Trace \
           (https://docs.cloud.google.com/trace/docs) in association with this \
           log entry. For example, if your trace data is stored in the Cloud \
           project \"my-trace-project\" and if the service that is creating \
           the log entry receives a trace header that includes the trace ID \
           \"12345\", then the service should use \"12345\".The REST resource \
           name of the trace is also supported, but using this format is not \
           recommended. An example trace REST resource name is similar to \
           \"projects/my-trace-project/traces/12345\".The trace field provides \
           the link between logs and traces. By using this field, you can \
           navigate from a log entry to a trace."]
    trace_sampled : bool option;
        (** Optional. The sampling decision of the span associated with the log entry at the time the log entry was created. This field corresponds to the sampled flag in the W3C trace-context specification (https://www.w3.org/TR/trace-context/#sampled-flag). A non-sampled trace value is still useful as a request correlation identifier. The default is False. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?apphub:App_hub.t ->
    ?apphub_destination:App_hub.t ->
    ?apphub_source:App_hub.t ->
    ?error_groups:Log_error_group.t list ->
    ?http_request:Http_request.t ->
    ?insert_id:string ->
    ?json_payload:Jsont.json Gcloud_runtime.String_map.t ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?log_name:string ->
    ?metadata:Monitored_resource_metadata.t ->
    ?operation:Log_entry_operation.t ->
    ?otel:Jsont.json Gcloud_runtime.String_map.t ->
    ?proto_payload:Jsont.json Gcloud_runtime.String_map.t ->
    ?receive_timestamp:string ->
    ?resource:Monitored_resource.t ->
    ?severity:Log_entry_severity.t ->
    ?source_location:Log_entry_source_location.t ->
    ?span_id:string ->
    ?split:Log_split.t ->
    ?text_payload:string ->
    ?timestamp:string ->
    ?trace:string ->
    ?trace_sampled:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Result returned from ListLogEntries.

@canonical Gcloud_logging_v2.List_log_entries_response *)
module List_log_entries_response : sig
  type t = {
    entries : Log_entry.t list option;
        (** A list of log entries. If entries is empty, nextPageToken may still be returned, indicating that more entries may exist. See nextPageToken for more information. *)
    next_page_token : string option;
        (** If there might be more results than those appearing in this response, then nextPageToken is included. To get the next set of results, call this method again using the value of nextPageToken as pageToken.If a value for next_page_token appears and the entries field is empty, it means that the search found no log entries so far but it did not have time to search all the possible log entries. Retry the method with this value for page_token to continue the search. Alternatively, consider speeding up the search by changing your filter to specify a single log name or resource type, or to narrow the time range of the search. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?entries:Log_entry.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The reason that entries were omitted from the session.

@canonical Gcloud_logging_v2.Suppression_info_reason *)
module Suppression_info_reason : sig
  type t =
    | REASON_UNSPECIFIED  (** Unexpected default. *)
    | RATE_LIMIT
        (** Indicates suppression occurred due to relevant entries being received in excess of rate limits. For quotas and limits, see Logging API quotas and limits (https://docs.cloud.google.com/logging/quotas#api-limits). *)
    | NOT_CONSUMED
        (** Indicates suppression occurred due to the client not consuming responses quickly enough. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Information about entries that were omitted from the session.

@canonical Gcloud_logging_v2.Suppression_info *)
module Suppression_info : sig
  type t = {
    reason : Suppression_info_reason.t option;
        (** The reason that entries were omitted from the session. *)
    suppressed_count : int option;
        (** A lower bound on the count of entries omitted due to reason. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?reason:Suppression_info_reason.t -> ?suppressed_count:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The parameters to TailLogEntries.

@canonical Gcloud_logging_v2.Tail_log_entries_request *)
module Tail_log_entries_request : sig
  type t = {
    buffer_window : string option;
        (** Optional. The amount of time to buffer log entries at the server before being returned to prevent out of order results due to late arriving log entries. Valid values are between 0-60000 milliseconds. Defaults to 2000 milliseconds. *)
    filter : string option;
        (** Optional. A filter that chooses which log entries to return. For more information, see Logging query language (https://docs.cloud.google.com/logging/docs/view/logging-query-language).Only log entries that match the filter are returned. An empty filter matches all log entries in the resources listed in resource_names. Referencing a parent resource that is not listed in resource_names will cause the filter to return no results. The maximum length of a filter is 20,000 characters. *)
    resource_names : string list option;
        (** Required. Name of a parent resource from which to retrieve log entries: projects/\[PROJECT_ID\] organizations/\[ORGANIZATION_ID\] billingAccounts/\[BILLING_ACCOUNT_ID\] folders/\[FOLDER_ID\]May alternatively be one or more views: projects/\[PROJECT_ID\]/locations/\[LOCATION_ID\]/buckets/\[BUCKET_ID\]/views/\[VIEW_ID\] organizations/\[ORGANIZATION_ID\]/locations/\[LOCATION_ID\]/buckets/\[BUCKET_ID\]/views/\[VIEW_ID\] billingAccounts/\[BILLING_ACCOUNT_ID\]/locations/\[LOCATION_ID\]/buckets/\[BUCKET_ID\]/views/\[VIEW_ID\] folders/\[FOLDER_ID\]/locations/\[LOCATION_ID\]/buckets/\[BUCKET_ID\]/views/\[VIEW_ID\] *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?buffer_window:string ->
    ?filter:string ->
    ?resource_names:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Result returned from TailLogEntries.

@canonical Gcloud_logging_v2.Tail_log_entries_response *)
module Tail_log_entries_response : sig
  type t = {
    entries : Log_entry.t list option;
        (** A list of log entries. Each response in the stream will order entries with increasing values of LogEntry.timestamp. Ordering is not guaranteed between separate responses. *)
    suppression_info : Suppression_info.t list option;
        (** If entries that otherwise would have been included in the session were not sent back to the client, counts of relevant entries omitted from the session with the reason that they were not included. There will be at most one of each reason per response. The counts represent the number of suppressed entries since the last streamed response. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?entries:Log_entry.t list ->
    ?suppression_info:Suppression_info.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The parameters to WriteLogEntries.

@canonical Gcloud_logging_v2.Write_log_entries_request *)
module Write_log_entries_request : sig
  type t = {
    dry_run : bool option;
        (** Optional. If true, the request should expect normal response, but the entries won't be persisted nor exported. Useful for checking whether the logging API endpoints are working properly before sending valuable data. *)
    entries : Log_entry.t list option;
        (** Required. The log entries to send to Logging. The order of log entries in this list does not matter. Values supplied in this method's log_name, resource, and labels fields are copied into those log entries in this list that do not include values for their corresponding fields. For more information, see the LogEntry type.If the timestamp or insert_id fields are missing in log entries, then this method supplies the current time or a unique identifier, respectively. The supplied values are chosen so that, among the log entries that did not supply their own values, the entries earlier in the list will sort before the entries later in the list. See the entries.list method.Log entries with timestamps that are more than the logs retention period (https://docs.cloud.google.com/logging/quotas) in the past or more than 24 hours in the future will not be available when calling entries.list. However, those log entries can still be exported with LogSinks (https://docs.cloud.google.com/logging/docs/routing/overview).To improve throughput and to avoid exceeding the quota limit (https://docs.cloud.google.com/logging/quotas) for calls to entries.write, you should try to include several log entries in this list, rather than calling this method for each individual log entry. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. Default labels that are added to the labels field of all log entries in entries. If a log entry already has a label with the same key as a label in this parameter, then the log entry's label is not changed. See LogEntry. *)
    log_name : string option;
        [@ocaml.doc
          "Optional. A default log resource name that is assigned to all log \
           entries in entries that do not specify a value for log_name: \
           projects/\\[PROJECT_ID\\]/logs/\\[LOG_ID\\] \
           organizations/\\[ORGANIZATION_ID\\]/logs/\\[LOG_ID\\] \
           billingAccounts/\\[BILLING_ACCOUNT_ID\\]/logs/\\[LOG_ID\\] \
           folders/\\[FOLDER_ID\\]/logs/\\[LOG_ID\\]\\[LOG_ID\\] must be \
           URL-encoded. For example: \"projects/my-project-id/logs/syslog\" \
           \"organizations/123/logs/cloudaudit.googleapis.com%2Factivity\" The \
           permission logging.logEntries.create is needed on each project, \
           organization, billing account, or folder that is receiving new log \
           entries, whether the resource is specified in logName or in an \
           individual log entry.Only platform services can write logs to \
           billing accounts."]
    partial_success : bool option;
        (** Optional. Whether a batch's valid entries should be written even if some other entry failed due to a permanent error such as INVALID_ARGUMENT or PERMISSION_DENIED. If any entry failed, then the response status is the response status of one of the failed entries. The response will include error details in WriteLogEntriesPartialErrors.log_entry_errors keyed by the entries' zero-based index in the entries. Failed requests for which no entries are written will not include per-entry errors. *)
    resource : Monitored_resource.t option;
        [@ocaml.doc
          "Optional. A default monitored resource object that is assigned to \
           all log entries in entries that do not specify a value for \
           resource. Example: \\{ \"type\": \"gce_instance\", \"labels\": \\{ \
           \"zone\": \"us-central1-a\", \"instance_id\": \
           \"00000000000000000000\" \\}\\} See LogEntry."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dry_run:bool ->
    ?entries:Log_entry.t list ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?log_name:string ->
    ?partial_success:bool ->
    ?resource:Monitored_resource.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Result returned from WriteLogEntries.

@canonical Gcloud_logging_v2.Write_log_entries_response *)
module Write_log_entries_response : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

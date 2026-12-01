(** Schemas (part 23): see {!Gcloud_logging_v2}. *)

(**/**)

module Copy_log_entries_request = Schemas_7.Copy_log_entries_request
module Link = Schemas_15.Link
module Log_bucket = Schemas_11.Log_bucket

(**/**)

(** The parameters to CreateBucket.

@canonical Gcloud_logging_v2.Create_bucket_request *)
module Create_bucket_request : sig
  type t = {
    bucket : Log_bucket.t option;
        (** Required. The new bucket. The region specified in the new bucket must be compliant with any Location Restriction Org Policy. The name field in the bucket is ignored. *)
    bucket_id : string option;
        [@ocaml.doc
          "Required. A client-assigned identifier such as \"my-bucket\". \
           Identifiers are limited to 100 characters and can include only \
           letters, digits, underscores, hyphens, and periods. Bucket \
           identifiers must start with an alphanumeric character."]
    parent : string option;
        [@ocaml.doc
          "Required. The resource in which to create the log bucket: \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]\" For \
           example:\"projects/my-project/locations/global\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket:Log_bucket.t -> ?bucket_id:string -> ?parent:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. State of an operation.

@canonical Gcloud_logging_v2.Bucket_metadata_state *)
module Bucket_metadata_state : sig
  type t =
    | OPERATION_STATE_UNSPECIFIED  (** Should not be used. *)
    | OPERATION_STATE_SCHEDULED  (** The operation is scheduled. *)
    | OPERATION_STATE_WAITING_FOR_PERMISSIONS
        (** Waiting for necessary permissions. *)
    | OPERATION_STATE_RUNNING  (** The operation is running. *)
    | OPERATION_STATE_SUCCEEDED
        (** The operation was completed successfully. *)
    | OPERATION_STATE_FAILED  (** The operation failed. *)
    | OPERATION_STATE_CANCELLED  (** The operation was cancelled by the user. *)
    | OPERATION_STATE_PENDING  (** The operation is waiting for quota. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The parameters to UpdateBucket.

@canonical Gcloud_logging_v2.Update_bucket_request *)
module Update_bucket_request : sig
  type t = {
    bucket : Log_bucket.t option;  (** Required. The updated bucket. *)
    name : string option;
        [@ocaml.doc
          "Required. The full resource name of the bucket to update. \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]\" \
           \"organizations/\\[ORGANIZATION_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]\" \
           \"billingAccounts/\\[BILLING_ACCOUNT_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]\" \
           \"folders/\\[FOLDER_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]\" \
           For \
           example:\"projects/my-project/locations/global/buckets/my-bucket\""]
    update_mask : string option;
        (** Required. Field mask that specifies the fields in bucket that need an update. A bucket field will be overwritten if, and only if, it is in the update mask. name and output only fields cannot be updated.For a detailed FieldMask definition, see: https://developers.google.com/protocol-buffers/docs/reference/google.protobuf#google.protobuf.FieldMaskFor example: updateMask=retention_days *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket:Log_bucket.t -> ?name:string -> ?update_mask:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Metadata for LongRunningUpdateBucket Operations.

@canonical Gcloud_logging_v2.Bucket_metadata *)
module Bucket_metadata : sig
  type t = {
    create_bucket_request : Create_bucket_request.t option;
        (** LongRunningCreateBucket RPC request. *)
    end_time : string option;  (** The end time of an operation. *)
    start_time : string option;  (** The create time of an operation. *)
    state : Bucket_metadata_state.t option;
        (** Output only. State of an operation. *)
    update_bucket_request : Update_bucket_request.t option;
        (** LongRunningUpdateBucket RPC request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_bucket_request:Create_bucket_request.t ->
    ?end_time:string ->
    ?start_time:string ->
    ?state:Bucket_metadata_state.t ->
    ?update_bucket_request:Update_bucket_request.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. State of an operation.

@canonical Gcloud_logging_v2.Copy_log_entries_metadata_state *)
module Copy_log_entries_metadata_state : sig
  type t =
    | OPERATION_STATE_UNSPECIFIED  (** Should not be used. *)
    | OPERATION_STATE_SCHEDULED  (** The operation is scheduled. *)
    | OPERATION_STATE_WAITING_FOR_PERMISSIONS
        (** Waiting for necessary permissions. *)
    | OPERATION_STATE_RUNNING  (** The operation is running. *)
    | OPERATION_STATE_SUCCEEDED
        (** The operation was completed successfully. *)
    | OPERATION_STATE_FAILED  (** The operation failed. *)
    | OPERATION_STATE_CANCELLED  (** The operation was cancelled by the user. *)
    | OPERATION_STATE_PENDING  (** The operation is waiting for quota. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Metadata for CopyLogEntries long running operations.

@canonical Gcloud_logging_v2.Copy_log_entries_metadata *)
module Copy_log_entries_metadata : sig
  type t = {
    cancellation_requested : bool option;
        (** Identifies whether the user has requested cancellation of the operation. *)
    destination : string option;
        [@ocaml.doc
          "Destination to which to copy log entries.For example, a Cloud \
           Storage bucket:\"storage.googleapis.com/my-cloud-storage-bucket\""]
    end_time : string option;  (** The end time of an operation. *)
    progress : int option;
        (** Estimated progress of the operation (0 - 100%). *)
    request : Copy_log_entries_request.t option;
        (** CopyLogEntries RPC request. This field is deprecated and not used.

{b Deprecated.} *)
    source : string option;
        [@ocaml.doc
          "Source from which to copy log entries.For example, a log \
           bucket:\"projects/my-project/locations/global/buckets/my-source-bucket\""]
    start_time : string option;  (** The create time of an operation. *)
    state : Copy_log_entries_metadata_state.t option;
        (** Output only. State of an operation. *)
    verb : string option;
        [@ocaml.doc
          "Name of the verb executed by the operation.For example,\"copy\""]
    writer_identity : string option;
        [@ocaml.doc
          "The IAM identity of a service account that must be granted access \
           to the destination.If the service account is not granted permission \
           to the destination within an hour, the operation will be \
           cancelled.For example: \"serviceAccount:foo\\@bar.com\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cancellation_requested:bool ->
    ?destination:string ->
    ?end_time:string ->
    ?progress:int ->
    ?request:Copy_log_entries_request.t ->
    ?source:string ->
    ?start_time:string ->
    ?state:Copy_log_entries_metadata_state.t ->
    ?verb:string ->
    ?writer_identity:string ->
    unit ->
    t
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

(** The parameters to CreateLink.

@canonical Gcloud_logging_v2.Create_link_request *)
module Create_link_request : sig
  type t = {
    link : Link.t option;  (** Required. The new link. *)
    link_id : string option;
        (** Required. The ID to use for the link. The link_id can have up to 100 characters. A valid link_id must only have alphanumeric characters and underscores within it. *)
    parent : string option;
        [@ocaml.doc
          "Required. The full resource name of the bucket to create a link \
           for. \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?link:Link.t -> ?link_id:string -> ?parent:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The parameters to DeleteLink.

@canonical Gcloud_logging_v2.Delete_link_request *)
module Delete_link_request : sig
  type t = {
    name : string option;
        [@ocaml.doc
          "Required. The full resource name of the link to delete. \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]/links/\\[LINK_ID\\]\" \
           \"organizations/\\[ORGANIZATION_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]/links/\\[LINK_ID\\]\" \
           \"billingAccounts/\\[BILLING_ACCOUNT_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]/links/\\[LINK_ID\\]\" \
           \"folders/\\[FOLDER_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]/links/\\[LINK_ID\\]\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. State of an operation.

@canonical Gcloud_logging_v2.Link_metadata_state *)
module Link_metadata_state : sig
  type t =
    | OPERATION_STATE_UNSPECIFIED  (** Should not be used. *)
    | OPERATION_STATE_SCHEDULED  (** The operation is scheduled. *)
    | OPERATION_STATE_WAITING_FOR_PERMISSIONS
        (** Waiting for necessary permissions. *)
    | OPERATION_STATE_RUNNING  (** The operation is running. *)
    | OPERATION_STATE_SUCCEEDED
        (** The operation was completed successfully. *)
    | OPERATION_STATE_FAILED  (** The operation failed. *)
    | OPERATION_STATE_CANCELLED  (** The operation was cancelled by the user. *)
    | OPERATION_STATE_PENDING  (** The operation is waiting for quota. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Metadata for long running Link operations.

@canonical Gcloud_logging_v2.Link_metadata *)
module Link_metadata : sig
  type t = {
    create_link_request : Create_link_request.t option;
        (** CreateLink RPC request. *)
    delete_link_request : Delete_link_request.t option;
        (** DeleteLink RPC request. *)
    end_time : string option;  (** The end time of an operation. *)
    start_time : string option;  (** The start time of an operation. *)
    state : Link_metadata_state.t option;
        (** Output only. State of an operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_link_request:Create_link_request.t ->
    ?delete_link_request:Delete_link_request.t ->
    ?end_time:string ->
    ?start_time:string ->
    ?state:Link_metadata_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Cloud Logging specific location metadata.

@canonical Gcloud_logging_v2.Location_metadata *)
module Location_metadata : sig
  type t = {
    log_analytics_enabled : bool option;
        (** Indicates whether or not Log Analytics features are supported in the given location. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?log_analytics_enabled:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Severity of this log entry.

@canonical Gcloud_logging_v2.Log_line_severity *)
module Log_line_severity : sig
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

(** Specifies a location in a source code file.

@canonical Gcloud_logging_v2.Source_location *)
module Source_location : sig
  type t = {
    file : string option;
        (** Source file name. Depending on the runtime environment, this might be a simple name or a fully-qualified name. *)
    function_name : string option;
        (** Human-readable name of the function or method being invoked, with optional context such as the class or package name. This information is used in contexts such as the logs viewer, where a file and line number are less meaningful. The format can vary by language. For example: qual.if.ied.Class.method (Java), dir/package.func (Go), function (Python). *)
    line : int64 option;  (** Line within the source file. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?file:string -> ?function_name:string -> ?line:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Application log line emitted while processing a request.

@canonical Gcloud_logging_v2.Log_line *)
module Log_line : sig
  type t = {
    log_message : string option;  (** App-provided log message. *)
    severity : Log_line_severity.t option;  (** Severity of this log entry. *)
    source_location : Source_location.t option;
        (** Where in the source code this log message was written. *)
    time : string option;  (** Approximate time when this log entry was made. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?log_message:string ->
    ?severity:Log_line_severity.t ->
    ?source_location:Source_location.t ->
    ?time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A reference to a particular snapshot of the source tree used to build and deploy an application.

@canonical Gcloud_logging_v2.Source_reference *)
module Source_reference : sig
  type t = {
    repository : string option;
        [@ocaml.doc
          "Optional. A URI string identifying the repository. Example: \
           \"https://github.com/GoogleCloudPlatform/kubernetes.git\""]
    revision_id : string option;
        [@ocaml.doc
          "The canonical and persistent identifier of the deployed revision. \
           Example (git): \"0035781c50ec7aa23385dc841529ce8a4b70db1b\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?repository:string -> ?revision_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Complete log information about a single HTTP request to an App Engine application.

@canonical Gcloud_logging_v2.Request_log *)
module Request_log : sig
  type t = {
    app_engine_release : string option;  (** App Engine release version. *)
    app_id : string option;  (** Application that handled this request. *)
    cost : float option;
        (** An indication of the relative cost of serving this request. *)
    end_time : string option;  (** Time when the request finished. *)
    finished : bool option;  (** Whether this request is finished or active. *)
    first : bool option;
        (** Whether this is the first RequestLog entry for this request. If an active request has several RequestLog entries written to Stackdriver Logging, then this field will be set for one of them. *)
    host : string option;
        (** Internet host and port number of the resource being requested. *)
    http_version : string option;
        [@ocaml.doc "HTTP version of request. Example: \"HTTP/1.1\"."]
    instance_id : string option;
        (** An identifier for the instance that handled the request. *)
    instance_index : int option;
        (** If the instance processing this request belongs to a manually scaled module, then this is the 0-based index of the instance. Otherwise, this value is -1. *)
    ip : string option;  (** Origin IP address. *)
    latency : string option;  (** Latency of the request. *)
    line : Log_line.t list option;
        (** A list of log lines emitted by the application while serving this request. *)
    mega_cycles : int64 option;
        (** Number of CPU megacycles used to process request. *)
    method_ : string option;
        [@ocaml.doc
          "Request method. Example: \"GET\", \"HEAD\", \"PUT\", \"POST\", \
           \"DELETE\"."]
    module_id : string option;
        (** Module of the application that handled this request. *)
    nickname : string option;
        (** The logged-in user who made the request.Most likely, this is the part of the user's email before the \@ sign. The field value is the same for different requests from the same user, but different users can have similar names. This information is also available to the application via the App Engine Users API.This field will be populated starting with App Engine 1.9.21. *)
    pending_time : string option;
        (** Time this request spent in the pending request queue. *)
    referrer : string option;  (** Referrer URL of request. *)
    request_id : string option;
        (** Globally unique identifier for a request, which is based on the request start time. Request IDs for requests which started later will compare greater as strings than those for requests which started earlier. *)
    resource : string option;
        [@ocaml.doc
          "Contains the path and query portion of the URL that was requested. \
           For example, if the URL was \"http://example.com/app?name=val\", \
           the resource would be \"/app?name=val\". The fragment identifier, \
           which is identified by the # character, is not included."]
    response_size : int64 option;
        (** Size in bytes sent back to client by request. *)
    source_reference : Source_reference.t list option;
        (** Source code for the application that handled this request. There can be more than one source reference per deployed application if source code is distributed among multiple repositories. *)
    span_id : string option;
        (** Stackdriver Trace span identifier for this request. *)
    start_time : string option;  (** Time when the request started. *)
    status : int option;  (** HTTP response status code. Example: 200, 404. *)
    task_name : string option;
        (** Task name of the request, in the case of an offline request. *)
    task_queue_name : string option;
        (** Queue name of the request, in the case of an offline request. *)
    trace_id : string option;
        (** Stackdriver Trace identifier for this request. *)
    trace_sampled : bool option;
        (** If true, the value in the 'trace_id' field was sampled for storage in a trace backend. *)
    url_map_entry : string option;
        (** File or class that handled the request. *)
    user_agent : string option;  (** User agent that made the request. *)
    version_id : string option;
        (** Version of the application that handled this request. *)
    was_loading_request : bool option;
        (** Whether this was a loading request for the instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?app_engine_release:string ->
    ?app_id:string ->
    ?cost:float ->
    ?end_time:string ->
    ?finished:bool ->
    ?first:bool ->
    ?host:string ->
    ?http_version:string ->
    ?instance_id:string ->
    ?instance_index:int ->
    ?ip:string ->
    ?latency:string ->
    ?line:Log_line.t list ->
    ?mega_cycles:int64 ->
    ?method_:string ->
    ?module_id:string ->
    ?nickname:string ->
    ?pending_time:string ->
    ?referrer:string ->
    ?request_id:string ->
    ?resource:string ->
    ?response_size:int64 ->
    ?source_reference:Source_reference.t list ->
    ?span_id:string ->
    ?start_time:string ->
    ?status:int ->
    ?task_name:string ->
    ?task_queue_name:string ->
    ?trace_id:string ->
    ?trace_sampled:bool ->
    ?url_map_entry:string ->
    ?user_agent:string ->
    ?version_id:string ->
    ?was_loading_request:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

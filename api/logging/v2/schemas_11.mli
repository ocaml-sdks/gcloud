(** Schemas (part 11): see {!Gcloud_logging_v2}. *)

(**/**)

module Cmek_settings = Schemas_3.Cmek_settings

(**/**)

(** Required. The type of data in this index.

@canonical Gcloud_logging_v2.Index_config_type *)
module Index_config_type : sig
  type t =
    | INDEX_TYPE_UNSPECIFIED  (** The index's type is unspecified. *)
    | INDEX_TYPE_STRING  (** The index is a string-type index. *)
    | INDEX_TYPE_INTEGER  (** The index is a integer-type index. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for an indexed field.

@canonical Gcloud_logging_v2.Index_config *)
module Index_config : sig
  type t = {
    create_time : string option;
        (** Output only. The timestamp when the index was last modified.This is used to return the timestamp, and will be ignored if supplied during update. *)
    field_path : string option;
        (** Required. The LogEntry field path to index.Note that some paths are automatically indexed, and other paths are not eligible for indexing. See indexing documentation( https://docs.cloud.google.com/logging/docs/analyze/custom-index) for details.For example: jsonPayload.request.status *)
    type_ : Index_config_type.t option;
        (** Required. The type of data in this index. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_time:string ->
    ?field_path:string ->
    ?type_:Index_config_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The bucket lifecycle state.

@canonical Gcloud_logging_v2.Log_bucket_lifecycle_state *)
module Log_bucket_lifecycle_state : sig
  type t =
    | LIFECYCLE_STATE_UNSPECIFIED
        (** Unspecified state. This is only used/useful for distinguishing unset values. *)
    | ACTIVE  (** The normal and active state. *)
    | DELETE_REQUESTED
        (** The resource has been marked for deletion by the user. For some resources (e.g. buckets), this can be reversed by an un-delete operation. *)
    | UPDATING
        (** The resource has been marked for an update by the user. It will remain in this state until the update is complete. *)
    | CREATING
        (** The resource has been marked for creation by the user. It will remain in this state until the creation is complete. *)
    | FAILED  (** The resource is in an INTERNAL error state. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Describes a repository in which log entries are stored.

@canonical Gcloud_logging_v2.Log_bucket *)
module Log_bucket : sig
  type t = {
    analytics_enabled : bool option;
        (** Optional. Whether log analytics is enabled for this bucket.Once enabled, log analytics features cannot be disabled. *)
    cmek_settings : Cmek_settings.t option;
        (** Optional. The CMEK settings of the log bucket. If present, new log entries written to this log bucket are encrypted using the CMEK key provided in this configuration. If a log bucket has CMEK settings, the CMEK settings cannot be disabled later by updating the log bucket. Changing the KMS key is allowed. *)
    create_time : string option;
        (** Output only. The creation timestamp of the bucket. This is not set for any of the default buckets. *)
    description : string option;  (** Optional. Describes this bucket. *)
    index_configs : Index_config.t list option;
        (** Optional. A list of indexed fields and related configuration data. *)
    lifecycle_state : Log_bucket_lifecycle_state.t option;
        (** Output only. The bucket lifecycle state. *)
    locked : bool option;
        (** Optional. Whether the bucket is locked.The retention period on a locked bucket cannot be changed. Locked buckets may only be deleted if they are empty. *)
    name : string option;
        (** Output only. The resource name of the bucket.For example:projects/my-project/locations/global/buckets/my-bucketFor a list of supported locations, see Supported Regions (https://docs.cloud.google.com/logging/docs/region-support)For the location of global it is unspecified where log entries are actually stored.After a bucket has been created, the location cannot be changed. *)
    restricted_fields : string list option;
        (** Optional. Log entry field paths that are denied access in this bucket.The following fields and their children are eligible: textPayload, jsonPayload, protoPayload, httpRequest, labels, sourceLocation.Restricting a repeated field will restrict all values. Adding a parent will block all child fields. (e.g. foo.bar will block foo.bar.baz) *)
    retention_days : int option;
        (** Optional. Logs will be retained by default for this amount of time, after which they will automatically be deleted. The minimum retention period is 1 day. If this value is set to zero at bucket creation time, the default time of 30 days will be used. *)
    update_time : string option;
        (** Output only. The last update timestamp of the bucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?analytics_enabled:bool ->
    ?cmek_settings:Cmek_settings.t ->
    ?create_time:string ->
    ?description:string ->
    ?index_configs:Index_config.t list ->
    ?lifecycle_state:Log_bucket_lifecycle_state.t ->
    ?locked:bool ->
    ?name:string ->
    ?restricted_fields:string list ->
    ?retention_days:int ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response from ListBuckets.

@canonical Gcloud_logging_v2.List_buckets_response *)
module List_buckets_response : sig
  type t = {
    buckets : Log_bucket.t list option;  (** A list of buckets. *)
    next_page_token : string option;
        (** If there might be more results than appear in this response, then nextPageToken is included. To get the next set of results, call the same method again using the value of nextPageToken as pageToken. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?buckets:Log_bucket.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The parameters to UndeleteBucket.

@canonical Gcloud_logging_v2.Undelete_bucket_request *)
module Undelete_bucket_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

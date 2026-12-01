(** Schemas (part 77): see {!Gcloud_compute_v1}. *)

(**/**)

module Duration = Schemas_123.Duration
module Error_info = Schemas_7.Error_info
module Help = Schemas_7.Help
module Localized_message = Schemas_7.Localized_message
module Per_instance_config = Schemas_76.Per_instance_config
module Quota_exceeded_info = Schemas_7.Quota_exceeded_info

(**/**)

(** Output only. Current state of the request.

@canonical Gcloud_compute_v1.Instance_group_manager_resize_request_state *)
module Instance_group_manager_resize_request_state : sig
  type t =
    | ACCEPTED
        (** The request was created successfully and was accepted for provisioning when the capacity becomes available. *)
    | CANCELLED  (** The request is cancelled. *)
    | CREATING
        (** Resize request is being created and may still fail creation. *)
    | FAILED
        (** The request failed before or during provisioning. If the request fails during provisioning, any VMs that were created during provisioning are rolled back and removed from the MIG. *)
    | STATE_UNSPECIFIED
        (** Default value. This value should never be returned. *)
    | SUCCEEDED  (** The request succeeded. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Container for structured error details providing additional context specific to the encountered error code.

@canonical Gcloud_compute_v1.Instance_group_manager_resize_request_status_error_errors_item_error_details_item *)
module
  Instance_group_manager_resize_request_status_error_errors_item_error_details_item : sig
  type t = {
    error_info : Error_info.t option;
        (** Error information containing structured domain, reason, and metadata. *)
    help : Help.t option;
        (** Links and information to help the user resolve the error. *)
    localized_message : Localized_message.t option;
        (** A localized human-readable error message intended for end users. *)
    quota_info : Quota_exceeded_info.t option;
        (** Details about quota limits and metrics when a quota is exceeded. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error_info:Error_info.t ->
    ?help:Help.t ->
    ?localized_message:Localized_message.t ->
    ?quota_info:Quota_exceeded_info.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a single error encountered during the processing of an operation.

@canonical Gcloud_compute_v1.Instance_group_manager_resize_request_status_error_errors_item *)
module Instance_group_manager_resize_request_status_error_errors_item : sig
  type t = {
    code : string option;
        (** \[Output Only\] The error type identifier for this error. *)
    error_details :
      Instance_group_manager_resize_request_status_error_errors_item_error_details_item
      .t
      list
      option;
        (** \[Output Only\] An optional list of messages that contain the error details. There is a set of defined message types to use for providing details.The syntax depends on the error code. For example, QuotaExceededInfo will have details when the error code is QUOTA_EXCEEDED. *)
    location : string option;
        (** \[Output Only\] Indicates the field in the request that caused the error. This property is optional. *)
    message : string option;
        (** \[Output Only\] An optional, human-readable error message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:string ->
    ?error_details:
      Instance_group_manager_resize_request_status_error_errors_item_error_details_item
      .t
      list ->
    ?location:string ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Fatal errors encountered during the queueing or provisioning phases of the ResizeRequest that caused the transition to the FAILED state. Contrary to the last_attempt errors, this field is final and errors are never removed from here, as the ResizeRequest is not going to retry.

@canonical Gcloud_compute_v1.Instance_group_manager_resize_request_status_error *)
module Instance_group_manager_resize_request_status_error : sig
  type t = {
    errors :
      Instance_group_manager_resize_request_status_error_errors_item.t list
      option;
        (** \[Output Only\] The array of errors encountered while processing this operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?errors:
      Instance_group_manager_resize_request_status_error_errors_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Container for structured error details providing additional context specific to the encountered error code.

@canonical Gcloud_compute_v1.Instance_group_manager_resize_request_status_last_attempt_error_errors_item_error_details_item *)
module
  Instance_group_manager_resize_request_status_last_attempt_error_errors_item_error_details_item : sig
  type t = {
    error_info : Error_info.t option;
        (** Error information containing structured domain, reason, and metadata. *)
    help : Help.t option;
        (** Links and information to help the user resolve the error. *)
    localized_message : Localized_message.t option;
        (** A localized human-readable error message intended for end users. *)
    quota_info : Quota_exceeded_info.t option;
        (** Details about quota limits and metrics when a quota is exceeded. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error_info:Error_info.t ->
    ?help:Help.t ->
    ?localized_message:Localized_message.t ->
    ?quota_info:Quota_exceeded_info.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a single error encountered during the processing of an operation.

@canonical Gcloud_compute_v1.Instance_group_manager_resize_request_status_last_attempt_error_errors_item *)
module
  Instance_group_manager_resize_request_status_last_attempt_error_errors_item : sig
  type t = {
    code : string option;
        (** \[Output Only\] The error type identifier for this error. *)
    error_details :
      Instance_group_manager_resize_request_status_last_attempt_error_errors_item_error_details_item
      .t
      list
      option;
        (** \[Output Only\] An optional list of messages that contain the error details. There is a set of defined message types to use for providing details.The syntax depends on the error code. For example, QuotaExceededInfo will have details when the error code is QUOTA_EXCEEDED. *)
    location : string option;
        (** \[Output Only\] Indicates the field in the request that caused the error. This property is optional. *)
    message : string option;
        (** \[Output Only\] An optional, human-readable error message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:string ->
    ?error_details:
      Instance_group_manager_resize_request_status_last_attempt_error_errors_item_error_details_item
      .t
      list ->
    ?location:string ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Errors that prevented the ResizeRequest to be fulfilled.

@canonical Gcloud_compute_v1.Instance_group_manager_resize_request_status_last_attempt_error *)
module Instance_group_manager_resize_request_status_last_attempt_error : sig
  type t = {
    errors :
      Instance_group_manager_resize_request_status_last_attempt_error_errors_item
      .t
      list
      option;
        (** \[Output Only\] The array of errors encountered while processing this operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?errors:
      Instance_group_manager_resize_request_status_last_attempt_error_errors_item
      .t
      list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [lastAttempt] member of {!Gcloud_compute_v1.Instance_group_manager_resize_request_status.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_resize_request_status_last_attempt *)
module Instance_group_manager_resize_request_status_last_attempt : sig
  type t = {
    error :
      Instance_group_manager_resize_request_status_last_attempt_error.t option;
        (** Output only. Errors that prevented the ResizeRequest to be fulfilled. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error:Instance_group_manager_resize_request_status_last_attempt_error.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [status] member of {!Gcloud_compute_v1.Instance_group_manager_resize_request.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_resize_request_status *)
module Instance_group_manager_resize_request_status : sig
  type t = {
    error : Instance_group_manager_resize_request_status_error.t option;
        (** Output only. Fatal errors encountered during the queueing or provisioning phases of the ResizeRequest that caused the transition to the FAILED state. Contrary to the last_attempt errors, this field is final and errors are never removed from here, as the ResizeRequest is not going to retry. *)
    last_attempt :
      Instance_group_manager_resize_request_status_last_attempt.t option;
        [@ocaml.doc
          "Output only. Information about the last attempt to fulfill the \
           request. The value is temporary since the ResizeRequest can retry, \
           as long as it's still active and the last attempt value can either \
           be cleared or replaced with a different error. Since ResizeRequest \
           retries infrequently, the value may be stale and no longer show an \
           active problem. The value is cleared when ResizeRequest transitions \
           to the final state (becomes inactive). If the final state is FAILED \
           the error describing it will be stored in the \"error\" field only."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error:Instance_group_manager_resize_request_status_error.t ->
    ?last_attempt:Instance_group_manager_resize_request_status_last_attempt.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** InstanceGroupManagerResizeRequest represents a request to create a number of VMs: either immediately or by queuing the request for the specified time. This resize request is nested under InstanceGroupManager and the VMs created by this request are added to the owning InstanceGroupManager.

@canonical Gcloud_compute_v1.Instance_group_manager_resize_request *)
module Instance_group_manager_resize_request : sig
  type t = {
    creation_timestamp : string option;
        (** Output only. The creation timestamp for this resize request inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. *)
    id : int64 option;
        (** Output only. A unique identifier for this resource type. The server generates this identifier. *)
    instances : Per_instance_config.t list option;
        (** The names of instances to be created by this resize request. The number of names specified determines the number of instances to create. The group's target size will be increased by this number. This field cannot be used together with 'resize_by'. *)
    kind : string option;
        (** Output only. The resource type, which is alwayscompute#instanceGroupManagerResizeRequest for resize requests. Default: [compute#instanceGroupManagerResizeRequest]. *)
    name : string option;
        (** The name of this resize request. The name must be 1-63 characters long, and comply withRFC1035. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    region : string option;
        (** Output only. The URL of a region where the resize request is located. Populated only for regional resize requests. *)
    requested_run_duration : Duration.t option;
        (** Requested run duration for instances that will be created by this request. At the end of the run duration instance will be deleted. *)
    resize_by : int option;
        (** The number of instances to be created by this resize request. The group's target size will be increased by this number. This field cannot be used together with 'instances'. *)
    self_link : string option;
        (** Output only. The URL for this resize request. The server defines this URL. *)
    self_link_with_id : string option;
        (** Output only. Server-defined URL for this resource with the resource id. *)
    state : Instance_group_manager_resize_request_state.t option;
        (** Output only. Current state of the request. *)
    status : Instance_group_manager_resize_request_status.t option;
        (** Output only. Status of the request. *)
    zone : string option;
        (** Output only. The URL of a zone where the resize request is located. Populated only for zonal resize requests. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?description:string ->
    ?id:int64 ->
    ?instances:Per_instance_config.t list ->
    ?kind:string ->
    ?name:string ->
    ?region:string ->
    ?requested_run_duration:Duration.t ->
    ?resize_by:int ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?state:Instance_group_manager_resize_request_state.t ->
    ?status:Instance_group_manager_resize_request_status.t ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

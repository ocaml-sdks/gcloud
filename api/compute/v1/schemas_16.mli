(** Schemas (part 16): see {!Gcloud_compute_v1}. *)

(** This message is used if the resource type follows the Orchestrated integration model with ProgressiveRollout.

@canonical Gcloud_compute_v1.Rollout_rollout_entity_orchestrated_entity *)
module Rollout_rollout_entity_orchestrated_entity : sig
  type t = {
    conflict_behavior : string option;
        (** Required. Specifies the behavior of the Rollout if an out of band update is detected in a project during a Rollout. It can be one of the following values:

{ol
{- overwrite : Overwrite the local value with the rollout value.}
{- no_overwrite : Do not overwrite the local value with the rollout value.}} *)
    orchestration_action : string option;
        [@ocaml.doc
          "Required. Orchestration action during the Rollout. It can be one of \
           the following values:\n\n\
           {ol\n\
           {- \"update\": Resources will be updated by the rollout.}\n\
           {- \"delete\": Resources will be deleted by the rollout.}}"]
    orchestration_source : string option;
        (** Required. Fully qualified resource name of the resource which contains the source of truth of the configuration being rolled out across locations/projects. For example, in the case of a global Rollout which is applied across regions, this contains the name of the global resource created by the user which contains a payload for a resource that is orchestrated across regions. This follows the following format: //.googleapis.com/projects//locations/global// e.g. //osconfig.googleapis.com/projects/1/locations/global/policyOrchestrators/po1 *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?conflict_behavior:string ->
    ?orchestration_action:string ->
    ?orchestration_source:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifications of the resource to roll out.

@canonical Gcloud_compute_v1.Rollout_rollout_entity *)
module Rollout_rollout_entity : sig
  type t = {
    orchestrated_entity : Rollout_rollout_entity_orchestrated_entity.t option;
        (** Optional. Entity details for products using the Orchestrated Integration model. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?orchestrated_entity:Rollout_rollout_entity_orchestrated_entity.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The current state of the Rollout.

@canonical Gcloud_compute_v1.Rollout_state *)
module Rollout_state : sig
  type t =
    | CANCELLED  (** The rollout is in a failure terminal state. *)
    | CANCELLING  (** The rollout is being cancelled. *)
    | CANCEL_FAILED  (** An attempted cancel operation was unsuccessful. *)
    | COMPLETED  (** The rollout is in a successful terminal state. *)
    | COMPLETE_FAILED  (** An attempted complete operation was unsuccessful. *)
    | COMPLETING  (** The rollout is being marked as completed. *)
    | FAILED  (** The rollout completed with failures. *)
    | PAUSED  (** The rollout is paused. *)
    | PAUSE_FAILED  (** An attempted pause operation was unsuccessful. *)
    | PAUSING  (** The rollout is being paused. *)
    | PROCESSING  (** A wave is being processed by the product. *)
    | READY
        (** The rollout has been successfully initialized and is ready to start. *)
    | RESUMING  (** The rollout is being resumed after being paused. *)
    | ROLLBACK_WAVE_FAILED
        (** An attempted rollback operation failed to complete successfully. *)
    | ROLLING_BACK  (** A wave rollback is in progress for this rollout. *)
    | STATE_UNSPECIFIED
        (** Undefined default state. Should never be exposed to users. *)
    | UNINITIALIZED
        (** The rollout has been created but is not yet ready to be started. *)
    | WAVE_FAILED  (** The product failed to process the wave. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. Location state of the wave.

@canonical Gcloud_compute_v1.Rollout_wave_details_orchestrated_wave_details_location_status_state *)
module Rollout_wave_details_orchestrated_wave_details_location_status_state : sig
  type t =
    | STATE_FAILED  (** Work on the wave failed. *)
    | STATE_IN_PROGRESS  (** Work on the wave is in progress. *)
    | STATE_PENDING  (** Work on the wave is pending. *)
    | STATE_SKIPPED  (** Work on the wave was canceled or skipped. *)
    | STATE_SUCCEEDED  (** Work on the wave succeeded. *)
    | STATE_UNSPECIFIED
        (** Undefined default state. Should never be exposed to users. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents the status of a location in a wave.

@canonical Gcloud_compute_v1.Rollout_wave_details_orchestrated_wave_details_location_status *)
module Rollout_wave_details_orchestrated_wave_details_location_status : sig
  type t = {
    state :
      Rollout_wave_details_orchestrated_wave_details_location_status_state.t
      option;
        (** Output only. Location state of the wave. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?state:
      Rollout_wave_details_orchestrated_wave_details_location_status_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Details of the wave for products using the Orchestrated integration model.

@canonical Gcloud_compute_v1.Rollout_wave_details_orchestrated_wave_details *)
module Rollout_wave_details_orchestrated_wave_details : sig
  type t = {
    completed_resources_count : int64 option;
        (** Output only. Resource completed so far. *)
    estimated_completion_time : string option;
        (** Output only. Estimated timestamp at which the wave will complete. Extrapolated from current progress. *)
    estimated_total_resources_count : int64 option;
        (** Output only. Estimated total count of resources. *)
    failed_locations : string list option;
        (** Output only. Locations that failed during orchestration, and ProgressiveRollout stopped retrying. There may be some successful resources rolled out in the wave as the location may have failed later in the Rollout. *)
    failed_resources_count : int64 option;
        (** Output only. Resources failed. *)
    location_status :
      Rollout_wave_details_orchestrated_wave_details_location_status.t
      Gcloud_runtime.String_map.t
      option;
        [@ocaml.doc
          "Output only. Status of each location in the wave. Map keys \
           (locations) must be specified like \"us-east1\" or \
           \"asia-west1-a\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?completed_resources_count:int64 ->
    ?estimated_completion_time:string ->
    ?estimated_total_resources_count:int64 ->
    ?failed_locations:string list ->
    ?failed_resources_count:int64 ->
    ?location_status:
      Rollout_wave_details_orchestrated_wave_details_location_status.t
      Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Additional metadata about the status of each wave provided by the server.

@canonical Gcloud_compute_v1.Rollout_wave_details *)
module Rollout_wave_details : sig
  type t = {
    orchestrated_wave_details :
      Rollout_wave_details_orchestrated_wave_details.t option;
        (** Output only. Additional details of the wave for products using the Orchestrated Integration model. *)
    wave_display_name : string option;  (** Output only. Wave name. Ex. wave1 *)
    wave_number : int64 option;
        (** Output only. System generated number for the wave. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?orchestrated_wave_details:Rollout_wave_details_orchestrated_wave_details.t ->
    ?wave_display_name:string ->
    ?wave_number:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Rollout resource.

A Rollout is a specific instance of a RolloutPlan. It represents a single execution of a strategy to roll out a specific resource. It also provides APIs to interact with the rollout.

@canonical Gcloud_compute_v1.Rollout *)
module Rollout : sig
  type t = {
    cancellation_time : string option;
        (** Output only. The timestamp at which the Rollout was cancelled. *)
    completion_time : string option;
        (** Output only. The timestamp at which the Rollout was completed. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    current_wave_number : int64 option;
        (** Output only. The number of the currently running wave. Ex. 1 *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    etag : string option;  (** Output only. etag of the Rollout Ex. abc1234 *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#rollout for rollouts. Default: [compute#rollout]. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    pause_time : string option;
        (** Output only. The timestamp at which the Rollout was paused. *)
    resume_time : string option;
        (** Output only. The timestamp at which the Rollout was resumed. *)
    rollout_entity : Rollout_rollout_entity.t option;
        (** Required. The resource being rolled out. *)
    rollout_plan : string option;
        (** Required. Rollout Plan used to model the Rollout. Ex. compute.googleapis.com/v1/projects/1234/rolloutPlans/rp1 *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource's resource id. *)
    state : Rollout_state.t option;
        (** Output only. The current state of the Rollout. *)
    wave_details : Rollout_wave_details.t list option;
        (** Output only. Details about each wave of the rollout. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cancellation_time:string ->
    ?completion_time:string ->
    ?creation_timestamp:string ->
    ?current_wave_number:int64 ->
    ?description:string ->
    ?etag:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?pause_time:string ->
    ?resume_time:string ->
    ?rollout_entity:Rollout_rollout_entity.t ->
    ?rollout_plan:string ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?state:Rollout_state.t ->
    ?wave_details:Rollout_wave_details.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Rollouts_list_response_warning_code *)
module Rollouts_list_response_warning_code : sig
  type t =
    | CLEANUP_FAILED
        (** Warning about failed cleanup of transient changes made by a failed operation. *)
    | DEPRECATED_RESOURCE_USED
        (** A link to a deprecated resource was created. *)
    | DEPRECATED_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as deprecated *)
    | DISK_SIZE_LARGER_THAN_IMAGE_SIZE
        (** The user created a boot disk that is larger than image size. *)
    | EXPERIMENTAL_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as experimental *)
    | EXTERNAL_API_WARNING
        (** Warning that is present in an external api call *)
    | FIELD_VALUE_OVERRIDEN
        (** Warning that value of a field has been overridden. Deprecated unused field.

{b Deprecated.} *)
    | INJECTED_KERNELS_DEPRECATED
        (** The operation involved use of an injected kernel, which is deprecated. *)
    | INVALID_HEALTH_CHECK_FOR_DYNAMIC_WIEGHTED_LB
        (** A WEIGHTED_MAGLEV backend service is associated with a health check that is not of type HTTP/HTTPS/HTTP2. *)
    | LARGE_DEPLOYMENT_WARNING
        (** When deploying a deployment with a exceedingly large number of resources *)
    | LIST_OVERHEAD_QUOTA_EXCEED
        (** Resource can't be retrieved due to list overhead quota exceed which captures the amount of resources filtered out by user-defined list filter. *)
    | MISSING_TYPE_DEPENDENCY  (** A resource depends on a missing type *)
    | NEXT_HOP_ADDRESS_NOT_ASSIGNED
        (** The route's nextHopIp address is not assigned to an instance on the network. *)
    | NEXT_HOP_CANNOT_IP_FORWARD
        (** The route's next hop instance cannot ip forward. *)
    | NEXT_HOP_INSTANCE_HAS_NO_IPV6_INTERFACE
        (** The route's nextHopInstance URL refers to an instance that does not have an ipv6 interface on the same network as the route. *)
    | NEXT_HOP_INSTANCE_NOT_FOUND
        (** The route's nextHopInstance URL refers to an instance that does not exist. *)
    | NEXT_HOP_INSTANCE_NOT_ON_NETWORK
        (** The route's nextHopInstance URL refers to an instance that is not on the same network as the route. *)
    | NEXT_HOP_NOT_RUNNING
        (** The route's next hop instance does not have a status of RUNNING. *)
    | NOT_CRITICAL_ERROR
        (** Error which is not critical. We decided to continue the process despite the mentioned error. *)
    | NO_RESULTS_ON_PAGE
        (** No results are present on a particular list page. *)
    | PARTIAL_SUCCESS
        (** Success is reported, but some results may be missing due to errors *)
    | QUOTA_INFO_UNAVAILABLE
        (** Quota information is not available to client requests (e.g: regions.list). *)
    | REQUIRED_TOS_AGREEMENT
        (** The user attempted to use a resource that requires a TOS they have not accepted. *)
    | RESOURCE_IN_USE_BY_OTHER_RESOURCE_WARNING
        (** Warning that a resource is in use. *)
    | RESOURCE_NOT_DELETED
        (** One or more of the resources set to auto-delete could not be deleted because they were in use. *)
    | SCHEMA_VALIDATION_IGNORED
        (** When a resource schema validation is ignored. *)
    | SINGLE_INSTANCE_PROPERTY_TEMPLATE
        (** Instance template used in instance group manager is valid as such, but its application does not make a lot of sense, because it allows only single instance in instance group. *)
    | UNDECLARED_PROPERTIES
        (** When undeclared properties in the schema are present *)
    | UNREACHABLE  (** A given scope cannot be reached. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [data] member of {!Gcloud_compute_v1.Rollouts_list_response_warning.t}.

@canonical Gcloud_compute_v1.Rollouts_list_response_warning_data_item *)
module Rollouts_list_response_warning_data_item : sig
  type t = {
    key : string option;
        (** \[Output Only\] A key that provides more detail on the warning being returned. For example, for warnings where there are no results in a list request for a particular zone, this key might be scope and the key value might be the zone name. Other examples might be a key indicating a deprecated resource and a suggested replacement, or a warning about invalid network settings (for example, if an instance attempts to perform IP forwarding but is not enabled for IP forwarding). *)
    value : string option;
        (** \[Output Only\] A warning data value corresponding to the key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] Informational warning message.

@canonical Gcloud_compute_v1.Rollouts_list_response_warning *)
module Rollouts_list_response_warning : sig
  type t = {
    code : Rollouts_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Rollouts_list_response_warning_data_item.t list option;
        [@ocaml.doc
          "\\[Output Only\\] Metadata about this warning in key: value format. \
           For example:\n\n\
           \"data\": \\[ \\{ \"key\": \"scope\", \"value\": \
           \"zones/us-east1-d\" \\}\\]"]
    message : string option;
        (** \[Output Only\] A human-readable description of the warning code. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:Rollouts_list_response_warning_code.t ->
    ?data:Rollouts_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Rollouts_list_response *)
module Rollouts_list_response : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Rollout.t list option;  (** A list of Rollout resources. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. end_interface: MixerListResponseWithEtagBuilder *)
    warning : Rollouts_list_response_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Rollout.t list ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Rollouts_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

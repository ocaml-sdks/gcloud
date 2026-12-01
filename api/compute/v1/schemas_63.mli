(** Schemas (part 63): see {!Gcloud_compute_v1}. *)

(**/**)

module Vm_extension_policy = Schemas_64.Vm_extension_policy

(**/**)

(** Policy for a single extension.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_extension_policy *)
module Global_vm_extension_policy_extension_policy : sig
  type t = {
    pinned_version : string option;
        (** Optional. The version pinning for the extension. If empty, the extension will be installed with the latest version released by the extension producer. *)
    string_config : string option;
        (** Optional. String configuration. Any string payload that the extension understands. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?pinned_version:string -> ?string_config:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A LabelSelector is applicable for a VM only if it matches all labels in the LabelSelector.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_label_selector *)
module Global_vm_extension_policy_label_selector : sig
  type t = {
    inclusion_labels : string Gcloud_runtime.String_map.t option;
        (** Optional. Labels as key value pairs. A VM should contain all the pairs specified in this map to be selected; Labels within the LabelSelector are OR'ed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?inclusion_labels:string Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Selector to target VMs for a zone VM extension policy.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_instance_selector *)
module Global_vm_extension_policy_instance_selector : sig
  type t = {
    label_selector : Global_vm_extension_policy_label_selector.t option;
        (** Optional. Labels within the LabelSelector are OR'd. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?label_selector:Global_vm_extension_policy_label_selector.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Specifies the predefined rollout plan for the policy. Valid values are [SLOW_ROLLOUT] and [FAST_ROLLOUT]. The recommended value is [SLOW_ROLLOUT] for progressive rollout. For more information, see Rollout plans for global policies.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation_rollout_input_predefined_rollout_plan *)
module
  Global_vm_extension_policy_rollout_operation_rollout_input_predefined_rollout_plan : sig
  type t =
    | FAST_ROLLOUT
    | ROLLOUT_PLAN_UNSPECIFIED
    | SLOW_ROLLOUT
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [rolloutInput] member of {!Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation.t}.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation_rollout_input *)
module Global_vm_extension_policy_rollout_operation_rollout_input : sig
  type t = {
    conflict_behavior : string option;
        [@ocaml.doc
          "Optional. Specifies the behavior of the rollout if a conflict is \
           detected in a project during a rollout. This only applies to \
           [insert] and [update] methods.\n\n\
           A conflict occurs in the following cases:\n\n\
           {ul\n\
           {- [insert] method: If the zonal policy already exists when the \
           insert happens.}\n\
           {- [update] method: If the zonal policy was modified by a zonal API \
           call outside of this rollout.}}\n\n\
           Possible values are the following:\n\n\
           {ul\n\
           {- [\"\"] (empty string): If a conflict occurs, the local value is \
           not overwritten. This is the default behavior.}\n\
           {- [\"overwrite\"]: If a conflict occurs, the local value is \
           overwritten with the rollout value.}}"]
    name : string option;
        (** Optional. The name of the rollout plan. Ex. projects//locations/global/rolloutPlans/. *)
    predefined_rollout_plan :
      Global_vm_extension_policy_rollout_operation_rollout_input_predefined_rollout_plan
      .t
      option;
        (** Optional. Specifies the predefined rollout plan for the policy. Valid values are [SLOW_ROLLOUT] and [FAST_ROLLOUT]. The recommended value is [SLOW_ROLLOUT] for progressive rollout. For more information, see Rollout plans for global policies. *)
    retry_uuid : string option;
        (** Optional. The UUID that identifies a policy rollout retry attempt for update and delete operations. Set this field only when retrying a rollout for an existing extension policy.

{ul
{- [update] method: Lets you retry policy rollout without changes. An error occurs if you set retry_uuid but the policy is modified.}
{- [delete] method: Lets you retry policy deletion rollout if the previous deletion rollout is not finished and the policy is in the DELETING state. If you set this field when the policy is not in the DELETING state, an error occurs.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?conflict_behavior:string ->
    ?name:string ->
    ?predefined_rollout_plan:
      Global_vm_extension_policy_rollout_operation_rollout_input_predefined_rollout_plan
      .t ->
    ?retry_uuid:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The state of the location rollout.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_location_rollout_status_state *)
module
  Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_location_rollout_status_state : sig
  type t =
    | LOCATION_ROLLOUT_STATE_COMPLETED
        (** The location rollout is completed. *)
    | LOCATION_ROLLOUT_STATE_FAILED  (** The location rollout has failed. *)
    | LOCATION_ROLLOUT_STATE_NOT_STARTED
        (** The location rollout has not started. *)
    | LOCATION_ROLLOUT_STATE_SKIPPED  (** The location rollout is skipped. *)
    | LOCATION_ROLLOUT_STATE_UNSPECIFIED
        (** Default value. This value is unused. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [locationRolloutStatus] member of {!Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata.t}.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_location_rollout_status *)
module
  Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_location_rollout_status : sig
  type t = {
    state :
      Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_location_rollout_status_state
      .t
      option;
        (** Output only. \[Output Only\] The state of the location rollout. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?state:
      Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_location_rollout_status_state
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The overall state of the rollout.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_state *)
module
  Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_state : sig
  type t =
    | STATE_CANCELLED  (** Iteration was explicitly cancelled. *)
    | STATE_COMPLETED
        (** Iteration completed, with all actions being successful. *)
    | STATE_FAILED  (** Iteration completed, with failures. *)
    | STATE_PAUSED  (** The rollout is paused. *)
    | STATE_PROCESSING  (** Iteration is in progress. *)
    | STATE_UNKNOWN
        (** Impossible to determine current state of the iteration. *)
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [currentRollouts] member of {!Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation_rollout_status.t}.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata *)
module
  Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata : sig
  type t = {
    location_rollout_status :
      Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_location_rollout_status
      .t
      Gcloud_runtime.String_map.t
      option;
        (** Output only. \[Output Only\] The rollout status for each location. The list of the locations is the same as the list of locations in the rollout plan. *)
    rollout : string option;
        (** Output only. \[Output Only\] The name of the rollout. Ex. projects//locations/global/rollouts/. *)
    rollout_plan : string option;
        (** Output only. \[Output Only\] The name of the rollout plan. Ex. projects//locations/global/rolloutPlans/. *)
    state :
      Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_state
      .t
      option;
        (** Output only. \[Output Only\] The overall state of the rollout. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?location_rollout_status:
      Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_location_rollout_status
      .t
      Gcloud_runtime.String_map.t ->
    ?rollout:string ->
    ?rollout_plan:string ->
    ?state:
      Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata_state
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [rolloutStatus] member of {!Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation.t}.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation_rollout_status *)
module Global_vm_extension_policy_rollout_operation_rollout_status : sig
  type t = {
    current_rollouts :
      Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata
      .t
      list
      option;
        (** Output only. \[Output Only\] The current rollouts for the latest version of the resource. There should be only one current rollout, but for scalability, we make it repeated. *)
    previous_rollout :
      Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata
      .t
      option;
        (** Output only. \[Output Only\] The last completed rollout resource. This field will not be populated until the first rollout is completed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?current_rollouts:
      Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata
      .t
      list ->
    ?previous_rollout:
      Global_vm_extension_policy_rollout_operation_rollout_status_rollout_metadata
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents the rollout operation

@canonical Gcloud_compute_v1.Global_vm_extension_policy_rollout_operation *)
module Global_vm_extension_policy_rollout_operation : sig
  type t = {
    rollout_input :
      Global_vm_extension_policy_rollout_operation_rollout_input.t option;
        (** Required. The rollout input which defines the rollout plan. *)
    rollout_status :
      Global_vm_extension_policy_rollout_operation_rollout_status.t option;
        (** Output only. \[Output Only\] The rollout status of the policy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?rollout_input:Global_vm_extension_policy_rollout_operation_rollout_input.t ->
    ?rollout_status:
      Global_vm_extension_policy_rollout_operation_rollout_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The scoped resource status. It's only for tracking the purging status of the policy.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_scoped_resource_status *)
module Global_vm_extension_policy_scoped_resource_status : sig
  type t =
    | SCOPED_RESOURCE_STATUS_DELETING
        (** The zonal policies are being deleted. *)
    | SCOPED_RESOURCE_STATUS_UNSPECIFIED
        (** Default value. This value is unused. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Message describing GlobalVmExtensionPolicy object.

@canonical Gcloud_compute_v1.Global_vm_extension_policy *)
module Global_vm_extension_policy : sig
  type t = {
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    extension_policies :
      Global_vm_extension_policy_extension_policy.t Gcloud_runtime.String_map.t
      option;
        [@ocaml.doc
          "Required. Map from extension (eg: \"cloudops\") to its policy \
           configuration. The key is the name of the extension."]
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    instance_selectors :
      Global_vm_extension_policy_instance_selector.t list option;
        [@ocaml.doc
          "Optional. Selector to target VMs for a policy. There is a logical \
           \"AND\" between instance_selectors."]
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#globalVmExtensionPolicy for globalVmExtensionPolicies. Default: [compute#globalVmExtensionPolicy]. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    priority : int option;
        (** Optional. Used to resolve conflicts when multiple policies are active for the same extension. Defaults to 0.

Larger the number, higher the priority. When the priority is the same, the policy with the newer create time has higher priority. *)
    rollout_operation : Global_vm_extension_policy_rollout_operation.t option;
        (** Required. The rollout strategy and status. *)
    scoped_resource_status :
      Global_vm_extension_policy_scoped_resource_status.t option;
        (** Output only. \[Output Only\] The scoped resource status. It's only for tracking the purging status of the policy. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource's resource id. *)
    update_timestamp : string option;
        (** Output only. \[Output Only\] Update timestamp inRFC3339 text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?description:string ->
    ?extension_policies:
      Global_vm_extension_policy_extension_policy.t Gcloud_runtime.String_map.t ->
    ?id:int64 ->
    ?instance_selectors:Global_vm_extension_policy_instance_selector.t list ->
    ?kind:string ->
    ?name:string ->
    ?priority:int ->
    ?rollout_operation:Global_vm_extension_policy_rollout_operation.t ->
    ?scoped_resource_status:Global_vm_extension_policy_scoped_resource_status.t ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?update_timestamp:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_list_warning_code *)
module Global_vm_extension_policy_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Global_vm_extension_policy_list_warning.t}.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_list_warning_data_item *)
module Global_vm_extension_policy_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Global_vm_extension_policy_list_warning *)
module Global_vm_extension_policy_list_warning : sig
  type t = {
    code : Global_vm_extension_policy_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Global_vm_extension_policy_list_warning_data_item.t list option;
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
    ?code:Global_vm_extension_policy_list_warning_code.t ->
    ?data:Global_vm_extension_policy_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response to list global VM extension policy resources.

@canonical Gcloud_compute_v1.Global_vm_extension_policy_list *)
module Global_vm_extension_policy_list : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Global_vm_extension_policy.t list option;
        (** A list of GlobalVmExtensionPolicy resources. *)
    kind : string option;
        (** Output only. Type of resource. Default: [compute#globalVmExtensionPolicyList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Global_vm_extension_policy_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Global_vm_extension_policy.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Global_vm_extension_policy_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Vm_extension_policies_scoped_list_warning_code *)
module Vm_extension_policies_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Vm_extension_policies_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Vm_extension_policies_scoped_list_warning_data_item *)
module Vm_extension_policies_scoped_list_warning_data_item : sig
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

(** Informational warning which replaces the list of backend services when the list is empty.

@canonical Gcloud_compute_v1.Vm_extension_policies_scoped_list_warning *)
module Vm_extension_policies_scoped_list_warning : sig
  type t = {
    code : Vm_extension_policies_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Vm_extension_policies_scoped_list_warning_data_item.t list option;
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
    ?code:Vm_extension_policies_scoped_list_warning_code.t ->
    ?data:Vm_extension_policies_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Vm_extension_policy_aggregated_list_response.t}.

@canonical Gcloud_compute_v1.Vm_extension_policies_scoped_list *)
module Vm_extension_policies_scoped_list : sig
  type t = {
    vm_extension_policies : Vm_extension_policy.t list option;
        (** List of VmExtensionPolicy resources contained in this scope. *)
    warning : Vm_extension_policies_scoped_list_warning.t option;
        (** Informational warning which replaces the list of backend services when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?vm_extension_policies:Vm_extension_policy.t list ->
    ?warning:Vm_extension_policies_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Vm_extension_policy_aggregated_list_response_warning_code *)
module Vm_extension_policy_aggregated_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Vm_extension_policy_aggregated_list_response_warning.t}.

@canonical Gcloud_compute_v1.Vm_extension_policy_aggregated_list_response_warning_data_item *)
module Vm_extension_policy_aggregated_list_response_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Vm_extension_policy_aggregated_list_response_warning *)
module Vm_extension_policy_aggregated_list_response_warning : sig
  type t = {
    code : Vm_extension_policy_aggregated_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data :
      Vm_extension_policy_aggregated_list_response_warning_data_item.t list
      option;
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
    ?code:Vm_extension_policy_aggregated_list_response_warning_code.t ->
    ?data:Vm_extension_policy_aggregated_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response for the aggregated list of VM extension policies.

@canonical Gcloud_compute_v1.Vm_extension_policy_aggregated_list_response *)
module Vm_extension_policy_aggregated_list_response : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items :
      Vm_extension_policies_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of VmExtensionPoliciesScopedList resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#VmExtensionPolicyAggregatedList for lists of VmExtensionPolicies. Default: [compute#VmExtensionPolicyAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Vm_extension_policy_aggregated_list_response_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Vm_extension_policies_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Vm_extension_policy_aggregated_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

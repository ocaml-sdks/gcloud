(** Schemas (part 12): see {!Gcloud_compute_v1}. *)

(**/**)

module Group_maintenance_info = Schemas_149.Group_maintenance_info

(**/**)

(** The state of the accelerator topology.

@canonical Gcloud_compute_v1.Accelerator_topologies_info_accelerator_topology_info_info_per_topology_state_state *)
module
  Accelerator_topologies_info_accelerator_topology_info_info_per_topology_state_state : sig
  type t =
    | AVAILABLE  (** The accelerator topology is available. *)
    | DEGRADED
        (** The accelerator topology is degraded. The underlying capacity is not in a healthy state and is not available. *)
    | RUNNING
        (** The accelerator topology is running. If there are both running and degraded hosts within a topology, DEGRADED state will be returned. *)
    | TOPOLOGY_STATE_UNSPECIFIED
        (** The state of the topology is unspecified. *)
    | UNHEALTHY
        (** This value has been deprecated and is no longer used.

{b Deprecated.} *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Info for each topology state.

@canonical Gcloud_compute_v1.Accelerator_topologies_info_accelerator_topology_info_info_per_topology_state *)
module
  Accelerator_topologies_info_accelerator_topology_info_info_per_topology_state : sig
  type t = {
    count : int option;
        (** The number of accelerator topologies in this state. *)
    state :
      Accelerator_topologies_info_accelerator_topology_info_info_per_topology_state_state
      .t
      option;
        (** The state of the accelerator topology. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?count:int ->
    ?state:
      Accelerator_topologies_info_accelerator_topology_info_info_per_topology_state_state
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Info for a slice of a given topology.

@canonical Gcloud_compute_v1.Accelerator_topologies_info_accelerator_topology_info *)
module Accelerator_topologies_info_accelerator_topology_info : sig
  type t = {
    accelerator_topology : string option;  (** The accelerator topology. *)
    info_per_topology_states :
      Accelerator_topologies_info_accelerator_topology_info_info_per_topology_state
      .t
      list
      option;
        (** Info for each topology state. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerator_topology:string ->
    ?info_per_topology_states:
      Accelerator_topologies_info_accelerator_topology_info_info_per_topology_state
      .t
      list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Info for accelerator topologies within a densely packed reservation.

@canonical Gcloud_compute_v1.Accelerator_topologies_info *)
module Accelerator_topologies_info : sig
  type t = {
    accelerator_topology_infos :
      Accelerator_topologies_info_accelerator_topology_info.t list option;
        (** Info for each accelerator topology. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerator_topology_infos:
      Accelerator_topologies_info_accelerator_topology_info.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The health status of the reservation subBlock.

@canonical Gcloud_compute_v1.Reservation_sub_block_health_info_health_status *)
module Reservation_sub_block_health_info_health_status : sig
  type t =
    | DEGRADED  (** The reservation subBlock is degraded. *)
    | HEALTHY  (** The reservation subBlock is healthy. *)
    | HEALTH_STATUS_UNSPECIFIED
        (** The health status of the reservation subBlock is unspecified. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Health information for the reservation subBlock.

@canonical Gcloud_compute_v1.Reservation_sub_block_health_info *)
module Reservation_sub_block_health_info : sig
  type t = {
    degraded_host_count : int option;
        (** The number of degraded hosts in the reservation subBlock. *)
    degraded_infra_count : int option;
        (** The number of degraded infrastructure (e.g NV link domain) in the reservation subblock. *)
    health_status : Reservation_sub_block_health_info_health_status.t option;
        (** The health status of the reservation subBlock. *)
    healthy_host_count : int option;
        (** The number of healthy hosts in the reservation subBlock. *)
    healthy_infra_count : int option;
        (** The number of healthy infrastructure (e.g NV link domain) in the reservation subblock. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?degraded_host_count:int ->
    ?degraded_infra_count:int ->
    ?health_status:Reservation_sub_block_health_info_health_status.t ->
    ?healthy_host_count:int ->
    ?healthy_infra_count:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [physicalTopology] member of {!Gcloud_compute_v1.Reservation_sub_block.t}.

@canonical Gcloud_compute_v1.Reservation_sub_block_physical_topology *)
module Reservation_sub_block_physical_topology : sig
  type t = {
    block : string option;
        (** The hash of the capacity block within the cluster. *)
    cluster : string option;
        (** The cluster name of the reservation subBlock. *)
    sub_block : string option;
        (** The hash of the capacity sub-block within the capacity block. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?block:string -> ?cluster:string -> ?sub_block:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] Status of the reservation subBlock.

@canonical Gcloud_compute_v1.Reservation_sub_block_status *)
module Reservation_sub_block_status : sig
  type t =
    | CREATING
        (** Resources are being allocated for the reservation subBlock. *)
    | DELETING  (** Reservation subBlock is currently being deleted. *)
    | INVALID
    | READY  (** Reservation subBlock has allocated all its resources. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a reservation subBlock resource.

@canonical Gcloud_compute_v1.Reservation_sub_block *)
module Reservation_sub_block : sig
  type t = {
    accelerator_topologies_info : Accelerator_topologies_info.t option;
        (** Output only. \[Output Only\] Slice info for the reservation subBlock. *)
    count : int option;
        (** Output only. \[Output Only\] The number of hosts that are allocated in this reservation subBlock. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    health_info : Reservation_sub_block_health_info.t option;
        (** Output only. \[Output Only\] Health information for the reservation subBlock. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    in_use_count : int option;
        (** Output only. \[Output Only\] The number of instances that are currently in use on this reservation subBlock. *)
    in_use_host_count : int option;
        (** Output only. Number of hosts currently in use. If there is one or more Instances running on the host, it is considered in use. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#reservationSubBlock for reservation subBlocks. Default: [compute#reservationSubBlock]. *)
    name : string option;
        (** Output only. \[Output Only\] The name of this reservation subBlock generated by Google Compute Engine. The name must be 1-63 characters long, and comply with RFC1035 \@pattern a-z? *)
    physical_topology : Reservation_sub_block_physical_topology.t option;
        (** Output only. \[Output Only\] The physical topology of the reservation subBlock. *)
    reservation_sub_block_maintenance : Group_maintenance_info.t option;
        (** Output only. Maintenance information for this reservation subBlock. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource with the resource id. *)
    status : Reservation_sub_block_status.t option;
        (** Output only. \[Output Only\] Status of the reservation subBlock. *)
    zone : string option;
        (** Output only. \[Output Only\] Zone in which the reservation subBlock resides. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerator_topologies_info:Accelerator_topologies_info.t ->
    ?count:int ->
    ?creation_timestamp:string ->
    ?health_info:Reservation_sub_block_health_info.t ->
    ?id:int64 ->
    ?in_use_count:int ->
    ?in_use_host_count:int ->
    ?kind:string ->
    ?name:string ->
    ?physical_topology:Reservation_sub_block_physical_topology.t ->
    ?reservation_sub_block_maintenance:Group_maintenance_info.t ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?status:Reservation_sub_block_status.t ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Reservation_sub_blocks_get_response *)
module Reservation_sub_blocks_get_response : sig
  type t = {
    resource : Reservation_sub_block.t option;
        (** Represents a reservation subBlock resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource:Reservation_sub_block.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [sbomSelections] member of {!Gcloud_compute_v1.Reservation_sub_blocks_get_version_request.t}.

@canonical Gcloud_compute_v1.Reservation_sub_blocks_get_version_request_sbom_selections_item *)
module Reservation_sub_blocks_get_version_request_sbom_selections_item : sig
  type t =
    | SBOM_SELECTION_CURRENT
    | SBOM_SELECTION_TARGET
    | SBOM_SELECTION_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** @canonical Gcloud_compute_v1.Reservation_sub_blocks_get_version_request *)
module Reservation_sub_blocks_get_version_request : sig
  type t = {
    sbom_selections :
      Reservation_sub_blocks_get_version_request_sbom_selections_item.t list
      option;
        (** The SBOM selection to return. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?sbom_selections:
      Reservation_sub_blocks_get_version_request_sbom_selections_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Reservation_sub_blocks_list_response_warning_code *)
module Reservation_sub_blocks_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Reservation_sub_blocks_list_response_warning.t}.

@canonical Gcloud_compute_v1.Reservation_sub_blocks_list_response_warning_data_item *)
module Reservation_sub_blocks_list_response_warning_data_item : sig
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

(** Informational warning message.

@canonical Gcloud_compute_v1.Reservation_sub_blocks_list_response_warning *)
module Reservation_sub_blocks_list_response_warning : sig
  type t = {
    code : Reservation_sub_blocks_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Reservation_sub_blocks_list_response_warning_data_item.t list option;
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
    ?code:Reservation_sub_blocks_list_response_warning_code.t ->
    ?data:Reservation_sub_blocks_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of reservation subBlocks under a single reservation.

@canonical Gcloud_compute_v1.Reservation_sub_blocks_list_response *)
module Reservation_sub_blocks_list_response : sig
  type t = {
    id : string option;
        (** Unique identifier for the resource; defined by the server. *)
    items : Reservation_sub_block.t list option;
        (** A list of reservation subBlock resources. *)
    kind : string option;
        (** Type of the resource. Alwayscompute#reservationSubBlock for a list of reservation subBlocks. Default: [compute#reservationSubBlock]. *)
    next_page_token : string option;
        (** This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;  (** Server-defined URL for this resource. *)
    warning : Reservation_sub_blocks_list_response_warning.t option;
        (** Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Reservation_sub_block.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Reservation_sub_blocks_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The disruption schedule for the subBlock.

@canonical Gcloud_compute_v1.Reservation_sub_blocks_report_faulty_request_disruption_schedule *)
module Reservation_sub_blocks_report_faulty_request_disruption_schedule : sig
  type t =
    | DISRUPTION_SCHEDULE_UNSPECIFIED
    | IMMEDIATE  (** All VMs will be disrupted immediately. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The component that experienced the fault.

@canonical Gcloud_compute_v1.Reservation_sub_blocks_report_faulty_request_failure_component *)
module Reservation_sub_blocks_report_faulty_request_failure_component : sig
  type t =
    | FAILURE_COMPONENT_UNSPECIFIED
    | MULTIPLE_FAULTY_HOSTS  (** Multiple hosts experienced the fault. *)
    | NVLINK_SWITCH  (** The NVLink switch experienced the fault. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The behavior of the fault experienced with the subBlock.

@canonical Gcloud_compute_v1.Reservation_sub_blocks_report_faulty_request_fault_reason_behavior *)
module Reservation_sub_blocks_report_faulty_request_fault_reason_behavior : sig
  type t =
    | FAULT_BEHAVIOR_UNSPECIFIED
    | GPU_ERROR  (** The subBlock experienced a GPU error. *)
    | NVSWITCH_FAULT_CONTROLLER_ERROR
        (** The subBlock experienced an NVSwitch controller error. *)
    | NVSWITCH_FAULT_DEGRADED_BANDWIDTH
        (** The subBlock experienced NVSwitch degraded bandwidth. *)
    | NVSWITCH_FAULT_SWITCH_ERROR
        (** The subBlock experienced an NVSwitch switch error. *)
    | PERFORMANCE  (** The subBlock experienced performance issues. *)
    | SILENT_DATA_CORRUPTION
        (** The subBlock experienced silent data corruption. *)
    | SWITCH_FAILURE  (** The subBlock experienced a switch failure. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The reason for the fault experienced with the subBlock.

@canonical Gcloud_compute_v1.Reservation_sub_blocks_report_faulty_request_fault_reason *)
module Reservation_sub_blocks_report_faulty_request_fault_reason : sig
  type t = {
    behavior :
      Reservation_sub_blocks_report_faulty_request_fault_reason_behavior.t
      option;
        (** The behavior of the fault experienced with the subBlock. *)
    description : string option;
        (** The description of the fault experienced with the subBlock. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?behavior:
      Reservation_sub_blocks_report_faulty_request_fault_reason_behavior.t ->
    ?description:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Reservation_sub_blocks_report_faulty_request *)
module Reservation_sub_blocks_report_faulty_request : sig
  type t = {
    disruption_schedule :
      Reservation_sub_blocks_report_faulty_request_disruption_schedule.t option;
        (** The disruption schedule for the subBlock. *)
    failure_component :
      Reservation_sub_blocks_report_faulty_request_failure_component.t option;
        (** The component that experienced the fault. *)
    fault_reasons :
      Reservation_sub_blocks_report_faulty_request_fault_reason.t list option;
        (** The reasons for the fault experienced with the subBlock. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disruption_schedule:
      Reservation_sub_blocks_report_faulty_request_disruption_schedule.t ->
    ?failure_component:
      Reservation_sub_blocks_report_faulty_request_failure_component.t ->
    ?fault_reasons:
      Reservation_sub_blocks_report_faulty_request_fault_reason.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

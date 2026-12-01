(** Schemas (part 187): see {!Gcloud_compute_v1}. *)

(**/**)

module Group_maintenance_info = Schemas_149.Group_maintenance_info

(**/**)

(** The health status of the reservation block.

@canonical Gcloud_compute_v1.Reservation_block_health_info_health_status *)
module Reservation_block_health_info_health_status : sig
  type t =
    | DEGRADED  (** The reservation block is degraded. *)
    | HEALTHY  (** The reservation block is healthy. *)
    | HEALTH_STATUS_UNSPECIFIED
        (** The health status of the reservation block is unspecified. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Health information for the reservation block.

@canonical Gcloud_compute_v1.Reservation_block_health_info *)
module Reservation_block_health_info : sig
  type t = {
    degraded_sub_block_count : int option;
        (** The number of subBlocks that are degraded. *)
    health_status : Reservation_block_health_info_health_status.t option;
        (** The health status of the reservation block. *)
    healthy_sub_block_count : int option;
        (** The number of subBlocks that are healthy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?degraded_sub_block_count:int ->
    ?health_status:Reservation_block_health_info_health_status.t ->
    ?healthy_sub_block_count:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The PhysicalHostTopology of the instance within a Block resource.

@canonical Gcloud_compute_v1.Reservation_block_physical_topology_instance_physical_host_topology *)
module Reservation_block_physical_topology_instance_physical_host_topology : sig
  type t = {
    host : string option;  (** Host hash for a given instance *)
    sub_block : string option;  (** Sub block hash for a given instance *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?host:string -> ?sub_block:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The instances information for a given Block

@canonical Gcloud_compute_v1.Reservation_block_physical_topology_instance *)
module Reservation_block_physical_topology_instance : sig
  type t = {
    instance_id : int64 option;  (** The InstanceId of the instance *)
    physical_host_topology :
      Reservation_block_physical_topology_instance_physical_host_topology.t
      option;
        (** Output only. The PhysicalHostTopology of instances within a Block resource. *)
    project_id : int64 option;  (** Project where the instance lives *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_id:int64 ->
    ?physical_host_topology:
      Reservation_block_physical_topology_instance_physical_host_topology.t ->
    ?project_id:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [physicalTopology] member of {!Gcloud_compute_v1.Reservation_block.t}.

@canonical Gcloud_compute_v1.Reservation_block_physical_topology *)
module Reservation_block_physical_topology : sig
  type t = {
    block : string option;
        (** The hash of the capacity block within the cluster. *)
    cluster : string option;  (** The cluster name of the reservation block. *)
    instances : Reservation_block_physical_topology_instance.t list option;
        (** Output only. The detailed instances information for a given Block *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?block:string ->
    ?cluster:string ->
    ?instances:Reservation_block_physical_topology_instance.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] Status of the reservation block.

@canonical Gcloud_compute_v1.Reservation_block_status *)
module Reservation_block_status : sig
  type t =
    | CREATING  (** Resources are being allocated for the reservation block. *)
    | DELETING  (** Reservation block is currently being deleted. *)
    | INVALID
    | READY  (** Reservation block has allocated all its resources. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a reservation block resource.

@canonical Gcloud_compute_v1.Reservation_block *)
module Reservation_block : sig
  type t = {
    count : int option;
        (** Output only. \[Output Only\] The number of resources that are allocated in this reservation block. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    health_info : Reservation_block_health_info.t option;
        (** Output only. \[Output Only\] Health information for the reservation block. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    in_use_count : int option;
        (** Output only. \[Output Only\] The number of instances that are currently in use on this reservation block. *)
    in_use_host_count : int option;
        (** Output only. Number of hosts currently in use. If there is one or more Instances running on the host, it is considered in use. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#reservationBlock for reservation blocks. Default: [compute#reservationBlock]. *)
    name : string option;
        (** Output only. \[Output Only\] The name of this reservation block generated by Google Compute Engine. The name must be 1-63 characters long, and comply with RFC1035 \@pattern a-z? *)
    physical_topology : Reservation_block_physical_topology.t option;
        (** Output only. \[Output Only\] The physical topology of the reservation block. *)
    reservation_maintenance : Group_maintenance_info.t option;
        (** Output only. \[Output Only\] Maintenance information for this reservation block. *)
    reservation_sub_block_count : int option;
        (** Output only. \[Output Only\] The number of reservation subBlocks associated with this reservation block. *)
    reservation_sub_block_in_use_count : int option;
        (** Output only. \[Output Only\] The number of in-use reservation subBlocks associated with this reservation block. If at least one VM is running on a subBlock, it is considered in-use. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource with the resource id. *)
    status : Reservation_block_status.t option;
        (** Output only. \[Output Only\] Status of the reservation block. *)
    zone : string option;
        (** Output only. \[Output Only\] Zone in which the reservation block resides. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?count:int ->
    ?creation_timestamp:string ->
    ?health_info:Reservation_block_health_info.t ->
    ?id:int64 ->
    ?in_use_count:int ->
    ?in_use_host_count:int ->
    ?kind:string ->
    ?name:string ->
    ?physical_topology:Reservation_block_physical_topology.t ->
    ?reservation_maintenance:Group_maintenance_info.t ->
    ?reservation_sub_block_count:int ->
    ?reservation_sub_block_in_use_count:int ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?status:Reservation_block_status.t ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Reservation_blocks_get_response *)
module Reservation_blocks_get_response : sig
  type t = {
    resource : Reservation_block.t option;
        (** Represents a reservation block resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource:Reservation_block.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Reservation_blocks_list_response_warning_code *)
module Reservation_blocks_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Reservation_blocks_list_response_warning.t}.

@canonical Gcloud_compute_v1.Reservation_blocks_list_response_warning_data_item *)
module Reservation_blocks_list_response_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Reservation_blocks_list_response_warning *)
module Reservation_blocks_list_response_warning : sig
  type t = {
    code : Reservation_blocks_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Reservation_blocks_list_response_warning_data_item.t list option;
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
    ?code:Reservation_blocks_list_response_warning_code.t ->
    ?data:Reservation_blocks_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of reservation blocks under a single reservation.

@canonical Gcloud_compute_v1.Reservation_blocks_list_response *)
module Reservation_blocks_list_response : sig
  type t = {
    id : string option;
        (** Unique identifier for the resource; defined by the server. *)
    items : Reservation_block.t list option;
        (** A list of reservation block resources. *)
    kind : string option;
        (** Type of the resource. Alwayscompute#reservationBlock for a list of reservation blocks. Default: [compute#reservationBlock]. *)
    next_page_token : string option;
        (** This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;  (** Server-defined URL for this resource. *)
    warning : Reservation_blocks_list_response_warning.t option;
        (** Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Reservation_block.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Reservation_blocks_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies if all, running or unused hosts are in scope for this request.

@canonical Gcloud_compute_v1.Reservations_blocks_perform_maintenance_request_maintenance_scope *)
module Reservations_blocks_perform_maintenance_request_maintenance_scope : sig
  type t =
    | ALL
        (** Trigger maintenance for all hosts belonging to this reservation irrespective of whether VMs are running on them or not. *)
    | MAINTENANCE_SCOPE_UNSPECIFIED  (** Internal only *)
    | RUNNING_VMS
        (** Trigger maintenance only on the hosts belonging to this reservation which have VMs running on them. *)
    | UNUSED_CAPACITY
        (** Trigger maintenance only on the hosts belonging to this reservation which do not have any VMs running on them. This is not allowed for Standard ExR *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** @canonical Gcloud_compute_v1.Reservations_blocks_perform_maintenance_request *)
module Reservations_blocks_perform_maintenance_request : sig
  type t = {
    maintenance_scope :
      Reservations_blocks_perform_maintenance_request_maintenance_scope.t option;
        (** Specifies if all, running or unused hosts are in scope for this request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?maintenance_scope:
      Reservations_blocks_perform_maintenance_request_maintenance_scope.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

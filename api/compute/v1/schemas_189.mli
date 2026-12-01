(** Schemas (part 189): see {!Gcloud_compute_v1}. *)

(**/**)

module Share_settings = Schemas_51.Share_settings

(**/**)

(** Type of the [physicalTopology] member of {!Gcloud_compute_v1.Reservation_slot_status.t}.

@canonical Gcloud_compute_v1.Reservation_slot_physical_topology *)
module Reservation_slot_physical_topology : sig
  type t = {
    block : string option;
        (** The unique identifier of the capacity block within the cluster. *)
    cluster : string option;
        (** The cluster name of the reservation sub-block. *)
    host : string option;
        (** The unique identifier of the capacity host within the capacity sub-block. *)
    sub_block : string option;
        (** The unique identifier of the capacity sub-block within the capacity block. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?block:string ->
    ?cluster:string ->
    ?host:string ->
    ?sub_block:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The state of the reservation slot.

@canonical Gcloud_compute_v1.Reservation_slot_state *)
module Reservation_slot_state : sig
  type t =
    | ACTIVE  (** The reservation slot has allocated all its resources. *)
    | CREATING
        (** The resources are being allocated for the reservation slot. *)
    | DELETING  (** The reservation slot is currently being deleted. *)
    | STATE_UNSPECIFIED
    | UNAVAILABLE  (** The reservation slot is currently unavailable. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [status] member of {!Gcloud_compute_v1.Reservation_slot.t}.

@canonical Gcloud_compute_v1.Reservation_slot_status *)
module Reservation_slot_status : sig
  type t = {
    physical_topology : Reservation_slot_physical_topology.t option;
        (** Output only. \[Output Only\] The physical topology of the reservation sub-block. *)
    rdma_ip_addresses : string list option;
        (** Output only. The RDMA IP address of the physical host. *)
    running_instances : string list option;
        (** Output only. The URIs of the instances currently running on this slot. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?physical_topology:Reservation_slot_physical_topology.t ->
    ?rdma_ip_addresses:string list ->
    ?running_instances:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a reservation slot resource.

@canonical Gcloud_compute_v1.Reservation_slot *)
module Reservation_slot : sig
  type t = {
    creation_timestamp : string option;
        (** Output only. \[Output Only\] The creation timestamp, formatted asRFC3339 text. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for this resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] The type of resource. Alwayscompute#reservationSlot for reservation slots. Default: [compute#reservationSlot]. *)
    name : string option;
        (** Output only. \[Output Only\] The name of the reservation slot. *)
    physical_topology : Reservation_slot_physical_topology.t option;
        (** Output only. \[Output Only\] The physical topology of the reservation slot.

{b Deprecated.} *)
    self_link : string option;
        (** Output only. \[Output Only\] A server-defined fully-qualified URL for this resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] A server-defined URL for this resource with the resource ID. *)
    share_settings : Share_settings.t option;
        (** Specify share settings to create a shared slot. Set to empty to inherit the share settings from a parent resource. *)
    state : Reservation_slot_state.t option;
        (** Output only. \[Output Only\] The state of the reservation slot. *)
    status : Reservation_slot_status.t option;
        (** Output only. \[Output Only\] The status of the reservation slot. *)
    zone : string option;
        (** Output only. \[Output Only\] The zone in which the reservation slot resides. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?physical_topology:Reservation_slot_physical_topology.t ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?share_settings:Share_settings.t ->
    ?state:Reservation_slot_state.t ->
    ?status:Reservation_slot_status.t ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Reservation_slots_get_response *)
module Reservation_slots_get_response : sig
  type t = {
    resource : Reservation_slot.t option;
        (** Represents a reservation slot resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource:Reservation_slot.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [sbomSelections] member of {!Gcloud_compute_v1.Reservation_slots_get_version_request.t}.

@canonical Gcloud_compute_v1.Reservation_slots_get_version_request_sbom_selections_item *)
module Reservation_slots_get_version_request_sbom_selections_item : sig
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

(** @canonical Gcloud_compute_v1.Reservation_slots_get_version_request *)
module Reservation_slots_get_version_request : sig
  type t = {
    sbom_selections :
      Reservation_slots_get_version_request_sbom_selections_item.t list option;
        (** The SBOM selection to return. Duplicate values in the list will be ignored. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?sbom_selections:
      Reservation_slots_get_version_request_sbom_selections_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Reservation_slots_list_response_warning_code *)
module Reservation_slots_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Reservation_slots_list_response_warning.t}.

@canonical Gcloud_compute_v1.Reservation_slots_list_response_warning_data_item *)
module Reservation_slots_list_response_warning_data_item : sig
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

(** An informational warning message.

@canonical Gcloud_compute_v1.Reservation_slots_list_response_warning *)
module Reservation_slots_list_response_warning : sig
  type t = {
    code : Reservation_slots_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Reservation_slots_list_response_warning_data_item.t list option;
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
    ?code:Reservation_slots_list_response_warning_code.t ->
    ?data:Reservation_slots_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of reservation slots within a single reservation.

@canonical Gcloud_compute_v1.Reservation_slots_list_response *)
module Reservation_slots_list_response : sig
  type t = {
    id : string option;
        (** The unique identifier for the resource; defined by the server. *)
    items : Reservation_slot.t list option;
        (** A list of reservation slot resources. *)
    kind : string option;
        (** The type of resource. Alwayscompute#reservationSlot for a list of reservation slots. Default: [compute#reservationSlot]. *)
    next_page_token : string option;
        (** This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;  (** The server-defined URL for this resource. *)
    warning : Reservation_slots_list_response_warning.t option;
        (** An informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Reservation_slot.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Reservation_slots_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

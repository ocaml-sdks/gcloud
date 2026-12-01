(** Schemas (part 47): see {!Gcloud_compute_v1}. *)

(** Wire endpoints are specific Interconnect connections.

@canonical Gcloud_compute_v1.Wire_endpoint *)
module Wire_endpoint : sig
  type t = { interconnect : string option; vlan_tag : int option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?interconnect:string -> ?vlan_tag:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The configuration of the bandwidth allocation, one of the following:

{ul
{- ALLOCATE_PER_WIRE: configures a separate unmetered bandwidth allocation (and associated charges) for each wire in the group.}
{- SHARED_WITH_WIRE_GROUP: this is the default behavior, which configures one unmetered bandwidth allocation for the wire group. The unmetered bandwidth is divided equally across each wire in the group, but dynamic throttling reallocates unused unmetered bandwidth from unused or underused wires to other wires in the group.}}

@canonical Gcloud_compute_v1.Wire_properties_bandwidth_allocation *)
module Wire_properties_bandwidth_allocation : sig
  type t =
    | ALLOCATE_PER_WIRE
        (** Configures a separate unmetered bandwidth allocation (and associated charges) for each wire in the group. *)
    | SHARED_WITH_WIRE_GROUP
        (** This is the default behavior. Configures one unmetered bandwidth allocation for the wire group. The unmetered bandwidth is divided equally across each wire in the group, but dynamic throttling reallocates unused unmetered bandwidth from unused or underused wires to other wires in the group. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Response when a fault is detected in a pseudowire:

{ul
{- NONE: default.}
{- DISABLE_PORT: set the port line protocol down when inline probes detect a fault. This setting is only permitted on port mode pseudowires.}}

@canonical Gcloud_compute_v1.Wire_properties_fault_response *)
module Wire_properties_fault_response : sig
  type t =
    | DISABLE_PORT
        (** Set the port line protocol down when inline probes detect a fault. This setting is only permitted on port mode pseudowires. *)
    | NONE  (** Default. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The flow management configuration for the wire.

@canonical Gcloud_compute_v1.Wire_properties_flow_management *)
module Wire_properties_flow_management : sig
  type t =
    | DYNAMIC_PATH  (** The wire uses dynamic paths. *)
    | FIXED_PATH  (** The wire uses fixed paths. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The properties of a wire.

@canonical Gcloud_compute_v1.Wire_properties *)
module Wire_properties : sig
  type t = {
    bandwidth_allocation : Wire_properties_bandwidth_allocation.t option;
        (** The configuration of the bandwidth allocation, one of the following:

{ul
{- ALLOCATE_PER_WIRE: configures a separate unmetered bandwidth allocation (and associated charges) for each wire in the group.}
{- SHARED_WITH_WIRE_GROUP: this is the default behavior, which configures one unmetered bandwidth allocation for the wire group. The unmetered bandwidth is divided equally across each wire in the group, but dynamic throttling reallocates unused unmetered bandwidth from unused or underused wires to other wires in the group.}} *)
    bandwidth_unmetered : int64 option;
        (** The unmetered bandwidth in Gigabits per second, using decimal units. [10] is 10 Gbps, [100] is 100 Gbps. The bandwidth must be greater than 0. *)
    fault_response : Wire_properties_fault_response.t option;
        (** Response when a fault is detected in a pseudowire:

{ul
{- NONE: default.}
{- DISABLE_PORT: set the port line protocol down when inline probes detect a fault. This setting is only permitted on port mode pseudowires.}} *)
    flow_management : Wire_properties_flow_management.t option;
        (** The flow management configuration for the wire. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bandwidth_allocation:Wire_properties_bandwidth_allocation.t ->
    ?bandwidth_unmetered:int64 ->
    ?fault_response:Wire_properties_fault_response.t ->
    ?flow_management:Wire_properties_flow_management.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A pseudowire that connects two Interconnect connections.

@canonical Gcloud_compute_v1.Wire *)
module Wire : sig
  type t = {
    admin_enabled : bool option;
        (** Output only. \[Output Only\] Indicates whether the wire is enabled. When false, the wire is disabled. When true and when the wire group of the wire is also enabled, the wire is enabled. Defaults to true. *)
    endpoints : Wire_endpoint.t list option;
        (** Output only. Wire endpoints are specific Interconnect connections. *)
    label : string option;
        (** Output only. \[Output Only\] A label that identifies the wire. The format of this label combines the existing labels of the wire group endpoints and Interconnect connections used by this wire in alphabetical order as follows: [ENDPOINT_A+CONNECTION_A1,ENDPOINT_B+CONNECTION_B1], where:

{ul
{- ENDPOINT_A and ENDPOINT_B: are the labels that you entered as map keys when you specified the wire group endpoint objects.}
{- CONNECTION_A1 and CONNECTION_B1: are the labels that you entered as map keys when you specified the wire group Interconnect objects.}} *)
    wire_properties : Wire_properties.t option;
        (** Output only. \[Output Only\] Properties of the wire. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?admin_enabled:bool ->
    ?endpoints:Wire_endpoint.t list ->
    ?label:string ->
    ?wire_properties:Wire_properties.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The redundant Interconnect connections for this endpoint.

@canonical Gcloud_compute_v1.Wire_group_endpoint_interconnect *)
module Wire_group_endpoint_interconnect : sig
  type t = {
    interconnect : string option;
        (** Required. An Interconnect connection. You can specify the connection as a partial or full URL. If the connection is in a different project from the cross-site network, use a format that specifies the project. See the following examples of partial and full URLs:

{[
  global/interconnects/NAME


   projects/PROJECT_ID/global/interconnects/NAME

- https://compute.googleapis.com/compute/projects/PROJECT_ID/global/interconnects/NAME
]} *)
    vlan_tags : int list option;
        (** Required. To configure the wire group for VLAN mode, enter a VLAN tag, which is a number from [2] to [4093]. You can autoallocate a tag by entering [0]. To configure the wire group for port mode, enter [-1]. Review the following guidelines:

{ul
{- A VLAN tag must be unique for an Interconnect connection across all attachments and wire groups.}
{- Both endpoints of a wire must use the same VLAN tag value.}
{- Single wire and redundant type wire groups must have only one VLAN tag.}
{- Port mode pseudowires must have a single VLAN tag with a value of [-1] for both endpoints.}
{- Box and cross type wire groups must have two VLAN tags. The first is for the same-zone pseudowire, and the second is for the cross-zone pseudowire.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?interconnect:string -> ?vlan_tags:int list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A logical endpoint for the wire group. An endpoint represents a metro that contains redundant Interconnect connections. A wire group is created between two endpoints.

@canonical Gcloud_compute_v1.Wire_group_endpoint *)
module Wire_group_endpoint : sig
  type t = {
    interconnects :
      Wire_group_endpoint_interconnect.t Gcloud_runtime.String_map.t option;
        (** A map that contains the redundant Interconnect connections. Specify key-value pairs for the map as follows:

{ul
{- Key: an RFC1035 user-specified label.}
{- Value: an Interconnect object.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?interconnects:
      Wire_group_endpoint_interconnect.t Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Topology details for a single wire group endpoint.

@canonical Gcloud_compute_v1.Wire_group_topology_endpoint *)
module Wire_group_topology_endpoint : sig
  type t = {
    city : string option;
        (** Output only. The InterconnectLocation.city (metropolitan area designator) that all interconnects are located in. *)
    label : string option;
        (** Output only. Endpoint label from the wire group. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?city:string -> ?label:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Topology details for the wire group.

@canonical Gcloud_compute_v1.Wire_group_topology *)
module Wire_group_topology : sig
  type t = {
    endpoints : Wire_group_topology_endpoint.t list option;
        (** Output only. Topology details for all endpoints in the wire group. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?endpoints:Wire_group_topology_endpoint.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A resource that represents a group of redundant wires.

@canonical Gcloud_compute_v1.Wire_group *)
module Wire_group : sig
  type t = {
    admin_enabled : bool option;
        (** Indicates whether the wires in the wire group are enabled. When false, the wires in the wire group are disabled. When true and when there is simultaneously no wire-specific override of [adminEnabled] to false, a given wire is enabled. Defaults to true. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of the wire group. *)
    endpoints : Wire_group_endpoint.t Gcloud_runtime.String_map.t option;
        (** A map that contains the logical endpoints of the wire group. Specify key-value pairs for the map as follows:

{ul
{- Key: an RFC1035 user-specified label.}
{- Value: an Endpoint object.}} *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource type. The server generates this identifier. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#wireGroups for wire groups. Default: [compute#wireGroup]. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    reconciling : bool option;
        (** Output only. \[Output Only\] Indicates whether there are wire changes yet to be processed. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    topology : Wire_group_topology.t option;
        (** Output only. Topology details for the wire group configuration. *)
    wire_properties : Wire_properties.t option;
        (** Properties for all wires in the wire group. *)
    wires : Wire.t list option;
        (** Output only. The single/redundant wire(s) managed by the wire group. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?admin_enabled:bool ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?endpoints:Wire_group_endpoint.t Gcloud_runtime.String_map.t ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?reconciling:bool ->
    ?self_link:string ->
    ?topology:Wire_group_topology.t ->
    ?wire_properties:Wire_properties.t ->
    ?wires:Wire.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Wire_group_list_warning_code *)
module Wire_group_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Wire_group_list_warning.t}.

@canonical Gcloud_compute_v1.Wire_group_list_warning_data_item *)
module Wire_group_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Wire_group_list_warning *)
module Wire_group_list_warning : sig
  type t = {
    code : Wire_group_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Wire_group_list_warning_data_item.t list option;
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
    ?code:Wire_group_list_warning_code.t ->
    ?data:Wire_group_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response for the list request.

@canonical Gcloud_compute_v1.Wire_group_list *)
module Wire_group_list : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Wire_group.t list option;  (** A list of wire group resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#wireGroups for wire groups. Default: [compute#wireGroup]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. end_interface: MixerListResponseWithEtagBuilder *)
    warning : Wire_group_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Wire_group.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Wire_group_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

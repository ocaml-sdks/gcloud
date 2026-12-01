(** Schemas (part 112): see {!Gcloud_compute_v1}. *)

(**/**)

module Interconnect_attachment_configuration_constraints =
  Schemas_101.Interconnect_attachment_configuration_constraints

(**/**)

(** Output only. \[Output Only\] Port pair remote location constraints, which can take one of the following values: PORT_PAIR_UNCONSTRAINED_REMOTE_LOCATION, PORT_PAIR_MATCHING_REMOTE_LOCATION.

Google Cloud API refers only to individual ports, but the UI uses this field when ordering a pair of ports, to prevent users from accidentally ordering something that is incompatible with their cloud provider. Specifically, when ordering a redundant pair of Cross-Cloud Interconnect ports, and one of them uses a remote location with portPairMatchingRemoteLocation set to matching, the UI requires that both ports use the same remote location.

@canonical Gcloud_compute_v1.Interconnect_remote_location_constraints_port_pair_remote_location *)
module Interconnect_remote_location_constraints_port_pair_remote_location : sig
  type t =
    | PORT_PAIR_MATCHING_REMOTE_LOCATION
        (** If PORT_PAIR_MATCHING_REMOTE_LOCATION, the remote cloud provider allocates ports in pairs, and the user should choose the same remote location for both ports. *)
    | PORT_PAIR_UNCONSTRAINED_REMOTE_LOCATION
        (** If PORT_PAIR_UNCONSTRAINED_REMOTE_LOCATION, a user may opt to provision a redundant pair of Cross-Cloud Interconnects using two different remote locations in the same city. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] Port pair VLAN constraints, which can take one of the following values: PORT_PAIR_UNCONSTRAINED_VLAN, PORT_PAIR_MATCHING_VLAN

@canonical Gcloud_compute_v1.Interconnect_remote_location_constraints_port_pair_vlan *)
module Interconnect_remote_location_constraints_port_pair_vlan : sig
  type t =
    | PORT_PAIR_MATCHING_VLAN
        (** If PORT_PAIR_MATCHING_VLAN, the Interconnect for this attachment is part of a pair of ports that should have matching VLAN allocations. This occurs with Cross-Cloud Interconnect to Azure remote locations. While GCP's API does not explicitly group pairs of ports, the UI uses this field to ensure matching VLAN ids when configuring a redundant VLAN pair. *)
    | PORT_PAIR_UNCONSTRAINED_VLAN
        (** PORT_PAIR_UNCONSTRAINED_VLAN means there is no constraint. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [subnetLengthRange] member of {!Gcloud_compute_v1.Interconnect_remote_location_constraints.t}.

@canonical Gcloud_compute_v1.Interconnect_remote_location_constraints_subnet_length_range *)
module Interconnect_remote_location_constraints_subnet_length_range : sig
  type t = { max : int option; min : int option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?max:int -> ?min:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [constraints] member of {!Gcloud_compute_v1.Interconnect_remote_location.t}.

@canonical Gcloud_compute_v1.Interconnect_remote_location_constraints *)
module Interconnect_remote_location_constraints : sig
  type t = {
    port_pair_remote_location :
      Interconnect_remote_location_constraints_port_pair_remote_location.t
      option;
        (** Output only. \[Output Only\] Port pair remote location constraints, which can take one of the following values: PORT_PAIR_UNCONSTRAINED_REMOTE_LOCATION, PORT_PAIR_MATCHING_REMOTE_LOCATION.

Google Cloud API refers only to individual ports, but the UI uses this field when ordering a pair of ports, to prevent users from accidentally ordering something that is incompatible with their cloud provider. Specifically, when ordering a redundant pair of Cross-Cloud Interconnect ports, and one of them uses a remote location with portPairMatchingRemoteLocation set to matching, the UI requires that both ports use the same remote location. *)
    port_pair_vlan :
      Interconnect_remote_location_constraints_port_pair_vlan.t option;
        (** Output only. \[Output Only\] Port pair VLAN constraints, which can take one of the following values: PORT_PAIR_UNCONSTRAINED_VLAN, PORT_PAIR_MATCHING_VLAN *)
    subnet_length_range :
      Interconnect_remote_location_constraints_subnet_length_range.t option;
        (** Output only. \[Output Only\]

\[min-length, max-length\]

The minimum and maximum value (inclusive) for the IPv4 subnet length.

For example, an  interconnectRemoteLocation for Azure has \{min: 30, max: 30\} because Azure requires /30 subnets.

This range specifies the values supported by both cloud providers. Interconnect currently supports /29 and /30 IPv4 subnet lengths. If a remote cloud has no constraint on IPv4 subnet length, the range would thus be \{min: 29, max: 30\}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?port_pair_remote_location:
      Interconnect_remote_location_constraints_port_pair_remote_location.t ->
    ?port_pair_vlan:Interconnect_remote_location_constraints_port_pair_vlan.t ->
    ?subnet_length_range:
      Interconnect_remote_location_constraints_subnet_length_range.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] Continent for this location, which can take one of the following values:

{ul
{- AFRICA}
{- ASIA_PAC}
{- EUROPE}
{- NORTH_AMERICA}
{- SOUTH_AMERICA}}

@canonical Gcloud_compute_v1.Interconnect_remote_location_continent *)
module Interconnect_remote_location_continent : sig
  type t =
    | AFRICA
    | ASIA_PAC
    | EUROPE
    | NORTH_AMERICA
    | SOUTH_AMERICA
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] Link Aggregation Control Protocol (LACP) constraints, which can take one of the following values: LACP_SUPPORTED, LACP_UNSUPPORTED

@canonical Gcloud_compute_v1.Interconnect_remote_location_lacp *)
module Interconnect_remote_location_lacp : sig
  type t =
    | LACP_SUPPORTED
        (** LACP_SUPPORTED: LACP is supported, and enabled by default on the Cross-Cloud Interconnect. *)
    | LACP_UNSUPPORTED
        [@ocaml.doc
          "LACP_UNSUPPORTED: LACP is not supported and is not be enabled on \
           this port. GetDiagnostics shows bundleAggregationType as \
           \"static\". GCP does not support LAGs without LACP, so \
           requestedLinkCount must be 1."]
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [permittedConnections] member of {!Gcloud_compute_v1.Interconnect_remote_location.t}.

@canonical Gcloud_compute_v1.Interconnect_remote_location_permitted_connections *)
module Interconnect_remote_location_permitted_connections : sig
  type t = {
    interconnect_location : string option;
        (** Output only. \[Output Only\] URL of an Interconnect location that is permitted to connect to this Interconnect remote location. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?interconnect_location:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The status of this InterconnectRemoteLocation, which can take one of the following values:

{ul
{- CLOSED: The InterconnectRemoteLocation is closed and is unavailable for provisioning new Cross-Cloud Interconnects.}
{- AVAILABLE: The InterconnectRemoteLocation is available for provisioning new Cross-Cloud Interconnects.}}

@canonical Gcloud_compute_v1.Interconnect_remote_location_status *)
module Interconnect_remote_location_status : sig
  type t =
    | AVAILABLE
        (** The InterconnectRemoteLocation is available for provisioning new Cross-Cloud Interconnects. *)
    | CLOSED
        (** The InterconnectRemoteLocation is closed for provisioning new Cross-Cloud Interconnects. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a Cross-Cloud Interconnect Remote Location resource.

You can use this resource to find remote location details about an Interconnect attachment (VLAN).

@canonical Gcloud_compute_v1.Interconnect_remote_location *)
module Interconnect_remote_location : sig
  type t = {
    address : string option;
        (** Output only. \[Output Only\] The postal address of the Point of Presence, each line in the address is separated by a newline character. *)
    attachment_configuration_constraints :
      Interconnect_attachment_configuration_constraints.t option;
        (** Output only. \[Output Only\] Subset of fields from InterconnectAttachment's |configurationConstraints| field that apply to all attachments for this remote location. *)
    city : string option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] Metropolitan area designator that \
           indicates which city an interconnect is located. For example: \
           \"Chicago, IL\", \"Amsterdam, Netherlands\"."]
    constraints : Interconnect_remote_location_constraints.t option;
        (** Output only. \[Output Only\] Constraints on the parameters for creating Cross-Cloud Interconnect and associated InterconnectAttachments. *)
    continent : Interconnect_remote_location_continent.t option;
        (** Output only. \[Output Only\] Continent for this location, which can take one of the following values:

{ul
{- AFRICA}
{- ASIA_PAC}
{- EUROPE}
{- NORTH_AMERICA}
{- SOUTH_AMERICA}} *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** Output only. \[Output Only\] An optional description of the resource. *)
    facility_provider : string option;
        (** Output only. \[Output Only\] The name of the provider for this facility (e.g., EQUINIX). *)
    facility_provider_facility_id : string option;
        (** Output only. \[Output Only\] A provider-assigned Identifier for this facility (e.g., Ashburn-DC1). *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#interconnectRemoteLocation for interconnect remote locations. Default: [compute#interconnectRemoteLocation]. *)
    lacp : Interconnect_remote_location_lacp.t option;
        (** Output only. \[Output Only\] Link Aggregation Control Protocol (LACP) constraints, which can take one of the following values: LACP_SUPPORTED, LACP_UNSUPPORTED *)
    max_lag_size100_gbps : int option;
        (** Output only. \[Output Only\] The maximum number of 100 Gbps ports supported in a link aggregation group (LAG). When linkType is 100 Gbps, requestedLinkCount cannot exceed max_lag_size_100_gbps. *)
    max_lag_size10_gbps : int option;
        (** Output only. \[Output Only\] The maximum number of 10 Gbps ports supported in a link aggregation group (LAG). When linkType is 10 Gbps, requestedLinkCount cannot exceed max_lag_size_10_gbps. *)
    max_lag_size400_gbps : int option;
        (** Output only. \[Output Only\] The maximum number of 400 Gbps ports supported in a link aggregation group (LAG). When linkType is 400 Gbps, requestedLinkCount cannot exceed max_lag_size_400_gbps. *)
    name : string option;
        (** Output only. \[Output Only\] Name of the resource. *)
    peeringdb_facility_id : string option;
        (** Output only. \[Output Only\] The peeringdb identifier for this facility (corresponding with a netfac type in peeringdb). *)
    permitted_connections :
      Interconnect_remote_location_permitted_connections.t list option;
        (** Output only. \[Output Only\] Permitted connections. *)
    remote_service : string option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] Indicates the service provider \
           present at the remote location. Example values: \"Amazon Web \
           Services\", \"Microsoft Azure\"."]
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    status : Interconnect_remote_location_status.t option;
        (** Output only. \[Output Only\] The status of this InterconnectRemoteLocation, which can take one of the following values:

{ul
{- CLOSED: The InterconnectRemoteLocation is closed and is unavailable for provisioning new Cross-Cloud Interconnects.}
{- AVAILABLE: The InterconnectRemoteLocation is available for provisioning new Cross-Cloud Interconnects.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?address:string ->
    ?attachment_configuration_constraints:
      Interconnect_attachment_configuration_constraints.t ->
    ?city:string ->
    ?constraints:Interconnect_remote_location_constraints.t ->
    ?continent:Interconnect_remote_location_continent.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?facility_provider:string ->
    ?facility_provider_facility_id:string ->
    ?id:int64 ->
    ?kind:string ->
    ?lacp:Interconnect_remote_location_lacp.t ->
    ?max_lag_size100_gbps:int ->
    ?max_lag_size10_gbps:int ->
    ?max_lag_size400_gbps:int ->
    ?name:string ->
    ?peeringdb_facility_id:string ->
    ?permitted_connections:
      Interconnect_remote_location_permitted_connections.t list ->
    ?remote_service:string ->
    ?self_link:string ->
    ?status:Interconnect_remote_location_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Interconnect_remote_location_list_warning_code *)
module Interconnect_remote_location_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Interconnect_remote_location_list_warning.t}.

@canonical Gcloud_compute_v1.Interconnect_remote_location_list_warning_data_item *)
module Interconnect_remote_location_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Interconnect_remote_location_list_warning *)
module Interconnect_remote_location_list_warning : sig
  type t = {
    code : Interconnect_remote_location_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Interconnect_remote_location_list_warning_data_item.t list option;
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
    ?code:Interconnect_remote_location_list_warning_code.t ->
    ?data:Interconnect_remote_location_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response to the list request, and contains a list of interconnect remote locations.

@canonical Gcloud_compute_v1.Interconnect_remote_location_list *)
module Interconnect_remote_location_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Interconnect_remote_location.t list option;
        (** A list of InterconnectRemoteLocation resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#interconnectRemoteLocationList for lists of interconnect remote locations. Default: [compute#interconnectRemoteLocationList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token lets you get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Interconnect_remote_location_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Interconnect_remote_location.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Interconnect_remote_location_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

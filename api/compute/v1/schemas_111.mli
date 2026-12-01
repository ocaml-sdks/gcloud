(** Schemas (part 111): see {!Gcloud_compute_v1}. *)

(** Type of the [availableFeatures] member of {!Gcloud_compute_v1.Interconnect_location.t}.

@canonical Gcloud_compute_v1.Interconnect_location_available_features_item *)
module Interconnect_location_available_features_item : sig
  type t =
    | IF_CROSS_SITE_NETWORK  (** Cross-Site Networking *)
    | IF_L2_FORWARDING  (** L2 Interconnect Attachment Forwarding *)
    | IF_MACSEC  (** Media Access Control security (MACsec) *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [availableLinkTypes] member of {!Gcloud_compute_v1.Interconnect_location.t}.

@canonical Gcloud_compute_v1.Interconnect_location_available_link_types_item *)
module Interconnect_location_available_link_types_item : sig
  type t =
    | LINK_TYPE_ETHERNET_100G_LR  (** 100G Ethernet, LR Optics. *)
    | LINK_TYPE_ETHERNET_10G_LR
        (** 10G Ethernet, LR Optics. \[(rate_bps) =  10000000000\]; *)
    | LINK_TYPE_ETHERNET_400G_LR4  (** 400G Ethernet, LR4 Optics. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] Continent for this location, which can take one of the following values:

{ul
{- AFRICA}
{- ASIA_PAC}
{- EUROPE}
{- NORTH_AMERICA}
{- SOUTH_AMERICA}}

@canonical Gcloud_compute_v1.Interconnect_location_continent *)
module Interconnect_location_continent : sig
  type t =
    | AFRICA
    | ASIA_PAC
    | C_AFRICA
    | C_ASIA_PAC
    | C_EUROPE
    | C_NORTH_AMERICA
    | C_SOUTH_AMERICA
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

(** Information about Cross-Site Interconnect wires which may be created between the containing location and another remote location.

@canonical Gcloud_compute_v1.Interconnect_location_cross_site_interconnect_info *)
module Interconnect_location_cross_site_interconnect_info : sig
  type t = {
    city : string option;
        (** Output only. The remote location for Cross-Site Interconnect wires. This specifies an InterconnectLocation city (metropolitan area designator), which itself may match multiple InterconnectLocations. *)
    max_dynamic_path_bandwidth_gbps : int64 option;
        (** Output only. The maximum unmetered bandwidth for dynamic paths allowable per WireGroup for this metro. *)
    max_fixed_path_bandwidth_gbps : int64 option;
        (** Output only. The maximum unmetered bandwidth for fixed paths allowable per WireGroup for this metro. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?city:string ->
    ?max_dynamic_path_bandwidth_gbps:int64 ->
    ?max_fixed_path_bandwidth_gbps:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Identifies the network presence of this location.

@canonical Gcloud_compute_v1.Interconnect_location_region_info_location_presence *)
module Interconnect_location_region_info_location_presence : sig
  type t =
    | GLOBAL
        (** This region is not in any common network presence with this InterconnectLocation. *)
    | LOCAL_REGION
        (** This region shares the same regional network presence as this InterconnectLocation. *)
    | LP_GLOBAL
        (** \[Deprecated\] This region is not in any common network presence with this InterconnectLocation. *)
    | LP_LOCAL_REGION
        (** \[Deprecated\] This region shares the same regional network presence as this InterconnectLocation. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Information about any potential InterconnectAttachments between an Interconnect at a specific InterconnectLocation, and a specific Cloud Region.

@canonical Gcloud_compute_v1.Interconnect_location_region_info *)
module Interconnect_location_region_info : sig
  type t = {
    expected_rtt_ms : int64 option;
        (** Output only. Expected round-trip time in milliseconds, from this InterconnectLocation to a VM in this region. *)
    l2_forwarding_enabled : bool option;
        (** Output only. Identifies whether L2 Interconnect Attachments can be created in this region for interconnects that are in this location. *)
    location_presence :
      Interconnect_location_region_info_location_presence.t option;
        (** Output only. Identifies the network presence of this location. *)
    region : string option;
        (** Output only. URL for the region of this location. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?expected_rtt_ms:int64 ->
    ?l2_forwarding_enabled:bool ->
    ?location_presence:Interconnect_location_region_info_location_presence.t ->
    ?region:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The status of this InterconnectLocation, which can take one of the following values:

{ul
{- CLOSED: The InterconnectLocation is closed and is unavailable for provisioning new Interconnects.}
{- AVAILABLE: The InterconnectLocation is available for provisioning new Interconnects.}}

@canonical Gcloud_compute_v1.Interconnect_location_status *)
module Interconnect_location_status : sig
  type t =
    | AVAILABLE
        (** The InterconnectLocation is available for provisioning new Interconnects. *)
    | CLOSED
        (** The InterconnectLocation is closed for provisioning new Interconnects. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents an Interconnect Attachment (VLAN) Location resource.

You can use this resource to find location details about an Interconnect attachment (VLAN). For more information about interconnect attachments, read Creating VLAN Attachments.

@canonical Gcloud_compute_v1.Interconnect_location *)
module Interconnect_location : sig
  type t = {
    address : string option;
        (** Output only. \[Output Only\] The postal address of the Point of Presence, each line in the address is separated by a newline character. *)
    availability_zone : string option;
        [@ocaml.doc
          "\\[Output Only\\] Availability zone for this InterconnectLocation. \
           Within a metropolitan area (metro), maintenance will not be \
           simultaneously scheduled in more than one availability zone.  \
           Example: \"zone1\" or \"zone2\"."]
    available_features :
      Interconnect_location_available_features_item.t list option;
        (** \[Output only\] List of features available at this InterconnectLocation, which can take one of the following values:

{ul
{- IF_MACSEC}
{- IF_CROSS_SITE_NETWORK}} *)
    available_link_types :
      Interconnect_location_available_link_types_item.t list option;
        (** \[Output only\] List of link types available at this InterconnectLocation, which can take one of the following values:

{ul
{- LINK_TYPE_ETHERNET_10G_LR}
{- LINK_TYPE_ETHERNET_100G_LR}
{- LINK_TYPE_ETHERNET_400G_LR4}} *)
    city : string option;
        [@ocaml.doc
          "\\[Output Only\\] Metropolitan area designator that indicates which \
           city an interconnect is located. For example: \"Chicago, IL\", \
           \"Amsterdam, Netherlands\"."]
    continent : Interconnect_location_continent.t option;
        (** \[Output Only\] Continent for this location, which can take one of the following values:

{ul
{- AFRICA}
{- ASIA_PAC}
{- EUROPE}
{- NORTH_AMERICA}
{- SOUTH_AMERICA}} *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    cross_site_interconnect_infos :
      Interconnect_location_cross_site_interconnect_info.t list option;
        (** \[Output Only\] A list of InterconnectLocation.CrossSiteInterconnectInfo objects, that describe where Cross-Site Interconnect wires may connect to from this location and associated connection parameters. Cross-Site Interconnect isn't allowed to locations which are not listed. *)
    description : string option;
        (** Output only. \[Output Only\] An optional description of the resource. *)
    facility_provider : string option;
        (** Output only. \[Output Only\] The name of the provider for this facility (e.g., EQUINIX). *)
    facility_provider_facility_id : string option;
        (** Output only. \[Output Only\] A provider-assigned Identifier for this facility (e.g., Ashburn-DC1). *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#interconnectLocation for interconnect locations. Default: [compute#interconnectLocation]. *)
    name : string option;
        (** Output only. \[Output Only\] Name of the resource. *)
    peeringdb_facility_id : string option;
        (** Output only. \[Output Only\] The peeringdb identifier for this facility (corresponding with a netfac type in peeringdb). *)
    region_infos : Interconnect_location_region_info.t list option;
        (** Output only. \[Output Only\] A list of InterconnectLocation.RegionInfo objects, that describe parameters pertaining to the relation between this InterconnectLocation and various Google Cloud regions. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    single_region_production_critical_peer_locations : string list option;
        (** Output only. \[Output Only\] URLs of the other locations that can pair up with this location to support Single-Region 99.99% SLA. E.g. iad-zone1-1 and iad-zone2-5467 are Single-Region 99.99% peer locations of each other. *)
    status : Interconnect_location_status.t option;
        (** \[Output Only\] The status of this InterconnectLocation, which can take one of the following values:

{ul
{- CLOSED: The InterconnectLocation is closed and is unavailable for provisioning new Interconnects.}
{- AVAILABLE: The InterconnectLocation is available for provisioning new Interconnects.}} *)
    supports_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?address:string ->
    ?availability_zone:string ->
    ?available_features:Interconnect_location_available_features_item.t list ->
    ?available_link_types:Interconnect_location_available_link_types_item.t list ->
    ?city:string ->
    ?continent:Interconnect_location_continent.t ->
    ?creation_timestamp:string ->
    ?cross_site_interconnect_infos:
      Interconnect_location_cross_site_interconnect_info.t list ->
    ?description:string ->
    ?facility_provider:string ->
    ?facility_provider_facility_id:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?peeringdb_facility_id:string ->
    ?region_infos:Interconnect_location_region_info.t list ->
    ?self_link:string ->
    ?single_region_production_critical_peer_locations:string list ->
    ?status:Interconnect_location_status.t ->
    ?supports_pzs:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Interconnect_location_list_warning_code *)
module Interconnect_location_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Interconnect_location_list_warning.t}.

@canonical Gcloud_compute_v1.Interconnect_location_list_warning_data_item *)
module Interconnect_location_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Interconnect_location_list_warning *)
module Interconnect_location_list_warning : sig
  type t = {
    code : Interconnect_location_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Interconnect_location_list_warning_data_item.t list option;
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
    ?code:Interconnect_location_list_warning_code.t ->
    ?data:Interconnect_location_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response to the list request, and contains a list of interconnect locations.

@canonical Gcloud_compute_v1.Interconnect_location_list *)
module Interconnect_location_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Interconnect_location.t list option;
        (** A list of InterconnectLocation resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#interconnectLocationList for lists of interconnect locations. Default: [compute#interconnectLocationList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Interconnect_location_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Interconnect_location.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Interconnect_location_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

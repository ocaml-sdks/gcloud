(** Schemas (part 102): see {!Gcloud_compute_v1}. *)

(**/**)

module Interconnect_diagnostics = Schemas_103.Interconnect_diagnostics

(**/**)

(** Type of the [blockerType] member of {!Gcloud_compute_v1.Interconnect_group_configured_topology_capability_intended_capability_blockers.t}.

@canonical Gcloud_compute_v1.Interconnect_group_configured_topology_capability_intended_capability_blockers_blocker_type *)
module
  Interconnect_group_configured_topology_capability_intended_capability_blockers_blocker_type : sig
  type t =
    | INCOMPATIBLE_METROS
    | NOT_AVAILABLE
    | NO_INTERCONNECTS
    | NO_INTERCONNECTS_IN_METRO_AND_ZONE
    | OTHER
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] Reasons why configuration.topologyCapability.sla differs from intent.topologyCapability. This list is empty if and only if those are the same.

@canonical Gcloud_compute_v1.Interconnect_group_configured_topology_capability_intended_capability_blockers *)
module
  Interconnect_group_configured_topology_capability_intended_capability_blockers : sig
  type t = {
    blocker_type :
      Interconnect_group_configured_topology_capability_intended_capability_blockers_blocker_type
      .t
      option;
    documentation_link : string option;
        (** Output only. \[Output Only\] The url of Google Cloud public documentation explaining this requirement. This is set for every type of requirement. *)
    explanation : string option;
        (** Output only. \[Output Only\] A human-readable explanation of this requirement and why it's not met. This is set for every type of requirement. *)
    facilities : string list option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] Facilities used to explain this \
           blocker in more detail. Like \
           physicalStructure.metros.facilities.facility, this is a numeric \
           string like \"5467\"."]
    interconnects : string list option;
        (** Output only. \[Output Only\] Interconnects used to explain this blocker in more detail. *)
    metros : string list option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] Metros used to explain this blocker \
           in more detail. These are three-letter lowercase strings like \
           \"iad\". A blocker like INCOMPATIBLE_METROS will specify the \
           problematic metros in this field."]
    zones : string list option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] Zones used to explain this blocker \
           in more detail. Zone names are \"zone1\" and/or \"zone2\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?blocker_type:
      Interconnect_group_configured_topology_capability_intended_capability_blockers_blocker_type
      .t ->
    ?documentation_link:string ->
    ?explanation:string ->
    ?facilities:string list ->
    ?interconnects:string list ->
    ?metros:string list ->
    ?zones:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [supportedSla] member of {!Gcloud_compute_v1.Interconnect_group_configured_topology_capability.t}.

@canonical Gcloud_compute_v1.Interconnect_group_configured_topology_capability_supported_sla *)
module Interconnect_group_configured_topology_capability_supported_sla : sig
  type t =
    | NO_SLA
    | PRODUCTION_CRITICAL
    | PRODUCTION_NON_CRITICAL
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] How reliable this topology is configured to be, and why this group does or does not meet the requirements for the intended capability.

@canonical Gcloud_compute_v1.Interconnect_group_configured_topology_capability *)
module Interconnect_group_configured_topology_capability : sig
  type t = {
    intended_capability_blockers :
      Interconnect_group_configured_topology_capability_intended_capability_blockers
      .t
      list
      option;
    supported_sla :
      Interconnect_group_configured_topology_capability_supported_sla.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?intended_capability_blockers:
      Interconnect_group_configured_topology_capability_intended_capability_blockers
      .t
      list ->
    ?supported_sla:
      Interconnect_group_configured_topology_capability_supported_sla.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The status of the group as configured. This has the same structure as the operational field reported by the OperationalStatus method, but does not take into account the operational status of each resource.

@canonical Gcloud_compute_v1.Interconnect_group_configured *)
module Interconnect_group_configured : sig
  type t = {
    topology_capability :
      Interconnect_group_configured_topology_capability.t option;
        (** \[Output Only\] How reliable this topology is configured to be, and why this group does or does not meet the requirements for the intended capability. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?topology_capability:Interconnect_group_configured_topology_capability.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [topologyCapability] member of {!Gcloud_compute_v1.Interconnect_group_intent.t}.

@canonical Gcloud_compute_v1.Interconnect_group_intent_topology_capability *)
module Interconnect_group_intent_topology_capability : sig
  type t =
    | NO_SLA
    | PRODUCTION_CRITICAL
    | PRODUCTION_NON_CRITICAL
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The user's intent for this group. This is the only required field besides the name that must be specified on group creation.

@canonical Gcloud_compute_v1.Interconnect_group_intent *)
module Interconnect_group_intent : sig
  type t = {
    topology_capability : Interconnect_group_intent_topology_capability.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?topology_capability:Interconnect_group_intent_topology_capability.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** An Interconnect in this InterconnectGroup.

@canonical Gcloud_compute_v1.Interconnect_group_interconnect *)
module Interconnect_group_interconnect : sig
  type t = {
    interconnect : string option;
        (** The URL of an Interconnect in this group. All Interconnects in the group are unique. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?interconnect:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The zones that Interconnects in this facility are present in.

@canonical Gcloud_compute_v1.Interconnect_group_physical_structure_metros_facilities_zones *)
module Interconnect_group_physical_structure_metros_facilities_zones : sig
  type t = {
    interconnects : string list option;
        (** Output only. \[Output Only\] URLs of Interconnects in this redundancy group in the given metro, facility, and zone. *)
    zone : string option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] The name of the zone, either \
           \"zone1\" or \"zone2\". This is the second component of the \
           location of Interconnects in this facility."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?interconnects:string list -> ?zone:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The facilities Interconnects in this metro are present in.

@canonical Gcloud_compute_v1.Interconnect_group_physical_structure_metros_facilities *)
module Interconnect_group_physical_structure_metros_facilities : sig
  type t = {
    facility : string option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] The ID of this facility, as a \
           numeric string like \"5467\". This is the third component of the \
           location of Interconnects in this facility."]
    zones :
      Interconnect_group_physical_structure_metros_facilities_zones.t list
      option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?facility:string ->
    ?zones:Interconnect_group_physical_structure_metros_facilities_zones.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The metros Interconnects in this group are in.

@canonical Gcloud_compute_v1.Interconnect_group_physical_structure_metros *)
module Interconnect_group_physical_structure_metros : sig
  type t = {
    facilities :
      Interconnect_group_physical_structure_metros_facilities.t list option;
    metro : string option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] The name of the metro, as a \
           three-letter lowercase string like \"iad\". This is the first \
           component of the location of Interconnects underneath this."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?facilities:Interconnect_group_physical_structure_metros_facilities.t list ->
    ?metro:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] An analysis of the physical layout of Interconnects in this group. Every Interconnect in the group is shown once in this structure.

@canonical Gcloud_compute_v1.Interconnect_group_physical_structure *)
module Interconnect_group_physical_structure : sig
  type t = {
    metros : Interconnect_group_physical_structure_metros.t list option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?metros:Interconnect_group_physical_structure_metros.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An interconnect group resource allows customers to create, analyze, and expand their redundant connections.

@canonical Gcloud_compute_v1.Interconnect_group *)
module Interconnect_group : sig
  type t = {
    configured : Interconnect_group_configured.t option;
        (** \[Output Only\] The status of the group as configured. This has the same structure as the operational field reported by the OperationalStatus method, but does not take into account the operational status of each resource. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    etag : string option;
        (** Opaque system-generated token that uniquely identifies the configuration. If provided when patching a configuration in update mode, the provided token must match the current token or the update is rejected. This provides a reliable means of doing read-modify-write (optimistic locking) as described by AIP 154. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource type. The server generates this identifier. *)
    intent : Interconnect_group_intent.t option;
        (** The user's intent for this group. This is the only required field besides the name that must be specified on group creation. *)
    interconnects :
      Interconnect_group_interconnect.t Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Interconnects in the InterconnectGroup. Keys are arbitrary \
           user-specified strings. Users are encouraged, but not required, to \
           use their preferred format for resource links as keys. Note that \
           there are add-members and remove-members methods in gcloud. The \
           size of this map is limited by an \"Interconnects per group\" \
           quota."]
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#InterconnectGroup Default: [compute#InterconnectGroup]. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    physical_structure : Interconnect_group_physical_structure.t option;
        (** \[Output Only\] An analysis of the physical layout of Interconnects in this group. Every Interconnect in the group is shown once in this structure. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?configured:Interconnect_group_configured.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?etag:string ->
    ?id:int64 ->
    ?intent:Interconnect_group_intent.t ->
    ?interconnects:Interconnect_group_interconnect.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?name:string ->
    ?physical_structure:Interconnect_group_physical_structure.t ->
    ?self_link:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** How to behave when configured.topologyCapability.supportedSLA would not equal intent.topologyCapability after this call.

@canonical Gcloud_compute_v1.Interconnect_groups_create_members_intent_mismatch_behavior *)
module Interconnect_groups_create_members_intent_mismatch_behavior : sig
  type t =
    | CREATE
    | REJECT
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of interconnect, which can take one of the following values:

{ul
{- PARTNER: A partner-managed interconnection shared between customers though a partner.}
{- DEDICATED: A dedicated physical interconnection with the customer.}}

Note that a value IT_PRIVATE has been deprecated in favor of DEDICATED.

@canonical Gcloud_compute_v1.Interconnect_groups_create_members_interconnect_input_interconnect_type *)
module Interconnect_groups_create_members_interconnect_input_interconnect_type : sig
  type t =
    | DEDICATED  (** A dedicated physical interconnection with the customer. *)
    | IT_PRIVATE
        (** \[Deprecated\] A private, physical interconnection with the customer. *)
    | PARTNER
        (** A partner-managed interconnection shared between customers via partner. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of link requested, which can take one of the following values:

{ul
{- LINK_TYPE_ETHERNET_10G_LR: A 10G Ethernet with LR optics}
{- LINK_TYPE_ETHERNET_100G_LR: A 100G Ethernet with LR optics.}
{- LINK_TYPE_ETHERNET_400G_LR4: A 400G Ethernet with LR4 optics.}}

Note that this field indicates the speed of each of the links in the bundle, not the speed of the entire bundle.

@canonical Gcloud_compute_v1.Interconnect_groups_create_members_interconnect_input_link_type *)
module Interconnect_groups_create_members_interconnect_input_link_type : sig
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

(** Type of the [requestedFeatures] member of {!Gcloud_compute_v1.Interconnect_groups_create_members_interconnect_input.t}.

@canonical Gcloud_compute_v1.Interconnect_groups_create_members_interconnect_input_requested_features_item *)
module
  Interconnect_groups_create_members_interconnect_input_requested_features_item : sig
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

(** Type of the [interconnects] member of {!Gcloud_compute_v1.Interconnect_groups_create_members.t}.

@canonical Gcloud_compute_v1.Interconnect_groups_create_members_interconnect_input *)
module Interconnect_groups_create_members_interconnect_input : sig
  type t = {
    admin_enabled : bool option;
        (** Administrative status of the interconnect. When this is set to true, the Interconnect is functional and can carry traffic. When set to false, no packets can be carried over the interconnect and no BGP routes are exchanged over it. By default, the status is set to true. *)
    customer_name : string option;
        (** Customer name, to put in the Letter of Authorization as the party authorized to request a crossconnect. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    facility : string option;
        [@ocaml.doc
          "A zone-free location to use for all Interconnects created in this \
           call, like \"iad-1234\"."]
    interconnect_type :
      Interconnect_groups_create_members_interconnect_input_interconnect_type.t
      option;
        (** Type of interconnect, which can take one of the following values:

{ul
{- PARTNER: A partner-managed interconnection shared between customers though a partner.}
{- DEDICATED: A dedicated physical interconnection with the customer.}}

Note that a value IT_PRIVATE has been deprecated in favor of DEDICATED. *)
    link_type :
      Interconnect_groups_create_members_interconnect_input_link_type.t option;
        (** Type of link requested, which can take one of the following values:

{ul
{- LINK_TYPE_ETHERNET_10G_LR: A 10G Ethernet with LR optics}
{- LINK_TYPE_ETHERNET_100G_LR: A 100G Ethernet with LR optics.}
{- LINK_TYPE_ETHERNET_400G_LR4: A 400G Ethernet with LR4 optics.}}

Note that this field indicates the speed of each of the links in the bundle, not the speed of the entire bundle. *)
    name : string option;
        (** Name of the Interconnects to be created. This must be specified on the template and/or on each individual interconnect. The name, if not empty, must be 1-63 characters long, and comply with RFC1035. Specifically, any nonempty name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. *)
    noc_contact_email : string option;
        (** Email address to contact the customer NOC for operations and maintenance notifications regarding this Interconnect. If specified, this will be used for notifications in addition to all other forms described, such as Cloud Monitoring logs alerting and Cloud Notifications. This field is required for users who sign up for Cloud Interconnect using workforce identity federation. *)
    remote_location : string option;
        (** Indicates that this is a Cross-Cloud Interconnect. This field specifies the location outside of Google's network that the interconnect is connected to. *)
    requested_features :
      Interconnect_groups_create_members_interconnect_input_requested_features_item
      .t
      list
      option;
        (** Optional. List of features requested for this Interconnect connection, which can take one of the following values:

{ul
{- IF_MACSEC: If specified, then the connection is created on MACsec capable hardware ports. If not specified, non-MACsec capable ports will also be considered.}
{- IF_CROSS_SITE_NETWORK: If specified, then the connection is created exclusively for Cross-Site Networking. The connection can not be used for Cross-Site Networking unless this feature is specified.}} *)
    requested_link_count : int option;
        (** Target number of physical links in the link bundle, as requested by the customer. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?admin_enabled:bool ->
    ?customer_name:string ->
    ?description:string ->
    ?facility:string ->
    ?interconnect_type:
      Interconnect_groups_create_members_interconnect_input_interconnect_type.t ->
    ?link_type:Interconnect_groups_create_members_interconnect_input_link_type.t ->
    ?name:string ->
    ?noc_contact_email:string ->
    ?remote_location:string ->
    ?requested_features:
      Interconnect_groups_create_members_interconnect_input_requested_features_item
      .t
      list ->
    ?requested_link_count:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [request] member of {!Gcloud_compute_v1.Interconnect_groups_create_members_request.t}.

@canonical Gcloud_compute_v1.Interconnect_groups_create_members *)
module Interconnect_groups_create_members : sig
  type t = {
    intent_mismatch_behavior :
      Interconnect_groups_create_members_intent_mismatch_behavior.t option;
        (** How to behave when configured.topologyCapability.supportedSLA would not equal intent.topologyCapability after this call. *)
    interconnects :
      Interconnect_groups_create_members_interconnect_input.t list option;
    template_interconnect :
      Interconnect_groups_create_members_interconnect_input.t option;
        (** Parameters for the Interconnects to create. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?intent_mismatch_behavior:
      Interconnect_groups_create_members_intent_mismatch_behavior.t ->
    ?interconnects:Interconnect_groups_create_members_interconnect_input.t list ->
    ?template_interconnect:
      Interconnect_groups_create_members_interconnect_input.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Interconnect_groups_create_members_request *)
module Interconnect_groups_create_members_request : sig
  type t = { request : Interconnect_groups_create_members.t option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?request:Interconnect_groups_create_members.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Summarizes the status of the group.

@canonical Gcloud_compute_v1.Interconnect_groups_operational_status_group_status *)
module Interconnect_groups_operational_status_group_status : sig
  type t =
    | DEGRADED
    | FULLY_DOWN
    | FULLY_UP
    | GROUPS_STATUS_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. Whether this interconnect is participating in the redundant configuration.

@canonical Gcloud_compute_v1.Interconnect_groups_operational_status_interconnect_status_is_active *)
module Interconnect_groups_operational_status_interconnect_status_is_active : sig
  type t =
    | ACTIVE
    | INACTIVE
    | IS_ACTIVE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The status of one Interconnect in the group. The order is arbitrary.

@canonical Gcloud_compute_v1.Interconnect_groups_operational_status_interconnect_status *)
module Interconnect_groups_operational_status_interconnect_status : sig
  type t = {
    admin_enabled : bool option;
        (** Output only. Whether the Interconnect is enabled. *)
    diagnostics : Interconnect_diagnostics.t option;
        (** Output only. The diagnostics of the Interconnect, as returned by the existing get-diagnostics method. *)
    interconnect : string option;
        (** Output only. The URL of the Interconnect being described. *)
    is_active :
      Interconnect_groups_operational_status_interconnect_status_is_active.t
      option;
        (** Output only. Whether this interconnect is participating in the redundant configuration. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?admin_enabled:bool ->
    ?diagnostics:Interconnect_diagnostics.t ->
    ?interconnect:string ->
    ?is_active:
      Interconnect_groups_operational_status_interconnect_status_is_active.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request to get the status of the interconnect group with extra detail.

@canonical Gcloud_compute_v1.Interconnect_groups_operational_status *)
module Interconnect_groups_operational_status : sig
  type t = {
    configured : Interconnect_group_configured.t option;
        (** Output only. The configuration analysis, as returned by Get. *)
    group_status : Interconnect_groups_operational_status_group_status.t option;
        (** Output only. Summarizes the status of the group. *)
    intent : Interconnect_group_intent.t option;
        (** Output only. The intent of the resource, as returned by Get. *)
    interconnect_statuses :
      Interconnect_groups_operational_status_interconnect_status.t list option;
    operational : Interconnect_group_configured.t option;
        (** Output only. The operational state of the group, including only active Interconnects. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?configured:Interconnect_group_configured.t ->
    ?group_status:Interconnect_groups_operational_status_group_status.t ->
    ?intent:Interconnect_group_intent.t ->
    ?interconnect_statuses:
      Interconnect_groups_operational_status_interconnect_status.t list ->
    ?operational:Interconnect_group_configured.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response for the InterconnectGroupsGetOperationalStatusResponse.

@canonical Gcloud_compute_v1.Interconnect_groups_get_operational_status_response *)
module Interconnect_groups_get_operational_status_response : sig
  type t = {
    etag : string option;
    result : Interconnect_groups_operational_status.t option;
        (** Request to get the status of the interconnect group with extra detail. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?result:Interconnect_groups_operational_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Interconnect_groups_list_response_warning_code *)
module Interconnect_groups_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Interconnect_groups_list_response_warning.t}.

@canonical Gcloud_compute_v1.Interconnect_groups_list_response_warning_data_item *)
module Interconnect_groups_list_response_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Interconnect_groups_list_response_warning *)
module Interconnect_groups_list_response_warning : sig
  type t = {
    code : Interconnect_groups_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Interconnect_groups_list_response_warning_data_item.t list option;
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
    ?code:Interconnect_groups_list_response_warning_code.t ->
    ?data:Interconnect_groups_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Interconnect_groups_list_response *)
module Interconnect_groups_list_response : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Interconnect_group.t list option;
        (** A list of InterconnectGroup resources. *)
    kind : string option;  (** Default: [compute#InterconnectGroup]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. end_interface: MixerListResponseWithEtagBuilder *)
    warning : Interconnect_groups_list_response_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Interconnect_group.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Interconnect_groups_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

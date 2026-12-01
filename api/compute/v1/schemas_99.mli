(** Schemas (part 99): see {!Gcloud_compute_v1}. *)

(** An Attachment in this AttachmentGroup.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_attachment *)
module Interconnect_attachment_group_attachment : sig
  type t = { attachment : string option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?attachment:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [effectiveSla] member of {!Gcloud_compute_v1.Interconnect_attachment_group_configured_availability_sla.t}.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_configured_availability_sla_effective_sla *)
module Interconnect_attachment_group_configured_availability_sla_effective_sla : sig
  type t =
    | EFFECTIVE_SLA_UNSPECIFIED
    | NO_SLA
    | PRODUCTION_CRITICAL
    | PRODUCTION_NON_CRITICAL
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [blockerType] member of {!Gcloud_compute_v1.Interconnect_attachment_group_configured_availability_sla_intended_sla_blockers.t}.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_configured_availability_sla_intended_sla_blockers_blocker_type *)
module
  Interconnect_attachment_group_configured_availability_sla_intended_sla_blockers_blocker_type : sig
  type t =
    | BLOCKER_TYPE_UNSPECIFIED
    | INCOMPATIBLE_METROS
    | INCOMPATIBLE_REGIONS
    | MISSING_GLOBAL_ROUTING
    | NO_ATTACHMENTS
    | NO_ATTACHMENTS_IN_METRO_AND_ZONE
    | OTHER
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] Reasons why configuration.availabilitySLA.sla differs from intent.availabilitySLA. This list is empty if and only if those are the same.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_configured_availability_sla_intended_sla_blockers *)
module
  Interconnect_attachment_group_configured_availability_sla_intended_sla_blockers : sig
  type t = {
    attachments : string list option;
        (** Output only. \[Output Only\] URLs of any particular Attachments to explain this blocker in more detail. *)
    blocker_type :
      Interconnect_attachment_group_configured_availability_sla_intended_sla_blockers_blocker_type
      .t
      option;
    documentation_link : string option;
        (** Output only. \[Output Only\] The url of Google Cloud public documentation explaining this requirement. This is set for every type of requirement. *)
    explanation : string option;
        (** Output only. \[Output Only\] A human-readable explanation of this requirement and why it's not met. This is set for every type of requirement. *)
    metros : string list option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] Metros used to explain this blocker \
           in more detail. These are three-letter lowercase strings like \
           \"iad\". This will be set for some blockers (like \
           NO_ATTACHMENTS_IN_METRO_AND_ZONE) but does not apply to others."]
    regions : string list option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] Regions used to explain this blocker \
           in more detail. These are region names formatted like \
           \"us-central1\". This will be set for some blockers (like \
           INCOMPATIBLE_REGIONS) but does not apply to others."]
    zones : string list option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] Zones used to explain this blocker \
           in more detail. Format is \"zone1\" and/or \"zone2\". This will be \
           set for some blockers (like  MISSING_ZONE) but does not apply to \
           others."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attachments:string list ->
    ?blocker_type:
      Interconnect_attachment_group_configured_availability_sla_intended_sla_blockers_blocker_type
      .t ->
    ?documentation_link:string ->
    ?explanation:string ->
    ?metros:string list ->
    ?regions:string list ->
    ?zones:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] Which SLA this group is configured to support, and why this group does or does not meet that SLA's requirements.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_configured_availability_sla *)
module Interconnect_attachment_group_configured_availability_sla : sig
  type t = {
    effective_sla :
      Interconnect_attachment_group_configured_availability_sla_effective_sla.t
      option;
    intended_sla_blockers :
      Interconnect_attachment_group_configured_availability_sla_intended_sla_blockers
      .t
      list
      option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?effective_sla:
      Interconnect_attachment_group_configured_availability_sla_effective_sla.t ->
    ?intended_sla_blockers:
      Interconnect_attachment_group_configured_availability_sla_intended_sla_blockers
      .t
      list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The redundancy this group is configured to support. The way a user queries what SLA their Attachment gets is by looking at this field of the Attachment's AttachmentGroup.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_configured *)
module Interconnect_attachment_group_configured : sig
  type t = {
    availability_sla :
      Interconnect_attachment_group_configured_availability_sla.t option;
        (** \[Output Only\] Which SLA this group is configured to support, and why this group does or does not meet that SLA's requirements. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?availability_sla:
      Interconnect_attachment_group_configured_availability_sla.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [availabilitySla] member of {!Gcloud_compute_v1.Interconnect_attachment_group_intent.t}.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_intent_availability_sla *)
module Interconnect_attachment_group_intent_availability_sla : sig
  type t =
    | AVAILABILITY_SLA_UNSPECIFIED
    | NO_SLA
    | PRODUCTION_CRITICAL
    | PRODUCTION_NON_CRITICAL
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The user's intent for this AttachmentGroup. This is the only required field besides the name that must be specified on group creation.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_intent *)
module Interconnect_attachment_group_intent : sig
  type t = {
    availability_sla :
      Interconnect_attachment_group_intent_availability_sla.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?availability_sla:Interconnect_attachment_group_intent_availability_sla.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The zones that Attachments in this group are present in, in the given facilities.  This is inherited from their Interconnects.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_logical_structure_region_metro_facility_zone *)
module
  Interconnect_attachment_group_logical_structure_region_metro_facility_zone : sig
  type t = {
    attachments : string list option;
        (** Output only. \[Output Only\] URLs of Attachments in the given zone, to the given region, on Interconnects in the given facility and metro. Every Attachment in the AG has such an entry. *)
    zone : string option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] The name of a zone, either \"zone1\" \
           or \"zone2\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?attachments:string list -> ?zone:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The facilities used for this group's Attachments' Interconnects.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_logical_structure_region_metro_facility *)
module Interconnect_attachment_group_logical_structure_region_metro_facility : sig
  type t = {
    facility : string option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] The name of a facility, like \
           \"iad-1234\"."]
    zones :
      Interconnect_attachment_group_logical_structure_region_metro_facility_zone
      .t
      list
      option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?facility:string ->
    ?zones:
      Interconnect_attachment_group_logical_structure_region_metro_facility_zone
      .t
      list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The metros of Attachments in this group in this region.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_logical_structure_region_metro *)
module Interconnect_attachment_group_logical_structure_region_metro : sig
  type t = {
    facilities :
      Interconnect_attachment_group_logical_structure_region_metro_facility.t
      list
      option;
    metro : string option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] The name of the metro, as a \
           three-letter lowercase string like \"iad\". This is the first \
           component of the location of an Interconnect."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?facilities:
      Interconnect_attachment_group_logical_structure_region_metro_facility.t
      list ->
    ?metro:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The regions Attachments in this group are in.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_logical_structure_region *)
module Interconnect_attachment_group_logical_structure_region : sig
  type t = {
    metros :
      Interconnect_attachment_group_logical_structure_region_metro.t list option;
    region : string option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] The name of a region, like \
           \"us-central1\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?metros:Interconnect_attachment_group_logical_structure_region_metro.t list ->
    ?region:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] An analysis of the logical layout of Attachments in this group. Every Attachment in the group is shown once in this structure.

@canonical Gcloud_compute_v1.Interconnect_attachment_group_logical_structure *)
module Interconnect_attachment_group_logical_structure : sig
  type t = {
    regions :
      Interconnect_attachment_group_logical_structure_region.t list option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?regions:Interconnect_attachment_group_logical_structure_region.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** An interconnect attachment group resource allows customers to create, analyze, and expand highly available deployments.

@canonical Gcloud_compute_v1.Interconnect_attachment_group *)
module Interconnect_attachment_group : sig
  type t = {
    attachments :
      Interconnect_attachment_group_attachment.t Gcloud_runtime.String_map.t
      option;
        [@ocaml.doc
          "Attachments in the AttachmentGroup. Keys are arbitrary \
           user-specified strings. Users are encouraged, but not required, to \
           use their preferred format for resource links as keys. Note that \
           there are add-members and remove-members methods in gcloud. The \
           size of this map is limited by an \"Attachments per group\" quota."]
    configured : Interconnect_attachment_group_configured.t option;
        (** \[Output Only\] The redundancy this group is configured to support. The way a user queries what SLA their Attachment gets is by looking at this field of the Attachment's AttachmentGroup. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    etag : string option;
        (** Opaque system-generated token that uniquely identifies the configuration. If provided when patching a configuration in update mode, the provided token must match the current token or the update is rejected. This provides a reliable means of doing read-modify-write (optimistic locking) as described byAIP 154. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource type. The server generates this identifier. *)
    intent : Interconnect_attachment_group_intent.t option;
        (** The user's intent for this AttachmentGroup. This is the only required field besides the name that must be specified on group creation. *)
    interconnect_group : string option;
        (** The URL of an InterconnectGroup that groups these Attachments' Interconnects. Customers do not need to set this unless directed by Google Support. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#interconnectAttachmentGroup. Default: [compute#interconnectAttachmentGroup]. *)
    logical_structure :
      Interconnect_attachment_group_logical_structure.t option;
        (** \[Output Only\] An analysis of the logical layout of Attachments in this group. Every Attachment in the group is shown once in this structure. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attachments:
      Interconnect_attachment_group_attachment.t Gcloud_runtime.String_map.t ->
    ?configured:Interconnect_attachment_group_configured.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?etag:string ->
    ?id:int64 ->
    ?intent:Interconnect_attachment_group_intent.t ->
    ?interconnect_group:string ->
    ?kind:string ->
    ?logical_structure:Interconnect_attachment_group_logical_structure.t ->
    ?name:string ->
    ?self_link:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Whether this Attachment is participating in the redundant configuration. This will be ACTIVE if and only if the status below is CONNECTION_UP. Any INACTIVE Attachments are excluded from the analysis that generates operational.availabilitySLA.

@canonical Gcloud_compute_v1.Interconnect_attachment_groups_operational_status_attachment_status_is_active *)
module
  Interconnect_attachment_groups_operational_status_attachment_status_is_active : sig
  type t =
    | ACTIVE
    | INACTIVE
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. Whether this Attachment is active, and if so, whether BGP is up.

@canonical Gcloud_compute_v1.Interconnect_attachment_groups_operational_status_attachment_status_status *)
module
  Interconnect_attachment_groups_operational_status_attachment_status_status : sig
  type t =
    | ATTACHMENT_STATUS_UNKNOWN
    | CONNECTION_DISABLED
    | CONNECTION_DOWN
    | CONNECTION_UP
    | DEFUNCT
    | IPSEC_CONFIGURATION_NEEDED_STATUS
    | IPSEC_READY_TO_RESUME_FLOW_STATUS
    | IPV4_DOWN_IPV6_UP
    | IPV4_UP_IPV6_DOWN
    | PARTNER_REQUEST_RECEIVED
    | PENDING_CUSTOMER
    | PENDING_PARTNER
    | PROVISIONED
    | ROUTER_CONFIGURATION_BROKEN
    | UNPROVISIONED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The status of one Attachment in the group. List order is arbitrary.

@canonical Gcloud_compute_v1.Interconnect_attachment_groups_operational_status_attachment_status *)
module Interconnect_attachment_groups_operational_status_attachment_status : sig
  type t = {
    admin_enabled : bool option;
        (** Output only. Whether this Attachment is enabled. This becomes false when the customer drains their Attachment. *)
    attachment : string option;
        (** Output only. The URL of the Attachment being described. *)
    is_active :
      Interconnect_attachment_groups_operational_status_attachment_status_is_active
      .t
      option;
        (** Output only. Whether this Attachment is participating in the redundant configuration. This will be ACTIVE if and only if the status below is CONNECTION_UP. Any INACTIVE Attachments are excluded from the analysis that generates operational.availabilitySLA. *)
    status :
      Interconnect_attachment_groups_operational_status_attachment_status_status
      .t
      option;
        (** Output only. Whether this Attachment is active, and if so, whether BGP is up. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?admin_enabled:bool ->
    ?attachment:string ->
    ?is_active:
      Interconnect_attachment_groups_operational_status_attachment_status_is_active
      .t ->
    ?status:
      Interconnect_attachment_groups_operational_status_attachment_status_status
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Summarizes the status of the group.

@canonical Gcloud_compute_v1.Interconnect_attachment_groups_operational_status_group_status *)
module Interconnect_attachment_groups_operational_status_group_status : sig
  type t =
    | DEGRADED
    | FULLY_DOWN
    | FULLY_UP
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [result] member of {!Gcloud_compute_v1.Interconnect_attachment_groups_get_operational_status_response.t}.

@canonical Gcloud_compute_v1.Interconnect_attachment_groups_operational_status *)
module Interconnect_attachment_groups_operational_status : sig
  type t = {
    attachment_statuses :
      Interconnect_attachment_groups_operational_status_attachment_status.t list
      option;
    configured : Interconnect_attachment_group_configured.t option;
        (** \[Output Only\] The redundancy this group is configured to support. The way a user queries what SLA their Attachment gets is by looking at this field of the Attachment's AttachmentGroup. *)
    group_status :
      Interconnect_attachment_groups_operational_status_group_status.t option;
        (** Output only. Summarizes the status of the group. *)
    intent : Interconnect_attachment_group_intent.t option;
        (** The user's intent for this AttachmentGroup. This is the only required field besides the name that must be specified on group creation. *)
    operational : Interconnect_attachment_group_configured.t option;
        (** Output only. The operational state of the group, including only active Attachments. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attachment_statuses:
      Interconnect_attachment_groups_operational_status_attachment_status.t list ->
    ?configured:Interconnect_attachment_group_configured.t ->
    ?group_status:
      Interconnect_attachment_groups_operational_status_group_status.t ->
    ?intent:Interconnect_attachment_group_intent.t ->
    ?operational:Interconnect_attachment_group_configured.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response for the InterconnectAttachmentGroupsGetOperationalStatusResponse.

@canonical Gcloud_compute_v1.Interconnect_attachment_groups_get_operational_status_response *)
module Interconnect_attachment_groups_get_operational_status_response : sig
  type t = {
    etag : string option;
    result : Interconnect_attachment_groups_operational_status.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?result:Interconnect_attachment_groups_operational_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Interconnect_attachment_groups_list_response_warning_code *)
module Interconnect_attachment_groups_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Interconnect_attachment_groups_list_response_warning.t}.

@canonical Gcloud_compute_v1.Interconnect_attachment_groups_list_response_warning_data_item *)
module Interconnect_attachment_groups_list_response_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Interconnect_attachment_groups_list_response_warning *)
module Interconnect_attachment_groups_list_response_warning : sig
  type t = {
    code : Interconnect_attachment_groups_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data :
      Interconnect_attachment_groups_list_response_warning_data_item.t list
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
    ?code:Interconnect_attachment_groups_list_response_warning_code.t ->
    ?data:Interconnect_attachment_groups_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Interconnect_attachment_groups_list_response *)
module Interconnect_attachment_groups_list_response : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Interconnect_attachment_group.t list option;
        (** A list of InterconnectAttachmentGroup resources. *)
    kind : string option;
        (** Default: [compute#interconnectAttachmentGroup]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. end_interface: MixerListResponseWithEtagBuilder *)
    warning : Interconnect_attachment_groups_list_response_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Interconnect_attachment_group.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Interconnect_attachment_groups_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

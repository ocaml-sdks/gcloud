(** Schemas (part 148): see {!Gcloud_compute_v1}. *)

(**/**)

module Allocation_aggregate_reservation =
  Schemas_52.Allocation_aggregate_reservation

module Allocation_specific_sku_allocation_reserved_instance_properties =
  Schemas_52.Allocation_specific_sku_allocation_reserved_instance_properties

module Duration = Schemas_123.Duration
module Group_maintenance_info = Schemas_149.Group_maintenance_info
module Resource_metadata = Schemas_2.Resource_metadata
module Share_settings = Schemas_51.Share_settings

(**/**)

(** Sharing config for all Google Cloud services.

@canonical Gcloud_compute_v1.Allocation_reservation_sharing_policy_service_share_type *)
module Allocation_reservation_sharing_policy_service_share_type : sig
  type t =
    | ALLOW_ALL
        (** Allow all Google Cloud managed services to share reservations. *)
    | DISALLOW_ALL
        (** \[Default\] Disallow sharing with all Google Cloud services. *)
    | SERVICE_SHARE_TYPE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [reservationSharingPolicy] member of {!Gcloud_compute_v1.Reservation.t}.

@canonical Gcloud_compute_v1.Allocation_reservation_sharing_policy *)
module Allocation_reservation_sharing_policy : sig
  type t = {
    service_share_type :
      Allocation_reservation_sharing_policy_service_share_type.t option;
        (** Sharing config for all Google Cloud services. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?service_share_type:
      Allocation_reservation_sharing_policy_service_share_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The health status of the reservation.

@canonical Gcloud_compute_v1.Allocation_resource_status_health_info_health_status *)
module Allocation_resource_status_health_info_health_status : sig
  type t =
    | DEGRADED  (** The reservation is degraded. *)
    | HEALTHY  (** The reservation is healthy. *)
    | HEALTH_STATUS_UNSPECIFIED
        (** The health status of the reservation is unspecified. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Health information for the reservation.

@canonical Gcloud_compute_v1.Allocation_resource_status_health_info *)
module Allocation_resource_status_health_info : sig
  type t = {
    degraded_block_count : int option;
        (** The number of reservation blocks that are degraded. *)
    health_status :
      Allocation_resource_status_health_info_health_status.t option;
        (** The health status of the reservation. *)
    healthy_block_count : int option;
        (** The number of reservation blocks that are healthy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?degraded_block_count:int ->
    ?health_status:Allocation_resource_status_health_info_health_status.t ->
    ?healthy_block_count:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains Properties set for the reservation.

@canonical Gcloud_compute_v1.Allocation_resource_status_specific_sku_allocation *)
module Allocation_resource_status_specific_sku_allocation : sig
  type t = {
    source_instance_template_id : string option;
        (** ID of the instance template used to populate reservation properties. *)
    utilizations : int64 Gcloud_runtime.String_map.t option;
        (** Per service utilization breakdown. The Key is the Google Cloud managed service name. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?source_instance_template_id:string ->
    ?utilizations:int64 Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] Contains output only fields.

@canonical Gcloud_compute_v1.Allocation_resource_status *)
module Allocation_resource_status : sig
  type t = {
    health_info : Allocation_resource_status_health_info.t option;
        (** \[Output only\] Health information for the reservation. *)
    reservation_block_count : int option;
        (** The number of reservation blocks associated with this reservation. *)
    reservation_maintenance : Group_maintenance_info.t option;
        (** Maintenance information for this reservation *)
    specific_sku_allocation :
      Allocation_resource_status_specific_sku_allocation.t option;
        (** Allocation Properties of this reservation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?health_info:Allocation_resource_status_health_info.t ->
    ?reservation_block_count:int ->
    ?reservation_maintenance:Group_maintenance_info.t ->
    ?specific_sku_allocation:
      Allocation_resource_status_specific_sku_allocation.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** This reservation type allows to pre allocate specific instance configuration.

@canonical Gcloud_compute_v1.Allocation_specific_sku_reservation *)
module Allocation_specific_sku_reservation : sig
  type t = {
    assured_count : int64 option;
        (** Output only. \[Output Only\] Indicates how many instances are actually usable currently. *)
    count : int64 option;
        (** Specifies the number of resources that are allocated. *)
    in_use_count : int64 option;
        (** Output only. \[Output Only\] Indicates how many instances are in use. *)
    instance_properties :
      Allocation_specific_sku_allocation_reserved_instance_properties.t option;
        (** The instance properties for the reservation. *)
    source_instance_template : string option;
        (** Specifies the instance template to create the reservation. If you use this field, you must exclude the instanceProperties field.

This field is optional, and it can be a full or partial URL. For example, the following are all valid URLs to an instance template:

{[
  - https://www.googleapis.com/compute/v1/projects/project/global/instanceTemplates/instanceTemplate
  - projects/project/global/instanceTemplates/instanceTemplate
  - global/instanceTemplates/instanceTemplate
]} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?assured_count:int64 ->
    ?count:int64 ->
    ?in_use_count:int64 ->
    ?instance_properties:
      Allocation_specific_sku_allocation_reserved_instance_properties.t ->
    ?source_instance_template:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Indicates chosen reservation operational mode for the reservation.

@canonical Gcloud_compute_v1.Reservation_advanced_deployment_control_reservation_operational_mode *)
module Reservation_advanced_deployment_control_reservation_operational_mode : sig
  type t =
    | ALL_CAPACITY
        (** Google Cloud does not manage the failure of machines, but provides additional capacity, which is not guaranteed to be available. *)
    | HIGHLY_AVAILABLE_CAPACITY
        (** Google Cloud manages the failure of machines to provide high availability. *)
    | RESERVATION_OPERATIONAL_MODE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Advance control for cluster management, applicable only to DENSE deployment type reservations.

@canonical Gcloud_compute_v1.Reservation_advanced_deployment_control *)
module Reservation_advanced_deployment_control : sig
  type t = {
    reservation_operational_mode :
      Reservation_advanced_deployment_control_reservation_operational_mode.t
      option;
        (** Indicates chosen reservation operational mode for the reservation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?reservation_operational_mode:
      Reservation_advanced_deployment_control_reservation_operational_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [confidentialComputeType] member of {!Gcloud_compute_v1.Reservation.t}.

@canonical Gcloud_compute_v1.Reservation_confidential_compute_type *)
module Reservation_confidential_compute_type : sig
  type t =
    | CONFIDENTIAL_COMPUTE_TYPE_BMSAI  (** Bare Metal Secure AI. *)
    | CONFIDENTIAL_COMPUTE_TYPE_TDX  (** Intel Trust Domain Extensions. *)
    | CONFIDENTIAL_COMPUTE_TYPE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the deployment strategy for this reservation.

@canonical Gcloud_compute_v1.Reservation_deployment_type *)
module Reservation_deployment_type : sig
  type t =
    | DENSE
        (** The reserved capacity is made up of densely deployed reservation blocks. *)
    | DEPLOYMENT_TYPE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Indicates the early access maintenance for the reservation. If this field is absent or set to NO_EARLY_ACCESS, the reservation is not enrolled in early access maintenance and the standard notice applies.

@canonical Gcloud_compute_v1.Reservation_early_access_maintenance *)
module Reservation_early_access_maintenance : sig
  type t =
    | NO_EARLY_ACCESS  (** No early access. *)
    | WAVE1  (** Wave 1: Fastest notification period *)
    | WAVE2  (** Wave 2: Medium notification period *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Additional reservation params.

@canonical Gcloud_compute_v1.Reservation_params *)
module Reservation_params : sig
  type t = {
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the reservation. \
           Tag keys and values have the same definition as resource manager \
           tags. Keys and values can be either in numeric format, such as \
           [tagKeys/{tag_key_id}] and [tagValues/{tag_value_id}] or in \
           namespaced format such as \
           [{org_id|project_id}/{tag_key_short_name}] and \
           [{tag_value_short_name}]. The field is ignored (both PUT & PATCH) \
           when empty."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?resource_manager_tags:string Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Protection tier for the workload which specifies the workload expectations in the event of infrastructure failures at data center (e.g. power and/or cooling failures).

@canonical Gcloud_compute_v1.Reservation_protection_tier *)
module Reservation_protection_tier : sig
  type t =
    | CAPACITY_OPTIMIZED
        (** CAPACITY_OPTIMIZED capacity leverages redundancies (e.g. power, cooling) at the data center during normal operating conditions. In the event of infrastructure failures at data center (e.g. power and/or cooling failures), this workload may be disrupted. As a consequence, it has a weaker availability SLO than STANDARD. *)
    | PROTECTION_TIER_UNSPECIFIED  (** Unspecified protection tier. *)
    | STANDARD
        (** STANDARD protection for workload that should be protected by redundancies (e.g. power, cooling) at the data center level. In the event of infrastructure failures at data center (e.g. power and/or cooling failures), this workload is expected to continue as normal using the redundancies. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The type of maintenance for the reservation.

@canonical Gcloud_compute_v1.Reservation_scheduling_type *)
module Reservation_scheduling_type : sig
  type t =
    | GROUPED
        (** Maintenance on all reserved instances in the reservation is synchronized. *)
    | GROUP_MAINTENANCE_TYPE_UNSPECIFIED  (** Unknown maintenance type. *)
    | INDEPENDENT
        (** Maintenance is not synchronized for this reservation. Instead, each instance has its own maintenance window. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The status of the reservation.

{[
 - CREATING: Reservation resources are being
   allocated.
 - READY: Reservation resources have been allocated,
   and the reservation is ready for use.
 - DELETING: Reservation deletion is in progress.
 - UPDATING: Reservation update is in progress.
]}

@canonical Gcloud_compute_v1.Reservation_status *)
module Reservation_status : sig
  type t =
    | CREATING  (** Reservation resources are being allocated. *)
    | DELETING  (** Reservation deletion is in progress. *)
    | INVALID
    | READY
        (** Reservation resources have been allocated, and the reservation is ready for use. *)
    | UPDATING  (** Reservation update is in progress. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a reservation resource.  A reservation ensures that capacity is held in a specific zone even if the reserved VMs are not running. For more information, read  Reserving zonal resources.

@canonical Gcloud_compute_v1.Reservation *)
module Reservation : sig
  type t = {
    advanced_deployment_control :
      Reservation_advanced_deployment_control.t option;
        (** Advanced control for cluster management, applicable only to DENSE deployment type reservations. *)
    aggregate_reservation : Allocation_aggregate_reservation.t option;
        (** Reservation for aggregated resources, providing shape flexibility. *)
    commitment : string option;
        (** Output only. \[Output Only\] Full or partial URL to a parent commitment. This field displays for reservations that are tied to a commitment. *)
    confidential_compute_type : Reservation_confidential_compute_type.t option;
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    delete_after_duration : Duration.t option;
        (** Duration time relative to reservation creation when Compute Engine will automatically delete this resource. *)
    delete_at_time : string option;
        (** Absolute time in future when the reservation will be auto-deleted by Compute Engine. Timestamp is represented inRFC3339 text format. *)
    deployment_type : Reservation_deployment_type.t option;
        (** Specifies the deployment strategy for this reservation. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    early_access_maintenance : Reservation_early_access_maintenance.t option;
        (** Indicates the early access maintenance for the reservation. If this field is absent or set to NO_EARLY_ACCESS, the reservation is not enrolled in early access maintenance and the standard notice applies. *)
    enable_emergent_maintenance : bool option;
        (** Indicates whether Compute Engine allows unplanned maintenance for your VMs; for example, to fix hardware errors. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#reservations for reservations. Default: [compute#reservation]. *)
    linked_commitments : string list option;
        (** Output only. \[Output Only\] Full or partial URL to parent commitments. This field displays for reservations that are tied to multiple commitments. *)
    name : string option;
        (** The name of the resource, provided by the client when initially creating the resource. The resource name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    params : Reservation_params.t option;
        (** Input only. Additional params passed with the request, but not persisted as part of resource payload. *)
    protection_tier : Reservation_protection_tier.t option;
        (** Protection tier for the workload which specifies the workload expectations in the event of infrastructure failures at data center (e.g. power and/or cooling failures). *)
    reservation_sharing_policy : Allocation_reservation_sharing_policy.t option;
        (** Specify the reservation sharing policy. If unspecified, the reservation will not be shared with Google Cloud managed services. *)
    resource_metadata : Resource_metadata.t option;
        (** Output only. \[Output Only\] Contains standard resource metadata for an Allocation resource. It is populated for each instance of the Allocation resource, and includes the api_version the instance was retrieved through, and its canonical resource_type name. *)
    resource_policies : string Gcloud_runtime.String_map.t option;
        (** Resource policies to be added to this reservation. The key is defined by user, and the value is resource policy url. This is to define placement policy with reservation. *)
    resource_status : Allocation_resource_status.t option;
        (** Output only. \[Output Only\] Status information for Reservation resource. *)
    satisfies_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
    scheduling_type : Reservation_scheduling_type.t option;
        (** The type of maintenance for the reservation. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    share_settings : Share_settings.t option;
        (** Specify share-settings to create a shared reservation. This property is optional. For more information about the syntax and options for this field and its subfields, see the guide for creating a shared reservation. *)
    specific_reservation : Allocation_specific_sku_reservation.t option;
        (** Reservation for instances with specific machine shapes. *)
    specific_reservation_required : bool option;
        [@ocaml.doc
          "Indicates whether the reservation can be consumed by VMs with \
           affinity for \"any\" reservation. If the field is set, then only \
           VMs that target the reservation by name can consume from this \
           reservation."]
    status : Reservation_status.t option;
        (** Output only. \[Output Only\] The status of the reservation.

{[
 - CREATING: Reservation resources are being
   allocated.
 - READY: Reservation resources have been allocated,
   and the reservation is ready for use.
 - DELETING: Reservation deletion is in progress.
 - UPDATING: Reservation update is in progress.
]} *)
    zone : string option;
        (** Zone in which the reservation resides. A zone must be provided if the reservation is created within a commitment. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?advanced_deployment_control:Reservation_advanced_deployment_control.t ->
    ?aggregate_reservation:Allocation_aggregate_reservation.t ->
    ?commitment:string ->
    ?confidential_compute_type:Reservation_confidential_compute_type.t ->
    ?creation_timestamp:string ->
    ?delete_after_duration:Duration.t ->
    ?delete_at_time:string ->
    ?deployment_type:Reservation_deployment_type.t ->
    ?description:string ->
    ?early_access_maintenance:Reservation_early_access_maintenance.t ->
    ?enable_emergent_maintenance:bool ->
    ?id:int64 ->
    ?kind:string ->
    ?linked_commitments:string list ->
    ?name:string ->
    ?params:Reservation_params.t ->
    ?protection_tier:Reservation_protection_tier.t ->
    ?reservation_sharing_policy:Allocation_reservation_sharing_policy.t ->
    ?resource_metadata:Resource_metadata.t ->
    ?resource_policies:string Gcloud_runtime.String_map.t ->
    ?resource_status:Allocation_resource_status.t ->
    ?satisfies_pzs:bool ->
    ?scheduling_type:Reservation_scheduling_type.t ->
    ?self_link:string ->
    ?share_settings:Share_settings.t ->
    ?specific_reservation:Allocation_specific_sku_reservation.t ->
    ?specific_reservation_required:bool ->
    ?status:Reservation_status.t ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

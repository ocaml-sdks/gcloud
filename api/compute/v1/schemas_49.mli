(** Schemas (part 49): see {!Gcloud_compute_v1}. *)

(**/**)

module Allocation_aggregate_reservation =
  Schemas_52.Allocation_aggregate_reservation

module Allocation_specific_sku_allocation_reserved_instance_properties =
  Schemas_52.Allocation_specific_sku_allocation_reserved_instance_properties

module Duration = Schemas_123.Duration
module Resource_metadata = Schemas_2.Resource_metadata
module Share_settings = Schemas_51.Share_settings

module Storage_pool_exapool_provisioned_capacity_gb =
  Schemas_50.Storage_pool_exapool_provisioned_capacity_gb

(**/**)

(** Indicates if a Commitment needs to be created as part of FR delivery. If this field is not present, then no commitment needs to be created.

@canonical Gcloud_compute_v1.Future_reservation_commitment_info_commitment_plan *)
module Future_reservation_commitment_info_commitment_plan : sig
  type t =
    | INVALID
    | THIRTY_SIX_MONTH
    | TWELVE_MONTH
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Only applicable if FR is delivering to the same reservation. If set, all parent commitments will be extended to match the end date of the plan for this commitment.

@canonical Gcloud_compute_v1.Future_reservation_commitment_info_previous_commitment_terms *)
module Future_reservation_commitment_info_previous_commitment_terms : sig
  type t =
    | EXTEND
        (** All associated parent Committed Used Discount(s) end-date/term will be extended to the end-time of this future reservation. Default is to extend previous commitment(s) time to the end_time of the reservation. *)
    | PREVIOUSCOMMITMENTTERM_UNSPECIFIED
        (** No changes to associated parents Committed Used Discount(s) terms. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [commitmentInfo] member of {!Gcloud_compute_v1.Future_reservation.t}.

@canonical Gcloud_compute_v1.Future_reservation_commitment_info *)
module Future_reservation_commitment_info : sig
  type t = {
    commitment_name : string option;
        (** name of the commitment where capacity is being delivered to. *)
    commitment_plan :
      Future_reservation_commitment_info_commitment_plan.t option;
        (** Indicates if a Commitment needs to be created as part of FR delivery. If this field is not present, then no commitment needs to be created. *)
    previous_commitment_terms :
      Future_reservation_commitment_info_previous_commitment_terms.t option;
        (** Only applicable if FR is delivering to the same reservation. If set, all parent commitments will be extended to match the end date of the plan for this commitment. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?commitment_name:string ->
    ?commitment_plan:Future_reservation_commitment_info_commitment_plan.t ->
    ?previous_commitment_terms:
      Future_reservation_commitment_info_previous_commitment_terms.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [confidentialComputeType] member of {!Gcloud_compute_v1.Future_reservation.t}.

@canonical Gcloud_compute_v1.Future_reservation_confidential_compute_type *)
module Future_reservation_confidential_compute_type : sig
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

(** Type of the deployment requested as part of future reservation.

@canonical Gcloud_compute_v1.Future_reservation_deployment_type *)
module Future_reservation_deployment_type : sig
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

(** Additional future reservation params.

@canonical Gcloud_compute_v1.Future_reservation_params *)
module Future_reservation_params : sig
  type t = {
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the future \
           reservation. Tag keys and values have the same definition as \
           resource manager tags. Keys and values can be either in numeric \
           format, such as [tagKeys/{tag_key_id}] and \
           [tagValues/{tag_value_id}] or in namespaced format such as \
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

(** Planning state before being submitted for evaluation

@canonical Gcloud_compute_v1.Future_reservation_planning_status *)
module Future_reservation_planning_status : sig
  type t =
    | DRAFT  (** Future Reservation is being drafted. *)
    | PLANNING_STATUS_UNSPECIFIED
    | SUBMITTED
        (** Future Reservation has been submitted for evaluation by GCP. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The reservation mode which determines reservation-termination behavior and expected pricing.

@canonical Gcloud_compute_v1.Future_reservation_reservation_mode *)
module Future_reservation_reservation_mode : sig
  type t =
    | CALENDAR
        (** The delivered reservations will delivered at specified start time and terminated at specified end time along with terminating the VMs running on it. *)
    | DEFAULT
        (** The delivered reservations do not terminate VMs at the end of reservations. This is default mode. *)
    | RESERVATION_MODE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Maintenance information for this reservation

@canonical Gcloud_compute_v1.Future_reservation_scheduling_type *)
module Future_reservation_scheduling_type : sig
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

(** Type of the [specificSkuProperties] member of {!Gcloud_compute_v1.Future_reservation_status_last_known_good_state_future_reservation_specs.t}.

@canonical Gcloud_compute_v1.Future_reservation_specific_sku_properties *)
module Future_reservation_specific_sku_properties : sig
  type t = {
    instance_properties :
      Allocation_specific_sku_allocation_reserved_instance_properties.t option;
        (** Properties of the SKU instances being reserved. *)
    source_instance_template : string option;
        (** The instance template that will be used to populate the ReservedInstanceProperties of the future reservation *)
    total_count : int64 option;
        (** Total number of instances for which capacity assurance is requested at a future time period. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_properties:
      Allocation_specific_sku_allocation_reserved_instance_properties.t ->
    ?source_instance_template:string ->
    ?total_count:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The current status of the requested amendment.

@canonical Gcloud_compute_v1.Future_reservation_status_amendment_status *)
module Future_reservation_status_amendment_status : sig
  type t =
    | AMENDMENT_APPROVED
        (** The requested amendment to the Future Resevation has been approved and applied by GCP. *)
    | AMENDMENT_DECLINED
        (** The requested amendment to the Future Reservation has been declined by GCP and the original state was restored. *)
    | AMENDMENT_IN_REVIEW
        (** The requested amendment to the Future Reservation is currently being reviewd by GCP. *)
    | AMENDMENT_STATUS_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] Represents the existing matching usage for the future reservation.

@canonical Gcloud_compute_v1.Future_reservation_status_existing_matching_usage_info *)
module Future_reservation_status_existing_matching_usage_info : sig
  type t = {
    count : int64 option;
        (** Output only. Count to represent min(FR total_count, matching_reserved_capacity+matching_unreserved_instances) *)
    timestamp : string option;
        (** Output only. Timestamp when the matching usage was calculated *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?count:int64 -> ?timestamp:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [timeWindow] member of {!Gcloud_compute_v1.Future_reservation_status_last_known_good_state_future_reservation_specs.t}.

@canonical Gcloud_compute_v1.Future_reservation_time_window *)
module Future_reservation_time_window : sig
  type t = {
    duration : Duration.t option;
        [@ocaml.doc
          "A Duration represents a fixed-length span of time represented as a \
           count of seconds and fractions of seconds at nanosecond resolution. \
           It is independent of any calendar and concepts like \"day\" or \
           \"month\". Range is approximately 10,000 years."]
    end_time : string option;
    start_time : string option;
        (** Start time of the Future Reservation. The start_time is an RFC3339 string. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?duration:Duration.t -> ?end_time:string -> ?start_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The properties of the last known good state for the Future Reservation.

@canonical Gcloud_compute_v1.Future_reservation_status_last_known_good_state_future_reservation_specs *)
module Future_reservation_status_last_known_good_state_future_reservation_specs : sig
  type t = {
    share_settings : Share_settings.t option;
        (** Output only. \[Output Only\] The previous share settings of the Future Reservation. *)
    specific_sku_properties :
      Future_reservation_specific_sku_properties.t option;
        (** Output only. \[Output Only\] The previous instance related properties of the Future Reservation. *)
    time_window : Future_reservation_time_window.t option;
        (** Output only. \[Output Only\] The previous time window of the Future Reservation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?share_settings:Share_settings.t ->
    ?specific_sku_properties:Future_reservation_specific_sku_properties.t ->
    ?time_window:Future_reservation_time_window.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The status of the last known good state for the Future Reservation.

@canonical Gcloud_compute_v1.Future_reservation_status_last_known_good_state_procurement_status *)
module Future_reservation_status_last_known_good_state_procurement_status : sig
  type t =
    | APPROVED  (** Future reservation is approved by GCP. *)
    | CANCELLED  (** Future reservation is cancelled by the customer. *)
    | COMMITTED  (** Future reservation is committed by the customer. *)
    | DECLINED  (** Future reservation is rejected by GCP. *)
    | DRAFTING
        (** Related status for PlanningStatus.Draft. Transitions to PENDING_APPROVAL upon user submitting FR. *)
    | FAILED
        (** Future reservation failed. No additional reservations were provided. *)
    | FAILED_PARTIALLY_FULFILLED
        (** Future reservation is partially fulfilled. Additional reservations were provided but did not reach total_count reserved instance slots. *)
    | FULFILLED  (** Future reservation is fulfilled completely. *)
    | PENDING_AMENDMENT_APPROVAL
        (** An Amendment to the Future Reservation has been requested. If the Amendment is declined, the Future Reservation will be restored to the last known good state. *)
    | PENDING_APPROVAL  (** Future reservation is pending approval by GCP. *)
    | PROCUREMENT_STATUS_UNSPECIFIED
    | PROCURING
        (** Future reservation is being procured by GCP. Beyond this point, Future reservation is locked and no further modifications are allowed. *)
    | PROVISIONING
        (** Future reservation capacity is being provisioned. This state will be entered after start_time, while reservations are being created to provide total_count reserved instance slots. This state will not persist past start_time + 24h. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The state that the future reservation will be reverted to should the amendment be declined.

@canonical Gcloud_compute_v1.Future_reservation_status_last_known_good_state *)
module Future_reservation_status_last_known_good_state : sig
  type t = {
    description : string option;
        (** Output only. \[Output Only\] The description of the FutureReservation before an amendment was requested. *)
    existing_matching_usage_info :
      Future_reservation_status_existing_matching_usage_info.t option;
        (** Output only. \[Output Only\] Represents the matching usage for the future reservation before an amendment was requested. *)
    future_reservation_specs :
      Future_reservation_status_last_known_good_state_future_reservation_specs.t
      option;
        (** The properties of the last known good state for the Future Reservation. *)
    lock_time : string option;
        (** Output only. \[Output Only\] The lock time of the FutureReservation before an amendment was requested. *)
    name_prefix : string option;
        (** Output only. \[Output Only\] The name prefix of the Future Reservation before an amendment was requested. *)
    procurement_status :
      Future_reservation_status_last_known_good_state_procurement_status.t
      option;
        (** Output only. \[Output Only\] The status of the last known good state for the Future Reservation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?existing_matching_usage_info:
      Future_reservation_status_existing_matching_usage_info.t ->
    ?future_reservation_specs:
      Future_reservation_status_last_known_good_state_future_reservation_specs.t ->
    ?lock_time:string ->
    ?name_prefix:string ->
    ?procurement_status:
      Future_reservation_status_last_known_good_state_procurement_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Current state of this Future Reservation

@canonical Gcloud_compute_v1.Future_reservation_status_procurement_status *)
module Future_reservation_status_procurement_status : sig
  type t =
    | APPROVED  (** Future reservation is approved by GCP. *)
    | CANCELLED  (** Future reservation is cancelled by the customer. *)
    | COMMITTED  (** Future reservation is committed by the customer. *)
    | DECLINED  (** Future reservation is rejected by GCP. *)
    | DRAFTING
        (** Related status for PlanningStatus.Draft. Transitions to PENDING_APPROVAL upon user submitting FR. *)
    | FAILED
        (** Future reservation failed. No additional reservations were provided. *)
    | FAILED_PARTIALLY_FULFILLED
        (** Future reservation is partially fulfilled. Additional reservations were provided but did not reach total_count reserved instance slots. *)
    | FULFILLED  (** Future reservation is fulfilled completely. *)
    | PENDING_AMENDMENT_APPROVAL
        (** An Amendment to the Future Reservation has been requested. If the Amendment is declined, the Future Reservation will be restored to the last known good state. *)
    | PENDING_APPROVAL  (** Future reservation is pending approval by GCP. *)
    | PROCUREMENT_STATUS_UNSPECIFIED
    | PROCURING
        (** Future reservation is being procured by GCP. Beyond this point, Future reservation is locked and no further modifications are allowed. *)
    | PROVISIONING
        (** Future reservation capacity is being provisioned. This state will be entered after start_time, while reservations are being created to provide total_count reserved instance slots. This state will not persist past start_time + 24h. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Properties to be set for the Future Reservation.

@canonical Gcloud_compute_v1.Future_reservation_status_specific_sku_properties *)
module Future_reservation_status_specific_sku_properties : sig
  type t = {
    source_instance_template_id : string option;
        (** ID of the instance template used to populate the Future Reservation properties. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?source_instance_template_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Storage pool provisioned capacities for each SKU type.

@canonical Gcloud_compute_v1.Future_reservation_storage_pool_provisioned_capacity *)
module Future_reservation_storage_pool_provisioned_capacity : sig
  type t = {
    pool_provisioned_capacity_gb : int64 option;
        (** Size of the storage pool in GiB. *)
    pool_provisioned_iops : int64 option;
        (** Provisioned IOPS of the storage pool. Only relevant if the storage pool type is hyperdisk-balanced. *)
    pool_provisioned_throughput : int64 option;
        (** Provisioned throughput of the storage pool in MiB/s. Only relevant if the storage pool type is hyperdisk-balanced or hyperdisk-throughput. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?pool_provisioned_capacity_gb:int64 ->
    ?pool_provisioned_iops:int64 ->
    ?pool_provisioned_throughput:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output only\] Represents status related to the future reservation.

@canonical Gcloud_compute_v1.Future_reservation_status *)
module Future_reservation_status : sig
  type t = {
    amendment_status : Future_reservation_status_amendment_status.t option;
        (** Output only. \[Output Only\] The current status of the requested amendment. *)
    auto_created_reservations : string list option;
        (** Output only. Fully qualified urls of the automatically created reservations at start_time. *)
    exapool_provisioned_capacity_gb :
      Storage_pool_exapool_provisioned_capacity_gb.t option;
        (** Output only. Exapool provisioned capacities for each SKU type. *)
    existing_matching_usage_info :
      Future_reservation_status_existing_matching_usage_info.t option;
        (** Output only. \[Output Only\] Represents the existing matching usage for the future reservation. *)
    fulfilled_count : int64 option;
        [@ocaml.doc
          "Output only. This count indicates the fulfilled capacity so far. \
           This is set during \"PROVISIONING\" state. This count also includes \
           capacity delivered as part of existing matching reservations."]
    last_known_good_state :
      Future_reservation_status_last_known_good_state.t option;
        (** Output only. \[Output Only\] This field represents the future reservation before an amendment was requested. If the amendment is declined, the Future Reservation will be reverted to the last known good state. The last known good state is not set when updating a future reservation whose Procurement Status is DRAFTING. *)
    lock_time : string option;
        (** Output only. Time when Future Reservation would become LOCKED, after which no modifications to Future Reservation will be allowed. Applicable only after the Future Reservation is in the APPROVED state. The lock_time is an RFC3339 string. The procurement_status will transition to PROCURING state at this time. *)
    procurement_status : Future_reservation_status_procurement_status.t option;
        (** Output only. Current state of this Future Reservation *)
    specific_sku_properties :
      Future_reservation_status_specific_sku_properties.t option;
        (** Properties to be set for the Future Reservation. *)
    storage_pool_provisioned_capacity :
      Future_reservation_storage_pool_provisioned_capacity.t option;
        (** Output only. Storage pool provisioned capacities for each SKU type. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?amendment_status:Future_reservation_status_amendment_status.t ->
    ?auto_created_reservations:string list ->
    ?exapool_provisioned_capacity_gb:
      Storage_pool_exapool_provisioned_capacity_gb.t ->
    ?existing_matching_usage_info:
      Future_reservation_status_existing_matching_usage_info.t ->
    ?fulfilled_count:int64 ->
    ?last_known_good_state:Future_reservation_status_last_known_good_state.t ->
    ?lock_time:string ->
    ?procurement_status:Future_reservation_status_procurement_status.t ->
    ?specific_sku_properties:Future_reservation_status_specific_sku_properties.t ->
    ?storage_pool_provisioned_capacity:
      Future_reservation_storage_pool_provisioned_capacity.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Storage pool properties for the future reservation.

@canonical Gcloud_compute_v1.Future_reservation_storage_pool_properties *)
module Future_reservation_storage_pool_properties : sig
  type t = {
    requested_exapool_provisioned_capacity_gb :
      Storage_pool_exapool_provisioned_capacity_gb.t option;
        (** Requested exapool provisioned capacity in GiB. *)
    requested_storage_pool_provisioned_capacity :
      Future_reservation_storage_pool_provisioned_capacity.t option;
        (** Requested storage pool provisioned capacity. *)
    storage_pool_type : string option;  (** Type of the storage pool. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?requested_exapool_provisioned_capacity_gb:
      Storage_pool_exapool_provisioned_capacity_gb.t ->
    ?requested_storage_pool_provisioned_capacity:
      Future_reservation_storage_pool_provisioned_capacity.t ->
    ?storage_pool_type:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [futureReservations] member of {!Gcloud_compute_v1.Future_reservations_scoped_list.t}.

@canonical Gcloud_compute_v1.Future_reservation *)
module Future_reservation : sig
  type t = {
    aggregate_reservation : Allocation_aggregate_reservation.t option;
        (** Aggregate reservation details for the future reservation. *)
    auto_created_reservations_delete_time : string option;
        [@ocaml.doc
          "Future timestamp when the FR auto-created reservations will be \
           deleted by Compute Engine. Format of this field must be a valid \
           href=\"https://www.ietf.org/rfc/rfc3339.txt\">RFC3339 value."]
    auto_created_reservations_duration : Duration.t option;
        (** Specifies the duration of auto-created reservations. It represents relative time to future reservation start_time when auto-created reservations will be automatically deleted by Compute Engine. Duration time unit is represented as a count of seconds and fractions of seconds at nanosecond resolution. *)
    auto_delete_auto_created_reservations : bool option;
        (** Setting for enabling or disabling automatic deletion for auto-created reservation. If set to true, auto-created reservations will be deleted at Future Reservation's end time (default) or at user's defined timestamp if any of the \[auto_created_reservations_delete_time, auto_created_reservations_duration\] values is specified. For keeping auto-created reservation indefinitely, this value should be set to false. *)
    colocation_resource : string option;
        (** Full or partial URL of an existing future reservation to indicate intent for reserving capacity in the same cluster as the colocation resource. *)
    commitment_info : Future_reservation_commitment_info.t option;
        (** If not present, then FR will not deliver a new commitment or update an existing commitment. *)
    confidential_compute_type :
      Future_reservation_confidential_compute_type.t option;
    creation_timestamp : string option;
        (** Output only. \[Output Only\] The creation timestamp for this future reservation inRFC3339 text format. *)
    deployment_type : Future_reservation_deployment_type.t option;
        (** Type of the deployment requested as part of future reservation. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the future reservation. *)
    enable_emergent_maintenance : bool option;
        (** Indicates if this group of VMs have emergent maintenance enabled. *)
    id : int64 option;
        (** Output only. \[Output Only\] A unique identifier for this future reservation. The server defines this identifier. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#futureReservation for future reservations. Default: [compute#futureReservation]. *)
    name : string option;
        (** The name of the resource, provided by the client when initially creating the resource. The resource name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    name_prefix : string option;
        (** Name prefix for the reservations to be created at the time of delivery. The name prefix must comply with RFC1035. Maximum allowed length for name prefix is 20. Automatically created reservations name format will be -date-####. *)
    params : Future_reservation_params.t option;
        (** Input only. Additional params passed with the request, but not persisted as part of resource payload. *)
    planning_status : Future_reservation_planning_status.t option;
        (** Planning state before being submitted for evaluation *)
    reservation_mode : Future_reservation_reservation_mode.t option;
        (** The reservation mode which determines reservation-termination behavior and expected pricing. *)
    reservation_name : string option;
        (** Name of reservations where the capacity is provisioned at the time of delivery of  future reservations. If the reservation with the given name does not exist already, it is created automatically at the time of Approval with INACTIVE state till specified start-time. Either provide the reservation_name or a name_prefix. *)
    resource_metadata : Resource_metadata.t option;
        (** Output only. Contains standard resource metadata for an FutureReservation resource. It is populated for each instance of the FutureReservation resource, and includes the api_version the instance was retrieved through, and its canonical resource_type name. *)
    resource_name : string option;
        (** Name of the resource intended to be delivered. Name should conform to RFC1035. This will be the name of storage pool or Exapool for persistent disk FRs. *)
    scheduling_type : Future_reservation_scheduling_type.t option;
        (** Maintenance information for this reservation *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource with the resource id. *)
    share_settings : Share_settings.t option;
        (** List of Projects/Folders to share with. *)
    specific_reservation_required : bool option;
        [@ocaml.doc
          "Indicates whether the auto-created reservation can be consumed by \
           VMs with affinity for \"any\" reservation. If the field is set, \
           then only VMs that target the reservation by name can consume from \
           the delivered reservation."]
    specific_sku_properties :
      Future_reservation_specific_sku_properties.t option;
        (** Future Reservation configuration to indicate instance properties and total count. *)
    status : Future_reservation_status.t option;
        (** Output only. \[Output only\] Status of the Future Reservation *)
    storage_pool_properties :
      Future_reservation_storage_pool_properties.t option;
        (** Storage pool details for the future reservation. *)
    time_window : Future_reservation_time_window.t option;
        (** Time window for this Future Reservation. *)
    zone : string option;
        (** Output only. \[Output Only\] URL of the Zone where this future reservation resides. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aggregate_reservation:Allocation_aggregate_reservation.t ->
    ?auto_created_reservations_delete_time:string ->
    ?auto_created_reservations_duration:Duration.t ->
    ?auto_delete_auto_created_reservations:bool ->
    ?colocation_resource:string ->
    ?commitment_info:Future_reservation_commitment_info.t ->
    ?confidential_compute_type:Future_reservation_confidential_compute_type.t ->
    ?creation_timestamp:string ->
    ?deployment_type:Future_reservation_deployment_type.t ->
    ?description:string ->
    ?enable_emergent_maintenance:bool ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?name_prefix:string ->
    ?params:Future_reservation_params.t ->
    ?planning_status:Future_reservation_planning_status.t ->
    ?reservation_mode:Future_reservation_reservation_mode.t ->
    ?reservation_name:string ->
    ?resource_metadata:Resource_metadata.t ->
    ?resource_name:string ->
    ?scheduling_type:Future_reservation_scheduling_type.t ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?share_settings:Share_settings.t ->
    ?specific_reservation_required:bool ->
    ?specific_sku_properties:Future_reservation_specific_sku_properties.t ->
    ?status:Future_reservation_status.t ->
    ?storage_pool_properties:Future_reservation_storage_pool_properties.t ->
    ?time_window:Future_reservation_time_window.t ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Future_reservations_scoped_list_warning_code *)
module Future_reservations_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Future_reservations_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Future_reservations_scoped_list_warning_data_item *)
module Future_reservations_scoped_list_warning_data_item : sig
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

(** Informational warning which replaces the list of future reservations when the list is empty.

@canonical Gcloud_compute_v1.Future_reservations_scoped_list_warning *)
module Future_reservations_scoped_list_warning : sig
  type t = {
    code : Future_reservations_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Future_reservations_scoped_list_warning_data_item.t list option;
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
    ?code:Future_reservations_scoped_list_warning_code.t ->
    ?data:Future_reservations_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Future_reservations_aggregated_list_response.t}.

@canonical Gcloud_compute_v1.Future_reservations_scoped_list *)
module Future_reservations_scoped_list : sig
  type t = {
    future_reservations : Future_reservation.t list option;
        (** A list of future reservations contained in this scope. *)
    warning : Future_reservations_scoped_list_warning.t option;
        (** Informational warning which replaces the list of future reservations when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?future_reservations:Future_reservation.t list ->
    ?warning:Future_reservations_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Future_reservations_aggregated_list_response_warning_code *)
module Future_reservations_aggregated_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Future_reservations_aggregated_list_response_warning.t}.

@canonical Gcloud_compute_v1.Future_reservations_aggregated_list_response_warning_data_item *)
module Future_reservations_aggregated_list_response_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Future_reservations_aggregated_list_response_warning *)
module Future_reservations_aggregated_list_response_warning : sig
  type t = {
    code : Future_reservations_aggregated_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data :
      Future_reservations_aggregated_list_response_warning_data_item.t list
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
    ?code:Future_reservations_aggregated_list_response_warning_code.t ->
    ?data:Future_reservations_aggregated_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of future reservations.

@canonical Gcloud_compute_v1.Future_reservations_aggregated_list_response *)
module Future_reservations_aggregated_list_response : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items :
      Future_reservations_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of Future reservation resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#futureReservationsAggregatedListResponse for future resevation aggregated list response. Default: [compute#futureReservationsAggregatedListResponse]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Future_reservations_aggregated_list_response_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Future_reservations_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Future_reservations_aggregated_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Future_reservations_list_response_warning_code *)
module Future_reservations_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Future_reservations_list_response_warning.t}.

@canonical Gcloud_compute_v1.Future_reservations_list_response_warning_data_item *)
module Future_reservations_list_response_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Future_reservations_list_response_warning *)
module Future_reservations_list_response_warning : sig
  type t = {
    code : Future_reservations_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Future_reservations_list_response_warning_data_item.t list option;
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
    ?code:Future_reservations_list_response_warning_code.t ->
    ?data:Future_reservations_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Future_reservations_list_response *)
module Future_reservations_list_response : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    items : Future_reservation.t list option;
        (** \[Output Only\] A list of future reservation resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource.Alwayscompute#FutureReservationsListResponse for lists of reservations Default: [compute#futureReservationsListResponse]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Future_reservations_list_response_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Future_reservation.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Future_reservations_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

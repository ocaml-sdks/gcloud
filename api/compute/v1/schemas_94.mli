(** Schemas (part 94): see {!Gcloud_compute_v1}. *)

(** Type of the [maintenanceReasons] member of {!Gcloud_compute_v1.Upcoming_maintenance.t}.

@canonical Gcloud_compute_v1.Upcoming_maintenance_maintenance_reasons_item *)
module Upcoming_maintenance_maintenance_reasons_item : sig
  type t =
    | FAILURE_CUSTOMER_REPORTED
        (** Maintenance due to a fault reported by the customer via the R&R (Report-and-Replace) API. *)
    | FAILURE_DISK  (** Maintenance due to disk errors. *)
    | FAILURE_GPU  (** Maintenance due to GPU errors. *)
    | FAILURE_GPU_MULTIPLE_FAULTY_HOSTS_CUSTOMER_REPORTED
        (** Maintenance due to customer reported multiple faulty hosts via R&R Subblock API. *)
    | FAILURE_GPU_NVLINK_SWITCH_CUSTOMER_REPORTED
        (** Maintenance due to customer reported NVLink switch failure via R&R Subblock API. *)
    | FAILURE_GPU_TEMPERATURE  (** Maintenance due to high GPU temperature. *)
    | FAILURE_GPU_XID  (** Maintenance due to GPU xid failure. *)
    | FAILURE_INFRA  (** Maintenance due to infrastructure errors. *)
    | FAILURE_INTERFACE  (** Maintenance due to interface errors. *)
    | FAILURE_MEMORY  (** Maintenance due to memory errors. *)
    | FAILURE_NETWORK  (** Maintenance due to network errors. *)
    | FAILURE_NVLINK  (** Maintenance due to NVLink failure. *)
    | FAILURE_REDUNDANT_HARDWARE_FAULT
        (** Maintenance due to redundant hardware fault. *)
    | FAILURE_TPU  (** Maintenance due to TPU errors. *)
    | INFRASTRUCTURE_RELOCATION
        (** Maintenance due to infrastructure relocation. *)
    | MAINTENANCE_REASON_UNKNOWN
        (** Unknown maintenance reason. Do not use this value. *)
    | PLANNED_NETWORK_UPDATE  (** Maintenance due to planned network update. *)
    | PLANNED_UPDATE  (** Maintenance due to planned update to the instance. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [maintenanceStatus] member of {!Gcloud_compute_v1.Upcoming_maintenance.t}.

@canonical Gcloud_compute_v1.Upcoming_maintenance_maintenance_status *)
module Upcoming_maintenance_maintenance_status : sig
  type t =
    | ONGOING  (** There is ongoing maintenance on this VM. *)
    | PENDING  (** There is pending maintenance. *)
    | UNKNOWN  (** Unknown maintenance status. Do not use this value. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines the type of maintenance.

@canonical Gcloud_compute_v1.Upcoming_maintenance_type *)
module Upcoming_maintenance_type : sig
  type t =
    | MULTIPLE
        (** Multiple maintenance types in one window. This is only intended to be used for groups. *)
    | SCHEDULED
        (** Scheduled maintenance (e.g. maintenance after uptime guarantee is complete). *)
    | UNKNOWN_TYPE  (** No type specified. Do not use this value. *)
    | UNSCHEDULED
        (** Unscheduled maintenance (e.g. emergency maintenance during uptime guarantee). *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Upcoming Maintenance notification information.

@canonical Gcloud_compute_v1.Upcoming_maintenance *)
module Upcoming_maintenance : sig
  type t = {
    can_reschedule : bool option;
        (** Indicates if the maintenance can be customer triggered. *)
    latest_window_start_time : string option;
        (** The latest time for the planned maintenance window to start. This timestamp value is in RFC3339 text format. *)
    maintenance_on_shutdown : bool option;
        (** Indicates whether the UpcomingMaintenance will be triggered on VM shutdown. *)
    maintenance_reasons :
      Upcoming_maintenance_maintenance_reasons_item.t list option;
        (** The reasons for the maintenance. Only valid for vms. *)
    maintenance_status : Upcoming_maintenance_maintenance_status.t option;
    type_ : Upcoming_maintenance_type.t option;
        (** Defines the type of maintenance. *)
    window_end_time : string option;
        (** The time by which the maintenance disruption will be completed. This timestamp value is in RFC3339 text format. *)
    window_start_time : string option;
        (** The current start time of the maintenance window. This timestamp value is in RFC3339 text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?can_reschedule:bool ->
    ?latest_window_start_time:string ->
    ?maintenance_on_shutdown:bool ->
    ?maintenance_reasons:Upcoming_maintenance_maintenance_reasons_item.t list ->
    ?maintenance_status:Upcoming_maintenance_maintenance_status.t ->
    ?type_:Upcoming_maintenance_type.t ->
    ?window_end_time:string ->
    ?window_start_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

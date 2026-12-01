(** Schemas (part 149): see {!Gcloud_compute_v1}. *)

(**/**)

module Upcoming_maintenance = Schemas_94.Upcoming_maintenance

(**/**)

(** The type of maintenance for the reservation.

@canonical Gcloud_compute_v1.Group_maintenance_info_scheduling_type *)
module Group_maintenance_info_scheduling_type : sig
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

(** Maintenance Info for ReservationBlocks.

@canonical Gcloud_compute_v1.Group_maintenance_info *)
module Group_maintenance_info : sig
  type t = {
    instance_maintenance_ongoing_count : int option;
        (** Describes number of instances that have ongoing maintenance. *)
    instance_maintenance_pending_count : int option;
        (** Describes number of instances that have pending maintenance. *)
    maintenance_ongoing_count : int option;
        (** Progress for ongoing maintenance for this group of VMs/hosts. Describes number of hosts in the block that have ongoing maintenance. *)
    maintenance_pending_count : int option;
        (** Progress for ongoing maintenance for this group of VMs/hosts. Describes number of hosts in the block that have pending maintenance. *)
    scheduling_type : Group_maintenance_info_scheduling_type.t option;
        (** The type of maintenance for the reservation. *)
    subblock_infra_maintenance_ongoing_count : int option;
        (** Describes number of subblock Infrastructure that has ongoing maintenance. Here, Subblock Infrastructure Maintenance pertains to upstream hardware contained in the Subblock that is necessary for a VM Family(e.g. NVLink Domains). Not all VM Families will support this field. *)
    subblock_infra_maintenance_pending_count : int option;
        (** Describes number of subblock Infrastructure that has pending maintenance. Here, Subblock Infrastructure Maintenance pertains to upstream hardware contained in the Subblock that is necessary for a VM Family (e.g. NVLink Domains). Not all VM Families will support this field. *)
    upcoming_group_maintenance : Upcoming_maintenance.t option;
        (** Maintenance information on this group of VMs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_maintenance_ongoing_count:int ->
    ?instance_maintenance_pending_count:int ->
    ?maintenance_ongoing_count:int ->
    ?maintenance_pending_count:int ->
    ?scheduling_type:Group_maintenance_info_scheduling_type.t ->
    ?subblock_infra_maintenance_ongoing_count:int ->
    ?subblock_infra_maintenance_pending_count:int ->
    ?upcoming_group_maintenance:Upcoming_maintenance.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

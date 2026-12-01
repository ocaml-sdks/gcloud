(** Schemas (part 52): see {!Gcloud_compute_v1}. *)

(**/**)

module Accelerator_config = Schemas_61.Accelerator_config

(**/**)

(** Type of the [accelerator] member of {!Gcloud_compute_v1.Allocation_aggregate_reservation_reserved_resource_info.t}.

@canonical Gcloud_compute_v1.Allocation_aggregate_reservation_reserved_resource_info_accelerator *)
module Allocation_aggregate_reservation_reserved_resource_info_accelerator : sig
  type t = {
    accelerator_count : int option;
        (** Number of accelerators of specified type. *)
    accelerator_type : string option;
        [@ocaml.doc
          "Full or partial URL to accelerator type. e.g. \
           \"projects/\\{PROJECT\\}/zones/\\{ZONE\\}/acceleratorTypes/ct4l\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?accelerator_count:int -> ?accelerator_type:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [inUseResources] member of {!Gcloud_compute_v1.Allocation_aggregate_reservation.t}.

@canonical Gcloud_compute_v1.Allocation_aggregate_reservation_reserved_resource_info *)
module Allocation_aggregate_reservation_reserved_resource_info : sig
  type t = {
    accelerator :
      Allocation_aggregate_reservation_reserved_resource_info_accelerator.t
      option;
        (** Properties of accelerator resources in this reservation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerator:
      Allocation_aggregate_reservation_reserved_resource_info_accelerator.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The VM family that all instances scheduled against this reservation must belong to.

@canonical Gcloud_compute_v1.Allocation_aggregate_reservation_vm_family *)
module Allocation_aggregate_reservation_vm_family : sig
  type t =
    | VM_FAMILY_CLOUD_TPU_DEVICE_CT3
    | VM_FAMILY_CLOUD_TPU_LITE_DEVICE_CT5L
    | VM_FAMILY_CLOUD_TPU_LITE_POD_SLICE_CT5LP
    | VM_FAMILY_CLOUD_TPU_LITE_POD_SLICE_CT6E
    | VM_FAMILY_CLOUD_TPU_POD_SLICE_CT3P
    | VM_FAMILY_CLOUD_TPU_POD_SLICE_CT4P
    | VM_FAMILY_CLOUD_TPU_POD_SLICE_CT5P
    | VM_FAMILY_CLOUD_TPU_POD_SLICE_TPU7X
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The workload type of the instances that will target this reservation.

@canonical Gcloud_compute_v1.Allocation_aggregate_reservation_workload_type *)
module Allocation_aggregate_reservation_workload_type : sig
  type t =
    | BATCH
        (** Reserved resources will be optimized for BATCH workloads, such as ML training. *)
    | SERVING
        (** Reserved resources will be optimized for SERVING workloads, such as ML inference. *)
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** This reservation type is specified by total resource amounts (e.g. total count of CPUs) and can account for multiple instance SKUs. In other words, one can create instances of varying shapes against this reservation.

@canonical Gcloud_compute_v1.Allocation_aggregate_reservation *)
module Allocation_aggregate_reservation : sig
  type t = {
    in_use_resources :
      Allocation_aggregate_reservation_reserved_resource_info.t list option;
        (** Output only. \[Output only\] List of resources currently in use. *)
    reserved_resources :
      Allocation_aggregate_reservation_reserved_resource_info.t list option;
        (** List of reserved resources (CPUs, memory, accelerators). *)
    vm_family : Allocation_aggregate_reservation_vm_family.t option;
        (** The VM family that all instances scheduled against this reservation must belong to. *)
    workload_type : Allocation_aggregate_reservation_workload_type.t option;
        (** The workload type of the instances that will target this reservation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?in_use_resources:
      Allocation_aggregate_reservation_reserved_resource_info.t list ->
    ?reserved_resources:
      Allocation_aggregate_reservation_reserved_resource_info.t list ->
    ?vm_family:Allocation_aggregate_reservation_vm_family.t ->
    ?workload_type:Allocation_aggregate_reservation_workload_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the disk interface to use for attaching this disk, which is either SCSI or NVME. The default isSCSI. For performance characteristics of SCSI over NVMe, seeLocal SSD performance.

@canonical Gcloud_compute_v1.Allocation_specific_sku_allocation_allocated_instance_properties_reserved_disk_interface *)
module
  Allocation_specific_sku_allocation_allocated_instance_properties_reserved_disk_interface : sig
  type t =
    | NVME
    | SCSI
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [localSsds] member of {!Gcloud_compute_v1.Allocation_specific_sku_allocation_reserved_instance_properties.t}.

@canonical Gcloud_compute_v1.Allocation_specific_sku_allocation_allocated_instance_properties_reserved_disk *)
module
  Allocation_specific_sku_allocation_allocated_instance_properties_reserved_disk : sig
  type t = {
    disk_size_gb : int64 option;
        (** Specifies the size of the disk in base-2 GB. *)
    interface :
      Allocation_specific_sku_allocation_allocated_instance_properties_reserved_disk_interface
      .t
      option;
        (** Specifies the disk interface to use for attaching this disk, which is either SCSI or NVME. The default isSCSI. For performance characteristics of SCSI over NVMe, seeLocal SSD performance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disk_size_gb:int64 ->
    ?interface:
      Allocation_specific_sku_allocation_allocated_instance_properties_reserved_disk_interface
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Properties of the SKU instances being reserved. Next ID: 10

@canonical Gcloud_compute_v1.Allocation_specific_sku_allocation_reserved_instance_properties *)
module Allocation_specific_sku_allocation_reserved_instance_properties : sig
  type t = {
    guest_accelerators : Accelerator_config.t list option;
        (** Specifies accelerator type and count. *)
    local_ssds :
      Allocation_specific_sku_allocation_allocated_instance_properties_reserved_disk
      .t
      list
      option;
        (** Specifies amount of local ssd to reserve with each instance. The type of disk is local-ssd. *)
    location_hint : string option;
        (** An opaque location hint used to place the allocation close to other resources. This field is for use by internal tools that use the public API. *)
    machine_type : string option;
        (** Specifies type of machine (name only) which has fixed number of vCPUs and fixed amount of memory. This also includes specifying custom machine type following custom-NUMBER_OF_CPUS-AMOUNT_OF_MEMORY pattern. *)
    min_cpu_platform : string option;
        (** Minimum cpu platform the reservation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?guest_accelerators:Accelerator_config.t list ->
    ?local_ssds:
      Allocation_specific_sku_allocation_allocated_instance_properties_reserved_disk
      .t
      list ->
    ?location_hint:string ->
    ?machine_type:string ->
    ?min_cpu_platform:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

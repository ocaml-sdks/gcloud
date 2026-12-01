(** Schemas (part 154): see {!Gcloud_compute_v1}. *)

(** @canonical Gcloud_compute_v1.Region_disk_update_kms_key_request *)
module Region_disk_update_kms_key_request : sig
  type t = {
    kms_key_name : string option;
        (** Optional. The new KMS key to replace the current one on the disk. If empty, the disk will be re-encrypted using the primary version of the disk's current KMS key.

The KMS key can be provided in the following formats:

{[
 - projects/project_id/locations/location/keyRings/key_ring/cryptoKeys/key
]}

Where project is the project ID or project number. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?kms_key_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Region_disks_add_resource_policies_request *)
module Region_disks_add_resource_policies_request : sig
  type t = {
    resource_policies : string list option;
        (** Resource policies to be added to this disk. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource_policies:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Region_disks_remove_resource_policies_request *)
module Region_disks_remove_resource_policies_request : sig
  type t = {
    resource_policies : string list option;
        (** Resource policies to be removed from this disk. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource_policies:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Region_disks_resize_request *)
module Region_disks_resize_request : sig
  type t = {
    size_gb : int64 option;
        (** The new size of the regional persistent disk, which is specified in GB. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?size_gb:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Region_disks_start_async_replication_request *)
module Region_disks_start_async_replication_request : sig
  type t = {
    async_secondary_disk : string option;
        (** The secondary disk to start asynchronous replication to. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/disks/disk
 
 - https://www.googleapis.com/compute/v1/projects/project/regions/region/disks/disk
 
 - projects/project/zones/zone/disks/disk
 
 - projects/project/regions/region/disks/disk
 
 - zones/zone/disks/disk
 
 - regions/region/disks/disk
]} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?async_secondary_disk:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

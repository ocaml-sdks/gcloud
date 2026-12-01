(** Schemas (part 165): see {!Gcloud_compute_v1}. *)

(**/**)

module Customer_encryption_key = Schemas_162.Customer_encryption_key
module Guest_os_feature = Schemas_162.Guest_os_feature

(**/**)

(** Type of the [instantSnapshotGroupParameters] member of {!Gcloud_compute_v1.Bulk_insert_disk_resource.t}.

@canonical Gcloud_compute_v1.Instant_snapshot_group_parameters *)
module Instant_snapshot_group_parameters : sig
  type t = {
    source_instant_snapshot_group : string option;
        (** The source instant snapshot group used to create disks. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/instantSnapshotGroups/instantSnapshotGroup
 - projects/project/zones/zone/instantSnapshotGroups/instantSnapshotGroup
 - zones/zone/instantSnapshotGroups/instantSnapshotGroup
]} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?source_instant_snapshot_group:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [snapshotGroupParameters] member of {!Gcloud_compute_v1.Bulk_insert_disk_resource.t}.

@canonical Gcloud_compute_v1.Snapshot_group_parameters *)
module Snapshot_group_parameters : sig
  type t = {
    replica_zones : string list option;
        (** URLs of the zones where disks should be replicated to. Only applicable for regional resources. *)
    source_snapshot_group : string option;
        (** The source snapshot group used to create disks. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/global/snapshotGroups/snapshotGroup 
]}

{ul
{- projects/project/global/snapshotGroups/snapshotGroup

{ul
{- global/snapshotGroups/snapshotGroup}}}} *)
    type_ : string option;
        (** URL of the disk type resource describing which disk type to use to create disks. Provide this when creating the disk. For example:projects/project/zones/zone/diskTypes/pd-ssd. See Persistent disk types. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?replica_zones:string list ->
    ?source_snapshot_group:string ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A transient resource used in compute.disks.bulkInsert and compute.regionDisks.bulkInsert. It is only used to process requests and is not persisted.

@canonical Gcloud_compute_v1.Bulk_insert_disk_resource *)
module Bulk_insert_disk_resource : sig
  type t = {
    instant_snapshot_group_parameters :
      Instant_snapshot_group_parameters.t option;
        (** The parameters for the instant snapshot group. *)
    snapshot_group_parameters : Snapshot_group_parameters.t option;
        (** The parameters for the snapshot group. The usage of snapshot group feature is restricted. *)
    source_consistency_group_policy : string option;
        (** The URL of the DiskConsistencyGroupPolicy for the group of disks to clone. This may be a full or partial URL, such as:

{[
 - https://www.googleapis.com/compute/v1/projects/project/regions/region/resourcePolicies/resourcePolicy
 
 - projects/project/regions/region/resourcePolicies/resourcePolicy
 
 - regions/region/resourcePolicies/resourcePolicy
]} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instant_snapshot_group_parameters:Instant_snapshot_group_parameters.t ->
    ?snapshot_group_parameters:Snapshot_group_parameters.t ->
    ?source_consistency_group_policy:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The access mode of the disk.

{[
 - READ_WRITE_SINGLE: The default AccessMode, means the
 disk can be attached to single instance in RW mode.
 - READ_WRITE_MANY: The AccessMode means the disk can be
 attached to multiple instances in RW mode.
 - READ_ONLY_MANY: The AccessMode means the disk can be
 attached to multiple instances in RO mode.
]}

The AccessMode is only valid for Hyperdisk disk types.

@canonical Gcloud_compute_v1.Disk_access_mode *)
module Disk_access_mode : sig
  type t =
    | READ_ONLY_MANY
        (** The AccessMode means the disk can be attached to multiple instances in RO mode. *)
    | READ_WRITE_MANY
        (** The AccessMode means the disk can be attached to multiple instances in RW mode. *)
    | READ_WRITE_SINGLE
        (** The default AccessMode, means the disk can be attached to single instance in RW mode. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The architecture of the disk. Valid values are ARM64 or X86_64.

@canonical Gcloud_compute_v1.Disk_architecture *)
module Disk_architecture : sig
  type t =
    | ARCHITECTURE_UNSPECIFIED
        (** Default value indicating Architecture is not set. *)
    | ARM64  (** Machines with architecture ARM64 *)
    | X86_64  (** Machines with architecture X86_64 *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [asyncReplicationDisk] member of {!Gcloud_compute_v1.Disk_async_replication_list.t}.

@canonical Gcloud_compute_v1.Disk_async_replication *)
module Disk_async_replication : sig
  type t = {
    consistency_group_policy : string option;
        (** Output only. \[Output Only\] URL of the DiskConsistencyGroupPolicy if replication was started on the disk as a member of a group. *)
    consistency_group_policy_id : string option;
        (** Output only. \[Output Only\] ID of the DiskConsistencyGroupPolicy if replication was started on the disk as a member of a group. *)
    disk : string option;
        (** The other disk asynchronously replicated to or from the current disk. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/disks/disk 
]}

{ul
{- projects/project/zones/zone/disks/disk}
{- zones/zone/disks/disk}} *)
    disk_id : string option;
        (** Output only. \[Output Only\] The unique ID of the other disk asynchronously replicated to or from the current disk. This value identifies the exact disk that was used to create this replication. For example, if you started replicating the persistent disk from a disk that was later deleted and recreated under the same name, the disk ID would identify the exact version of the disk that was used. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?consistency_group_policy:string ->
    ?consistency_group_policy_id:string ->
    ?disk:string ->
    ?disk_id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [asyncSecondaryDisks] member of {!Gcloud_compute_v1.Disk.t}.

@canonical Gcloud_compute_v1.Disk_async_replication_list *)
module Disk_async_replication_list : sig
  type t = { async_replication_disk : Disk_async_replication.t option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?async_replication_disk:Disk_async_replication.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Additional disk params.

@canonical Gcloud_compute_v1.Disk_params *)
module Disk_params : sig
  type t = {
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the disk. Tag keys \
           and values have the same definition as resource manager tags. Keys \
           and values can be either in numeric format, such as \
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

(** Type of the [state] member of {!Gcloud_compute_v1.Disk_resource_status_async_replication_status.t}.

@canonical Gcloud_compute_v1.Disk_resource_status_async_replication_status_state *)
module Disk_resource_status_async_replication_status_state : sig
  type t =
    | ACTIVE  (** Replication is active. *)
    | CREATED
        (** Secondary disk is created and is waiting for replication to start. *)
    | STARTING  (** Replication is starting. *)
    | STATE_UNSPECIFIED
    | STOPPED  (** Replication is stopped. *)
    | STOPPING  (** Replication is stopping. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [asyncPrimaryDisk] member of {!Gcloud_compute_v1.Disk_resource_status.t}.

@canonical Gcloud_compute_v1.Disk_resource_status_async_replication_status *)
module Disk_resource_status_async_replication_status : sig
  type t = {
    state : Disk_resource_status_async_replication_status_state.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?state:Disk_resource_status_async_replication_status_state.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [resourceStatus] member of {!Gcloud_compute_v1.Disk.t}.

@canonical Gcloud_compute_v1.Disk_resource_status *)
module Disk_resource_status : sig
  type t = {
    async_primary_disk : Disk_resource_status_async_replication_status.t option;
    async_secondary_disks :
      Disk_resource_status_async_replication_status.t
      Gcloud_runtime.String_map.t
      option;
        (** Key: disk, value: AsyncReplicationStatus message *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?async_primary_disk:Disk_resource_status_async_replication_status.t ->
    ?async_secondary_disks:
      Disk_resource_status_async_replication_status.t
      Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The status of disk creation.

{[
 - CREATING: Disk is provisioning.
 - RESTORING: Source data is being copied into the
 disk.
 - FAILED: Disk creation failed.
 - READY: Disk is ready for use.
 - DELETING: Disk is deleting.
]}

@canonical Gcloud_compute_v1.Disk_status *)
module Disk_status : sig
  type t =
    | CREATING  (** Disk is provisioning *)
    | DELETING  (** Disk is deleting. *)
    | FAILED  (** Disk creation failed. *)
    | READY  (** Disk is ready for use. *)
    | RESTORING  (** Source data is being copied into the disk. *)
    | UNAVAILABLE
        (** Disk is currently unavailable and cannot be accessed, attached or detached. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a Persistent Disk resource.

Google Compute Engine has two Disk resources:

{ul
{- {{:/compute/docs/reference/rest/v1/disks} Zonal}}
{- {{:/compute/docs/reference/rest/v1/regionDisks} Regional}}}

Persistent disks are required for running your VM instances. Create both boot and non-boot (data) persistent disks. For more information, read Persistent Disks. For more storage options, read Storage options.

The disks resource represents a zonal persistent disk. For more information, readZonal persistent disks.

The regionDisks resource represents a regional persistent disk.  For more information, read Regional resources.

@canonical Gcloud_compute_v1.Disk *)
module Disk : sig
  type t = {
    access_mode : Disk_access_mode.t option;
        (** The access mode of the disk.

{[
 - READ_WRITE_SINGLE: The default AccessMode, means the
 disk can be attached to single instance in RW mode.
 - READ_WRITE_MANY: The AccessMode means the disk can be
 attached to multiple instances in RW mode.
 - READ_ONLY_MANY: The AccessMode means the disk can be
 attached to multiple instances in RO mode.
]}

The AccessMode is only valid for Hyperdisk disk types. *)
    architecture : Disk_architecture.t option;
        (** The architecture of the disk. Valid values are ARM64 or X86_64. *)
    async_primary_disk : Disk_async_replication.t option;
        (** Disk asynchronously replicated into this disk. *)
    async_secondary_disks :
      Disk_async_replication_list.t Gcloud_runtime.String_map.t option;
        (** Output only. \[Output Only\] A list of disks this disk is asynchronously replicated to. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    disk_encryption_key : Customer_encryption_key.t option;
        [@ocaml.doc
          "Encrypts the disk using a customer-supplied encryption key or a \
           customer-managed encryption key.\n\n\
           Encryption keys do not protect access to metadata of the disk.\n\n\
           After you encrypt a disk with a customer-supplied key, you must \
           provide the same key if you use the disk later. For example, to \
           create a disk snapshot, to create a disk image, to create a machine \
           image, or to attach the disk to a virtual machine.\n\n\
           After you encrypt a disk with a customer-managed key, \
           thediskEncryptionKey.kmsKeyName is set to a key {e version} name \
           once the disk is created. The disk is encrypted with this version \
           of the key. In the response, diskEncryptionKey.kmsKeyName appears \
           in the following format:\n\n\
           \"diskEncryptionKey.kmsKeyName\": \
           \"projects/kms_project_id/locations/region/keyRings/ \
           key_region/cryptoKeys/key /cryptoKeysVersions/version\n\n\
           If you do not provide an encryption key when creating the disk, \
           then the disk is encrypted using an automatically generated key and \
           you don't need to provide a key to use the disk later."]
    enable_confidential_compute : bool option;
        (** Whether this disk is using confidential compute mode. *)
    guest_os_features : Guest_os_feature.t list option;
        (** A list of features to enable on the guest operating system. Applicable only for bootable images. Read Enabling guest operating system features to see a list of available options. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#disk for disks. Default: [compute#disk]. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this disk, which is essentially a hash of the labels set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve a disk. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels to apply to this disk. These can be later modified by the setLabels method. *)
    last_attach_timestamp : string option;
        (** Output only. \[Output Only\] Last attach timestamp inRFC3339 text format. *)
    last_detach_timestamp : string option;
        (** Output only. \[Output Only\] Last detach timestamp inRFC3339 text format. *)
    license_codes : int64 list option;
        (** Integer license codes indicating which licenses are attached to this disk. *)
    licenses : string list option;
        (** A list of publicly visible licenses. Reserved for Google's use. *)
    location_hint : string option;
        (** An opaque location hint used to place the disk close to other resources. This field is for use by internal tools that use the public API. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    options : string option;  (** Internal use only. *)
    params : Disk_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    physical_block_size_bytes : int64 option;
        (** Physical block size of the persistent disk, in bytes. If not present in a request, a default value is used. The currently supported size is 4096, other sizes may be added in the future. If an unsupported value is requested, the error message will list the supported values for the caller's project. *)
    provisioned_iops : int64 option;
        (** Indicates how many IOPS to provision for the disk. This sets the number of I/O operations per second that the disk can handle. Values must be between 10,000 and 120,000. For more details, see theExtreme persistent disk documentation. *)
    provisioned_throughput : int64 option;
        (** Indicates how much throughput to provision for the disk. This sets the number of throughput mb per second that the disk can handle. Values must be greater than or equal to 1. *)
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the disk resides. Only applicable for regional resources. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    replica_zones : string list option;
        (** URLs of the zones where the disk should be replicated to. Only applicable for regional resources. *)
    resource_policies : string list option;
        (** Resource policies applied to this disk for automatic snapshot creations. *)
    resource_status : Disk_resource_status.t option;
        (** Output only. \[Output Only\] Status information for the disk resource. *)
    satisfies_pzi : bool option;  (** Output only. Reserved for future use. *)
    satisfies_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    size_gb : int64 option;
        (** Size, in GB, of the persistent disk. You can specify this field when creating a persistent disk using thesourceImage, sourceSnapshot, orsourceDisk parameter, or specify it alone to create an empty persistent disk.

If you specify this field along with a source, the value ofsizeGb must not be less than the size of the source. Acceptable values are greater than 0. *)
    source_consistency_group_policy : string option;
        (** Output only. \[Output Only\] URL of the DiskConsistencyGroupPolicy for a secondary disk that was created using a consistency group. *)
    source_consistency_group_policy_id : string option;
        (** Output only. \[Output Only\] ID of the DiskConsistencyGroupPolicy for a secondary disk that was created using a consistency group. *)
    source_disk : string option;
        (** The source disk used to create this disk. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/disks/disk
 
 - https://www.googleapis.com/compute/v1/projects/project/regions/region/disks/disk
 
 - projects/project/zones/zone/disks/disk
 
 - projects/project/regions/region/disks/disk
 
 - zones/zone/disks/disk
 
 - regions/region/disks/disk
]} *)
    source_disk_id : string option;
        (** Output only. \[Output Only\] The unique ID of the disk used to create this disk. This value identifies the exact disk that was used to create this persistent disk. For example, if you created the persistent disk from a disk that was later deleted and recreated under the same name, the source disk ID would identify the exact version of the disk that was used. *)
    source_image : string option;
        (** The source image used to create this disk. If the source image is deleted, this field will not be set.

To create a disk with one of the public operating system images, specify the image by its family name. For example, specifyfamily/debian-9 to use the latest Debian 9 image:

projects/debian-cloud/global/images/family/debian-9

Alternatively, use a specific version of a public operating system image:

projects/debian-cloud/global/images/debian-9-stretch-vYYYYMMDD

To create a disk with a custom image that you created, specify the image name in the following format:

global/images/my-custom-image

You can also specify a custom image by its image family, which returns the latest version of the image in that family. Replace the image name with family/family-name:

global/images/family/my-image-family *)
    source_image_encryption_key : Customer_encryption_key.t option;
        (** Thecustomer-supplied encryption key of the source image. Required if the source image is protected by a customer-supplied encryption key. *)
    source_image_id : string option;
        (** Output only. \[Output Only\] The ID value of the image used to create this disk. This value identifies the exact image that was used to create this persistent disk. For example, if you created the persistent disk from an image that was later deleted and recreated under the same name, the source image ID would identify the exact version of the image that was used. *)
    source_instant_snapshot : string option;
        (** The source instant snapshot used to create this disk. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/instantSnapshots/instantSnapshot
 - projects/project/zones/zone/instantSnapshots/instantSnapshot 
]}

{ul
{- zones/zone/instantSnapshots/instantSnapshot}} *)
    source_instant_snapshot_id : string option;
        (** Output only. \[Output Only\] The unique ID of the instant snapshot used to create this disk. This value identifies the exact instant snapshot that was used to create this persistent disk. For example, if you created the persistent disk from an instant snapshot that was later deleted and recreated under the same name, the source instant snapshot ID would identify the exact version of the instant snapshot that was used. *)
    source_machine_image : string option;
        (** The machine image to create the disk from. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/global/machineImages/machineImage 
]}

{ul
{- projects/project/global/machineImages/machineImage

{ul
{- global/machineImages/machineImage}}}} *)
    source_machine_image_disk_device_name : string option;
        (** The device name of a disk within a given machine image. The source_machine_image must be specified. *)
    source_machine_image_encryption_key : Customer_encryption_key.t option;
        (** Thecustomer-supplied encryption key of the source machine image. Required if the source machine image is protected by a customer-supplied encryption key. *)
    source_machine_image_id : string option;
        (** Output only. \[Output Only\] The unique ID of the machine image used to create this disk. This value identifies the exact machine image that was used to create this persistent disk. For example, if you created the persistent disk from a machine image that was later deleted and recreated under the same name, the source machine image ID would identify the exact version of the machine image that was used. *)
    source_snapshot : string option;
        (** The source snapshot used to create this disk. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/global/snapshots/snapshot 
]}

{ul
{- projects/project/global/snapshots/snapshot

{ul
{- global/snapshots/snapshot}}}} *)
    source_snapshot_encryption_key : Customer_encryption_key.t option;
        (** Thecustomer-supplied encryption key of the source snapshot. Required if the source snapshot is protected by a customer-supplied encryption key. *)
    source_snapshot_id : string option;
        (** Output only. \[Output Only\] The unique ID of the snapshot used to create this disk. This value identifies the exact snapshot that was used to create this persistent disk. For example, if you created the persistent disk from a snapshot that was later deleted and recreated under the same name, the source snapshot ID would identify the exact version of the snapshot that was used. *)
    source_storage_object : string option;
        (** The full Google Cloud Storage URI where the disk image is stored. This file must be a gzip-compressed tarball whose name ends in .tar.gz or virtual machine disk whose name ends in vmdk. Valid URIs may start with gs:// or https://storage.googleapis.com/. This flag is not optimized for creating multiple disks from a source storage object. To create many disks from a source storage object, use gcloud compute images import instead. *)
    status : Disk_status.t option;
        (** Output only. \[Output Only\] The status of disk creation.

{[
 - CREATING: Disk is provisioning.
 - RESTORING: Source data is being copied into the
 disk.
 - FAILED: Disk creation failed.
 - READY: Disk is ready for use.
 - DELETING: Disk is deleting.
]} *)
    storage_pool : string option;
        (** The storage pool in which the new disk is created. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/storagePools/storagePool
 - projects/project/zones/zone/storagePools/storagePool 
]}

{ul
{- zones/zone/storagePools/storagePool}} *)
    type_ : string option;
        (** URL of the disk type resource describing which disk type to use to create the disk. Provide this when creating the disk. For example:projects/project/zones/zone/diskTypes/pd-ssd. See Persistent disk types. *)
    users : string list option;
        (** Output only. \[Output Only\] Links to the users of the disk (attached instances) in form:projects/project/zones/zone/instances/instance *)
    zone : string option;
        (** Output only. \[Output Only\] URL of the zone where the disk resides. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access_mode:Disk_access_mode.t ->
    ?architecture:Disk_architecture.t ->
    ?async_primary_disk:Disk_async_replication.t ->
    ?async_secondary_disks:
      Disk_async_replication_list.t Gcloud_runtime.String_map.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?disk_encryption_key:Customer_encryption_key.t ->
    ?enable_confidential_compute:bool ->
    ?guest_os_features:Guest_os_feature.t list ->
    ?id:int64 ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?last_attach_timestamp:string ->
    ?last_detach_timestamp:string ->
    ?license_codes:int64 list ->
    ?licenses:string list ->
    ?location_hint:string ->
    ?name:string ->
    ?options:string ->
    ?params:Disk_params.t ->
    ?physical_block_size_bytes:int64 ->
    ?provisioned_iops:int64 ->
    ?provisioned_throughput:int64 ->
    ?region:string ->
    ?replica_zones:string list ->
    ?resource_policies:string list ->
    ?resource_status:Disk_resource_status.t ->
    ?satisfies_pzi:bool ->
    ?satisfies_pzs:bool ->
    ?self_link:string ->
    ?size_gb:int64 ->
    ?source_consistency_group_policy:string ->
    ?source_consistency_group_policy_id:string ->
    ?source_disk:string ->
    ?source_disk_id:string ->
    ?source_image:string ->
    ?source_image_encryption_key:Customer_encryption_key.t ->
    ?source_image_id:string ->
    ?source_instant_snapshot:string ->
    ?source_instant_snapshot_id:string ->
    ?source_machine_image:string ->
    ?source_machine_image_disk_device_name:string ->
    ?source_machine_image_encryption_key:Customer_encryption_key.t ->
    ?source_machine_image_id:string ->
    ?source_snapshot:string ->
    ?source_snapshot_encryption_key:Customer_encryption_key.t ->
    ?source_snapshot_id:string ->
    ?source_storage_object:string ->
    ?status:Disk_status.t ->
    ?storage_pool:string ->
    ?type_:string ->
    ?users:string list ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Disk_list_warning_code *)
module Disk_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Disk_list_warning.t}.

@canonical Gcloud_compute_v1.Disk_list_warning_data_item *)
module Disk_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Disk_list_warning *)
module Disk_list_warning : sig
  type t = {
    code : Disk_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Disk_list_warning_data_item.t list option;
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
    ?code:Disk_list_warning_code.t ->
    ?data:Disk_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of Disk resources.

@canonical Gcloud_compute_v1.Disk_list *)
module Disk_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Disk.t list option;  (** A list of Disk resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#diskList for lists of disks. Default: [compute#diskList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Disk_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Disk.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Disk_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A transient resource used in compute.disks.stopGroupAsyncReplication and compute.regionDisks.stopGroupAsyncReplication. It is only used to process requests and is not persisted.

@canonical Gcloud_compute_v1.Disks_stop_group_async_replication_resource *)
module Disks_stop_group_async_replication_resource : sig
  type t = {
    resource_policy : string option;
        (** The URL of the DiskConsistencyGroupPolicy for the group of disks to stop. This may be a full or partial URL, such as:

{[
 - https://www.googleapis.com/compute/v1/projects/project/regions/region/resourcePolicies/resourcePolicy
 
 - projects/project/regions/region/resourcePolicies/resourcePolicy
 
 - regions/region/resourcePolicies/resourcePolicy
]} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource_policy:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

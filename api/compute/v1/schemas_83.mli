(** Schemas (part 83): see {!Gcloud_compute_v1}. *)

(**/**)

module Customer_encryption_key = Schemas_162.Customer_encryption_key
module Guest_os_feature = Schemas_162.Guest_os_feature
module Initial_state_config = Schemas_72.Initial_state_config

(**/**)

(** Output only. \[Output Only\] The architecture of the attached disk. Valid values are ARM64 or X86_64.

@canonical Gcloud_compute_v1.Attached_disk_architecture *)
module Attached_disk_architecture : sig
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

(** The architecture of the attached disk. Valid values are arm64 or x86_64.

@canonical Gcloud_compute_v1.Attached_disk_initialize_params_architecture *)
module Attached_disk_initialize_params_architecture : sig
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

(** Specifies which action to take on instance update with this disk. Default is to use the existing disk.

@canonical Gcloud_compute_v1.Attached_disk_initialize_params_on_update_action *)
module Attached_disk_initialize_params_on_update_action : sig
  type t =
    | RECREATE_DISK  (** Always recreate the disk. *)
    | RECREATE_DISK_IF_SOURCE_CHANGED
        (** Recreate the disk if source (image, snapshot) of this disk is different from source of existing disk. *)
    | USE_EXISTING_DISK
        (** Use the existing disk, this is the default behaviour. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Input Only\] Specifies the parameters for a new disk that will be created alongside the new instance. Use initialization parameters to create boot disks or local SSDs attached to the new instance.

This field is persisted and returned for instanceTemplate and not returned in the context of instance.

This property is mutually exclusive with the source property; you can only define one or the other, but not both.

@canonical Gcloud_compute_v1.Attached_disk_initialize_params *)
module Attached_disk_initialize_params : sig
  type t = {
    architecture : Attached_disk_initialize_params_architecture.t option;
        (** The architecture of the attached disk. Valid values are arm64 or x86_64. *)
    description : string option;
        (** An optional description. Provide this property when creating the disk. *)
    disk_name : string option;
        (** Specifies the disk name. If not specified, the default is to use the name of the instance. If a disk with the same name already exists in the given region, the existing disk is attached to the new instance and the new disk is not created. *)
    disk_size_gb : int64 option;
        (** Specifies the size of the disk in base-2 GB. The size must be at least 10 GB. If you specify a sourceImage, which is required for boot disks, the default size is the size of the sourceImage. If you do not specify a sourceImage, the default disk size is 500 GB. *)
    disk_type : string option;
        (** Specifies the disk type used for the boot disk or an additional data disk. For valid disk type values, see Supported types for Hyperdisk volumes and Persistent Disk type variables.

When creating a single instance, you must provide either the full or partial URL of the disk type. For example, the following values are valid:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/diskTypes/diskType
 - projects/project/zones/zone/diskTypes/diskType
 - zones/zone/diskTypes/diskType
]}

When creating an instance template, instance flexibility policy, or when creating or updating an all-instances configuration, you specify the disk type without a URL, for example, hyperdisk-balanced.

If you omit this field for a disk, the default disk type depends on the instance's machine series, as follows.

{[
- For first- and second-generation machine series like N1, N2, T2, and
M1, the
   default disk type is Standard Persistent Disk
   (pd-standard).
- For C3, C3D, and M3 the default is Balanced Persistent Disk
(pd-balanced). 
]}

{ul
{- For other third-generation machine series like A3, H3, Z3, all fourth-generation types like C4, N4, M4, and newer machine series, the default is Hyperdisk Balanced (hyperdisk-balanced).}}

The disk type you specify must be compatible with the instance's machine series. For a list of machine series that support Persistent Disk, see Machine series support for Persistent Disk.

For a list of machine series that support Hyperdisk, seeMachine series support for Hyperdisk. *)
    enable_confidential_compute : bool option;
        (** Whether this disk is using confidential compute mode. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels to apply to this disk. These can be later modified by thedisks.setLabels method. This field is only applicable for persistent disks. *)
    licenses : string list option;
        (** A list of publicly visible licenses. Reserved for Google's use. *)
    on_update_action :
      Attached_disk_initialize_params_on_update_action.t option;
        (** Specifies which action to take on instance update with this disk. Default is to use the existing disk. *)
    provisioned_iops : int64 option;
        (** Indicates how many IOPS to provision for the disk. This sets the number of I/O operations per second that the disk can handle. Values must be between 10,000 and 120,000. For more details, see theExtreme persistent disk documentation. *)
    provisioned_throughput : int64 option;
        (** Indicates how much throughput to provision for the disk. This sets the number of throughput mb per second that the disk can handle. Values must greater than or equal to 1. *)
    replica_zones : string list option;
        (** Required for each regional disk associated with the instance. Specify the URLs of the zones where the disk should be replicated to. You must provide exactly two replica zones, and one zone must be the same as the instance zone. *)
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
    resource_policies : string list option;
        (** Resource policies applied to this disk for automatic snapshot creations. Specified using the full or partial URL. For instance template, specify only the resource policy name. *)
    source_image : string option;
        (** The source image to create this disk. When creating a new instance boot disk, one of initializeParams.sourceImage orinitializeParams.sourceSnapshot or disks.source is required.

To create a disk with one of the public operating system images, specify the image by its family name. For example, specifyfamily/debian-9 to use the latest Debian 9 image:

projects/debian-cloud/global/images/family/debian-9

Alternatively, use a specific version of a public operating system image:

projects/debian-cloud/global/images/debian-9-stretch-vYYYYMMDD

To create a disk with a custom image that you created, specify the image name in the following format:

global/images/my-custom-image

You can also specify a custom image by its image family, which returns the latest version of the image in that family. Replace the image name with family/family-name:

global/images/family/my-image-family

If the source image is deleted later, this field will not be set. *)
    source_image_encryption_key : Customer_encryption_key.t option;
        (** Thecustomer-supplied encryption key of the source image. Required if the source image is protected by a customer-supplied encryption key.

InstanceTemplate and InstancePropertiesPatch do not storecustomer-supplied encryption keys, so you cannot create disks for instances in a managed instance group if the source images are encrypted with your own keys. *)
    source_snapshot : string option;
        (** The source snapshot to create this disk. When creating a new instance boot disk, one of initializeParams.sourceSnapshot orinitializeParams.sourceImage or disks.source is required.

To create a disk with a snapshot that you created, specify the snapshot name in the following format:

global/snapshots/my-backup

If the source snapshot is deleted later, this field will not be set.

Note: You cannot create VMs in bulk using a snapshot as the source. Use an image instead when you create VMs using the bulk insert method. *)
    source_snapshot_encryption_key : Customer_encryption_key.t option;
        (** Thecustomer-supplied encryption key of the source snapshot. *)
    storage_pool : string option;
        (** The storage pool in which the new disk is created. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/storagePools/storagePool
 - projects/project/zones/zone/storagePools/storagePool 
]}

{ul
{- zones/zone/storagePools/storagePool}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?architecture:Attached_disk_initialize_params_architecture.t ->
    ?description:string ->
    ?disk_name:string ->
    ?disk_size_gb:int64 ->
    ?disk_type:string ->
    ?enable_confidential_compute:bool ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?licenses:string list ->
    ?on_update_action:Attached_disk_initialize_params_on_update_action.t ->
    ?provisioned_iops:int64 ->
    ?provisioned_throughput:int64 ->
    ?replica_zones:string list ->
    ?resource_manager_tags:string Gcloud_runtime.String_map.t ->
    ?resource_policies:string list ->
    ?source_image:string ->
    ?source_image_encryption_key:Customer_encryption_key.t ->
    ?source_snapshot:string ->
    ?source_snapshot_encryption_key:Customer_encryption_key.t ->
    ?storage_pool:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the disk interface to use for attaching this disk, which is either SCSI or NVME. For most machine types, the default is SCSI. Local SSDs can use either NVME or SCSI. In certain configurations, persistent disks can use NVMe. For more information, seeAbout persistent disks.

@canonical Gcloud_compute_v1.Attached_disk_interface *)
module Attached_disk_interface : sig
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

(** The mode in which to attach this disk, either READ_WRITE orREAD_ONLY. If not specified, the default is to attach the disk in READ_WRITE mode.

@canonical Gcloud_compute_v1.Attached_disk_mode *)
module Attached_disk_mode : sig
  type t =
    | READ_ONLY
        (** Attaches this disk in read-only mode. Multiple virtual machines can use a disk in read-only mode at a time. *)
    | READ_WRITE
        (** {e \[Default\]} Attaches this disk in read-write mode. Only one virtual machine at a time can be attached to a disk in read-write mode. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. For LocalSSD disks on VM Instances in STOPPED or SUSPENDED state, this field is set to PRESERVED if the LocalSSD data has been saved to a persistent location by customer request.  (see the discard_local_ssd option on Stop/Suspend). Read-only in the api.

@canonical Gcloud_compute_v1.Attached_disk_saved_state *)
module Attached_disk_saved_state : sig
  type t =
    | DISK_SAVED_STATE_UNSPECIFIED
        (** {e \[Default\]} Disk state has not been preserved. *)
    | PRESERVED  (** Disk state has been preserved. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the type of the disk, either SCRATCH orPERSISTENT. If not specified, the default isPERSISTENT.

@canonical Gcloud_compute_v1.Attached_disk_type *)
module Attached_disk_type : sig
  type t =
    | PERSISTENT
    | SCRATCH
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** An instance-attached disk resource.

@canonical Gcloud_compute_v1.Attached_disk *)
module Attached_disk : sig
  type t = {
    architecture : Attached_disk_architecture.t option;
        (** Output only. \[Output Only\] The architecture of the attached disk. Valid values are ARM64 or X86_64. *)
    auto_delete : bool option;
        (** Specifies whether the disk will be auto-deleted when the instance is deleted (but not when the disk is detached from the instance). *)
    boot : bool option;
        (** Indicates that this is a boot disk. The virtual machine will use the first partition of the disk for its root filesystem. *)
    device_name : string option;
        (** Specifies a unique device name of your choice that is reflected into the/dev/disk/by-id/google-* tree of a Linux operating system running within the instance. This name can be used to reference the device for mounting, resizing, and so on, from within the instance.

If not specified, the server chooses a default device name to apply to this disk, in the form persistent-disk-x, where x is a number assigned by Google Compute Engine. This field is only applicable for persistent disks. *)
    disk_encryption_key : Customer_encryption_key.t option;
        (** Encrypts or decrypts a disk using acustomer-supplied encryption key.

If you are creating a new disk, this field encrypts the new disk using an encryption key that you provide. If you are attaching an existing disk that is already encrypted, this field decrypts the disk using the customer-supplied encryption key.

If you encrypt a disk using a customer-supplied key, you must provide the same key again when you attempt to use this resource at a later time. For example, you must provide the key when you create a snapshot or an image from the disk or when you attach the disk to a virtual machine instance.

If you do not provide an encryption key, then the disk will be encrypted using an automatically generated key and you do not need to provide a key to use the disk later.

Note:

Instance templates do not storecustomer-supplied encryption keys, so you cannot use your own keys to encrypt disks in amanaged instance group.

You cannot create VMs that have disks with customer-supplied keys using the bulk insert method. *)
    disk_size_gb : int64 option;  (** The size of the disk in GB. *)
    force_attach : bool option;
        (** \[Input Only\] Whether to force attach the regional disk even if it's currently attached to another instance. If you try to force attach a zonal disk to an instance, you will receive an error. *)
    guest_os_features : Guest_os_feature.t list option;
        (** A list of features to enable on the guest operating system. Applicable only for bootable images. Read Enabling guest operating system features to see a list of available options. *)
    index : int option;
        (** Output only. \[Output Only\] A zero-based index to this disk, where 0 is reserved for the boot disk. If you have many disks attached to an instance, each disk would have a unique index number. *)
    initialize_params : Attached_disk_initialize_params.t option;
        (** \[Input Only\] Specifies the parameters for a new disk that will be created alongside the new instance. Use initialization parameters to create boot disks or local SSDs attached to the new instance.

This property is mutually exclusive with the source property; you can only define one or the other, but not both. *)
    interface : Attached_disk_interface.t option;
        (** Specifies the disk interface to use for attaching this disk, which is either SCSI or NVME. For most machine types, the default is SCSI. Local SSDs can use either NVME or SCSI. In certain configurations, persistent disks can use NVMe. For more information, seeAbout persistent disks. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#attachedDisk for attached disks. Default: [compute#attachedDisk]. *)
    licenses : string list option;
        (** Output only. \[Output Only\] Any valid publicly visible licenses. *)
    mode : Attached_disk_mode.t option;
        (** The mode in which to attach this disk, either READ_WRITE orREAD_ONLY. If not specified, the default is to attach the disk in READ_WRITE mode. *)
    saved_state : Attached_disk_saved_state.t option;
        (** Output only. For LocalSSD disks on VM Instances in STOPPED or SUSPENDED state, this field is set to PRESERVED if the LocalSSD data has been saved to a persistent location by customer request.  (see the discard_local_ssd option on Stop/Suspend). Read-only in the api. *)
    shielded_instance_initial_state : Initial_state_config.t option;
        (** Output only. \[Output Only\] shielded vm initial state stored on disk *)
    source : string option;
        (** Specifies a valid partial or full URL to an existing Persistent Disk resource. When creating a new instance boot disk, one ofinitializeParams.sourceImage orinitializeParams.sourceSnapshot or disks.source is required.

If desired, you can also attach existing non-root persistent disks using this property. This field is only applicable for persistent disks.

Note that for InstanceTemplate, specify the disk name for zonal disk, and the URL for regional disk. *)
    type_ : Attached_disk_type.t option;
        (** Specifies the type of the disk, either SCRATCH orPERSISTENT. If not specified, the default isPERSISTENT. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?architecture:Attached_disk_architecture.t ->
    ?auto_delete:bool ->
    ?boot:bool ->
    ?device_name:string ->
    ?disk_encryption_key:Customer_encryption_key.t ->
    ?disk_size_gb:int64 ->
    ?force_attach:bool ->
    ?guest_os_features:Guest_os_feature.t list ->
    ?index:int ->
    ?initialize_params:Attached_disk_initialize_params.t ->
    ?interface:Attached_disk_interface.t ->
    ?kind:string ->
    ?licenses:string list ->
    ?mode:Attached_disk_mode.t ->
    ?saved_state:Attached_disk_saved_state.t ->
    ?shielded_instance_initial_state:Initial_state_config.t ->
    ?source:string ->
    ?type_:Attached_disk_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

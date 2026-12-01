(** Schemas (part 116): see {!Gcloud_compute_v1}. *)

(**/**)

module Accelerator_config = Schemas_61.Accelerator_config
module Customer_encryption_key = Schemas_162.Customer_encryption_key
module Guest_os_feature = Schemas_162.Guest_os_feature
module Instance_properties = Schemas_91.Instance_properties
module Metadata = Schemas_90.Metadata
module Network_interface = Schemas_91.Network_interface
module Scheduling = Schemas_91.Scheduling
module Service_account = Schemas_91.Service_account
module Tags = Schemas_91.Tags

(**/**)

(** Machine Image parameters

@canonical Gcloud_compute_v1.Machine_image_params *)
module Machine_image_params : sig
  type t = {
    excluded_disks : string list option;
        (** Input only. Specifies the list of disk device names that must be excluded from the new machine image. *)
    included_disks : string list option;
        (** Input only. Specifies the list of disk device names that must be included with the new machine image. *)
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the machine image. \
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
    ?excluded_disks:string list ->
    ?included_disks:string list ->
    ?resource_manager_tags:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The architecture of the attached disk.

@canonical Gcloud_compute_v1.Saved_disk_architecture *)
module Saved_disk_architecture : sig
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

(** Output only. \[Output Only\] An indicator whether storageBytes is in a stable state or it is being adjusted as a result of shared storage reallocation. This status can either be UPDATING, meaning the size of the snapshot is being updated, or UP_TO_DATE, meaning the size of the snapshot is up-to-date.

@canonical Gcloud_compute_v1.Saved_disk_storage_bytes_status *)
module Saved_disk_storage_bytes_status : sig
  type t =
    | UPDATING
    | UP_TO_DATE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** An instance-attached disk resource.

@canonical Gcloud_compute_v1.Saved_disk *)
module Saved_disk : sig
  type t = {
    architecture : Saved_disk_architecture.t option;
        (** Output only. \[Output Only\] The architecture of the attached disk. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#savedDisk for attached disks. Default: [compute#savedDisk]. *)
    source_disk : string option;
        (** Output only. Specifies a URL of the disk attached to the source instance. *)
    storage_bytes : int64 option;
        (** Output only. \[Output Only\] Size of the individual disk snapshot used by this machine image. *)
    storage_bytes_status : Saved_disk_storage_bytes_status.t option;
        (** Output only. \[Output Only\] An indicator whether storageBytes is in a stable state or it is being adjusted as a result of shared storage reallocation. This status can either be UPDATING, meaning the size of the snapshot is being updated, or UP_TO_DATE, meaning the size of the snapshot is up-to-date. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?architecture:Saved_disk_architecture.t ->
    ?kind:string ->
    ?source_disk:string ->
    ?storage_bytes:int64 ->
    ?storage_bytes_status:Saved_disk_storage_bytes_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [sourceDiskEncryptionKeys] member of {!Gcloud_compute_v1.Machine_image.t}.

@canonical Gcloud_compute_v1.Source_disk_encryption_key *)
module Source_disk_encryption_key : sig
  type t = {
    disk_encryption_key : Customer_encryption_key.t option;
        (** Thecustomer-supplied encryption key of the source disk. Required if the source disk is protected by a customer-supplied encryption key. *)
    source_disk : string option;
        (** URL of the disk attached to the source instance. This can be a full or valid partial URL. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/disks/disk 
]}

{ul
{- projects/project/zones/zone/disks/disk}
{- zones/zone/disks/disk}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disk_encryption_key:Customer_encryption_key.t ->
    ?source_disk:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the disk interface to use for attaching this disk, which is either SCSI or NVME.

@canonical Gcloud_compute_v1.Saved_attached_disk_interface *)
module Saved_attached_disk_interface : sig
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

(** The mode in which this disk is attached to the source instance, eitherREAD_WRITE or READ_ONLY.

@canonical Gcloud_compute_v1.Saved_attached_disk_mode *)
module Saved_attached_disk_mode : sig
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

(** Output only. \[Output Only\] An indicator whether storageBytes is in a stable state or it is being adjusted as a result of shared storage reallocation. This status can either be UPDATING, meaning the size of the snapshot is being updated, or UP_TO_DATE, meaning the size of the snapshot is up-to-date.

@canonical Gcloud_compute_v1.Saved_attached_disk_storage_bytes_status *)
module Saved_attached_disk_storage_bytes_status : sig
  type t =
    | UPDATING
    | UP_TO_DATE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the type of the attached disk, either SCRATCH orPERSISTENT.

@canonical Gcloud_compute_v1.Saved_attached_disk_type *)
module Saved_attached_disk_type : sig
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

(** DEPRECATED: Please use compute#savedDisk instead. An instance-attached disk resource.

@canonical Gcloud_compute_v1.Saved_attached_disk *)
module Saved_attached_disk : sig
  type t = {
    auto_delete : bool option;
        (** Specifies whether the disk will be auto-deleted when the instance is deleted (but not when the disk is detached from the instance). *)
    boot : bool option;
        (** Indicates that this is a boot disk. The virtual machine will use the first partition of the disk for its root filesystem. *)
    device_name : string option;
        (** Specifies the name of the disk attached to the source instance. *)
    disk_encryption_key : Customer_encryption_key.t option;
        (** The encryption key for the disk. *)
    disk_size_gb : int64 option;  (** The size of the disk in base-2 GB. *)
    disk_type : string option;
        (** Output only. \[Output Only\] URL of the disk type resource. For example:projects/project/zones/zone/diskTypes/pd-standard or pd-ssd *)
    guest_os_features : Guest_os_feature.t list option;
        (** A list of features to enable on the guest operating system. Applicable only for bootable images. Read Enabling guest operating system features to see a list of available options. *)
    index : int option;
        (** Output only. Specifies zero-based index of the disk that is attached to the source instance. *)
    interface : Saved_attached_disk_interface.t option;
        (** Specifies the disk interface to use for attaching this disk, which is either SCSI or NVME. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#attachedDisk for attached disks. Default: [compute#savedAttachedDisk]. *)
    licenses : string list option;
        (** Output only. \[Output Only\] Any valid publicly visible licenses. *)
    mode : Saved_attached_disk_mode.t option;
        (** The mode in which this disk is attached to the source instance, eitherREAD_WRITE or READ_ONLY. *)
    source : string option;
        (** Specifies a URL of the disk attached to the source instance. *)
    storage_bytes : int64 option;
        (** Output only. \[Output Only\] A size of the storage used by the disk's snapshot by this machine image. *)
    storage_bytes_status : Saved_attached_disk_storage_bytes_status.t option;
        (** Output only. \[Output Only\] An indicator whether storageBytes is in a stable state or it is being adjusted as a result of shared storage reallocation. This status can either be UPDATING, meaning the size of the snapshot is being updated, or UP_TO_DATE, meaning the size of the snapshot is up-to-date. *)
    type_ : Saved_attached_disk_type.t option;
        (** Specifies the type of the attached disk, either SCRATCH orPERSISTENT. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_delete:bool ->
    ?boot:bool ->
    ?device_name:string ->
    ?disk_encryption_key:Customer_encryption_key.t ->
    ?disk_size_gb:int64 ->
    ?disk_type:string ->
    ?guest_os_features:Guest_os_feature.t list ->
    ?index:int ->
    ?interface:Saved_attached_disk_interface.t ->
    ?kind:string ->
    ?licenses:string list ->
    ?mode:Saved_attached_disk_mode.t ->
    ?source:string ->
    ?storage_bytes:int64 ->
    ?storage_bytes_status:Saved_attached_disk_storage_bytes_status.t ->
    ?type_:Saved_attached_disk_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

module Source_instance_properties_key_revocation_action_type : sig
  type t =
    | KEY_REVOCATION_ACTION_TYPE_UNSPECIFIED
        (** Default value. This value is unused. *)
    | NONE  (** Indicates user chose no operation. *)
    | STOP
        (** Indicates user chose to opt for VM shutdown on key revocation. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "KeyRevocationActionType of the instance. Supported options are \"STOP\" and \
   \"NONE\". The default value is \"NONE\" if it is not specified.\n\n\
   @canonical \
   Gcloud_compute_v1.Source_instance_properties_key_revocation_action_type"]

(** PostKeyRevocationActionType of the instance.

@canonical Gcloud_compute_v1.Source_instance_properties_post_key_revocation_action_type *)
module Source_instance_properties_post_key_revocation_action_type : sig
  type t =
    | NOOP  (** Indicates user chose no operation. *)
    | POST_KEY_REVOCATION_ACTION_TYPE_UNSPECIFIED
        (** Default value. This value is unused. *)
    | SHUTDOWN
        (** Indicates user chose to opt for VM shutdown on key revocation. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** DEPRECATED: Please use compute#instanceProperties instead. New properties will not be added to this field.

@canonical Gcloud_compute_v1.Source_instance_properties *)
module Source_instance_properties : sig
  type t = {
    can_ip_forward : bool option;
        (** Enables instances created based on this machine image to send packets with source IP addresses other than their own and receive packets with destination IP addresses other than their own. If these instances will be used as an IP gateway or it will be set as the next-hop in a Route resource, specify true. If unsure, leave this set tofalse. See theEnable IP forwarding documentation for more information. *)
    deletion_protection : bool option;
        (** Whether the instance created from this machine image should be protected against deletion. *)
    description : string option;
        (** An optional text description for the instances that are created from this machine image. *)
    disks : Saved_attached_disk.t list option;
        (** An array of disks that are associated with the instances that are created from this machine image. *)
    guest_accelerators : Accelerator_config.t list option;
        (** A list of guest accelerator cards' type and count to use for instances created from this machine image. *)
    key_revocation_action_type :
      Source_instance_properties_key_revocation_action_type.t option;
        [@ocaml.doc
          "KeyRevocationActionType of the instance. Supported options are \
           \"STOP\" and \"NONE\". The default value is \"NONE\" if it is not \
           specified."]
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels to apply to instances that are created from this machine image. *)
    machine_type : string option;
        (** The machine type to use for instances that are created from this machine image. *)
    metadata : Metadata.t option;
        (** The metadata key/value pairs to assign to instances that are created from this machine image. These pairs can consist of custom metadata or predefined keys. SeeProject and instance metadata for more information. *)
    min_cpu_platform : string option;
        [@ocaml.doc
          "Minimum cpu/platform to be used by instances created from this \
           machine image. The instance may be scheduled on the specified or \
           newer cpu/platform. Applicable values are the friendly names of CPU \
           platforms, such as minCpuPlatform: \"Intel Haswell\" \
           orminCpuPlatform: \"Intel Sandy Bridge\". For more information, \
           read Specifying a Minimum CPU Platform."]
    network_interfaces : Network_interface.t list option;
        (** An array of network access configurations for this interface. *)
    post_key_revocation_action_type :
      Source_instance_properties_post_key_revocation_action_type.t option;
        (** PostKeyRevocationActionType of the instance. *)
    scheduling : Scheduling.t option;
        (** Specifies the scheduling options for the instances that are created from this machine image. *)
    service_accounts : Service_account.t list option;
        (** A list of service accounts with specified scopes. Access tokens for these service accounts are available to the instances that are created from this machine image. Use metadata queries to obtain the access tokens for these instances. *)
    tags : Tags.t option;
        (** A list of tags to apply to the instances that are created from this machine image. The tags identify valid sources or targets for network firewalls. The setTags method can modify this list of tags. Each tag within the list must comply withRFC1035. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?can_ip_forward:bool ->
    ?deletion_protection:bool ->
    ?description:string ->
    ?disks:Saved_attached_disk.t list ->
    ?guest_accelerators:Accelerator_config.t list ->
    ?key_revocation_action_type:
      Source_instance_properties_key_revocation_action_type.t ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?machine_type:string ->
    ?metadata:Metadata.t ->
    ?min_cpu_platform:string ->
    ?network_interfaces:Network_interface.t list ->
    ?post_key_revocation_action_type:
      Source_instance_properties_post_key_revocation_action_type.t ->
    ?scheduling:Scheduling.t ->
    ?service_accounts:Service_account.t list ->
    ?tags:Tags.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The status of the machine image. One of the following values:INVALID, CREATING, READY,DELETING, and UPLOADING.

@canonical Gcloud_compute_v1.Machine_image_status *)
module Machine_image_status : sig
  type t =
    | CREATING
    | DELETING
    | INVALID
    | READY
    | UPLOADING
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a machine image resource.

A machine image is a Compute Engine resource that stores all the configuration, metadata, permissions, and data from one or more disks required to create a Virtual machine (VM) instance. For more information, seeMachine images.

@canonical Gcloud_compute_v1.Machine_image *)
module Machine_image : sig
  type t = {
    creation_timestamp : string option;
        (** Output only. \[Output Only\] The creation timestamp for this machine image inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    guest_flush : bool option;
        (** \[Input Only\] Whether to attempt an application consistent machine image by informing the OS to prepare for the snapshot process. *)
    id : int64 option;
        (** Output only. \[Output Only\] A unique identifier for this machine image. The server defines this identifier. *)
    instance_properties : Instance_properties.t option;
        (** \[Output Only\] Properties of source instance *)
    kind : string option;
        (** Output only. \[Output Only\] The resource type, which is alwayscompute#machineImage for machine image. Default: [compute#machineImage]. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this machine image, which is essentially a hash of the labels set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels.

To see the latest fingerprint, make get() request to the machine image. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels to apply to this machine image. These can be later modified by the setLabels method. *)
    machine_image_encryption_key : Customer_encryption_key.t option;
        (** Encrypts the machine image using acustomer-supplied encryption key.

After you encrypt a machine image using a customer-supplied key, you must provide the same key if you use the machine image later. For example, you must provide the encryption key when you create an instance from the encrypted machine image in a future request.

Customer-supplied encryption keys do not protect access to metadata of the machine image.

If you do not provide an encryption key when creating the machine image, then the machine image will be encrypted using an automatically generated key and you do not need to provide a key to use the machine image later. *)
    name : string option;
        (** Name of the resource; provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    params : Machine_image_params.t option;
        (** Input only. \[Input Only\] Additional parameters that are passed in the request, but are not persisted in the resource. *)
    satisfies_pzi : bool option;  (** Output only. Reserved for future use. *)
    satisfies_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
    saved_disks : Saved_disk.t list option;
        (** Output only. An array of Machine Image specific properties for disks attached to the source instance *)
    self_link : string option;
        (** Output only. \[Output Only\] The URL for this machine image. The server defines this URL. *)
    source_disk_encryption_keys : Source_disk_encryption_key.t list option;
        (** \[Input Only\] Thecustomer-supplied encryption key of the disks attached to the source instance. Required if the source disk is protected by a customer-supplied encryption key. *)
    source_instance : string option;
        (** The source instance used to create the machine image. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/instances/instance 
]}

{ul
{- projects/project/zones/zone/instances/instance}} *)
    source_instance_properties : Source_instance_properties.t option;
        (** Output only. \[Output Only\] DEPRECATED: Please use instance_properties instead for source instance related properties. New properties will not be added to this field. *)
    status : Machine_image_status.t option;
        (** Output only. \[Output Only\] The status of the machine image. One of the following values:INVALID, CREATING, READY,DELETING, and UPLOADING. *)
    storage_locations : string list option;
        (** The regional or multi-regional Cloud Storage bucket location where themachine image is stored. *)
    total_storage_bytes : int64 option;
        (** Output only. \[Output Only\] Total size of the storage used by the machine image. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?description:string ->
    ?guest_flush:bool ->
    ?id:int64 ->
    ?instance_properties:Instance_properties.t ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?machine_image_encryption_key:Customer_encryption_key.t ->
    ?name:string ->
    ?params:Machine_image_params.t ->
    ?satisfies_pzi:bool ->
    ?satisfies_pzs:bool ->
    ?saved_disks:Saved_disk.t list ->
    ?self_link:string ->
    ?source_disk_encryption_keys:Source_disk_encryption_key.t list ->
    ?source_instance:string ->
    ?source_instance_properties:Source_instance_properties.t ->
    ?status:Machine_image_status.t ->
    ?storage_locations:string list ->
    ?total_storage_bytes:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Machine_image_list_warning_code *)
module Machine_image_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Machine_image_list_warning.t}.

@canonical Gcloud_compute_v1.Machine_image_list_warning_data_item *)
module Machine_image_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Machine_image_list_warning *)
module Machine_image_list_warning : sig
  type t = {
    code : Machine_image_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Machine_image_list_warning_data_item.t list option;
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
    ?code:Machine_image_list_warning_code.t ->
    ?data:Machine_image_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of machine images.

@canonical Gcloud_compute_v1.Machine_image_list *)
module Machine_image_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Machine_image.t list option;
        (** A list of MachineImage resources. *)
    kind : string option;
        (** Output only. \[Output Only\] The resource type, which is alwayscompute#machineImagesListResponse for machine image lists. Default: [compute#machineImageList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Machine_image_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Machine_image.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Machine_image_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

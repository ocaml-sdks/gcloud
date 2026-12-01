(** Schemas (part 166): see {!Gcloud_compute_v1}. *)

(**/**)

module Customer_encryption_key = Schemas_162.Customer_encryption_key
module Guest_os_feature = Schemas_162.Guest_os_feature

(**/**)

(** Output only. \[Output Only\] The architecture of the snapshot. Valid values are ARM64 or X86_64.

@canonical Gcloud_compute_v1.Snapshot_architecture *)
module Snapshot_architecture : sig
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

(** Additional snapshot params.

@canonical Gcloud_compute_v1.Snapshot_params *)
module Snapshot_params : sig
  type t = {
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the snapshot. Tag \
           keys and values have the same definition as resource manager tags. \
           Keys and values can be either in numeric format, such as \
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

(** Indicates the type of the snapshot. Valid values are ARCHIVE or STANDARD. The default is STANDARD.

@canonical Gcloud_compute_v1.Snapshot_snapshot_type *)
module Snapshot_snapshot_type : sig
  type t =
    | ARCHIVE
        (** Indicates an archive snapshot, which is recommended for long-term retention and compliance. *)
    | STANDARD
        (** Indicates a standard snapshot, which is recommended for frequent restores. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The status of the snapshot. This can beCREATING, DELETING, FAILED,READY, or UPLOADING.

@canonical Gcloud_compute_v1.Snapshot_status *)
module Snapshot_status : sig
  type t =
    | CREATING  (** Snapshot creation is in progress. *)
    | DELETING  (** Snapshot is currently being deleted. *)
    | FAILED  (** Snapshot creation failed. *)
    | READY  (** Snapshot has been created successfully. *)
    | UPLOADING  (** Snapshot is being uploaded. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Deprecated\] Instead, check the storageBytes field. After snapshot creation, the storageBytesStatus field is alwaysUP_TO_DATE. \[Output Only\] An indicator whether storageBytes is in a stable state or it is being adjusted as a result of shared storage reallocation. This status can either be unset, meaning the snapshot is being created, or UP_TO_DATE, meaning the size of the snapshot is up-to-date.

@canonical Gcloud_compute_v1.Snapshot_storage_bytes_status *)
module Snapshot_storage_bytes_status : sig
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

(** Represents a Persistent Disk Snapshot resource.

You can use snapshots to back up data on a regular interval. For more information, read  Creating persistent disk snapshots.

@canonical Gcloud_compute_v1.Snapshot *)
module Snapshot : sig
  type t = {
    architecture : Snapshot_architecture.t option;
        (** Output only. \[Output Only\] The architecture of the snapshot. Valid values are ARM64 or X86_64. *)
    auto_created : bool option;
        (** Output only. \[Output Only\] Set to true if snapshots are automatically created by applying resource policy on the target disk. *)
    chain_name : string option;
        (** Creates the new snapshot in the snapshot chain labeled with the specified name. The chain name must be 1-63 characters long and comply with RFC1035. This is an uncommon option only for advanced service owners who needs to create separate snapshot chains, for example, for chargeback tracking. When you describe your snapshot resource, this field is visible only if it has a non-empty value. *)
    creation_size_bytes : int64 option;
        (** Output only. \[Output Only\] Size in bytes of the snapshot at creation time. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    disk_size_gb : int64 option;
        (** Output only. \[Output Only\] Size of the source disk, specified in GB. *)
    download_bytes : int64 option;
        (** Output only. \[Output Only\] Number of bytes downloaded to restore a snapshot to a disk. *)
    enable_confidential_compute : bool option;
        (** Output only. Whether this snapshot is created from a confidential compute mode disk. \[Output Only\]: This field is not set by user, but from source disk. *)
    guest_flush : bool option;
        (** \[Input Only\] Whether to attempt an application consistent snapshot by informing the OS to prepare for the snapshot process. *)
    guest_os_features : Guest_os_feature.t list option;
        (** Output only. \[Output Only\] A list of features to enable on the guest operating system. Applicable only for bootable images. Read Enabling guest operating system features to see a list of available options. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#snapshot for Snapshot resources. Default: [compute#snapshot]. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this snapshot, which is essentially a hash of the labels set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve a snapshot. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels to apply to this snapshot. These can be later modified by the setLabels method. Label values may be empty. *)
    license_codes : int64 list option;
        (** Output only. \[Output Only\] Integer license codes indicating which licenses are attached to this snapshot. *)
    licenses : string list option;
        (** Output only. \[Output Only\] A list of public visible licenses that apply to this snapshot. This can be because the original image had licenses attached (such as a Windows image). *)
    location_hint : string option;
        (** An opaque location hint used to place the snapshot close to other resources. This field is for use by internal tools that use the public API. *)
    name : string option;
        (** Name of the resource; provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    params : Snapshot_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the snapshot resides. Only applicable for regional snapshots. *)
    satisfies_pzi : bool option;  (** Output only. Reserved for future use. *)
    satisfies_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    snapshot_encryption_key : Customer_encryption_key.t option;
        (** Encrypts the snapshot using acustomer-supplied encryption key.

After you encrypt a snapshot using a customer-supplied key, you must provide the same key if you use the snapshot later. For example, you must provide the encryption key when you create a disk from the encrypted snapshot in a future request.

Customer-supplied encryption keys do not protect access to metadata of the snapshot.

If you do not provide an encryption key when creating the snapshot, then the snapshot will be encrypted using an automatically generated key and you do not need to provide a key to use the snapshot later. *)
    snapshot_group_id : string option;
        (** Output only. \[Output Only\] The unique ID of the snapshot group that this snapshot belongs to. The usage of snapshot group feature is restricted. *)
    snapshot_group_name : string option;
        (** Output only. \[Output only\] The snapshot group that this snapshot belongs to. The usage of snapshot group feature is restricted. *)
    snapshot_type : Snapshot_snapshot_type.t option;
        (** Indicates the type of the snapshot. Valid values are ARCHIVE or STANDARD. The default is STANDARD. *)
    source_disk : string option;
        (** The source disk used to create this snapshot. *)
    source_disk_encryption_key : Customer_encryption_key.t option;
        (** The customer-supplied encryption key of the source disk. Required if the source disk is protected by a customer-supplied encryption key. *)
    source_disk_for_recovery_checkpoint : string option;
        (** The source disk whose recovery checkpoint will be used to create this snapshot. *)
    source_disk_id : string option;
        (** Output only. \[Output Only\] The ID value of the disk used to create this snapshot. This value may be used to determine whether the snapshot was taken from the current or a previous instance of a given disk name. *)
    source_instant_snapshot : string option;
        (** The source instant snapshot used to create this snapshot. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/instantSnapshots/instantSnapshot
 - projects/project/zones/zone/instantSnapshots/instantSnapshot 
]}

{ul
{- zones/zone/instantSnapshots/instantSnapshot}} *)
    source_instant_snapshot_encryption_key : Customer_encryption_key.t option;
        (** Customer provided encryption key when creating Snapshot from Instant Snapshot. *)
    source_instant_snapshot_id : string option;
        (** Output only. \[Output Only\] The unique ID of the instant snapshot used to create this snapshot. This value identifies the exact instant snapshot that was used to create this snapshot. For example, if you created the snapshot from an instant snapshot that was later deleted and recreated under the same name, the source instant snapshot ID would identify the exact instant snapshot that was used. *)
    source_snapshot_schedule_policy : string option;
        (** Output only. \[Output Only\] URL of the resource policy which created this scheduled snapshot. *)
    source_snapshot_schedule_policy_id : string option;
        (** Output only. \[Output Only\] ID of the resource policy which created this scheduled snapshot. *)
    status : Snapshot_status.t option;
        (** Output only. \[Output Only\] The status of the snapshot. This can beCREATING, DELETING, FAILED,READY, or UPLOADING. *)
    storage_bytes : int64 option;
        (** Output only. \[Output Only\] A size of the storage used by the snapshot. As snapshots share storage, this number is expected to change with snapshot creation/deletion. *)
    storage_bytes_status : Snapshot_storage_bytes_status.t option;
        (** Output only. \[Deprecated\] Instead, check the storageBytes field. After snapshot creation, the storageBytesStatus field is alwaysUP_TO_DATE. \[Output Only\] An indicator whether storageBytes is in a stable state or it is being adjusted as a result of shared storage reallocation. This status can either be unset, meaning the snapshot is being created, or UP_TO_DATE, meaning the size of the snapshot is up-to-date. *)
    storage_locations : string list option;
        (** Cloud Storage bucket storage location of the snapshot (regional or multi-regional). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?architecture:Snapshot_architecture.t ->
    ?auto_created:bool ->
    ?chain_name:string ->
    ?creation_size_bytes:int64 ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?disk_size_gb:int64 ->
    ?download_bytes:int64 ->
    ?enable_confidential_compute:bool ->
    ?guest_flush:bool ->
    ?guest_os_features:Guest_os_feature.t list ->
    ?id:int64 ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?license_codes:int64 list ->
    ?licenses:string list ->
    ?location_hint:string ->
    ?name:string ->
    ?params:Snapshot_params.t ->
    ?region:string ->
    ?satisfies_pzi:bool ->
    ?satisfies_pzs:bool ->
    ?self_link:string ->
    ?snapshot_encryption_key:Customer_encryption_key.t ->
    ?snapshot_group_id:string ->
    ?snapshot_group_name:string ->
    ?snapshot_type:Snapshot_snapshot_type.t ->
    ?source_disk:string ->
    ?source_disk_encryption_key:Customer_encryption_key.t ->
    ?source_disk_for_recovery_checkpoint:string ->
    ?source_disk_id:string ->
    ?source_instant_snapshot:string ->
    ?source_instant_snapshot_encryption_key:Customer_encryption_key.t ->
    ?source_instant_snapshot_id:string ->
    ?source_snapshot_schedule_policy:string ->
    ?source_snapshot_schedule_policy_id:string ->
    ?status:Snapshot_status.t ->
    ?storage_bytes:int64 ->
    ?storage_bytes_status:Snapshot_storage_bytes_status.t ->
    ?storage_locations:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

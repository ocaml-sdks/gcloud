(** Schemas (part 71): see {!Gcloud_compute_v1}. *)

(**/**)

module Customer_encryption_key = Schemas_162.Customer_encryption_key
module Deprecation_status = Schemas_3.Deprecation_status
module Guest_os_feature = Schemas_162.Guest_os_feature
module Initial_state_config = Schemas_72.Initial_state_config

(**/**)

(** The architecture of the image. Valid values are ARM64 or X86_64.

@canonical Gcloud_compute_v1.Image_architecture *)
module Image_architecture : sig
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

(** Additional image params.

@canonical Gcloud_compute_v1.Image_params *)
module Image_params : sig
  type t = {
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the image. Tag \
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

(** The parameters of the raw disk image.

@canonical Gcloud_compute_v1.Image_raw_disk *)
module Image_raw_disk : sig
  type t = {
    container_type : string option;
        (** The format used to encode and transmit the block device, which should beTAR. This is just a container and transmission format and not a runtime format. Provided by the client when the disk image is created. *)
    sha1_checksum : string option;
        (** \[Deprecated\] This field is deprecated. An optional SHA1 checksum of the disk image before unpackaging provided by the client when the disk image is created. Pattern: [[a-f0-9]{40}].

{b Deprecated.} *)
    source : string option;
        (** The full Google Cloud Storage URL or Artifact Registry path where the raw disk image archive is stored. The following are valid formats:

{ul
{- https://storage.googleapis.com/bucket_name/image_archive_name}
{- https://storage.googleapis.com/bucket_name/folder_name/image_archive_name}
{- projects/project/locations/location/repositories/repo/packages/package/versions/version_id}
{- projects/project/locations/location/repositories/repo/packages/package/versions/version_id\@dirsum_sha256:hex_value}}

In order to create an image, you must provide the full or partial URL of one of the following:

{ul
{- The rawDisk.source URL}
{- The sourceDisk URL}
{- The sourceImage URL}
{- The sourceSnapshot URL}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?container_type:string ->
    ?sha1_checksum:string ->
    ?source:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The status of the image. An image can be used to create other resources, such as instances, only after the image has been successfully created and the status is set to READY. Possible values are FAILED, PENDING, orREADY.

@canonical Gcloud_compute_v1.Image_status *)
module Image_status : sig
  type t =
    | DELETING  (** Image is deleting. *)
    | FAILED  (** Image creation failed due to an error. *)
    | PENDING  (** Image hasn't been created as yet. *)
    | READY  (** Image has been successfully created. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents an Image resource.

You can use images to create boot disks for your VM instances. For more information, read Images.

@canonical Gcloud_compute_v1.Image *)
module Image : sig
  type t = {
    architecture : Image_architecture.t option;
        (** The architecture of the image. Valid values are ARM64 or X86_64. *)
    archive_size_bytes : int64 option;
        (** Size of the image tar.gz archive stored in Google Cloud Storage (in bytes). *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    deprecated : Deprecation_status.t option;
        (** Output only. The deprecation status associated with this image. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    disk_size_gb : int64 option;
        (** Size of the image when restored onto a persistent disk (in GB). *)
    enable_confidential_compute : bool option;
        (** Output only. Whether this image is created from a confidential compute mode disk. \[Output Only\]: This field is not set by user, but from source disk. *)
    family : string option;
        (** The name of the image family to which this image belongs. The image family name can be from a publicly managed image family provided by Compute Engine, or from a custom image family you create. For example,centos-stream-9 is a publicly available image family. For more information, see Image family best practices.

When creating disks, you can specify an image family instead of a specific image name. The image family always returns its latest image that is not deprecated. The name of the image family must comply with RFC1035. *)
    guest_os_features : Guest_os_feature.t list option;
        (** A list of features to enable on the guest operating system. Applicable only for bootable images. To see a list of available options, see theguestOSfeatures\[\].type parameter. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    image_encryption_key : Customer_encryption_key.t option;
        (** Encrypts the image using acustomer-supplied encryption key.

After you encrypt an image with a customer-supplied key, you must provide the same key if you use the image later (e.g. to create a disk from the image).

Customer-supplied encryption keys do not protect access to metadata of the disk.

If you do not provide an encryption key when creating the image, then the disk will be encrypted using an automatically generated key and you do not need to provide a key to use the image later. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#image for images. Default: [compute#image]. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this image, which is essentially a hash of the labels used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve an image. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels to apply to this image. These can be later modified by the setLabels method. *)
    license_codes : int64 list option;
        (** Integer license codes indicating which licenses are attached to this image. *)
    licenses : string list option;  (** Any applicable license URI. *)
    name : string option;
        (** Name of the resource; provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    params : Image_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    raw_disk : Image_raw_disk.t option;
        (** The parameters of the raw disk image. *)
    satisfies_pzi : bool option;  (** Output only. Reserved for future use. *)
    satisfies_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    shielded_instance_initial_state : Initial_state_config.t option;
        (** Set the secure boot keys of shielded instance. *)
    source_disk : string option;
        (** URL of the source disk used to create this image. For example, the following are valid values:

{ul
{- https://www.googleapis.com/compute/v1/projects/project/zones/zone/disks/disk}
{- projects/project/zones/zone/disks/disk}
{- zones/zone/disks/disk}}

In order to create an image, you must provide the full or partial URL of one of the following:

{ul
{- The rawDisk.source URL}
{- The sourceDisk URL}
{- The sourceImage URL}
{- The sourceSnapshot URL}} *)
    source_disk_encryption_key : Customer_encryption_key.t option;
        (** Thecustomer-supplied encryption key of the source disk. Required if the source disk is protected by a customer-supplied encryption key. *)
    source_disk_id : string option;
        (** Output only. \[Output Only\] The ID value of the disk used to create this image. This value may be used to determine whether the image was taken from the current or a previous instance of a given disk name. *)
    source_image : string option;
        (** URL of the source image used to create this image. The following are valid formats for the URL:

{ul
{- https://www.googleapis.com/compute/v1/projects/project_id/global/ images/image_name}
{- projects/project_id/global/images/image_name}}

In order to create an image, you must provide the full or partial URL of one of the following:

{ul
{- The rawDisk.source URL}
{- The sourceDisk URL}
{- The sourceImage URL}
{- The sourceSnapshot URL}} *)
    source_image_encryption_key : Customer_encryption_key.t option;
        (** The customer-supplied encryption key of the source image. Required if the source image is protected by a customer-supplied encryption key. *)
    source_image_id : string option;
        (** Output only. \[Output Only\] The ID value of the image used to create this image. This value may be used to determine whether the image was taken from the current or a previous instance of a given image name. *)
    source_snapshot : string option;
        (** URL of the source snapshot used to create this image. The following are valid formats for the URL:

{ul
{- https://www.googleapis.com/compute/v1/projects/project_id/global/ snapshots/snapshot_name}
{- projects/project_id/global/snapshots/snapshot_name}}

In order to create an image, you must provide the full or partial URL of one of the following:

{ul
{- The rawDisk.source URL}
{- The sourceDisk URL}
{- The sourceImage URL}
{- The sourceSnapshot URL}} *)
    source_snapshot_encryption_key : Customer_encryption_key.t option;
        (** The customer-supplied encryption key of the source snapshot. Required if the source snapshot is protected by a customer-supplied encryption key. *)
    source_snapshot_id : string option;
        (** Output only. \[Output Only\] The ID value of the snapshot used to create this image. This value may be used to determine whether the snapshot was taken from the current or a previous instance of a given snapshot name. *)
    source_type : string option;
        (** The type of the image used to create this disk. The default and only valid value is RAW. Default: [RAW]. *)
    status : Image_status.t option;
        (** Output only. \[Output Only\] The status of the image. An image can be used to create other resources, such as instances, only after the image has been successfully created and the status is set to READY. Possible values are FAILED, PENDING, orREADY. *)
    storage_locations : string list option;
        (** Cloud Storage bucket storage location of the image (regional or multi-regional). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?architecture:Image_architecture.t ->
    ?archive_size_bytes:int64 ->
    ?creation_timestamp:string ->
    ?deprecated:Deprecation_status.t ->
    ?description:string ->
    ?disk_size_gb:int64 ->
    ?enable_confidential_compute:bool ->
    ?family:string ->
    ?guest_os_features:Guest_os_feature.t list ->
    ?id:int64 ->
    ?image_encryption_key:Customer_encryption_key.t ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?license_codes:int64 list ->
    ?licenses:string list ->
    ?name:string ->
    ?params:Image_params.t ->
    ?raw_disk:Image_raw_disk.t ->
    ?satisfies_pzi:bool ->
    ?satisfies_pzs:bool ->
    ?self_link:string ->
    ?shielded_instance_initial_state:Initial_state_config.t ->
    ?source_disk:string ->
    ?source_disk_encryption_key:Customer_encryption_key.t ->
    ?source_disk_id:string ->
    ?source_image:string ->
    ?source_image_encryption_key:Customer_encryption_key.t ->
    ?source_image_id:string ->
    ?source_snapshot:string ->
    ?source_snapshot_encryption_key:Customer_encryption_key.t ->
    ?source_snapshot_id:string ->
    ?source_type:string ->
    ?status:Image_status.t ->
    ?storage_locations:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

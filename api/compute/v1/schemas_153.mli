(** Schemas (part 153): see {!Gcloud_compute_v1}. *)

(**/**)

module Deprecation_status = Schemas_3.Deprecation_status

(**/**)

(** Represents a Disk Type resource.

Google Compute Engine has two Disk Type resources:

{ul
{- {{:/compute/docs/reference/rest/v1/regionDiskTypes} Regional}}
{- {{:/compute/docs/reference/rest/v1/diskTypes} Zonal}}}

You can choose from a variety of disk types based on your needs. For more information, readStorage options.

The diskTypes resource represents disk types for a zonal persistent disk. For more information, readZonal persistent disks.

The regionDiskTypes resource represents disk types for a regional persistent disk. For more information, read Regional persistent disks.

@canonical Gcloud_compute_v1.Disk_type *)
module Disk_type : sig
  type t = {
    creation_timestamp : string option;
        (** \[Output Only\] Creation timestamp inRFC3339 text format. *)
    default_disk_size_gb : int64 option;
        (** \[Output Only\] Server-defined default disk size in GB. *)
    deprecated : Deprecation_status.t option;
        (** \[Output Only\] The deprecation status associated with this disk type. *)
    description : string option;
        (** \[Output Only\] An optional description of this resource. *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#diskType for disk types. Default: [compute#diskType]. *)
    name : string option;
        (** \[Output Only\] Name of the resource. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    region : string option;
        (** \[Output Only\] URL of the region where the disk type resides. Only applicable for regional resources. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    valid_disk_size : string option;
        [@ocaml.doc
          "\\[Output Only\\] An optional textual description of the valid disk \
           size, such as \"10GB-10TB\"."]
    zone : string option;
        (** \[Output Only\] URL of the zone where the disk type resides. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?default_disk_size_gb:int64 ->
    ?deprecated:Deprecation_status.t ->
    ?description:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?region:string ->
    ?self_link:string ->
    ?valid_disk_size:string ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

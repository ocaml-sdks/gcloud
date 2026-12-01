(** Schemas (part 114): see {!Gcloud_compute_v1}. *)

(**/**)

module Duration = Schemas_123.Duration

(**/**)

(** Type of the [licenseAlias] member of {!Gcloud_compute_v1.License_code.t}.

@canonical Gcloud_compute_v1.License_code_license_alias *)
module License_code_license_alias : sig
  type t = {
    description : string option;
        (** Output only. \[Output Only\] Description of this License Code. *)
    self_link : string option;
        (** Output only. \[Output Only\] URL of license corresponding to this License Code. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?description:string -> ?self_link:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] Current state of this License Code.

@canonical Gcloud_compute_v1.License_code_state *)
module License_code_state : sig
  type t =
    | DISABLED
        (** Machines are not allowed to attach boot disks with this License Code. Requests to create new resources with this license will be rejected. *)
    | ENABLED
        (** Use is allowed for anyone with USE_READ_ONLY access to this License Code. *)
    | RESTRICTED  (** Use of this license is limited to a project whitelist. *)
    | STATE_UNSPECIFIED
    | TERMINATED  (** Reserved state. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a License Code resource.

A License Code is a unique identifier used to represent alicense resource. {e Caution} This resource is intended for use only by third-party partners who are creatingCloud Marketplace images.

@canonical Gcloud_compute_v1.License_code *)
module License_code : sig
  type t = {
    allowed_replacement_licenses : string list option;
        (** Specifies licenseCodes of licenses that can replace this license. Note: such replacements are allowed even if removable_from_disk is false. *)
    appendable_to_disk : bool option;
        (** If true, this license can be appended to an existing disk's set of licenses. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** Output only. \[Output Only\] Description of this License Code. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    incompatible_licenses : string list option;
        (** Specifies licenseCodes of licenses that are incompatible with this license. If a license is incompatible with this license, it cannot be attached to the same disk or image. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#licenseCode for licenses. Default: [compute#licenseCode]. *)
    license_alias : License_code_license_alias.t list option;
        (** \[Output Only\] URL and description aliases of Licenses with the same License Code. *)
    minimum_retention : Duration.t option;
        (** If set, this license will be unable to be removed or replaced once attached to a disk until the minimum_retention period has passed. *)
    multi_tenant_only : bool option;
        (** If true, this license can only be used on VMs on multi tenant nodes. *)
    name : string option;
        (** Output only. \[Output Only\] Name of the resource. The name is 1-20 characters long and must be a valid 64 bit integer. Pattern: [[0-9]{0,20}?]. *)
    os_license : bool option;
        (** If true, indicates this is an OS license. Only one OS license can be attached to a disk or image at a time. *)
    removable_from_disk : bool option;
        (** If true, this license can be removed from a disk's set of licenses, with no replacement license needed. *)
    required_coattached_licenses : string list option;
        (** Specifies the set of permissible coattached licenseCodes of licenses that satisfy the coattachment requirement of this license. At least one license from the set must be attached to the same disk or image as this license. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    sole_tenant_only : bool option;
        (** If true, this license can only be used on VMs on sole tenant nodes. *)
    state : License_code_state.t option;
        (** Output only. \[Output Only\] Current state of this License Code. *)
    transferable : bool option;
        (** Output only. \[Output Only\] If true, the license will remain attached when creating images or snapshots from disks. Otherwise, the license is not transferred. *)
    update_timestamp : string option;
        (** Output only. \[Output Only\] Last update timestamp inRFC3339 text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allowed_replacement_licenses:string list ->
    ?appendable_to_disk:bool ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?id:int64 ->
    ?incompatible_licenses:string list ->
    ?kind:string ->
    ?license_alias:License_code_license_alias.t list ->
    ?minimum_retention:Duration.t ->
    ?multi_tenant_only:bool ->
    ?name:string ->
    ?os_license:bool ->
    ?removable_from_disk:bool ->
    ?required_coattached_licenses:string list ->
    ?self_link:string ->
    ?sole_tenant_only:bool ->
    ?state:License_code_state.t ->
    ?transferable:bool ->
    ?update_timestamp:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

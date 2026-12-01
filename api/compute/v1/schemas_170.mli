(** Schemas (part 170): see {!Gcloud_compute_v1}. *)

(** A structure for specifying an allowed target region.

@canonical Gcloud_compute_v1.Snapshot_settings_access_location_access_location_preference *)
module Snapshot_settings_access_location_access_location_preference : sig
  type t = { region : string option  (** Accessible region name *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?region:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Policy of which location is allowed to access snapshot.

@canonical Gcloud_compute_v1.Snapshot_settings_access_location_policy *)
module Snapshot_settings_access_location_policy : sig
  type t =
    | ALL_REGIONS
        (** Any regions will be able to access the source location. *)
    | POLICY_UNSPECIFIED
    | SPECIFIC_REGIONS
        (** Only allowlisted regions will be able to restore region scoped snapshots *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [accessLocation] member of {!Gcloud_compute_v1.Snapshot_settings_schema.t}.

@canonical Gcloud_compute_v1.Snapshot_settings_access_location *)
module Snapshot_settings_access_location : sig
  type t = {
    locations :
      Snapshot_settings_access_location_access_location_preference.t
      Gcloud_runtime.String_map.t
      option;
        (** List of regions that can restore a regional snapshot from the current region *)
    policy : Snapshot_settings_access_location_policy.t option;
        (** Policy of which location is allowed to access snapshot. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?locations:
      Snapshot_settings_access_location_access_location_preference.t
      Gcloud_runtime.String_map.t ->
    ?policy:Snapshot_settings_access_location_policy.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A structure for specifying storage locations.

@canonical Gcloud_compute_v1.Snapshot_settings_storage_location_settings_storage_location_preference *)
module Snapshot_settings_storage_location_settings_storage_location_preference : sig
  type t = {
    name : string option;
        (** Name of the location. It should be one of the Cloud Storage buckets. Only one location can be specified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The chosen location policy.

@canonical Gcloud_compute_v1.Snapshot_settings_storage_location_settings_policy *)
module Snapshot_settings_storage_location_settings_policy : sig
  type t =
    | LOCAL_REGION
        (** Store snapshot in the same region as with the originating disk. No additional parameters are needed. *)
    | NEAREST_MULTI_REGION
        (** Store snapshot in the nearest multi region Cloud Storage bucket, relative to the originating disk. No additional parameters are needed. *)
    | SPECIFIC_LOCATIONS
        (** Store snapshot in the specific locations, as specified by the user. The list of regions to store must be defined under the [locations] field. *)
    | STORAGE_LOCATION_POLICY_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [storageLocation] member of {!Gcloud_compute_v1.Snapshot_settings_schema.t}.

@canonical Gcloud_compute_v1.Snapshot_settings_storage_location_settings *)
module Snapshot_settings_storage_location_settings : sig
  type t = {
    locations :
      Snapshot_settings_storage_location_settings_storage_location_preference.t
      Gcloud_runtime.String_map.t
      option;
        (** When the policy is SPECIFIC_LOCATIONS, snapshots will be stored in the locations listed in this field. Keys are Cloud Storage bucket locations. Only one location can be specified. *)
    policy : Snapshot_settings_storage_location_settings_policy.t option;
        (** The chosen location policy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?locations:
      Snapshot_settings_storage_location_settings_storage_location_preference.t
      Gcloud_runtime.String_map.t ->
    ?policy:Snapshot_settings_storage_location_settings_policy.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Snapshot_settings_schema *)
module Snapshot_settings_schema : sig
  type t = {
    access_location : Snapshot_settings_access_location.t option;
        (** (Regional snapshots use only)Policy of which location is allowed to access snapshot. *)
    storage_location : Snapshot_settings_storage_location_settings.t option;
        (** Policy of which storage location is going to be resolved, and additional data that particularizes how the policy is going to be carried out. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access_location:Snapshot_settings_access_location.t ->
    ?storage_location:Snapshot_settings_storage_location_settings.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

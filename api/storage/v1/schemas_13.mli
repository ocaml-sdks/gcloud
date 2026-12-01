(** Schemas (part 13): see {!Gcloud_storage_v1}. *)

(** The ingest-on-write policy for objects in the managed folder. When set to [enabled], objects are automatically ingested into the cache when they are written to the managed folder.

@canonical Gcloud_storage_v1.Rapid_cache_policy_ingest_on_write *)
module Rapid_cache_policy_ingest_on_write : sig
  type t =
    | Enabled
        (** Ingestion on write is explicitly enabled for the managed folder. *)
    | Unspecified
        (** Ingestion on write isn't specified at the managed folder level and is inherited from the parent resource's configuration. This is the default value. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The rapid cache policy configuration for a managed folder.

@canonical Gcloud_storage_v1.Rapid_cache_policy *)
module Rapid_cache_policy : sig
  type t = {
    ingest_on_write : Rapid_cache_policy_ingest_on_write.t option;
        (** The ingest-on-write policy for objects in the managed folder. When set to [enabled], objects are automatically ingested into the cache when they are written to the managed folder. *)
    rapid_cache_id : string option;
        (** The unique identifier of the rapid cache. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ingest_on_write:Rapid_cache_policy_ingest_on_write.t ->
    ?rapid_cache_id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration options for the rapid cache of a managed folder.

@canonical Gcloud_storage_v1.Rapid_cache_config *)
module Rapid_cache_config : sig
  type t = {
    policies : Rapid_cache_policy.t Gcloud_runtime.String_map.t option;
        (** A map of rapid cache IDs to the corresponding [RapidCachePolicy] configurations for a managed folder. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?policies:Rapid_cache_policy.t Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A managed folder.

@canonical Gcloud_storage_v1.Managed_folder *)
module Managed_folder : sig
  type t = {
    bucket : string option;
        (** The name of the bucket containing this managed folder. *)
    create_time : string option;
        (** The creation time of the managed folder in RFC 3339 format. *)
    id : string option;
        (** The ID of the managed folder, including the bucket name and managed folder name. *)
    kind : string option;
        (** The kind of item this is. For managed folders, this is always storage#managedFolder. Default: [storage#managedFolder]. *)
    metageneration : int64 option;
        (** The version of the metadata for this managed folder. Used for preconditions and for detecting changes in metadata. *)
    name : string option;
        (** The name of the managed folder. Required if not specified by URL parameter. *)
    rapid_cache_config : Rapid_cache_config.t option;
        (** The rapid cache configuration for the managed folder. *)
    self_link : string option;  (** The link to this managed folder. *)
    update_time : string option;
        (** The last update time of the managed folder metadata in RFC 3339 format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket:string ->
    ?create_time:string ->
    ?id:string ->
    ?kind:string ->
    ?metageneration:int64 ->
    ?name:string ->
    ?rapid_cache_config:Rapid_cache_config.t ->
    ?self_link:string ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of managed folders.

@canonical Gcloud_storage_v1.Managed_folders_schema *)
module Managed_folders_schema : sig
  type t = {
    items : Managed_folder.t list option;  (** The list of items. *)
    kind : string option;
        (** The kind of item this is. For lists of managed folders, this is always storage#managedFolders. Default: [storage#managedFolders]. *)
    next_page_token : string option;
        (** The continuation token, used to page through large result sets. Provide this value in a subsequent request to return the next page of results. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?items:Managed_folder.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

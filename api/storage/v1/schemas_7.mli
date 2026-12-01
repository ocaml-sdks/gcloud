(** Schemas (part 7): see {!Gcloud_storage_v1}. *)

(** A Rapid Cache instance.

@canonical Gcloud_storage_v1.Rapid_cache *)
module Rapid_cache : sig
  type t = {
    admission_policy : string option;
        (** The cache-level entry admission policy. *)
    bucket : string option;
        (** The name of the bucket containing this cache instance. *)
    cache_type : string option;
        [@ocaml.doc
          "The type of Rapid Cache this represents. Valid values include: \
           \"rapid-cache\" and \"rapid-cache-ultra\"."]
    create_time : string option;
        (** The creation time of the cache instance in RFC 3339 format. *)
    id : string option;
        (** The ID of the resource, including the project number, bucket name and rapid cache ID. *)
    ingest_on_write : bool option;
        (** Specifies whether objects are ingested into the cache upon write. *)
    kind : string option;
        (** The kind of item this is. For Rapid Cache, this is always storage#rapidCache. Default: [storage#rapidCache]. *)
    pending_update : bool option;
        (** True if the cache instance has an active Update long-running operation. *)
    rapid_cache_id : string option;  (** The ID of the Rapid cache instance. *)
    self_link : string option;  (** The link to this cache instance. *)
    state : string option;  (** The current state of the cache instance. *)
    ttl : string option;
        [@ocaml.doc
          "The TTL of all cache entries in whole seconds. e.g., \"7200s\"."]
    update_time : string option;
        (** The modification time of the cache instance metadata in RFC 3339 format. *)
    zone : string option;
        (** The zone in which the cache instance is running. For example, us-central1-a. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?admission_policy:string ->
    ?bucket:string ->
    ?cache_type:string ->
    ?create_time:string ->
    ?id:string ->
    ?ingest_on_write:bool ->
    ?kind:string ->
    ?pending_update:bool ->
    ?rapid_cache_id:string ->
    ?self_link:string ->
    ?state:string ->
    ?ttl:string ->
    ?update_time:string ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of Rapid Caches.

@canonical Gcloud_storage_v1.Rapid_caches_schema *)
module Rapid_caches_schema : sig
  type t = {
    items : Rapid_cache.t list option;  (** The list of items. *)
    kind : string option;
        (** The kind of item this is. For lists of Rapid Caches, this is always storage#rapidCaches. Default: [storage#rapidCaches]. *)
    next_page_token : string option;
        (** The continuation token, used to page through large result sets. Provide this value in a subsequent request to return the next page of results. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?items:Rapid_cache.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

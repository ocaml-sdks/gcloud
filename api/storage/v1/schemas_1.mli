(** Schemas (part 1): see {!Gcloud_storage_v1}. *)

(** An Anywhere Cache instance.

@canonical Gcloud_storage_v1.Anywhere_cache *)
module Anywhere_cache : sig
  type t = {
    admission_policy : string option;
        (** The cache-level entry admission policy. *)
    anywhere_cache_id : string option;
        (** The ID of the Anywhere cache instance. *)
    bucket : string option;
        (** The name of the bucket containing this cache instance. *)
    create_time : string option;
        (** The creation time of the cache instance in RFC 3339 format. *)
    id : string option;
        (** The ID of the resource, including the project number, bucket name and anywhere cache ID. *)
    ingest_on_write : bool option;
        (** Specifies whether objects are ingested into the cache upon write. *)
    kind : string option;
        (** The kind of item this is. For Anywhere Cache, this is always storage#anywhereCache. Default: [storage#anywhereCache]. *)
    pending_update : bool option;
        (** True if the cache instance has an active Update long-running operation. *)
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
    ?anywhere_cache_id:string ->
    ?bucket:string ->
    ?create_time:string ->
    ?id:string ->
    ?ingest_on_write:bool ->
    ?kind:string ->
    ?pending_update:bool ->
    ?self_link:string ->
    ?state:string ->
    ?ttl:string ->
    ?update_time:string ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of Anywhere Caches.

@canonical Gcloud_storage_v1.Anywhere_caches_schema *)
module Anywhere_caches_schema : sig
  type t = {
    items : Anywhere_cache.t list option;  (** The list of items. *)
    kind : string option;
        (** The kind of item this is. For lists of Anywhere Caches, this is always storage#anywhereCaches. Default: [storage#anywhereCaches]. *)
    next_page_token : string option;
        (** The continuation token, used to page through large result sets. Provide this value in a subsequent request to return the next page of results. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?items:Anywhere_cache.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 15): see {!Gcloud_storage_v1}. *)

(**/**)

module Object_access_control = Schemas_9.Object_access_control

(**/**)

(** A bulk restore objects request.

@canonical Gcloud_storage_v1.Bulk_restore_objects_request *)
module Bulk_restore_objects_request : sig
  type t = {
    allow_overwrite : bool option;
        (** If false (default), the restore will not overwrite live objects with the same name at the destination. This means some deleted objects may be skipped. If true, live objects will be overwritten resulting in a noncurrent object (if versioning is enabled). If versioning is not enabled, overwriting the object will result in a soft-deleted object. In either case, if a noncurrent object already exists with the same name, a live version can be written without issue. *)
    copy_source_acl : bool option;
        (** If true, copies the source object's ACL; otherwise, uses the bucket's default object ACL. The default is false. *)
    created_after_time : string option;
        (** Restores only the objects that were created after this time. *)
    created_before_time : string option;
        (** Restores only the objects that were created before this time. *)
    match_globs : string list option;
        (** Restores only the objects matching any of the specified glob(s). If this parameter is not specified, all objects will be restored within the specified time range. *)
    soft_deleted_after_time : string option;
        (** Restores only the objects that were soft-deleted after this time. *)
    soft_deleted_before_time : string option;
        (** Restores only the objects that were soft-deleted before this time. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allow_overwrite:bool ->
    ?copy_source_acl:bool ->
    ?created_after_time:string ->
    ?created_before_time:string ->
    ?match_globs:string list ->
    ?soft_deleted_after_time:string ->
    ?soft_deleted_before_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The payload of a single user-defined object context.

@canonical Gcloud_storage_v1.Object_custom_context_payload *)
module Object_custom_context_payload : sig
  type t = {
    create_time : string option;
        (** The time at which the object context was created in RFC 3339 format. *)
    extended_data_type_url : string option;
        (** The type URL of the object context's extended data. *)
    update_time : string option;
        (** The time at which the object context was last updated in RFC 3339 format. *)
    value : string option;  (** The value of the object context. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_time:string ->
    ?extended_data_type_url:string ->
    ?update_time:string ->
    ?value:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** User-defined or system-defined object contexts. Each object context is a key-payload pair, where the key provides the identification and the payload holds the associated value and additional metadata.

@canonical Gcloud_storage_v1.Object_contexts *)
module Object_contexts : sig
  type t = {
    custom : Object_custom_context_payload.t Gcloud_runtime.String_map.t option;
        (** User-defined object contexts. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?custom:Object_custom_context_payload.t Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Metadata of customer-supplied encryption key, if the object is encrypted by such a key.

@canonical Gcloud_storage_v1.Object_customer_encryption *)
module Object_customer_encryption : sig
  type t = {
    encryption_algorithm : string option;  (** The encryption algorithm. *)
    key_sha256 : string option;  (** SHA256 hash value of the encryption key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?encryption_algorithm:string -> ?key_sha256:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The owner of the object. This will always be the uploader of the object.

@canonical Gcloud_storage_v1.Object_owner *)
module Object_owner : sig
  type t = {
    entity : string option;  (** The entity, in the form user-userId. *)
    entity_id : string option;  (** The ID for the entity. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?entity:string -> ?entity_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A collection of object level retention parameters.

@canonical Gcloud_storage_v1.Object_retention *)
module Object_retention : sig
  type t = {
    mode : string option;
        (** The bucket's object retention mode, can only be Unlocked or Locked. *)
    retain_until_time : string option;
        (** A time in RFC 3339 format until which object retention protects this object. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?mode:string -> ?retain_until_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Information about the object's availability in Rapid Cache Ultra (RCU) zonal caches. This field will only populate once the object is loaded into the cache.

@canonical Gcloud_storage_v1.Object_zonal_availability_info *)
module Object_zonal_availability_info : sig
  type t = {
    available_zones : string list option;
        (** A list of zones where the object has a zonal copy. The zone names are expected to be in lower-dash case format (e.g., 'us-central1-a'). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?available_zones:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An object.

@canonical Gcloud_storage_v1.Object *)
module Object : sig
  type t = {
    acl : Object_access_control.t list option;
        (** Access controls on the object. *)
    bucket : string option;
        (** The name of the bucket containing this object. *)
    cache_control : string option;
        (** Cache-Control directive for the object data. If omitted, and the object is accessible to all anonymous users, the default will be public, max-age=3600. *)
    component_count : int option;
        (** Number of underlying components that make up this object. Components are accumulated by compose operations. *)
    content_disposition : string option;
        (** Content-Disposition of the object data. *)
    content_encoding : string option;
        (** Content-Encoding of the object data. *)
    content_language : string option;
        (** Content-Language of the object data. *)
    content_type : string option;
        (** Content-Type of the object data. If an object is stored without a Content-Type, it is served as application/octet-stream. *)
    contexts : Object_contexts.t option;
        (** User-defined or system-defined object contexts. Each object context is a key-payload pair, where the key provides the identification and the payload holds the associated value and additional metadata. *)
    crc32c : string option;
        (** CRC32c checksum, as described in RFC 4960, Appendix B; encoded using base64 in big-endian byte order. For more information about using the CRC32c checksum, see {{:https://cloud.google.com/storage/docs/data-validation} Data Validation and Change Detection}. *)
    custom_time : string option;
        (** A timestamp in RFC 3339 format specified by the user for an object. *)
    customer_encryption : Object_customer_encryption.t option;
        (** Metadata of customer-supplied encryption key, if the object is encrypted by such a key. *)
    etag : string option;  (** HTTP 1.1 Entity tag for the object. *)
    event_based_hold : bool option;
        (** Whether an object is under event-based hold. Event-based hold is a way to retain objects until an event occurs, which is signified by the hold's release (i.e. this value is set to false). After being released (set to false), such objects will be subject to bucket-level retention (if any). One sample use case of this flag is for banks to hold loan documents for at least 3 years after loan is paid in full. Here, bucket-level retention is 3 years and the event is the loan being paid in full. In this example, these objects will be held intact for any number of years until the event has occurred (event-based hold on the object is released) and then 3 more years after that. That means retention duration of the objects begins from the moment event-based hold transitioned from true to false. *)
    generation : int64 option;
        (** The content generation of this object. Used for object versioning. *)
    hard_delete_time : string option;
        (** This is the time (in the future) when the soft-deleted object will no longer be restorable. It is equal to the soft delete time plus the current soft delete retention duration of the bucket. *)
    id : string option;
        (** The ID of the object, including the bucket name, object name, and generation number. *)
    kind : string option;
        (** The kind of item this is. For objects, this is always storage#object. Default: [storage#object]. *)
    kms_key_name : string option;
        (** Not currently supported. Specifying the parameter causes the request to fail with status code 400 - Bad Request. *)
    md5_hash : string option;
        (** MD5 hash of the data; encoded using base64. For more information about using the MD5 hash, see {{:https://cloud.google.com/storage/docs/data-validation} Data Validation and Change Detection}. *)
    media_link : string option;  (** Media download link. *)
    metadata : string Gcloud_runtime.String_map.t option;
        (** User-provided metadata, in key/value pairs. *)
    metageneration : int64 option;
        (** The version of the metadata for this object at this generation. Used for preconditions and for detecting changes in metadata. A metageneration number is only meaningful in the context of a particular generation of a particular object. *)
    name : string option;
        (** The name of the object. Required if not specified by URL parameter. *)
    owner : Object_owner.t option;
        (** The owner of the object. This will always be the uploader of the object. *)
    restore_token : string option;
        (** Restore token used to differentiate deleted objects with the same name and generation. This field is only returned for deleted objects in hierarchical namespace buckets. *)
    retention : Object_retention.t option;
        (** A collection of object level retention parameters. *)
    retention_expiration_time : string option;
        (** A server-determined value that specifies the earliest time that the object's retention period expires. This value is in RFC 3339 format. Note 1: This field is not provided for objects with an active event-based hold, since retention expiration is unknown until the hold is removed. Note 2: This value can be provided even when temporary hold is set (so that the user can reason about policy without having to first unset the temporary hold). *)
    self_link : string option;  (** The link to this object. *)
    size : int64 option;  (** Content-Length of the data in bytes. *)
    soft_delete_time : string option;
        (** The time at which the object became soft-deleted in RFC 3339 format. *)
    storage_class : string option;  (** Storage class of the object. *)
    temporary_hold : bool option;
        (** Whether an object is under temporary hold. While this flag is set to true, the object is protected against deletion and overwrites. A common use case of this flag is regulatory investigations where objects need to be retained while the investigation is ongoing. Note that unlike event-based hold, temporary hold does not impact retention expiration time of an object. *)
    time_created : string option;
        (** The creation time of the object in RFC 3339 format. *)
    time_deleted : string option;
        (** The time at which the object became noncurrent in RFC 3339 format. Will be returned if and only if this version of the object has been deleted. *)
    time_finalized : string option;
        (** The time when the object was finalized. *)
    time_storage_class_updated : string option;
        (** The time at which the object's storage class was last changed. When the object is initially created, it will be set to timeCreated. *)
    updated : string option;
        (** The modification time of the object metadata in RFC 3339 format. Set initially to object creation time and then updated whenever any metadata of the object changes. This includes changes made by a requester, such as modifying custom metadata, as well as changes made by Cloud Storage on behalf of a requester, such as changing the storage class based on an Object Lifecycle Configuration. *)
    zonal_availability_info : Object_zonal_availability_info.t option;
        (** Information about the object's availability in Rapid Cache Ultra (RCU) zonal caches. This field will only populate once the object is loaded into the cache. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?acl:Object_access_control.t list ->
    ?bucket:string ->
    ?cache_control:string ->
    ?component_count:int ->
    ?content_disposition:string ->
    ?content_encoding:string ->
    ?content_language:string ->
    ?content_type:string ->
    ?contexts:Object_contexts.t ->
    ?crc32c:string ->
    ?custom_time:string ->
    ?customer_encryption:Object_customer_encryption.t ->
    ?etag:string ->
    ?event_based_hold:bool ->
    ?generation:int64 ->
    ?hard_delete_time:string ->
    ?id:string ->
    ?kind:string ->
    ?kms_key_name:string ->
    ?md5_hash:string ->
    ?media_link:string ->
    ?metadata:string Gcloud_runtime.String_map.t ->
    ?metageneration:int64 ->
    ?name:string ->
    ?owner:Object_owner.t ->
    ?restore_token:string ->
    ?retention:Object_retention.t ->
    ?retention_expiration_time:string ->
    ?self_link:string ->
    ?size:int64 ->
    ?soft_delete_time:string ->
    ?storage_class:string ->
    ?temporary_hold:bool ->
    ?time_created:string ->
    ?time_deleted:string ->
    ?time_finalized:string ->
    ?time_storage_class_updated:string ->
    ?updated:string ->
    ?zonal_availability_info:Object_zonal_availability_info.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Conditions that must be met for this operation to execute.

@canonical Gcloud_storage_v1.Compose_request_source_objects_item_object_preconditions *)
module Compose_request_source_objects_item_object_preconditions : sig
  type t = {
    if_generation_match : int64 option;
        (** Only perform the composition if the generation of the source object that would be used matches this value. If this value and a generation are both specified, they must be the same value or the call will fail. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?if_generation_match:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [sourceObjects] member of {!Gcloud_storage_v1.Compose_request.t}.

@canonical Gcloud_storage_v1.Compose_request_source_objects_item *)
module Compose_request_source_objects_item : sig
  type t = {
    generation : int64 option;
        (** The generation of this object to use as the source. *)
    name : string option;
        (** The source object's name. All source objects must reside in the same bucket. *)
    object_preconditions :
      Compose_request_source_objects_item_object_preconditions.t option;
        (** Conditions that must be met for this operation to execute. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?generation:int64 ->
    ?name:string ->
    ?object_preconditions:
      Compose_request_source_objects_item_object_preconditions.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A Compose request.

@canonical Gcloud_storage_v1.Compose_request *)
module Compose_request : sig
  type t = {
    delete_source_objects : bool option;
        (** If true, the source objects will be deleted. *)
    destination : Object.t option;  (** Properties of the resulting object. *)
    kind : string option;
        (** The kind of item this is. Default: [storage#composeRequest]. *)
    source_objects : Compose_request_source_objects_item.t list option;
        (** The list of source objects that will be concatenated into a single object. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?delete_source_objects:bool ->
    ?destination:Object.t ->
    ?kind:string ->
    ?source_objects:Compose_request_source_objects_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A full representation of an object context.

@canonical Gcloud_storage_v1.Object_full_context *)
module Object_full_context : sig
  type t = {
    create_time : string option;
        (** The time at which the object context was created. This value is in RFC 3339 format. *)
    extended_data : Jsont.json Gcloud_runtime.String_map.t option;
        (** The extended data of the object context. *)
    key : string option;  (** The key of the object context. *)
    kind : string option;
        (** The kind of item this is. For ObjectFullContext, this is always storage#objectFullContext. Default: [storage#objectFullContext]. *)
    type_ : string option;  (** The type of the object context. *)
    update_time : string option;
        (** The time at which the object context was last updated. This value is in RFC 3339 format. *)
    value : string option;  (** The value of the object context. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_time:string ->
    ?extended_data:Jsont.json Gcloud_runtime.String_map.t ->
    ?key:string ->
    ?kind:string ->
    ?type_:string ->
    ?update_time:string ->
    ?value:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of objects.

@canonical Gcloud_storage_v1.Objects_schema *)
module Objects_schema : sig
  type t = {
    items : Object.t list option;  (** The list of items. *)
    kind : string option;
        (** The kind of item this is. For lists of objects, this is always storage#objects. Default: [storage#objects]. *)
    next_page_token : string option;
        (** The continuation token, used to page through large result sets. Provide this value in a subsequent request to return the next page of results. *)
    prefixes : string list option;
        (** The list of prefixes of objects matching-but-not-listed up to and including the requested delimiter. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?items:Object.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?prefixes:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A rewrite response.

@canonical Gcloud_storage_v1.Rewrite_response *)
module Rewrite_response : sig
  type t = {
    done_ : bool option;
        (** true if the copy is finished; otherwise, false if the copy is in progress. This property is always present in the response. *)
    kind : string option;
        (** The kind of item this is. Default: [storage#rewriteResponse]. *)
    object_size : int64 option;
        (** The total size of the object being copied in bytes. This property is always present in the response. *)
    resource : Object.t option;
        (** A resource containing the metadata for the copied-to object. This property is present in the response only when copying completes. *)
    rewrite_token : string option;
        (** A token to use in subsequent requests to continue copying data. This token is present in the response only when there is more data to copy. *)
    total_bytes_rewritten : int64 option;
        (** The total bytes written so far, which can be used to provide a waiting user with a progress indicator. This property is always present in the response. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?done_:bool ->
    ?kind:string ->
    ?object_size:int64 ->
    ?resource:Object.t ->
    ?rewrite_token:string ->
    ?total_bytes_rewritten:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

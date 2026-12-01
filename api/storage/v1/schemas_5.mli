(** Schemas (part 5): see {!Gcloud_storage_v1}. *)

(** JSON template to produce a JSON-style HMAC Key metadata resource.

@canonical Gcloud_storage_v1.Hmac_key_metadata *)
module Hmac_key_metadata : sig
  type t = {
    access_id : string option;  (** The ID of the HMAC Key. *)
    etag : string option;  (** HTTP 1.1 Entity tag for the HMAC key. *)
    id : string option;
        (** The ID of the HMAC key, including the Project ID and the Access ID. *)
    kind : string option;
        (** The kind of item this is. For HMAC Key metadata, this is always storage#hmacKeyMetadata. Default: [storage#hmacKeyMetadata]. *)
    project_id : string option;
        (** Project ID owning the service account to which the key authenticates. *)
    self_link : string option;  (** The link to this resource. *)
    service_account_email : string option;
        (** The email address of the key's associated service account. *)
    state : string option;
        (** The state of the key. Can be one of ACTIVE, INACTIVE, or DELETED. *)
    time_created : string option;
        (** The creation time of the HMAC key in RFC 3339 format. *)
    updated : string option;
        (** The last modification time of the HMAC key metadata in RFC 3339 format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access_id:string ->
    ?etag:string ->
    ?id:string ->
    ?kind:string ->
    ?project_id:string ->
    ?self_link:string ->
    ?service_account_email:string ->
    ?state:string ->
    ?time_created:string ->
    ?updated:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** JSON template to produce a JSON-style HMAC Key resource for Create responses.

@canonical Gcloud_storage_v1.Hmac_key *)
module Hmac_key : sig
  type t = {
    kind : string option;
        (** The kind of item this is. For HMAC keys, this is always storage#hmacKey. Default: [storage#hmacKey]. *)
    metadata : Hmac_key_metadata.t option;  (** Key metadata. *)
    secret : string option;  (** HMAC secret key material. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?kind:string -> ?metadata:Hmac_key_metadata.t -> ?secret:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A list of hmacKeys.

@canonical Gcloud_storage_v1.Hmac_keys_metadata *)
module Hmac_keys_metadata : sig
  type t = {
    items : Hmac_key_metadata.t list option;  (** The list of items. *)
    kind : string option;
        (** The kind of item this is. For lists of hmacKeys, this is always storage#hmacKeysMetadata. Default: [storage#hmacKeysMetadata]. *)
    next_page_token : string option;
        (** The continuation token, used to page through large result sets. Provide this value in a subsequent request to return the next page of results. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?items:Hmac_key_metadata.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

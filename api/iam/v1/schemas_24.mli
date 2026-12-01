(** Schemas (part 24): see {!Gcloud_iam_v1}. *)

(**/**)

module Key_data = Schemas_25.Key_data

(**/**)

(** Output only. The state of the key.

@canonical Gcloud_iam_v1.Workforce_pool_provider_key_state *)
module Workforce_pool_provider_key_state : sig
  type t =
    | STATE_UNSPECIFIED  (** State unspecified. *)
    | ACTIVE  (** The key is active. *)
    | DELETED
        (** The key is soft-deleted. Soft-deleted keys are permanently deleted after approximately 30 days. You can restore a soft-deleted key using UndeleteWorkforcePoolProviderKey. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Required. The purpose of the key.

@canonical Gcloud_iam_v1.Workforce_pool_provider_key_use *)
module Workforce_pool_provider_key_use : sig
  type t =
    | KEY_USE_UNSPECIFIED
        (** KeyUse unspecified. Do not use. The purpose of the key must be specified. *)
    | ENCRYPTION  (** The key is used for encryption. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a public key configuration for a Workforce Pool Provider. The key can be configured in your identity provider to encrypt SAML assertions. Google holds the corresponding private key, which it uses to decrypt encrypted tokens.

@canonical Gcloud_iam_v1.Workforce_pool_provider_key *)
module Workforce_pool_provider_key : sig
  type t = {
    expire_time : string option;
        (** Output only. The time after which the key will be permanently deleted and cannot be recovered. Note that the key may get purged before this time if the total limit of keys per provider is exceeded. *)
    key_data : Key_data.t option;
        (** Immutable. Public half of the asymmetric key. *)
    name : string option;
        (** Identifier. The resource name of the key. Format: [locations/{location}/workforcePools/{workforce_pool_id}/providers/{provider_id}/keys/{key_id}] *)
    state : Workforce_pool_provider_key_state.t option;
        (** Output only. The state of the key. *)
    use : Workforce_pool_provider_key_use.t option;
        (** Required. The purpose of the key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?expire_time:string ->
    ?key_data:Key_data.t ->
    ?name:string ->
    ?state:Workforce_pool_provider_key_state.t ->
    ?use:Workforce_pool_provider_key_use.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListWorkforcePoolProviderKeys.

@canonical Gcloud_iam_v1.List_workforce_pool_provider_keys_response *)
module List_workforce_pool_provider_keys_response : sig
  type t = {
    next_page_token : string option;
        (** A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    workforce_pool_provider_keys : Workforce_pool_provider_key.t list option;
        (** A list of WorkforcePoolProviderKeys. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?workforce_pool_provider_keys:Workforce_pool_provider_key.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request message for UndeleteWorkforcePoolProviderKey.

@canonical Gcloud_iam_v1.Undelete_workforce_pool_provider_key_request *)
module Undelete_workforce_pool_provider_key_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

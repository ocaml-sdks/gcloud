(** Schemas (part 19): see {!Gcloud_iam_v1}. *)

(**/**)

module Key_data = Schemas_25.Key_data

(**/**)

(** Output only. The state of the key.

@canonical Gcloud_iam_v1.Workload_identity_pool_provider_key_state *)
module Workload_identity_pool_provider_key_state : sig
  type t =
    | STATE_UNSPECIFIED  (** State unspecified. *)
    | ACTIVE  (** The key is active. *)
    | DELETED
        (** The key is soft-deleted. Soft-deleted keys are permanently deleted after approximately 30 days. You can restore a soft-deleted key using UndeleteWorkloadIdentityPoolProviderKey. While a key is deleted, you cannot use it during the federation. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Required. The purpose of the key.

@canonical Gcloud_iam_v1.Workload_identity_pool_provider_key_use *)
module Workload_identity_pool_provider_key_use : sig
  type t =
    | KEY_USE_UNSPECIFIED  (** The key use is not known. *)
    | ENCRYPTION  (** The public key is used for encryption purposes. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a public key configuration for your workload identity pool provider. The key can be configured in your identity provider to encrypt the SAML assertions. Google holds the corresponding private key which it uses to decrypt encrypted tokens.

@canonical Gcloud_iam_v1.Workload_identity_pool_provider_key *)
module Workload_identity_pool_provider_key : sig
  type t = {
    expire_time : string option;
        (** Output only. Time after which the key will be permanently purged and cannot be recovered. Note that the key may get purged before this timestamp if the total limit of keys per provider is crossed. *)
    key_data : Key_data.t option;
        (** Immutable. Public half of the asymmetric key. *)
    name : string option;  (** Identifier. The resource name of the key. *)
    state : Workload_identity_pool_provider_key_state.t option;
        (** Output only. The state of the key. *)
    use : Workload_identity_pool_provider_key_use.t option;
        (** Required. The purpose of the key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?expire_time:string ->
    ?key_data:Key_data.t ->
    ?name:string ->
    ?state:Workload_identity_pool_provider_key_state.t ->
    ?use:Workload_identity_pool_provider_key_use.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListWorkloadIdentityPoolProviderKeys.

@canonical Gcloud_iam_v1.List_workload_identity_pool_provider_keys_response *)
module List_workload_identity_pool_provider_keys_response : sig
  type t = {
    next_page_token : string option;
        (** A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    workload_identity_pool_provider_keys :
      Workload_identity_pool_provider_key.t list option;
        (** A list of WorkloadIdentityPoolProviderKey *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?workload_identity_pool_provider_keys:
      Workload_identity_pool_provider_key.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request message for UndeleteWorkloadIdentityPoolProviderKey.

@canonical Gcloud_iam_v1.Undelete_workload_identity_pool_provider_key_request *)
module Undelete_workload_identity_pool_provider_key_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

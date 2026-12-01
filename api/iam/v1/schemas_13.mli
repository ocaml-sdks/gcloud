(** Schemas (part 13): see {!Gcloud_iam_v1}. *)

(**/**)

module Trust_store = Schemas_15.Trust_store

(**/**)

(** Optional. Key algorithm to use when generating the key pair. This key pair will be used to create the certificate. If not specified, this will default to ECDSA_P256.

@canonical Gcloud_iam_v1.Inline_certificate_issuance_config_key_algorithm *)
module Inline_certificate_issuance_config_key_algorithm : sig
  type t =
    | KEY_ALGORITHM_UNSPECIFIED
        (** Unspecified key algorithm. Defaults to ECDSA_P256. *)
    | RSA_2048  (** Specifies RSA with a 2048-bit modulus. *)
    | RSA_3072  (** Specifies RSA with a 3072-bit modulus. *)
    | RSA_4096  (** Specifies RSA with a 4096-bit modulus. *)
    | ECDSA_P256  (** Specifies ECDSA with curve P256. *)
    | ECDSA_P384  (** Specifies ECDSA with curve P384. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents configuration for generating mutual TLS (mTLS) certificates for the identities within this pool.

@canonical Gcloud_iam_v1.Inline_certificate_issuance_config *)
module Inline_certificate_issuance_config : sig
  type t = {
    ca_pools : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. A required mapping of a Google Cloud region to the CA \
           pool resource located in that region. The CA pool is used for \
           certificate issuance, adhering to the following constraints: * Key \
           format: A supported cloud region name equivalent to the location \
           identifier in the corresponding map entry's value. * Value format: \
           A valid CA pool resource path format like: \
           \"projects/\\{project\\}/locations/\\{location\\}/caPools/\\{ca_pool\\}\" \
           * Region Matching: Workloads are ONLY issued certificates from CA \
           pools within the same region. Also the CA pool region (in value) \
           must match the workload's region (key)."]
    key_algorithm : Inline_certificate_issuance_config_key_algorithm.t option;
        (** Optional. Key algorithm to use when generating the key pair. This key pair will be used to create the certificate. If not specified, this will default to ECDSA_P256. *)
    lifetime : string option;
        (** Optional. Lifetime of the workload certificates issued by the CA pool. Must be between 24 hours and 30 days. If not specified, this will be defaulted to 24 hours. *)
    rotation_window_percentage : int option;
        (** Optional. Rotation window percentage, the percentage of remaining lifetime after which certificate rotation is initiated. Must be between 50 and 80. If no value is specified, rotation window percentage is defaulted to 50. *)
    use_default_shared_ca : bool option;
        (** Optional. Determines whether the trust domain utilizes the Google Cloud-provisioned default CA. A default CA in the same region as the workload will be selected to issue the certificate. Enabling this will clear any existing [ca_pools] configuration to provision the certificates. NOTE: This field is mutually exclusive with [ca_pools]. If this flag is enabled, certificates will be automatically provisioned from the default shared CAs. This flag should not be set if you want to use your own CA pools to provision the certificates. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ca_pools:string Gcloud_runtime.String_map.t ->
    ?key_algorithm:Inline_certificate_issuance_config_key_algorithm.t ->
    ?lifetime:string ->
    ?rotation_window_percentage:int ->
    ?use_default_shared_ca:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Defines configuration for extending trust to additional trust domains. By establishing trust with another domain, the current domain will recognize and accept certificates issued by entities within the trusted domains. Note that a trust domain automatically trusts itself, eliminating the need for explicit configuration.

@canonical Gcloud_iam_v1.Inline_trust_config *)
module Inline_trust_config : sig
  type t = {
    additional_trust_bundles : Trust_store.t Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. Maps specific trust domains (e.g., \"example.com\") to \
           their corresponding TrustStore, which contain the trusted root \
           certificates for that domain. There can be a maximum of 10 trust \
           domain entries in this map. Note that a trust domain automatically \
           trusts itself and don't need to be specified here. If however, this \
           WorkloadIdentityPool's trust domain contains any trust anchors in \
           the additional_trust_bundles map, those trust anchors will be {e \
           appended to} the trust bundle automatically derived from your \
           InlineCertificateIssuanceConfig's ca_pools."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?additional_trust_bundles:Trust_store.t Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Immutable. The mode the pool is operating in.

@canonical Gcloud_iam_v1.Workload_identity_pool_mode *)
module Workload_identity_pool_mode : sig
  type t =
    | MODE_UNSPECIFIED
        (** State unspecified. New pools should not use this mode. Pools with an unspecified mode will operate as if they are in federation-only mode. *)
    | FEDERATION_ONLY
        (** Federation-only mode. FEDERATION_ONLY mode pools can only be used for federating external workload identities into Google Cloud. Unless otherwise noted, no structure or format constraints are applied to workload identities in a FEDERATION_ONLY mode pool, and you cannot create any resources within the pool besides providers. *)
    | TRUST_DOMAIN
        (** Trust-domain mode. TRUST_DOMAIN mode pools can be used to assign identities to Google Cloud workloads. Identities within a TRUST_DOMAIN mode pool share the same root of trust. WorkloadIdentityPoolProviders cannot be created within trust-domain pools. *)
    | SYSTEM_TRUST_DOMAIN
        (** SYSTEM_TRUST_DOMAIN mode pools are managed by Google Cloud services. Neither WorkloadIdentityPoolNamespaces nor WorkloadIdentityPoolProviders can be created within SYSTEM_TRUST_DOMAIN mode pools. All identities within a SYSTEM_TRUST_DOMAIN mode pool are in one of the following formats: * [spiffe:///ns//sa/] * [spiffe:///resources//] *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. The state of the pool.

@canonical Gcloud_iam_v1.Workload_identity_pool_state *)
module Workload_identity_pool_state : sig
  type t =
    | STATE_UNSPECIFIED  (** State unspecified. *)
    | ACTIVE
        (** The pool is active, and may be used in Google Cloud policies. *)
    | DELETED
        (** The pool is soft-deleted. Soft-deleted pools are permanently deleted after approximately 30 days. You can restore a soft-deleted pool using UndeleteWorkloadIdentityPool. You cannot reuse the ID of a soft-deleted pool until it is permanently deleted. While a pool is deleted, you cannot use it to exchange tokens, or use existing tokens to access resources. If the pool is undeleted, existing tokens grant access again. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a collection of workload identities. You can define IAM policies to grant these identities access to Google Cloud resources.

@canonical Gcloud_iam_v1.Workload_identity_pool *)
module Workload_identity_pool : sig
  type t = {
    description : string option;
        (** Optional. A description of the pool. Cannot exceed 256 characters. *)
    disabled : bool option;
        (** Optional. Whether the pool is disabled. You cannot use a disabled pool to exchange tokens, or use existing tokens to access resources. If the pool is re-enabled, existing tokens grant access again. *)
    display_name : string option;
        (** Optional. A display name for the pool. Cannot exceed 32 characters. *)
    expire_time : string option;
        (** Output only. Time after which the workload identity pool will be permanently purged and cannot be recovered. *)
    inline_certificate_issuance_config :
      Inline_certificate_issuance_config.t option;
        (** Optional. Defines the Certificate Authority (CA) pool resources and configurations required for issuance and rotation of mTLS workload certificates. *)
    inline_trust_config : Inline_trust_config.t option;
        (** Optional. Represents config to add additional trusted trust domains. *)
    mode : Workload_identity_pool_mode.t option;
        (** Immutable. The mode the pool is operating in. *)
    name : string option;  (** Identifier. The resource name of the pool. *)
    state : Workload_identity_pool_state.t option;
        (** Output only. The state of the pool. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?disabled:bool ->
    ?display_name:string ->
    ?expire_time:string ->
    ?inline_certificate_issuance_config:Inline_certificate_issuance_config.t ->
    ?inline_trust_config:Inline_trust_config.t ->
    ?mode:Workload_identity_pool_mode.t ->
    ?name:string ->
    ?state:Workload_identity_pool_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListWorkloadIdentityPools.

@canonical Gcloud_iam_v1.List_workload_identity_pools_response *)
module List_workload_identity_pools_response : sig
  type t = {
    next_page_token : string option;
        (** A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    workload_identity_pools : Workload_identity_pool.t list option;
        (** A list of pools. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?workload_identity_pools:Workload_identity_pool.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request message for UndeleteWorkloadIdentityPool.

@canonical Gcloud_iam_v1.Undelete_workload_identity_pool_request *)
module Undelete_workload_identity_pool_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

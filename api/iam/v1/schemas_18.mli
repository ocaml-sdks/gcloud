(** Schemas (part 18): see {!Gcloud_iam_v1}. *)

(**/**)

module Trust_store = Schemas_15.Trust_store

(**/**)

(** Represents an Amazon Web Services identity provider.

@canonical Gcloud_iam_v1.Aws *)
module Aws : sig
  type t = { account_id : string option  (** Required. The AWS account ID. *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?account_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents an OpenId Connect 1.0 identity provider.

@canonical Gcloud_iam_v1.Oidc *)
module Oidc : sig
  type t = {
    allowed_audiences : string list option;
        (** Optional. Acceptable values for the [aud] field (audience) in the OIDC token. Token exchange requests are rejected if the token audience does not match one of the configured values. Each audience may be at most 256 characters. A maximum of 10 audiences may be configured. If this list is empty, the OIDC token audience must be equal to the full canonical resource name of the WorkloadIdentityPoolProvider, with or without the HTTPS prefix. For example: [//iam.googleapis.com/projects//locations//workloadIdentityPools//providers/ https://iam.googleapis.com/projects//locations//workloadIdentityPools//providers/] *)
    discovery_uri : string option;
        (** Optional. The URL to fetch the OIDC discovery document from, overriding the default URL derived from [issuer_uri]. If not set, [discovery_uri] defaults to [issuer_uri] with [/.well-known/openid-configuration] appended, as per the OpenID Connect Discovery 1.0 specification. If set, [discovery_uri] must meet the following requirements: - Must start with [https://]. - Must not exceed 2000 characters. - The scheme, host, and port must match [issuer_uri]. - The path must contain [/.well-known/] (where `` is not empty, such as [openid-configuration]) and conform to the [issuer_uri] topology: - The well-known path segment is inserted before the issuer path (for example, [https://example.com/.well-known/openid-configuration/tenant1] for issuer [https://example.com/tenant1]), or - The well-known path segment is appended under the issuer path (for example, [https://example.com/tenant1/.well-known/openid-configuration] for issuer [https://example.com/tenant1]). *)
    issuer_uri : string option;
        (** Required. The OIDC [issuer_uri]. Must be an HTTPS endpoint. Per OpenID Connect Discovery 1.0 spec, the OIDC issuer URL is used to locate the provider's public keys (via [jwks_uri]) for verifying tokens like the OIDC ID token. These public key types must be 'EC' or 'RSA'. *)
    jwks_json : string option;
        [@ocaml.doc
          "Optional. OIDC JWKs in JSON String format. For details on the \
           definition of a JWK, see https://tools.ietf.org/html/rfc7517. If \
           not set, the [jwks_uri] from the discovery document(fetched from \
           the .well-known path of the [issuer_uri]) will be used. Currently, \
           RSA and EC asymmetric keys are supported. The JWK must use \
           following format and include only the following fields: \\{ \
           \"keys\": \\[ \\{ \"kty\": \"RSA/EC\", \"alg\": \"\", \"use\": \
           \"sig\", \"kid\": \"\", \"n\": \"\", \"e\": \"\", \"x\": \"\", \
           \"y\": \"\", \"crv\": \"\" \\} \\] \\}"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allowed_audiences:string list ->
    ?discovery_uri:string ->
    ?issuer_uri:string ->
    ?jwks_json:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents an SAML 2.0 identity provider.

@canonical Gcloud_iam_v1.Saml *)
module Saml : sig
  type t = {
    idp_metadata_xml : string option;
        (** Required. SAML identity provider (IdP) configuration metadata XML doc. The XML document must comply with the {{:https://docs.oasis-open.org/security/saml/v2.0/saml-metadata-2.0-os.pdf} SAML 2.0 specification}. The maximum size of an acceptable XML document is 128K characters. The SAML metadata XML document must satisfy the following constraints: * Must contain an IdP Entity ID. * Must contain at least one non-expired signing certificate. * For each signing certificate, the expiration must be: * From no more than 7 days in the future. * To no more than 25 years in the future. * Up to three IdP signing keys are allowed. When updating the provider's metadata XML, at least one non-expired signing key must overlap with the existing metadata. This requirement is skipped if there are no non-expired signing keys present in the existing metadata. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?idp_metadata_xml:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The state of the provider.

@canonical Gcloud_iam_v1.Workload_identity_pool_provider_state *)
module Workload_identity_pool_provider_state : sig
  type t =
    | STATE_UNSPECIFIED  (** State unspecified. *)
    | ACTIVE
        (** The provider is active, and may be used to validate authentication credentials. *)
    | DELETED
        (** The provider is soft-deleted. Soft-deleted providers are permanently deleted after approximately 30 days. You can restore a soft-deleted provider using UndeleteWorkloadIdentityPoolProvider. You cannot reuse the ID of a soft-deleted provider until it is permanently deleted. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** An X.509-type identity provider represents a CA. It is trusted to assert a client identity if the client has a certificate that chains up to this CA.

@canonical Gcloud_iam_v1.X509 *)
module X509 : sig
  type t = {
    trust_store : Trust_store.t option;
        (** Required. A TrustStore. Use this trust store as a wrapper to config the trust anchor and optional intermediate cas to help build the trust chain for the incoming end entity certificate. Follow the X.509 guidelines to define those PEM encoded certs. Only one trust store is currently supported. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?trust_store:Trust_store.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A configuration for an external identity provider.

@canonical Gcloud_iam_v1.Workload_identity_pool_provider *)
module Workload_identity_pool_provider : sig
  type t = {
    actor_providers : string list option;
        (** Optional. A list of the resource names of WorkloadIdentityPoolProviders in the same pool that are authorized to issue actor tokens for this provider. An actor token represents the identity of the acting party to whom authority is delegated. At most 3 actor providers can be specified. *)
    attribute_condition : string option;
        [@ocaml.doc
          "Optional. {{:https://opensource.google/projects/cel} A Common \
           Expression Language} expression, in plain text, to restrict what \
           otherwise valid authentication credentials issued by the provider \
           should not be accepted. The expression must output a boolean \
           representing whether to allow the federation. The following \
           keywords may be referenced in the expressions: * [assertion]: JSON \
           representing the authentication credential issued by the provider. \
           * [google]: The Google attributes mapped from the assertion in the \
           [attribute_mappings]. * [attribute]: The custom attributes mapped \
           from the assertion in the [attribute_mappings]. The maximum length \
           of the [attribute_condition] expression is 4,096 characters. \
           Providing a condition longer than this will result in an error. If \
           unspecified, all valid authentication credentials are accepted. \
           However, multi-tenant identity providers (such as GitHub or \
           Terraform Cloud) require an [attribute_condition] to prevent token \
           spoofing. The following example shows how to only allow credentials \
           with a mapped [google.groups] value of [admins]: [\"'admins' in \
           google.groups\"]"]
    attribute_mapping : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. Maps attributes from authentication credentials issued by \
           an external identity provider to Google Cloud attributes, such as \
           [subject] and [segment]. Each key must be a string specifying the \
           Google Cloud IAM attribute to map to. The following keys are \
           supported: * [google.subject]: The principal IAM is authenticating. \
           You can reference this value in IAM bindings. This is also the \
           subject that appears in Cloud Logging logs. Cannot exceed 127 \
           bytes. * [google.groups]: Groups the external identity belongs to. \
           You can grant groups access to resources using an IAM \
           [principalSet] binding; access applies to all members of the group. \
           You can also provide custom attributes by specifying \
           [attribute.{custom_attribute}], where [{custom_attribute}] is the \
           name of the custom attribute to be mapped. You can define a maximum \
           of 50 custom attributes. The maximum length of a mapped attribute \
           key is 100 characters, and the key may only contain the characters \
           \\[a-z0-9_\\]. You can reference these attributes in IAM policies \
           to define fine-grained access for a workload to Google Cloud \
           resources. For example: * [google.subject]: \
           [principal://iam.googleapis.com/projects/{project}/locations/{location}/workloadIdentityPools/{pool}/subject/{value}] \
           * [google.groups]: \
           [principalSet://iam.googleapis.com/projects/{project}/locations/{location}/workloadIdentityPools/{pool}/group/{value}] \
           * [attribute.{custom_attribute}]: \
           [principalSet://iam.googleapis.com/projects/{project}/locations/{location}/workloadIdentityPools/{pool}/attribute.{custom_attribute}/{value}] \
           Each value must be a \\[Common Expression Language\\] \
           (https://opensource.google/projects/cel) function that maps an \
           identity provider credential to the normalized attribute specified \
           by the corresponding map key. You can use the [assertion] keyword \
           in the expression to access a JSON representation of the \
           authentication credential issued by the provider. The maximum \
           length of an attribute mapping expression is 2048 characters. When \
           evaluated, the total size of all mapped attributes must not exceed \
           8KB. For AWS providers, if no attribute mapping is defined, the \
           following default mapping applies: [{ \
           \"google.subject\":\"assertion.arn\", \"attribute.aws_role\": \
           \"assertion.arn.contains('assumed-role')\" \" ? \
           assertion.arn.extract('{account_arn}assumed-role/')\" \" + \
           'assumed-role/'\" \" + \
           assertion.arn.extract('assumed-role/{role_name}/')\" \" : \
           assertion.arn\", }] If any custom attribute mappings are defined, \
           they must include a mapping to the [google.subject] attribute. For \
           OIDC providers, you must supply a custom mapping, which must \
           include the [google.subject] attribute. For example, the following \
           maps the [sub] claim of the incoming credential to the [subject] \
           attribute on a Google token: [{\"google.subject\": \
           \"assertion.sub\"}]"]
    aws : Aws.t option;  (** An Amazon Web Services identity provider. *)
    description : string option;
        (** Optional. A description for the provider. Cannot exceed 256 characters. *)
    disabled : bool option;
        (** Optional. Whether the provider is disabled. You cannot use a disabled provider to exchange tokens. However, existing tokens still grant access. *)
    display_name : string option;
        (** Optional. A display name for the provider. Cannot exceed 32 characters. *)
    expire_time : string option;
        (** Output only. Time after which the workload identity pool provider will be permanently purged and cannot be recovered. *)
    name : string option;  (** Identifier. The resource name of the provider. *)
    oidc : Oidc.t option;  (** An OpenId Connect 1.0 identity provider. *)
    saml : Saml.t option;  (** An SAML 2.0 identity provider. *)
    state : Workload_identity_pool_provider_state.t option;
        (** Output only. The state of the provider. *)
    x509 : X509.t option;  (** An X.509-type identity provider. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?actor_providers:string list ->
    ?attribute_condition:string ->
    ?attribute_mapping:string Gcloud_runtime.String_map.t ->
    ?aws:Aws.t ->
    ?description:string ->
    ?disabled:bool ->
    ?display_name:string ->
    ?expire_time:string ->
    ?name:string ->
    ?oidc:Oidc.t ->
    ?saml:Saml.t ->
    ?state:Workload_identity_pool_provider_state.t ->
    ?x509:X509.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListWorkloadIdentityPoolProviders.

@canonical Gcloud_iam_v1.List_workload_identity_pool_providers_response *)
module List_workload_identity_pool_providers_response : sig
  type t = {
    next_page_token : string option;
        (** A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    workload_identity_pool_providers :
      Workload_identity_pool_provider.t list option;
        (** A list of providers. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?workload_identity_pool_providers:Workload_identity_pool_provider.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request message for UndeleteWorkloadIdentityPoolProvider.

@canonical Gcloud_iam_v1.Undelete_workload_identity_pool_provider_request *)
module Undelete_workload_identity_pool_provider_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

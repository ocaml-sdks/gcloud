(** Schemas (part 23): see {!Gcloud_iam_v1}. *)

(** Required. Represents the IdP and type of claims that should be fetched.

@canonical Gcloud_iam_v1.Workforce_pool_provider_extra_attributes_o_auth2_client_attributes_type *)
module Workforce_pool_provider_extra_attributes_o_auth2_client_attributes_type : sig
  type t =
    | ATTRIBUTES_TYPE_UNSPECIFIED  (** No AttributesType specified. *)
    | AZURE_AD_GROUPS_MAIL
        (** Used to get the user's group claims from the Microsoft Entra ID identity provider using the configuration provided in [ExtraAttributesOAuth2Client]. The [mail] property of the [microsoft.graph.group] object is used for claim mapping. See https://learn.microsoft.com/en-us/graph/api/resources/group?view=graph-rest-1.0#properties for more details on [microsoft.graph.group] properties. The group mail addresses of the user's groups that are returned from Microsoft Entra ID can be mapped by using the following attributes: * OIDC: [assertion.groups] * SAML: [assertion.attributes.groups] *)
    | AZURE_AD_GROUPS_ID
        (** Used to get the user's group claims from the Microsoft Entra ID identity provider using the configuration provided in [ExtraAttributesOAuth2Client]. The [id] property of the [microsoft.graph.group] object is used for claim mapping. See https://learn.microsoft.com/en-us/graph/api/resources/group?view=graph-rest-1.0#properties for more details on [microsoft.graph.group] properties. The group IDs of the user's groups that are returned from Microsoft Entra ID can be mapped by using the following attributes: * OIDC: [assertion.groups] * SAML: [assertion.attributes.groups] *)
    | AZURE_AD_GROUPS_DISPLAY_NAME
        (** Used to get the user's group claims from the Microsoft Entra ID identity provider using the configuration provided in [ExtraAttributesOAuth2Client]. The [displayName] property of the [microsoft.graph.group] object is used for claim mapping. See https://learn.microsoft.com/en-us/graph/api/resources/group?view=graph-rest-1.0#properties for more details on [microsoft.graph.group] properties. The display names of the user's groups that are returned from Microsoft Entra ID can be mapped by using the following attributes: * OIDC: [assertion.groups] * SAML: [assertion.attributes.groups] *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Representation of the value of the client secret.

@canonical Gcloud_iam_v1.Workforce_pool_provider_oidc_client_secret_value *)
module Workforce_pool_provider_oidc_client_secret_value : sig
  type t = {
    plain_text : string option;
        (** Optional. Input only. The plain text of the client secret value. For security reasons, this field is only used for input and will never be populated in any response. *)
    thumbprint : string option;
        (** Output only. A thumbprint to represent the current client secret value. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?plain_text:string -> ?thumbprint:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Representation of a client secret configured for the OIDC provider.

@canonical Gcloud_iam_v1.Workforce_pool_provider_oidc_client_secret *)
module Workforce_pool_provider_oidc_client_secret : sig
  type t = {
    value : Workforce_pool_provider_oidc_client_secret_value.t option;
        (** The value of the client secret. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?value:Workforce_pool_provider_oidc_client_secret_value.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents the parameters to control which claims are fetched from an IdP.

@canonical Gcloud_iam_v1.Workforce_pool_provider_extra_attributes_o_auth2_client_query_parameters *)
module Workforce_pool_provider_extra_attributes_o_auth2_client_query_parameters : sig
  type t = {
    filter : string option;
        (** Optional. The filter used to request specific records from the IdP. By default, all of the groups that are associated with a user are fetched. For Microsoft Entra ID, you can add [$search] query parameters using \[Keyword Query Language\] (https://learn.microsoft.com/en-us/sharepoint/dev/general-development/keyword-query-language-kql-syntax-reference). To learn more about [$search] querying in Microsoft Entra ID, see \[Use the [$search] query parameter\] (https://learn.microsoft.com/en-us/graph/search-query-parameter). Additionally, Workforce Identity Federation automatically adds the following \[[$filter] query parameters\] (https://learn.microsoft.com/en-us/graph/filter-query-parameter), based on the value of [attributes_type]. Values passed to [filter] are converted to [$search] query parameters. Additional [$filter] query parameters cannot be added using this field. * [AZURE_AD_GROUPS_MAIL]: [mailEnabled] and [securityEnabled] filters are applied. * [AZURE_AD_GROUPS_ID]: [securityEnabled] filter is applied. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?filter:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents the OAuth 2.0 client credential configuration for retrieving additional user attributes that are not present in the initial authentication credentials from the identity provider, for example, groups. See https://datatracker.ietf.org/doc/html/rfc6749#section-4.4 for more details on client credentials grant flow.

@canonical Gcloud_iam_v1.Workforce_pool_provider_extra_attributes_o_auth2_client *)
module Workforce_pool_provider_extra_attributes_o_auth2_client : sig
  type t = {
    attributes_type :
      Workforce_pool_provider_extra_attributes_o_auth2_client_attributes_type.t
      option;
        (** Required. Represents the IdP and type of claims that should be fetched. *)
    client_id : string option;
        (** Required. The OAuth 2.0 client ID for retrieving extra attributes from the identity provider. Required to get the Access Token using client credentials grant flow. *)
    client_secret : Workforce_pool_provider_oidc_client_secret.t option;
        (** Required. The OAuth 2.0 client secret for retrieving extra attributes from the identity provider. Required to get the Access Token using client credentials grant flow. *)
    issuer_uri : string option;
        (** Required. The OIDC identity provider's issuer URI. Must be a valid URI using the [https] scheme. Required to get the OIDC discovery document. *)
    query_parameters :
      Workforce_pool_provider_extra_attributes_o_auth2_client_query_parameters.t
      option;
        (** Optional. Represents the parameters to control which claims are fetched from an IdP. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attributes_type:
      Workforce_pool_provider_extra_attributes_o_auth2_client_attributes_type.t ->
    ?client_id:string ->
    ?client_secret:Workforce_pool_provider_oidc_client_secret.t ->
    ?issuer_uri:string ->
    ?query_parameters:
      Workforce_pool_provider_extra_attributes_o_auth2_client_query_parameters.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Required. The behavior for how OIDC Claims are included in the [assertion] object used for attribute mapping and attribute condition.

@canonical Gcloud_iam_v1.Workforce_pool_provider_oidc_web_sso_config_assertion_claims_behavior *)
module Workforce_pool_provider_oidc_web_sso_config_assertion_claims_behavior : sig
  type t =
    | ASSERTION_CLAIMS_BEHAVIOR_UNSPECIFIED
        (** No assertion claims behavior specified. *)
    | MERGE_USER_INFO_OVER_ID_TOKEN_CLAIMS
        (** Merge the UserInfo Endpoint Claims with ID Token Claims, preferring UserInfo Claim Values for the same Claim Name. This option is available only for the Authorization Code Flow. *)
    | ONLY_ID_TOKEN_CLAIMS  (** Only include ID Token Claims. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Required. The Response Type to request for in the OIDC Authorization Request for web sign-in. The [CODE] Response Type is recommended to avoid the Implicit Flow, for security reasons.

@canonical Gcloud_iam_v1.Workforce_pool_provider_oidc_web_sso_config_response_type *)
module Workforce_pool_provider_oidc_web_sso_config_response_type : sig
  type t =
    | RESPONSE_TYPE_UNSPECIFIED  (** No Response Type specified. *)
    | CODE
        (** The [response_type=code] selection uses the Authorization Code Flow for web sign-in. Requires a configured client secret. *)
    | ID_TOKEN
        (** The [response_type=id_token] selection uses the Implicit Flow for web sign-in. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for web single sign-on for the OIDC provider.

@canonical Gcloud_iam_v1.Workforce_pool_provider_oidc_web_sso_config *)
module Workforce_pool_provider_oidc_web_sso_config : sig
  type t = {
    additional_scopes : string list option;
        (** Optional. Additional scopes to request for in the OIDC authentication request on top of scopes requested by default. By default, the [openid], [profile] and [email] scopes that are supported by the identity provider are requested. Each additional scope may be at most 256 characters. A maximum of 10 additional scopes may be configured. *)
    assertion_claims_behavior :
      Workforce_pool_provider_oidc_web_sso_config_assertion_claims_behavior.t
      option;
        (** Required. The behavior for how OIDC Claims are included in the [assertion] object used for attribute mapping and attribute condition. *)
    response_type :
      Workforce_pool_provider_oidc_web_sso_config_response_type.t option;
        (** Required. The Response Type to request for in the OIDC Authorization Request for web sign-in. The [CODE] Response Type is recommended to avoid the Implicit Flow, for security reasons. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?additional_scopes:string list ->
    ?assertion_claims_behavior:
      Workforce_pool_provider_oidc_web_sso_config_assertion_claims_behavior.t ->
    ?response_type:Workforce_pool_provider_oidc_web_sso_config_response_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents an OpenID Connect 1.0 identity provider.

@canonical Gcloud_iam_v1.Workforce_pool_provider_oidc *)
module Workforce_pool_provider_oidc : sig
  type t = {
    client_id : string option;
        (** Required. The client ID. Must match the audience claim of the JWT issued by the identity provider. *)
    client_secret : Workforce_pool_provider_oidc_client_secret.t option;
        (** Optional. The optional client secret. Required to enable Authorization Code flow for web sign-in. *)
    issuer_uri : string option;
        (** Required. The OIDC issuer URI. Must be a valid URI using the [https] scheme. *)
    jwks_json : string option;
        [@ocaml.doc
          "Optional. OIDC JWKs in JSON String format. For details on the \
           definition of a JWK, see https://tools.ietf.org/html/rfc7517. If \
           not set, the [jwks_uri] from the discovery document that is fetched \
           from the well-known path of the [issuer_uri], will be used. RSA and \
           EC asymmetric keys are supported. The JWK must use the following \
           format and include only the following fields: \\{ \"keys\": \\[ \\{ \
           \"kty\": \"RSA/EC\", \"alg\": \"\", \"use\": \"sig\", \"kid\": \
           \"\", \"n\": \"\", \"e\": \"\", \"x\": \"\", \"y\": \"\", \"crv\": \
           \"\" \\} \\] \\}"]
    web_sso_config : Workforce_pool_provider_oidc_web_sso_config.t option;
        (** Required. Configuration for web single sign-on for the OIDC provider. Here, web sign-in refers to console sign-in and gcloud sign-in through the browser. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?client_id:string ->
    ?client_secret:Workforce_pool_provider_oidc_client_secret.t ->
    ?issuer_uri:string ->
    ?jwks_json:string ->
    ?web_sso_config:Workforce_pool_provider_oidc_web_sso_config.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a SAML identity provider.

@canonical Gcloud_iam_v1.Workforce_pool_provider_saml *)
module Workforce_pool_provider_saml : sig
  type t = {
    idp_metadata_xml : string option;
        (** Required. SAML Identity provider configuration metadata xml doc. The xml document should comply with {{:https://docs.oasis-open.org/security/saml/v2.0/saml-metadata-2.0-os.pdf} SAML 2.0 specification}. The max size of the acceptable xml document will be bounded to 128k characters. The metadata xml document should satisfy the following constraints: 1) Must contain an Identity Provider Entity ID. 2) Must contain at least one non-expired signing key certificate. 3) For each signing key: a) Valid from should be no more than 7 days from now. b) Valid to should be no more than 25 years in the future. 4) Up to 3 IdP signing keys are allowed in the metadata xml. When updating the provider's metadata xml, at least one non-expired signing key must overlap with the existing metadata. This requirement is skipped if there are no non-expired signing keys present in the existing metadata. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?idp_metadata_xml:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Gemini Enterprise and Looker only. Specifies whether the workforce identity pool provider uses SCIM-managed groups, or users and groups. The [scim_usage] and [extended_attributes_oauth2_client] fields are mutually exclusive. A request that enables both fields on the same workforce identity pool provider will produce an error.

@canonical Gcloud_iam_v1.Workforce_pool_provider_scim_usage *)
module Workforce_pool_provider_scim_usage : sig
  type t =
    | SCIM_USAGE_UNSPECIFIED  (** Indicates that SCIM data is not used. *)
    | ENABLED_FOR_GROUPS
        (** Gemini Enterprise only. SCIM sync is enabled and SCIM-managed groups are used for authorization checks. *)
    | ENABLED_FOR_USERS_GROUPS
        (** Gemini Enterprise and Looker only. SCIM sync is enabled, and SCIM-managed user claims and groups are used for authorization checks. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. The state of the provider.

@canonical Gcloud_iam_v1.Workforce_pool_provider_state *)
module Workforce_pool_provider_state : sig
  type t =
    | STATE_UNSPECIFIED  (** State unspecified. *)
    | ACTIVE
        (** The provider is active and may be used to validate authentication credentials. *)
    | DELETED
        (** The provider is soft-deleted. Soft-deleted providers are permanently deleted after approximately 30 days. You can restore a soft-deleted provider using UndeleteWorkforcePoolProvider. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. The vendor type of the third-party identity provider.

@canonical Gcloud_iam_v1.Workforce_pool_provider_vendor_type *)
module Workforce_pool_provider_vendor_type : sig
  type t =
    | VENDOR_TYPE_UNSPECIFIED
        (** Default value, no vendor specified, backfilled to existing providers. *)
    | ENTRA_ID  (** Microsoft Entra ID *)
    | OKTA  (** Okta *)
    | PING_FEDERATE  (** Ping Federate *)
    | ADFS  (** Microsoft Active Directory Federation Services *)
    | KEYCLOAK  (** Keycloak *)
    | FORGE_ROCK  (** ForgeRock *)
    | JUMP_CLOUD  (** JumpCloud *)
    | ONE_LOGIN  (** OneLogin *)
    | GENERIC  (** Other Generic Identity Providers *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A configuration for an external identity provider.

@canonical Gcloud_iam_v1.Workforce_pool_provider *)
module Workforce_pool_provider : sig
  type t = {
    attribute_condition : string option;
        [@ocaml.doc
          "Optional. A {{:https://opensource.google/projects/cel} Common \
           Expression Language} expression, in plain text, to restrict what \
           otherwise valid authentication credentials issued by the provider \
           should not be accepted. The expression must output a boolean \
           representing whether to allow the federation. The following \
           keywords may be referenced in the expressions: * [assertion]: JSON \
           representing the authentication credential issued by the provider. \
           * [google]: The Google attributes mapped from the assertion in the \
           [attribute_mappings]. [google.profile_photo], [google.display_name] \
           and [google.posix_username] are not supported. * [attribute]: The \
           custom attributes mapped from the assertion in the \
           [attribute_mappings]. The maximum length of the attribute condition \
           expression is 4096 characters. If unspecified, all valid \
           authentication credentials will be accepted. The following example \
           shows how to only allow credentials with a mapped [google.groups] \
           value of [admins]: [\"'admins' in google.groups\"]"]
    attribute_mapping : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Required. Maps attributes from the authentication credentials \
           issued by an external identity provider to Google Cloud attributes, \
           such as [subject] and [segment]. Each key must be a string \
           specifying the Google Cloud IAM attribute to map to. The following \
           keys are supported: * [google.subject]: The principal IAM is \
           authenticating. You can reference this value in IAM bindings. This \
           is also the subject that appears in Cloud Logging logs. This is a \
           required field and the mapped subject cannot exceed 127 bytes. * \
           [google.groups]: Groups the authenticating user belongs to. You can \
           grant groups access to resources using an IAM [principalSet] \
           binding; access applies to all members of the group. * \
           [google.display_name]: The name of the authenticated user. This is \
           an optional field and the mapped display name cannot exceed 100 \
           bytes. If not set, [google.subject] will be displayed instead. This \
           attribute cannot be referenced in IAM bindings. * \
           [google.profile_photo]: The URL that specifies the authenticated \
           user's thumbnail photo. This is an optional field. When set, the \
           image will be visible as the user's profile picture. If not set, a \
           generic user icon will be displayed instead. This attribute cannot \
           be referenced in IAM bindings. * [google.posix_username]: The Linux \
           username used by OS Login. This is an optional field and the mapped \
           POSIX username cannot exceed 32 characters. The key must match the \
           regex [^a-zA-Z0-9._{0,31}$]. This attribute cannot be referenced in \
           IAM bindings. You can also provide custom attributes by specifying \
           [attribute.{custom_attribute}], where \\{custom_attribute\\} is the \
           name of the custom attribute to be mapped. You can define a maximum \
           of 50 custom attributes. The maximum length of a mapped attribute \
           key is 100 characters, and the key may only contain the characters \
           [[a-z0-9_]]. You can reference these attributes in IAM policies to \
           define fine-grained access for a workforce pool to Google Cloud \
           resources. For example: * [google.subject]: \
           [principal://iam.googleapis.com/locations/global/workforcePools/{pool}/subject/{value}] \
           * [google.groups]: \
           [principalSet://iam.googleapis.com/locations/global/workforcePools/{pool}/group/{value}] \
           * [attribute.{custom_attribute}]: \
           [principalSet://iam.googleapis.com/locations/global/workforcePools/{pool}/attribute.{custom_attribute}/{value}] \
           Each value must be a \\[Common Expression Language\\] \
           (https://opensource.google/projects/cel) function that maps an \
           identity provider credential to the normalized attribute specified \
           by the corresponding map key. You can use the [assertion] keyword \
           in the expression to access a JSON representation of the \
           authentication credential issued by the provider. The maximum \
           length of an attribute mapping expression is 2048 characters. When \
           evaluated, the total size of all mapped attributes must not exceed \
           16 KB. For OIDC providers, you must supply a custom mapping that \
           includes the [google.subject] attribute. For example, the following \
           maps the [sub] claim of the incoming credential to the [subject] \
           attribute on a Google token: [{\"google.subject\": \
           \"assertion.sub\"}]"]
    attribute_sync_interval : string option;
        (** Optional. An interval that determines how often user attributes are synced from the IdP. Must be between 30 minutes (1800s) and 12 hours (43200s). This configuration is used only when the Google Cloud session length policy is configured. When Google Cloud session length policy is configured and [attribute_sync_interval] is not configured, attributes are synced after a default interval of 30 minutes (1800s). *)
    description : string option;
        (** Optional. A description of the provider. Cannot exceed 256 characters. *)
    detailed_audit_logging : bool option;
        (** Optional. If true, populates additional debug information in Cloud Audit Logs for this provider. Logged attribute mappings and values can be found in [sts.googleapis.com] data access logs. Default value is false. *)
    disabled : bool option;
        (** Optional. Disables the workforce pool provider. You cannot use a disabled provider to exchange tokens. However, existing tokens still grant access. *)
    display_name : string option;
        (** Optional. A display name for the provider. Cannot exceed 32 characters. *)
    expire_time : string option;
        (** Output only. Time after which the workforce identity pool provider will be permanently purged and cannot be recovered. *)
    extended_attributes_oauth2_client :
      Workforce_pool_provider_extra_attributes_o_auth2_client.t option;
        (** Optional. The configuration for OAuth 2.0 client used to get the extended group memberships for user identities. Only the [AZURE_AD_GROUPS_ID] attribute type is supported. Extended groups supports a subset of Google Cloud services. When the user accesses these services, extended group memberships override the mapped [google.groups] attribute. Extended group memberships cannot be used in attribute mapping or attribute condition expressions. To keep extended group memberships up to date, extended groups are retrieved when the user signs in and at regular intervals during the user's active session. Each user identity in the workforce identity pool must map to a unique Microsoft Entra ID user. *)
    extra_attributes_oauth2_client :
      Workforce_pool_provider_extra_attributes_o_auth2_client.t option;
        (** Optional. Defines the configuration for the OAuth 2.0 client that is used to get the additional user attributes in a separate backchannel call to the identity provider. This should be used when users can't get the required claims in authentication credentials. Currently, the OAuth 2.0 protocol is the only supported authorization method for this backchannel call. *)
    name : string option;
        (** Identifier. The resource name of the provider. Format: [locations/{location}/workforcePools/{workforce_pool_id}/providers/{provider_id}] *)
    oidc : Workforce_pool_provider_oidc.t option;
        (** An OpenID Connect 1.0 identity provider configuration. *)
    saml : Workforce_pool_provider_saml.t option;
        (** A SAML identity provider configuration. *)
    scim_usage : Workforce_pool_provider_scim_usage.t option;
        (** Optional. Gemini Enterprise and Looker only. Specifies whether the workforce identity pool provider uses SCIM-managed groups, or users and groups. The [scim_usage] and [extended_attributes_oauth2_client] fields are mutually exclusive. A request that enables both fields on the same workforce identity pool provider will produce an error. *)
    state : Workforce_pool_provider_state.t option;
        (** Output only. The state of the provider. *)
    vendor_type : Workforce_pool_provider_vendor_type.t option;
        (** Optional. The vendor type of the third-party identity provider. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attribute_condition:string ->
    ?attribute_mapping:string Gcloud_runtime.String_map.t ->
    ?attribute_sync_interval:string ->
    ?description:string ->
    ?detailed_audit_logging:bool ->
    ?disabled:bool ->
    ?display_name:string ->
    ?expire_time:string ->
    ?extended_attributes_oauth2_client:
      Workforce_pool_provider_extra_attributes_o_auth2_client.t ->
    ?extra_attributes_oauth2_client:
      Workforce_pool_provider_extra_attributes_o_auth2_client.t ->
    ?name:string ->
    ?oidc:Workforce_pool_provider_oidc.t ->
    ?saml:Workforce_pool_provider_saml.t ->
    ?scim_usage:Workforce_pool_provider_scim_usage.t ->
    ?state:Workforce_pool_provider_state.t ->
    ?vendor_type:Workforce_pool_provider_vendor_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListWorkforcePoolProviders.

@canonical Gcloud_iam_v1.List_workforce_pool_providers_response *)
module List_workforce_pool_providers_response : sig
  type t = {
    next_page_token : string option;
        (** A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    workforce_pool_providers : Workforce_pool_provider.t list option;
        (** A list of providers. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?workforce_pool_providers:Workforce_pool_provider.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request message for UndeleteWorkforcePoolProvider.

@canonical Gcloud_iam_v1.Undelete_workforce_pool_provider_request *)
module Undelete_workforce_pool_provider_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

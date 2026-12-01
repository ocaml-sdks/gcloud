(** Schemas (part 3): see {!Gcloud_sts_v1}. *)

(** Request message for ExchangeToken.

@canonical Gcloud_sts_v1.Exchange_token_request *)
module Exchange_token_request : sig
  type t = {
    actor_token : string option;
        (** Optional. A security token that represents the identity of the acting party. Typically, this is the party that is authorized to use the requested security token and act on behalf of the subject. *)
    actor_token_type : string option;
        (** Optional. An identifier that indicates the type of the security token in the [actor_token] parameter. Required when the [actor_token] parameter is set. Supported values are [urn:ietf:params:oauth:token-type:jwt], [urn:ietf:params:oauth:token-type:id_token]. *)
    audience : string option;
        (** The full resource name of the identity provider; for example: [//iam.googleapis.com/projects//locations/global/workloadIdentityPools//providers/] for workload identity pool providers, or [//iam.googleapis.com/locations/global/workforcePools//providers/] for workforce pool providers. Required when exchanging an external credential for a Google access token. *)
    grant_type : string option;
        (** Required. The grant type. Must be [urn:ietf:params:oauth:grant-type:token-exchange], which indicates a token exchange. *)
    options : string option;
        (** A set of features that Security Token Service supports, in addition to the standard OAuth 2.0 token exchange, formatted as a serialized JSON object of Options. The size of the parameter value must not exceed 4 * 1024 * 1024 characters (4 MB). *)
    requested_token_type : string option;
        (** Required. An identifier for the type of requested security token. Can be [urn:ietf:params:oauth:token-type:access_token] or [urn:ietf:params:oauth:token-type:access_boundary_intermediary_token]. *)
    scope : string option;
        (** The OAuth 2.0 scopes to include on the resulting access token, formatted as a list of space-delimited, case-sensitive strings; for example, [https://www.googleapis.com/auth/cloud-platform]. Required when exchanging an external credential for a Google access token. For a list of OAuth 2.0 scopes, see {{:https://developers.google.com/identity/protocols/oauth2/scopes} OAuth 2.0 Scopes for Google APIs}. *)
    subject_token : string option;
        [@ocaml.doc
          "Required. The input token. This token is either an external \
           credential issued by a workload identity pool provider, or a \
           short-lived access token issued by Google. If the token is an OIDC \
           JWT, it must use the JWT format defined in \
           {{:https://tools.ietf.org/html/rfc7523} RFC 7523}, and the \
           [subject_token_type] must be either \
           [urn:ietf:params:oauth:token-type:jwt] or \
           [urn:ietf:params:oauth:token-type:id_token]. The following headers \
           are required: - [kid]: The identifier of the signing key securing \
           the JWT. - [alg]: The cryptographic algorithm securing the JWT. \
           Must be [RS256] or [ES256]. The following payload fields are \
           required. For more information, see \
           {{:https://tools.ietf.org/html/rfc7523#section-3} RFC 7523, Section \
           3}: - [iss]: The issuer of the token. The issuer must provide a \
           discovery document at the URL [/.well-known/openid-configuration], \
           where `` is the value of this field. The document must be formatted \
           according to section 4.2 of the \
           {{:https://openid.net/specs/openid-connect-discovery-1_0.html#ProviderConfigurationResponse} \
           OIDC 1.0 Discovery specification}. - [iat]: The issue time, in \
           seconds, since the Unix epoch. This timestamp must be in the past \
           and no more than 24 hours in the past, or the token will be \
           rejected. Note that this implies the token is only acceptable \
           within a time window of at most 24 hours. - [exp]: The expiration \
           time, in seconds, since the Unix epoch. Shorter expiration times \
           are more secure. If possible, we recommend setting an expiration \
           time less than 6 hours. - [sub]: The identity asserted in the JWT. \
           - [aud]: For workload identity pools, this must be a value \
           specified in the allowed audiences for the workload identity pool \
           provider, or one of the audiences allowed by default if no \
           audiences were specified. See \
           https://cloud.google.com/iam/docs/reference/rest/v1/projects.locations.workloadIdentityPools.providers#oidc. \
           For workforce pools, this must match the client ID specified in the \
           provider configuration. See \
           https://cloud.google.com/iam/docs/reference/rest/v1/locations.workforcePools.providers#oidc. \
           Example header: [{ \"alg\": \"RS256\", \"kid\": \"us-east-11\" }] \
           Example payload: [{ \"iss\": \"https://accounts.google.com\", \
           \"iat\": 1517963104, \"exp\": 1517966704, \"aud\": \
           \"//iam.googleapis.com/projects/1234567890123/locations/global/workloadIdentityPools/my-pool/providers/my-provider\", \
           \"sub\": \"113475438248934895348\", \"my_claims\": { \
           \"additional_claim\": \"value\" } }] If [subject_token] is for AWS, \
           it must be a serialized [GetCallerIdentity] token. This token \
           contains the same information as a request to the AWS \
           {{:https://docs.aws.amazon.com/STS/latest/APIReference/API_GetCallerIdentity} \
           [GetCallerIdentity()]} method, as well as the AWS \
           {{:https://docs.aws.amazon.com/general/latest/gr/signing_aws_api_requests.html} \
           signature} for the request information. Use Signature Version 4. \
           Format the request as URL-encoded JSON, and set the \
           [subject_token_type] parameter to \
           [urn:ietf:params:aws:token-type:aws4_request]. The following \
           parameters are required: - [url]: The URL of the AWS STS endpoint \
           for [GetCallerIdentity()], such as \
           [https://sts.amazonaws.com?Action=GetCallerIdentity&Version=2011-06-15]. \
           Regional endpoints are also supported. - [method]: The HTTP request \
           method: [POST]. - [headers]: The HTTP request headers, which must \
           include: - [Authorization]: The request signature. - [x-amz-date]: \
           The time you will send the request, formatted as an \
           {{:https://docs.aws.amazon.com/general/latest/gr/sigv4_elements.html#sigv4_elements_date} \
           ISO8601 Basic} string. This value is typically set to the current \
           time and is used to help prevent replay attacks. - [host]: The \
           hostname of the [url] field; for example, [sts.amazonaws.com]. - \
           [x-goog-cloud-target-resource]: The full, canonical resource name \
           of the workload identity pool provider, with or without an [https:] \
           prefix. To help ensure data integrity, we recommend including this \
           header in the [SignedHeaders] field of the signed request. For \
           example: \
           //iam.googleapis.com/projects//locations/global/workloadIdentityPools//providers/ \
           https://iam.googleapis.com/projects//locations/global/workloadIdentityPools//providers/ \
           If you are using temporary security credentials provided by AWS, \
           you must also include the header [x-amz-security-token], with the \
           value set to the session token. The following example shows a \
           [GetCallerIdentity] token: [{ \"headers\": [ {\"key\": \
           \"x-amz-date\", \"value\": \"20200815T015049Z\"}, {\"key\": \
           \"Authorization\", \"value\": \
           \"AWS4-HMAC-SHA256+Credential=$credential,+SignedHeaders=host;x-amz-date;x-goog-cloud-target-resource,+Signature=$signature\"}, \
           {\"key\": \"x-goog-cloud-target-resource\", \"value\": \
           \"//iam.googleapis.com/projects//locations/global/workloadIdentityPools//providers/\"}, \
           {\"key\": \"host\", \"value\": \"sts.amazonaws.com\"} . ], \
           \"method\": \"POST\", \"url\": \
           \"https://sts.amazonaws.com?Action=GetCallerIdentity&Version=2011-06-15\" \
           }] If the token is a SAML 2.0 assertion, it must use the format \
           defined in \
           {{:https://docs.oasis-open.org/security/saml/Post2.0/sstc-saml-tech-overview-2.0-cd-02.pdf} \
           the SAML 2.0 spec}, and the [subject_token_type] must be \
           [urn:ietf:params:oauth:token-type:saml2]. See \
           {{:https://cloud.google.com/iam/docs/using-workload-identity-federation#verification_of_external_credentials} \
           Verification of external credentials} for details on how SAML 2.0 \
           assertions are validated during token exchanges. You can also use a \
           Google-issued OAuth 2.0 access token with this field to obtain an \
           access token with new security attributes applied, such as a \
           Credential Access Boundary. In this case, set [subject_token_type] \
           to [urn:ietf:params:oauth:token-type:access_token]. If an access \
           token already contains security attributes, you cannot apply \
           additional security attributes. If the request is for X.509 \
           certificate-based authentication, the [subject_token] must be a \
           JSON-formatted list of X.509 certificates in DER format, as defined \
           in {{:https://www.rfc-editor.org/rfc/rfc7515#section-4.1.6} RFC \
           7515}. [subject_token_type] must be \
           [urn:ietf:params:oauth:token-type:mtls]. The following example \
           shows a JSON-formatted list of X.509 certificate in DER format: \
           [[\\\\\"MIIEYDCCA0i...\\\\\", \\\\\"MCIFFGAGTT0...\\\\\"]]"]
    subject_token_type : string option;
        (** Required. An identifier that indicates the type of the security token in the [subject_token] parameter. Supported values are [urn:ietf:params:oauth:token-type:jwt], [urn:ietf:params:oauth:token-type:id_token], [urn:ietf:params:aws:token-type:aws4_request], [urn:ietf:params:oauth:token-type:access_token], [urn:ietf:params:oauth:token-type:mtls], and [urn:ietf:params:oauth:token-type:saml2]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?actor_token:string ->
    ?actor_token_type:string ->
    ?audience:string ->
    ?grant_type:string ->
    ?options:string ->
    ?requested_token_type:string ->
    ?scope:string ->
    ?subject_token:string ->
    ?subject_token_type:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ExchangeToken.

@canonical Gcloud_sts_v1.Exchange_token_response *)
module Exchange_token_response : sig
  type t = {
    access_boundary_session_key : string option;
        (** The access boundary session key. This key is used along with the access boundary intermediary token to generate Credential Access Boundary tokens at client side. This field is absent when the [requested_token_type] from the request is not [urn:ietf:params:oauth:token-type:access_boundary_intermediary_token]. *)
    access_token : string option;
        (** An OAuth 2.0 security token, issued by Google, in response to the token exchange request. Tokens can vary in size, depending in part on the size of mapped claims, up to a maximum of 12288 bytes (12 KB). Google reserves the right to change the token size and the maximum length at any time. *)
    expires_in : int option;
        (** The amount of time, in seconds, between the time when the access token was issued and the time when the access token will expire. This field is absent when the [subject_token] in the request is a a short-lived access token for a Cloud Identity or Google Workspace user account. In this case, the access token has the same expiration time as the [subject_token]. *)
    issued_token_type : string option;
        (** The token type. Always matches the value of [requested_token_type] from the request. *)
    token_type : string option;
        (** The type of access token. Always has the value [Bearer]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access_boundary_session_key:string ->
    ?access_token:string ->
    ?expires_in:int ->
    ?issued_token_type:string ->
    ?token_type:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 2): see {!Gcloud_sts_v1}. *)

(** Response message for GetOpenIdProviderConfig. Message fields are defined in https://openid.net/specs/openid-connect-discovery-1_0.html#ProviderConfigurationResponse.

@canonical Gcloud_sts_v1.Open_id_provider_config *)
module Open_id_provider_config : sig
  type t = {
    authorization_endpoint : string option;
        (** URL pointing to an authorization endpoint under this issuer. Note: Currently this endpoint returns a 404. *)
    id_token_signing_alg_values_supported : string list option;
        (** JSON array that contains a list of the JWS signing algorithms (alg values) supported by the OP for the ID token to encode the claims in a JWT. Supported value: [RS256]. *)
    issuer : string option;
        (** URL using the https scheme with no query or fragment components that the OP asserts as its issuer identifier. *)
    jwks_uri : string option;
        (** URL of the OP's JWK Set document, which MUST use the https scheme. *)
    response_types_supported : string list option;
        (** JSON array that contains a list of the OAuth 2.0 response_type values that this OP supports. Supported value: [id_token]. *)
    subject_types_supported : string list option;
        (** JSON array that contains a list of the subject identifier types that this OP supports. Supported value: [public]. *)
    token_endpoint : string option;
        (** URL pointing to a token endpoint under this issuer. Note: Currently this endpoint returns a 404. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?authorization_endpoint:string ->
    ?id_token_signing_alg_values_supported:string list ->
    ?issuer:string ->
    ?jwks_uri:string ->
    ?response_types_supported:string list ->
    ?subject_types_supported:string list ->
    ?token_endpoint:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

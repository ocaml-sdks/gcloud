(** Schemas (part 27): see {!Gcloud_iam_v1}. *)

(** Output only. Gemini Enterprise and Looker only. The state of the token.

@canonical Gcloud_iam_v1.Workforce_pool_provider_scim_token_state *)
module Workforce_pool_provider_scim_token_state : sig
  type t =
    | STATE_UNSPECIFIED
        (** Gemini Enterprise and Looker only. State unspecified. *)
    | ACTIVE
        (** Gemini Enterprise and Looker only. The token is active and may be used to provision users and groups. *)
    | DELETED
        (** Gemini Enterprise and Looker only. The token is soft-deleted. Soft-deleted tokens are permanently deleted after approximately 30 days. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Gemini Enterprise and Looker only. Represents a token for the WorkforcePoolProviderScimTenant. Used for authenticating SCIM provisioning requests.

@canonical Gcloud_iam_v1.Workforce_pool_provider_scim_token *)
module Workforce_pool_provider_scim_token : sig
  type t = {
    display_name : string option;
        (** Optional. Gemini Enterprise and Looker only. The display name of the SCIM token. Cannot exceed 32 characters. *)
    name : string option;
        (** Identifier. Gemini Enterprise and Looker only. The resource name of the SCIM Token. Format: [locations/{location}/workforcePools/{workforce_pool}/providers/ {workforce_pool_provider}/scimTenants/{scim_tenant}/tokens/{token}] *)
    security_token : string option;
        (** Output only. Gemini Enterprise and Looker only. The token string. Provide this to the IdP for authentication. Will be set only during creation. *)
    state : Workforce_pool_provider_scim_token_state.t option;
        (** Output only. Gemini Enterprise and Looker only. The state of the token. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?display_name:string ->
    ?name:string ->
    ?security_token:string ->
    ?state:Workforce_pool_provider_scim_token_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Gemini Enterprise and Looker only. Response message for ListWorkforcePoolProviderScimTokens.

@canonical Gcloud_iam_v1.List_workforce_pool_provider_scim_tokens_response *)
module List_workforce_pool_provider_scim_tokens_response : sig
  type t = {
    next_page_token : string option;
        (** Optional. Gemini Enterprise and Looker only. A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    workforce_pool_provider_scim_tokens :
      Workforce_pool_provider_scim_token.t list option;
        (** Output only. Gemini Enterprise and Looker only. A list of SCIM tokens. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?workforce_pool_provider_scim_tokens:
      Workforce_pool_provider_scim_token.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

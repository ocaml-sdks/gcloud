(** Schemas (part 26): see {!Gcloud_iam_v1}. *)

(** Output only. Gemini Enterprise and Looker only. The state of the tenant.

@canonical Gcloud_iam_v1.Workforce_pool_provider_scim_tenant_state *)
module Workforce_pool_provider_scim_tenant_state : sig
  type t =
    | STATE_UNSPECIFIED
        (** Gemini Enterprise and Looker only. State unspecified. *)
    | ACTIVE
        (** Gemini Enterprise and Looker only. The tenant is active and may be used to provision users and groups. *)
    | DELETED
        (** Gemini Enterprise and Looker only. The tenant is soft-deleted. Soft-deleted tenants are permanently deleted after approximately 30 days. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Gemini Enterprise and Looker only. Represents a SCIM tenant. Used for provisioning and managing identity data (such as Users and Groups) in cross-domain environments.

@canonical Gcloud_iam_v1.Workforce_pool_provider_scim_tenant *)
module Workforce_pool_provider_scim_tenant : sig
  type t = {
    base_uri : string option;
        (** Output only. Gemini Enterprise and Looker only. Represents the base URI as defined in {{:https://datatracker.ietf.org/doc/html/rfc7644#section-1.3} RFC 7644, Section 1.3}. Clients must use this as the root address for managing resources under the tenant. Format: https://iamscim.googleapis.com/\{version\}/\{tenant_id\}/ *)
    claim_mapping : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Required. Immutable. Gemini Enterprise and Looker only. Maps SCIM \
           attributes to Google attributes. This mapping is used to associate \
           the attributes synced via SCIM with the Google Cloud attributes \
           used in IAM policies for Workforce Identity Federation. \
           SCIM-managed user and group attributes are mapped to \
           [google.subject] and [google.group] respectively. Each key must be \
           a string specifying the Google Cloud IAM attribute to map to. The \
           supported keys are as follows: * [google.subject]: The principal \
           IAM is authenticating. You can reference this value in IAM \
           bindings. This is also the subject that appears in Cloud Logging \
           logs. This is a required field and the mapped subject cannot exceed \
           127 bytes. * [google.group]: Group the authenticating user belongs \
           to. You can grant group access to resources using an IAM \
           [principalSet] binding; access applies to all members of the group. \
           Each value must be a \\[Common Expression Language\\] \
           (https://opensource.google/projects/cel) expression that maps SCIM \
           user or group attribute to the normalized attribute specified by \
           the corresponding map key. Example: To map the SCIM user's \
           [externalId] to [google.subject] and the SCIM group's [externalId] \
           to [google.group]: [{ \"google.subject\": \"user.externalId\", \
           \"google.group\": \"group.externalId\" }]"]
    description : string option;
        (** Optional. Gemini Enterprise and Looker only. The description of the SCIM tenant. Cannot exceed 256 characters. *)
    display_name : string option;
        (** Optional. Gemini Enterprise and Looker only. The display name of the SCIM tenant. Cannot exceed 32 characters. *)
    name : string option;
        (** Identifier. Gemini Enterprise and Looker only. The resource name of the SCIM Tenant. Format: [locations/{location}/workforcePools/{workforce_pool}/providers/ {workforce_pool_provider}/scimTenants/{scim_tenant}] *)
    purge_time : string option;
        (** Output only. Gemini Enterprise and Looker only. The timestamp that represents the time when the SCIM tenant is purged. *)
    service_agent : string option;
        (** Output only. Service Agent created by SCIM Tenant API. SCIM tokens created under this tenant will be attached to this service agent. *)
    state : Workforce_pool_provider_scim_tenant_state.t option;
        (** Output only. Gemini Enterprise and Looker only. The state of the tenant. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base_uri:string ->
    ?claim_mapping:string Gcloud_runtime.String_map.t ->
    ?description:string ->
    ?display_name:string ->
    ?name:string ->
    ?purge_time:string ->
    ?service_agent:string ->
    ?state:Workforce_pool_provider_scim_tenant_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Gemini Enterprise and Looker only. Response message for ListWorkforcePoolProviderScimTenants.

@canonical Gcloud_iam_v1.List_workforce_pool_provider_scim_tenants_response *)
module List_workforce_pool_provider_scim_tenants_response : sig
  type t = {
    next_page_token : string option;
        (** Optional. Gemini Enterprise and Looker only. A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    workforce_pool_provider_scim_tenants :
      Workforce_pool_provider_scim_tenant.t list option;
        (** Output only. Gemini Enterprise and Looker only. A list of SCIM tenants. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?workforce_pool_provider_scim_tenants:
      Workforce_pool_provider_scim_tenant.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Gemini Enterprise and Looker only. Request message for UndeleteWorkforcePoolProviderScimTenant.

@canonical Gcloud_iam_v1.Undelete_workforce_pool_provider_scim_tenant_request *)
module Undelete_workforce_pool_provider_scim_tenant_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Schemas (part 3): see {!Gcloud_iam_v1}. *)

(** Configuration for a service.

@canonical Gcloud_iam_v1.Service_config *)
module Service_config : sig
  type t = {
    domain : string option;
        (** Optional. Domain name of the service. Example: console.cloud.google *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?domain:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Access related restrictions on the workforce pool.

@canonical Gcloud_iam_v1.Access_restrictions *)
module Access_restrictions : sig
  type t = {
    allowed_services : Service_config.t list option;
        (** Optional. Immutable. Services allowed for web sign-in with the workforce pool. If not set by default there are no restrictions. *)
    disable_programmatic_signin : bool option;
        (** Optional. Disable programmatic sign-in by disabling token issue via the Security Token API endpoint. See \[Security Token Service API\] (https://cloud.google.com/iam/docs/reference/sts/rest). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allowed_services:Service_config.t list ->
    ?disable_programmatic_signin:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The state of the pool.

@canonical Gcloud_iam_v1.Workforce_pool_state *)
module Workforce_pool_state : sig
  type t =
    | STATE_UNSPECIFIED  (** State unspecified. *)
    | ACTIVE
        (** The pool is active and may be used in Google Cloud policies. *)
    | DELETED
        (** The pool is soft-deleted. Soft-deleted pools are permanently deleted after approximately 30 days. You can restore a soft-deleted pool using UndeleteWorkforcePool. You cannot reuse the ID of a soft-deleted pool until it is permanently deleted. While a pool is deleted, you cannot use it to exchange tokens, or use existing tokens to access resources. If the pool is undeleted, existing tokens grant access again. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a collection of external workforces. Provides namespaces for federated users that can be referenced in IAM policies.

@canonical Gcloud_iam_v1.Workforce_pool *)
module Workforce_pool : sig
  type t = {
    access_restrictions : Access_restrictions.t option;
        (** Optional. Configure access restrictions on the workforce pool users. This is an optional field. If specified web sign-in can be restricted to given set of services or programmatic sign-in can be disabled for pool users. *)
    description : string option;
        (** Optional. A description of the pool. Cannot exceed 256 characters. *)
    disabled : bool option;
        (** Optional. Disables the workforce pool. You cannot use a disabled pool to exchange tokens, or use existing tokens to access resources. If the pool is re-enabled, existing tokens grant access again. *)
    display_name : string option;
        (** Optional. A display name for the pool. Cannot exceed 32 characters. *)
    expire_time : string option;
        (** Output only. Time after which the workforce pool will be permanently purged and cannot be recovered. *)
    name : string option;
        (** Identifier. The resource name of the pool. Format: [locations/{location}/workforcePools/{workforce_pool_id}] *)
    parent : string option;
        (** Immutable. The resource name of the parent. Format: [organizations/{org-id}]. *)
    session_duration : string option;
        (** Optional. Duration that the Google Cloud access tokens, console sign-in sessions, and [gcloud] sign-in sessions from this pool are valid. Must be greater than 15 minutes (900s) and less than 12 hours (43200s). If [session_duration] is not configured, minted credentials have a default duration of one hour (3600s). For SAML providers, the lifetime of the token is the minimum of the [session_duration] and the [SessionNotOnOrAfter] claim in the SAML assertion. *)
    state : Workforce_pool_state.t option;
        (** Output only. The state of the pool. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access_restrictions:Access_restrictions.t ->
    ?description:string ->
    ?disabled:bool ->
    ?display_name:string ->
    ?expire_time:string ->
    ?name:string ->
    ?parent:string ->
    ?session_duration:string ->
    ?state:Workforce_pool_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListWorkforcePools.

@canonical Gcloud_iam_v1.List_workforce_pools_response *)
module List_workforce_pools_response : sig
  type t = {
    next_page_token : string option;
        (** A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    workforce_pools : Workforce_pool.t list option;  (** A list of pools. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?workforce_pools:Workforce_pool.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request message for UndeleteWorkforcePool.

@canonical Gcloud_iam_v1.Undelete_workforce_pool_request *)
module Undelete_workforce_pool_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

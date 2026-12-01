(** Schemas (part 17): see {!Gcloud_iam_v1}. *)

(** Output only. The state of the managed identity.

@canonical Gcloud_iam_v1.Workload_identity_pool_managed_identity_state *)
module Workload_identity_pool_managed_identity_state : sig
  type t =
    | STATE_UNSPECIFIED  (** State unspecified. *)
    | ACTIVE  (** The managed identity is active. *)
    | DELETED
        (** The managed identity is soft-deleted. Soft-deleted managed identities are permanently deleted after approximately 30 days. You can restore a soft-deleted managed identity using UndeleteWorkloadIdentityPoolManagedIdentity. You cannot reuse the ID of a soft-deleted managed identity until it is permanently deleted. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a managed identity for a workload identity pool namespace.

@canonical Gcloud_iam_v1.Workload_identity_pool_managed_identity *)
module Workload_identity_pool_managed_identity : sig
  type t = {
    description : string option;
        (** Optional. A description of the managed identity. Cannot exceed 256 characters. *)
    disabled : bool option;
        (** Optional. Whether the managed identity is disabled. If disabled, credentials may no longer be issued for the identity, however existing credentials will still be accepted until they expire. *)
    expire_time : string option;
        (** Output only. Time after which the managed identity will be permanently purged and cannot be recovered. *)
    name : string option;
        (** Identifier. The resource name of the managed identity. *)
    state : Workload_identity_pool_managed_identity_state.t option;
        (** Output only. The state of the managed identity. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?disabled:bool ->
    ?expire_time:string ->
    ?name:string ->
    ?state:Workload_identity_pool_managed_identity_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListWorkloadIdentityPoolManagedIdentities.

@canonical Gcloud_iam_v1.List_workload_identity_pool_managed_identities_response *)
module List_workload_identity_pool_managed_identities_response : sig
  type t = {
    next_page_token : string option;
        (** A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    workload_identity_pool_managed_identities :
      Workload_identity_pool_managed_identity.t list option;
        (** A list of managed identities. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?workload_identity_pool_managed_identities:
      Workload_identity_pool_managed_identity.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request message for UndeleteWorkloadIdentityPoolManagedIdentity.

@canonical Gcloud_iam_v1.Undelete_workload_identity_pool_managed_identity_request *)
module Undelete_workload_identity_pool_managed_identity_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

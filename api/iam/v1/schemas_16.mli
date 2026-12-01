(** Schemas (part 16): see {!Gcloud_iam_v1}. *)

(** The Google Cloud service that owns this namespace.

@canonical Gcloud_iam_v1.Owner_service *)
module Owner_service : sig
  type t = {
    principal_subject : string option;
        [@ocaml.doc
          "Required. The service agent principal subject, e.g. \
           \"serviceAccount:service-1234\\@gcp-sa-gkehub.iam.gserviceaccount.com\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?principal_subject:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The state of the namespace.

@canonical Gcloud_iam_v1.Workload_identity_pool_namespace_state *)
module Workload_identity_pool_namespace_state : sig
  type t =
    | STATE_UNSPECIFIED  (** State unspecified. *)
    | ACTIVE  (** The namespace is active. *)
    | DELETED
        (** The namespace is soft-deleted. Soft-deleted namespaces are permanently deleted after approximately 30 days. You can restore a soft-deleted namespace using UndeleteWorkloadIdentityPoolNamespace. You cannot reuse the ID of a soft-deleted namespace until it is permanently deleted. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a namespace for a workload identity pool. Namespaces are used to segment identities within the pool.

@canonical Gcloud_iam_v1.Workload_identity_pool_namespace *)
module Workload_identity_pool_namespace : sig
  type t = {
    description : string option;
        (** Optional. A description of the namespace. Cannot exceed 256 characters. *)
    disabled : bool option;
        (** Optional. Whether the namespace is disabled. If disabled, credentials may no longer be issued for identities within this namespace, however existing credentials will still be accepted until they expire. *)
    expire_time : string option;
        (** Output only. Time after which the namespace will be permanently purged and cannot be recovered. *)
    name : string option;
        (** Identifier. The resource name of the namespace. *)
    owner_service : Owner_service.t option;
        (** Output only. The Google Cloud service that owns this namespace. *)
    state : Workload_identity_pool_namespace_state.t option;
        (** Output only. The state of the namespace. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?disabled:bool ->
    ?expire_time:string ->
    ?name:string ->
    ?owner_service:Owner_service.t ->
    ?state:Workload_identity_pool_namespace_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListWorkloadIdentityPoolNamespaces.

@canonical Gcloud_iam_v1.List_workload_identity_pool_namespaces_response *)
module List_workload_identity_pool_namespaces_response : sig
  type t = {
    next_page_token : string option;
        (** A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    workload_identity_pool_namespaces :
      Workload_identity_pool_namespace.t list option;
        (** A list of namespaces. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?workload_identity_pool_namespaces:Workload_identity_pool_namespace.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request message for UndeleteWorkloadIdentityPoolNamespace.

@canonical Gcloud_iam_v1.Undelete_workload_identity_pool_namespace_request *)
module Undelete_workload_identity_pool_namespace_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

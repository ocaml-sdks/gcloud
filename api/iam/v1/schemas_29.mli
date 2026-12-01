(** Schemas (part 29): see {!Gcloud_iam_v1}. *)

(**/**)

module Expr = Schemas_2.Expr

(**/**)

(** A PermissionDelta message to record the added_permissions and removed_permissions inside a role.

@canonical Gcloud_iam_v1.Permission_delta *)
module Permission_delta : sig
  type t = {
    added_permissions : string list option;  (** Added permissions. *)
    removed_permissions : string list option;  (** Removed permissions. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?added_permissions:string list ->
    ?removed_permissions:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Audit log information specific to Cloud IAM admin APIs. This message is serialized as an [Any] type in the [ServiceData] message of an [AuditLog] message.

@canonical Gcloud_iam_v1.Admin_audit_data *)
module Admin_audit_data : sig
  type t = {
    permission_delta : Permission_delta.t option;
        (** The permission_delta when when creating or updating a Role. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?permission_delta:Permission_delta.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The action that was performed on a Binding. Required

@canonical Gcloud_iam_v1.Binding_delta_action *)
module Binding_delta_action : sig
  type t =
    | ACTION_UNSPECIFIED  (** Unspecified. *)
    | ADD  (** Addition of a Binding. *)
    | REMOVE  (** Removal of a Binding. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** One delta entry for Binding. Each individual change (only one member in each entry) to a binding will be a separate entry.

@canonical Gcloud_iam_v1.Binding_delta *)
module Binding_delta : sig
  type t = {
    action : Binding_delta_action.t option;
        (** The action that was performed on a Binding. Required *)
    condition : Expr.t option;
        (** The condition that is associated with this binding. *)
    member : string option;
        (** A single identity requesting access for a Google Cloud resource. Follows the same format of Binding.members. Required *)
    role : string option;
        (** Role that is assigned to [members]. For example, [roles/viewer], [roles/editor], or [roles/owner]. Required *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?action:Binding_delta_action.t ->
    ?condition:Expr.t ->
    ?member:string ->
    ?role:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The difference delta between two policies.

@canonical Gcloud_iam_v1.Policy_delta *)
module Policy_delta : sig
  type t = {
    binding_deltas : Binding_delta.t list option;
        (** The delta for Bindings between two policies. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?binding_deltas:Binding_delta.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Audit log information specific to Cloud IAM. This message is serialized as an [Any] type in the [ServiceData] message of an [AuditLog] message.

@canonical Gcloud_iam_v1.Audit_data *)
module Audit_data : sig
  type t = {
    policy_delta : Policy_delta.t option;
        (** Policy delta between the original policy and the newly set policy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?policy_delta:Policy_delta.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents the metadata of the long-running operation.

@canonical Gcloud_iam_v1.Operation_metadata *)
module Operation_metadata : sig
  type t = {
    api_version : string option;
        (** Output only. API version used to start the operation. *)
    cancel_requested : bool option;
        (** Output only. Identifies whether the user has requested cancellation of the operation. Operations that have been cancelled successfully have google.longrunning.Operation.error value with a google.rpc.Status.code of [1], corresponding to [Code.CANCELLED]. *)
    create_time : string option;
        (** Output only. The time the operation was created. *)
    end_time : string option;
        (** Output only. The time the operation finished running. *)
    status_detail : string option;
        (** Output only. Human-readable status of the operation, if any. *)
    target : string option;
        (** Output only. Server-defined resource path for the target of the operation. *)
    verb : string option;
        (** Output only. Name of the verb executed by the operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?api_version:string ->
    ?cancel_requested:bool ->
    ?create_time:string ->
    ?end_time:string ->
    ?status_detail:string ->
    ?target:string ->
    ?verb:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Excluisive action returned by the CLH.

@canonical Gcloud_iam_v1.Reconciliation_operation_metadata_exclusive_action *)
module Reconciliation_operation_metadata_exclusive_action : sig
  type t =
    | UNKNOWN_REPAIR_ACTION  (** Unknown repair action. *)
    | DELETE
        (** The resource has to be deleted. When using this bit, the CLH should fail the operation. DEPRECATED. Instead use DELETE_RESOURCE OperationSignal in SideChannel.

{b Deprecated.} *)
    | RETRY
        (** This resource could not be repaired but the repair should be tried again at a later time. This can happen if there is a dependency that needs to be resolved first- e.g. if a parent resource must be repaired before a child resource. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Operation metadata returned by the CLH during resource state reconciliation.

@canonical Gcloud_iam_v1.Reconciliation_operation_metadata *)
module Reconciliation_operation_metadata : sig
  type t = {
    delete_resource : bool option;
        (** DEPRECATED. Use exclusive_action instead.

{b Deprecated.} *)
    exclusive_action :
      Reconciliation_operation_metadata_exclusive_action.t option;
        (** Excluisive action returned by the CLH. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?delete_resource:bool ->
    ?exclusive_action:Reconciliation_operation_metadata_exclusive_action.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Metadata for long-running WorkloadIdentityPool operations.

@canonical Gcloud_iam_v1.Workload_identity_pool_operation_metadata *)
module Workload_identity_pool_operation_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Schemas (part 5): see {!Gcloud_iam_v1}. *)

(** Encapsulates settings provided to GetIamPolicy.

@canonical Gcloud_iam_v1.Get_policy_options *)
module Get_policy_options : sig
  type t = {
    requested_policy_version : int option;
        (** Optional. The maximum policy version that will be used to format the policy. Valid values are 0, 1, and 3. Requests specifying an invalid value will be rejected. Requests for policies with any conditional role bindings must specify version 3. Policies with no conditional role bindings may specify any valid value or leave the field unset. The policy in the response might use the policy version that you specified, or it might use a lower policy version. For example, if you specify version 3, but the policy has no conditional role bindings, the response uses version 1. To learn which resources support conditions in their IAM policies, see the {{:https://cloud.google.com/iam/help/conditions/resource-policies} IAM documentation}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?requested_policy_version:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request message for [GetIamPolicy] method.

@canonical Gcloud_iam_v1.Get_iam_policy_request *)
module Get_iam_policy_request : sig
  type t = {
    options : Get_policy_options.t option;
        (** OPTIONAL: A [GetPolicyOptions] object for specifying options to [GetIamPolicy]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?options:Get_policy_options.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 9): see {!Gcloud_compute_v1}. *)

(**/**)

module Binding = Schemas_109.Binding
module Firewall_policy_association = Schemas_11.Firewall_policy_association
module Policy = Schemas_109.Policy

(**/**)

(** @canonical Gcloud_compute_v1.Firewall_policies_list_associations_response *)
module Firewall_policies_list_associations_response : sig
  type t = {
    associations : Firewall_policy_association.t list option;
        (** A list of associations. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of firewallPolicy associations. Alwayscompute#FirewallPoliciesListAssociations for lists of firewallPolicy associations. Default: [compute#firewallPoliciesListAssociationsResponse]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?associations:Firewall_policy_association.t list ->
    ?kind:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Global_organization_set_policy_request *)
module Global_organization_set_policy_request : sig
  type t = {
    bindings : Binding.t list option;
        (** Flatten Policy to create a backward compatible wire-format. Deprecated. Use 'policy' to specify bindings. *)
    etag : string option;
        (** Flatten Policy to create a backward compatible wire-format. Deprecated. Use 'policy' to specify the etag. *)
    policy : Policy.t option;
        (** REQUIRED: The complete policy to be applied to the 'resource'. The size of the policy is limited to a few 10s of KB. An empty policy is in general a valid policy but certain services (like Projects) might reject them. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bindings:Binding.t list -> ?etag:string -> ?policy:Policy.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

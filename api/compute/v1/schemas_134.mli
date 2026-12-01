(** Schemas (part 134): see {!Gcloud_compute_v1}. *)

(**/**)

module Security_policy_association = Schemas_136.Security_policy_association

(**/**)

(** @canonical Gcloud_compute_v1.Organization_security_policies_list_associations_response *)
module Organization_security_policies_list_associations_response : sig
  type t = {
    associations : Security_policy_association.t list option;
        (** A list of associations. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of securityPolicy associations. Alwayscompute#organizationSecurityPoliciesListAssociations for lists of securityPolicy associations. Default: [compute#organizationSecurityPoliciesListAssociationsResponse]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?associations:Security_policy_association.t list ->
    ?kind:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

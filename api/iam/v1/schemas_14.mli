(** Schemas (part 14): see {!Gcloud_iam_v1}. *)

(** Defines which workloads can receive an identity within a pool. When an AttestationRule is defined under a managed identity, matching workloads may receive that identity.

@canonical Gcloud_iam_v1.Attestation_rule *)
module Attestation_rule : sig
  type t = {
    google_cloud_resource : string option;
        (** Optional. A single workload operating on Google Cloud. For example: [//compute.googleapis.com/projects/123/uid/zones/us-central1-a/instances/12345]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?google_cloud_resource:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request message for AddAttestationRule.

@canonical Gcloud_iam_v1.Add_attestation_rule_request *)
module Add_attestation_rule_request : sig
  type t = {
    attestation_rule : Attestation_rule.t option;
        (** Required. The attestation rule to be added. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?attestation_rule:Attestation_rule.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListAttestationRules.

@canonical Gcloud_iam_v1.List_attestation_rules_response *)
module List_attestation_rules_response : sig
  type t = {
    attestation_rules : Attestation_rule.t list option;
        (** A list of AttestationRules. *)
    next_page_token : string option;
        (** Optional. A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attestation_rules:Attestation_rule.t list ->
    ?next_page_token:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request message for RemoveAttestationRule.

@canonical Gcloud_iam_v1.Remove_attestation_rule_request *)
module Remove_attestation_rule_request : sig
  type t = {
    attestation_rule : Attestation_rule.t option;
        (** Required. The attestation rule to be removed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?attestation_rule:Attestation_rule.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request message for SetAttestationRules.

@canonical Gcloud_iam_v1.Set_attestation_rules_request *)
module Set_attestation_rules_request : sig
  type t = {
    attestation_rules : Attestation_rule.t list option;
        (** Required. The attestation rules to be set. At most 50 attestation rules can be set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?attestation_rules:Attestation_rule.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

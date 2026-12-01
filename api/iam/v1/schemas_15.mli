(** Schemas (part 15): see {!Gcloud_iam_v1}. *)

(** Intermediate CA certificates used for building the trust chain to trust anchor

@canonical Gcloud_iam_v1.Intermediate_ca *)
module Intermediate_ca : sig
  type t = {
    pem_certificate : string option;
        (** PEM certificate of the PKI used for validation. Must only contain one ca certificate. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?pem_certificate:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a root of trust.

@canonical Gcloud_iam_v1.Trust_anchor *)
module Trust_anchor : sig
  type t = {
    pem_certificate : string option;
        (** PEM certificate of the PKI used for validation. Must only contain one ca certificate (either root or intermediate cert). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?pem_certificate:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Trust store that contains trust anchors and optional intermediate CAs used in PKI to build a trust chain(trust hierarchy) and verify a client's identity.

@canonical Gcloud_iam_v1.Trust_store *)
module Trust_store : sig
  type t = {
    intermediate_cas : Intermediate_ca.t list option;
        (** Optional. Set of intermediate CA certificates used for building the trust chain to the trust anchor. Important: Intermediate CAs are only supported for X.509 federation. *)
    trust_anchors : Trust_anchor.t list option;
        (** Required. List of trust anchors to be used while performing validation against a given TrustStore. The incoming end entity's certificate must be in the trust chain of one of the trust anchors here. *)
    trust_default_shared_ca : bool option;
        (** Optional. Determines whether the trust bundle includes the private CA managed identity regional root public certificates. Important: [trust_default_shared_ca] is only supported for managed identity trust domain resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?intermediate_cas:Intermediate_ca.t list ->
    ?trust_anchors:Trust_anchor.t list ->
    ?trust_default_shared_ca:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

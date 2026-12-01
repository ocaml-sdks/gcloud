(** Schemas (part 107): see {!Gcloud_compute_v1}. *)

(** @canonical Gcloud_compute_v1.Security_policy_reference *)
module Security_policy_reference : sig
  type t = { security_policy : string option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?security_policy:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

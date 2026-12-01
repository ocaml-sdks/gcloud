(** Schemas (part 34): see {!Gcloud_compute_v1}. *)

(** @canonical Gcloud_compute_v1.Ssl_policy_reference *)
module Ssl_policy_reference : sig
  type t = { ssl_policy : string option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ssl_policy:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

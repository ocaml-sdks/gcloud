(** Schemas (part 38): see {!Gcloud_compute_v1}. *)

(** @canonical Gcloud_compute_v1.Target_reference *)
module Target_reference : sig
  type t = { target : string option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?target:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

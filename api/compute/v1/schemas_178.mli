(** Schemas (part 178): see {!Gcloud_compute_v1}. *)

(** @canonical Gcloud_compute_v1.Url_map_reference *)
module Url_map_reference : sig
  type t = { url_map : string option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?url_map:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

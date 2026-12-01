(** Schemas (part 22): see {!Gcloud_compute_v1}. *)

(** Type of the [pscServiceAttachmentId] member of {!Gcloud_compute_v1.Service_attachment.t}.

@canonical Gcloud_compute_v1.Uint128 *)
module Uint128 : sig
  type t = { high : int64 option; low : int64 option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?high:int64 -> ?low:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

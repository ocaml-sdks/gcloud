(** Schemas (part 70): see {!Gcloud_compute_v1}. *)

(**/**)

module Image = Schemas_71.Image

(**/**)

(** @canonical Gcloud_compute_v1.Image_family_view *)
module Image_family_view : sig
  type t = {
    image : Image.t option;
        (** The latest image that is part of the specified image family in the requested location, and that is not deprecated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?image:Image.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

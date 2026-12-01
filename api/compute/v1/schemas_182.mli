(** Schemas (part 182): see {!Gcloud_compute_v1}. *)

(**/**)

module Url_map = Schemas_183.Url_map

(**/**)

(** @canonical Gcloud_compute_v1.Region_url_maps_validate_request *)
module Region_url_maps_validate_request : sig
  type t = {
    resource : Url_map.t option;  (** Content of the UrlMap to be validated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource:Url_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

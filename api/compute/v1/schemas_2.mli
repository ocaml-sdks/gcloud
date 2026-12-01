(** Schemas (part 2): see {!Gcloud_compute_v1}. *)

(** Standardized resource metadata common to all compute resources.

@canonical Gcloud_compute_v1.Resource_metadata *)
module Resource_metadata : sig
  type t = {
    api_version : string option;
        [@ocaml.doc
          "The version of the API interface that this resource was retrieved \
           through. For example, [\"2025-01-01\"] or [\"2025-01-01-preview\"]."]
    resource_type : string option;
        [@ocaml.doc
          "The canonical resource type name in the format of a resource type \
           as defined by {{:https://google.aip.dev/123} AIP-123}. For example, \
           [\"compute.googleapis.com/Instance\"]."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?api_version:string -> ?resource_type:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

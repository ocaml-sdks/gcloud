(** Schemas (part 140): see {!Gcloud_compute_v1}. *)

(**/**)

module Project = Schemas_141.Project

(**/**)

(** Represents a ProjectView resource.

A ProjectView resource contains read-only project data which is available globally.

@canonical Gcloud_compute_v1.Project_view *)
module Project_view : sig
  type t = {
    project : Project.t option;
        (** The project data. The returned Project data does not contain regional or zonal quota usage data. Global quota limits are present. For accurate, real-time quota usage numbers, query the global {{:https://cloud.google.com/compute/docs/reference/rest/v1/projects/get} projects.get} endpoint. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?project:Project.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

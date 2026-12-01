(** Schemas (part 86): see {!Gcloud_compute_v1}. *)

(** Type of the [instances] member of {!Gcloud_compute_v1.Instance_groups_add_instances_request.t}.

@canonical Gcloud_compute_v1.Instance_reference *)
module Instance_reference : sig
  type t = {
    instance : string option;
        (** The URL for a specific instance. \@required compute.instancegroups.addInstances/removeInstances *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instance:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

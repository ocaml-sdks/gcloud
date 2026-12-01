(** Schemas (part 19): see {!Gcloud_run_v2}. *)

(** Settings for Cloud Service Mesh. For more information see https://cloud.google.com/service-mesh/docs/overview.

@canonical Gcloud_run_v2.Service_mesh *)
module Service_mesh : sig
  type t = {
    mesh : string option;
        (** The Mesh resource name. Format: [projects/{project}/locations/global/meshes/{mesh}], where [{project}] can be project id or number. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?mesh:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

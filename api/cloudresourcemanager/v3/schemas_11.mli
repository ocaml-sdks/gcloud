(** Schemas (part 11): see {!Gcloud_cloudresourcemanager_v3}. *)

(** Response message for FetchResourceSemantics.

@canonical Gcloud_cloudresourcemanager_v3.Fetch_resource_semantics_response *)
module Fetch_resource_semantics_response : sig
  type t = {
    full_resource_name : string option;
        [@ocaml.doc
          "The full resource name for which semantics are returned. Examples: \
           \"//compute.googleapis.com/projects/123/zones/us-central1-a/instances/my-instance\" \
           \"//storage.googleapis.com/projects/_/buckets/my_bucket\""]
    semantics : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Map of resource semantics (e.g., [\"ENVIRONMENT\": \"PRODUCTION\"])."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?full_resource_name:string ->
    ?semantics:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

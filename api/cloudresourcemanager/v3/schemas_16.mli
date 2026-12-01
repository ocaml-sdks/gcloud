(** Schemas (part 16): see {!Gcloud_cloudresourcemanager_v3}. *)

(** Represents a collection of effective tag bindings for a GCP resource.

@canonical Gcloud_cloudresourcemanager_v3.Effective_tag_binding_collection *)
module Effective_tag_binding_collection : sig
  type t = {
    effective_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Tag keys/values effectively bound to this resource, specified in \
           namespaced format. For example: \"123/environment\": \"production\""]
    full_resource_name : string option;
        (** The full resource name of the resource the TagBindings are bound to. E.g. [//cloudresourcemanager.googleapis.com/projects/123] *)
    name : string option;
        [@ocaml.doc
          "Identifier. The name of the EffectiveTagBindingCollection, \
           following the convention: \
           [locations/{location}/effectiveTagBindingCollections/{encoded-full-resource-name}] \
           where the encoded-full-resource-name is the UTF-8 encoded name of \
           the GCP resource the TagBindings are bound to. E.g. \
           \"locations/global/effectiveTagBindingCollections/%2f%2fcloudresourcemanager.googleapis.com%2fprojects%2f123\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?effective_tags:string Gcloud_runtime.String_map.t ->
    ?full_resource_name:string ->
    ?name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

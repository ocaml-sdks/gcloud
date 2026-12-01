(** Schemas (part 17): see {!Gcloud_cloudresourcemanager_v3}. *)

(** Represents a collection of tags directly bound to a GCP resource.

@canonical Gcloud_cloudresourcemanager_v3.Tag_binding_collection *)
module Tag_binding_collection : sig
  type t = {
    etag : string option;
        (** Optional. A checksum based on the current bindings which can be passed to prevent race conditions. This field is always set in server responses. *)
    full_resource_name : string option;
        (** The full resource name of the resource the TagBindings are bound to. E.g. [//cloudresourcemanager.googleapis.com/projects/123] *)
    name : string option;
        [@ocaml.doc
          "Identifier. The name of the TagBindingCollection, following the \
           convention: \
           [locations/{location}/tagBindingCollections/{encoded-full-resource-name}] \
           where the encoded-full-resource-name is the UTF-8 encoded name of \
           the GCP resource the TagBindings are bound to. \
           \"locations/global/tagBindingCollections/%2f%2fcloudresourcemanager.googleapis.com%2fprojects%2f123\""]
    tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Tag keys/values directly bound to this resource, specified in \
           namespaced format. For example: \"123/environment\": \"production\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?full_resource_name:string ->
    ?name:string ->
    ?tags:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

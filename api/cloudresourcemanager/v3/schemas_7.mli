(** Schemas (part 7): see {!Gcloud_cloudresourcemanager_v3}. *)

(** A TagBinding represents a connection between a TagValue and a cloud resource. When a TagBinding is created, the TagValue is applied to all the descendants of the Google Cloud resource.

@canonical Gcloud_cloudresourcemanager_v3.Tag_binding *)
module Tag_binding : sig
  type t = {
    name : string option;
        (** Output only. The name of the TagBinding. This is a String of the form: [tagBindings/{full-resource-name}/{tag-value-name}] (e.g. [tagBindings/%2F%2Fcloudresourcemanager.googleapis.com%2Fprojects%2F123/tagValues/456]) or [tagBindings/{full-resource-name}/{tag-key-name}] (e.g. [tagBindings/%2F%2Fcloudresourcemanager.googleapis.com%2Fprojects%2F123/tagKeys/123]). *)
    parent : string option;
        (** The full resource name of the resource the TagValue is bound to. E.g. [//cloudresourcemanager.googleapis.com/projects/123] *)
    tag_value : string option;
        (** The TagValue of the TagBinding. Must be of the form [tagValues/456]. *)
    tag_value_namespaced_name : string option;
        (** Optional. The namespaced name for the TagValue of the TagBinding. Must be in the format [{parent_id}/{tag_key_short_name}/{short_name}]. For methods that support TagValue namespaced name, only one of tag_value_namespaced_name or tag_value may be filled. Requests with both fields will be rejected. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string ->
    ?parent:string ->
    ?tag_value:string ->
    ?tag_value_namespaced_name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The ListTagBindings response.

@canonical Gcloud_cloudresourcemanager_v3.List_tag_bindings_response *)
module List_tag_bindings_response : sig
  type t = {
    next_page_token : string option;
        (** Pagination token. If the result set is too large to fit in a single response, this token is returned. It encodes the position of the current result cursor. Feeding this value into a new list request with the [page_token] parameter gives the next page of the results. When [next_page_token] is not filled in, there is no next page and the list returned is the last page in the result set. Pagination tokens have a limited lifetime. *)
    tag_bindings : Tag_binding.t list option;
        (** A possibly paginated list of TagBindings for the specified resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string -> ?tag_bindings:Tag_binding.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

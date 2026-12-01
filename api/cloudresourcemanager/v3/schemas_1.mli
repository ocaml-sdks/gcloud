(** Schemas (part 1): see {!Gcloud_cloudresourcemanager_v3}. *)

(** An EffectiveTag represents a tag that applies to a resource during policy evaluation. Tags can be either directly bound to a resource or inherited from its ancestor. EffectiveTag contains the name and namespaced_name of the tag value and tag key, with additional fields of [inherited] to indicate the inheritance status of the effective tag.

@canonical Gcloud_cloudresourcemanager_v3.Effective_tag *)
module Effective_tag : sig
  type t = {
    inherited : bool option;
        (** Indicates the inheritance status of a tag value attached to the given resource. If the tag value is inherited from one of the resource's ancestors, inherited will be true. If false, then the tag value is directly attached to the resource, inherited will be false. *)
    namespaced_tag_key : string option;
        (** The namespaced name of the TagKey. Can be in the form [{organization_id}/{tag_key_short_name}] or [{project_id}/{tag_key_short_name}] or [{project_number}/{tag_key_short_name}]. *)
    namespaced_tag_value : string option;
        (** The namespaced name of the TagValue. Can be in the form [{organization_id}/{tag_key_short_name}/{tag_value_short_name}] or [{project_id}/{tag_key_short_name}/{tag_value_short_name}] or [{project_number}/{tag_key_short_name}/{tag_value_short_name}]. *)
    tag_key : string option;
        (** The name of the TagKey, in the format [tagKeys/{id}], such as [tagKeys/123]. *)
    tag_key_parent_name : string option;
        (** The parent name of the tag key. Must be in the format [organizations/{organization_id}] or [projects/{project_number}] *)
    tag_value : string option;
        (** Resource name for TagValue in the format [tagValues/456]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?inherited:bool ->
    ?namespaced_tag_key:string ->
    ?namespaced_tag_value:string ->
    ?tag_key:string ->
    ?tag_key_parent_name:string ->
    ?tag_value:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response of ListEffectiveTags.

@canonical Gcloud_cloudresourcemanager_v3.List_effective_tags_response *)
module List_effective_tags_response : sig
  type t = {
    effective_tags : Effective_tag.t list option;
        (** A possibly paginated list of effective tags for the specified resource. *)
    next_page_token : string option;
        (** Pagination token. If the result set is too large to fit in a single response, this token is returned. It encodes the position of the current result cursor. Feeding this value into a new list request with the [page_token] parameter gives the next page of the results. When [next_page_token] is not filled in, there is no next page and the list returned is the last page in the result set. Pagination tokens have a limited lifetime. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?effective_tags:Effective_tag.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

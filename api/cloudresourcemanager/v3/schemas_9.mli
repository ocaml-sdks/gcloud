(** Schemas (part 9): see {!Gcloud_cloudresourcemanager_v3}. *)

(** A TagValue is a child of a particular TagKey. This is used to group cloud resources for the purpose of controlling them using policies.

@canonical Gcloud_cloudresourcemanager_v3.Tag_value *)
module Tag_value : sig
  type t = {
    create_time : string option;  (** Output only. Creation time. *)
    description : string option;
        (** Optional. User-assigned description of the TagValue. Must not exceed 256 characters. Read-write. *)
    etag : string option;
        (** Optional. Entity tag which users can pass to prevent race conditions. This field is always set in server responses. See UpdateTagValueRequest for details. *)
    name : string option;
        (** Immutable. Resource name for TagValue in the format [tagValues/456]. *)
    namespaced_name : string option;
        (** Output only. The namespaced name of the TagValue. Can be in the form [{organization_id}/{tag_key_short_name}/{tag_value_short_name}] or [{project_id}/{tag_key_short_name}/{tag_value_short_name}] or [{project_number}/{tag_key_short_name}/{tag_value_short_name}]. *)
    parent : string option;
        (** Immutable. The resource name of the new TagValue's parent TagKey. Must be of the form [tagKeys/{tag_key_id}]. *)
    short_name : string option;
        (** Required. Immutable. User-assigned short name for TagValue. The short name should be unique for TagValues within the same parent TagKey. The short name must be 256 characters or less, beginning and ending with an alphanumeric character (\[a-z0-9A-Z\]) with dashes (-), underscores (_), dots (.), and alphanumerics between. *)
    update_time : string option;  (** Output only. Update time. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_time:string ->
    ?description:string ->
    ?etag:string ->
    ?name:string ->
    ?namespaced_name:string ->
    ?parent:string ->
    ?short_name:string ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The ListTagValues response.

@canonical Gcloud_cloudresourcemanager_v3.List_tag_values_response *)
module List_tag_values_response : sig
  type t = {
    next_page_token : string option;
        (** A pagination token returned from a previous call to [ListTagValues] that indicates from where listing should continue. *)
    tag_values : Tag_value.t list option;
        (** A possibly paginated list of TagValues that are direct descendants of the specified parent TagKey. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string -> ?tag_values:Tag_value.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

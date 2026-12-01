(** Schemas (part 8): see {!Gcloud_cloudresourcemanager_v3}. *)

(** Optional. A purpose denotes that this Tag is intended for use in policies of a specific policy engine, and will involve that policy engine in management operations involving this Tag. A purpose does not grant a policy engine exclusive rights to the Tag, and it may be referenced by other policy engines. A purpose cannot be changed once set.

@canonical Gcloud_cloudresourcemanager_v3.Tag_key_purpose *)
module Tag_key_purpose : sig
  type t =
    | PURPOSE_UNSPECIFIED  (** Unspecified purpose. *)
    | GCE_FIREWALL
        (** Purpose for Compute Engine firewalls. A corresponding [purpose_data] should be set for the network the tag is intended for. The key should be [network] and the value should be in ## either of these two formats: [https://www.googleapis.com/compute/{compute_version}/projects/{project_id}/global/networks/{network_id}] - [{project_id}/{network_name}] ## Examples: [https://www.googleapis.com/compute/staging_v1/projects/fail-closed-load-testing/global/networks/6992953698831725600] - [fail-closed-load-testing/load-testing-network] *)
    | DATA_GOVERNANCE
        (** Purpose for data governance. Tag Values created under a key with this purpose may have Tag Value children. No [purpose_data] should be set. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A TagKey, used to group a set of TagValues.

@canonical Gcloud_cloudresourcemanager_v3.Tag_key *)
module Tag_key : sig
  type t = {
    allowed_values_regex : string option;
        (** Optional. Regular expression constraint for freeform tag values. If present, it implicitly allows freeform values (constrained by the regex). *)
    create_time : string option;  (** Output only. Creation time. *)
    description : string option;
        (** Optional. User-assigned description of the TagKey. Must not exceed 256 characters. Read-write. *)
    etag : string option;
        (** Optional. Entity tag which users can pass to prevent race conditions. This field is always set in server responses. See UpdateTagKeyRequest for details. *)
    name : string option;
        (** Immutable. The resource name for a TagKey. Must be in the format [tagKeys/{tag_key_id}], where [tag_key_id] is the generated numeric id for the TagKey. *)
    namespaced_name : string option;
        (** Output only. Immutable. Namespaced name of the TagKey. *)
    parent : string option;
        (** Immutable. The resource name of the TagKey's parent. A TagKey can be parented by an Organization or a Project. For a TagKey parented by an Organization, its parent must be in the form [organizations/{org_id}]. For a TagKey parented by a Project, its parent can be in the form [projects/{project_id}] or [projects/{project_number}]. *)
    purpose : Tag_key_purpose.t option;
        (** Optional. A purpose denotes that this Tag is intended for use in policies of a specific policy engine, and will involve that policy engine in management operations involving this Tag. A purpose does not grant a policy engine exclusive rights to the Tag, and it may be referenced by other policy engines. A purpose cannot be changed once set. *)
    purpose_data : string Gcloud_runtime.String_map.t option;
        (** Optional. Purpose data corresponds to the policy system that the tag is intended for. See documentation for [Purpose] for formatting of this field. Purpose data cannot be changed once set. *)
    short_name : string option;
        (** Required. Immutable. The user friendly name for a TagKey. The short name should be unique for TagKeys within the same tag namespace. The short name must be 1-256 characters, beginning and ending with an alphanumeric character (\[a-z0-9A-Z\]) with dashes (-), underscores (_), dots (.), and alphanumerics between. *)
    update_time : string option;  (** Output only. Update time. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allowed_values_regex:string ->
    ?create_time:string ->
    ?description:string ->
    ?etag:string ->
    ?name:string ->
    ?namespaced_name:string ->
    ?parent:string ->
    ?purpose:Tag_key_purpose.t ->
    ?purpose_data:string Gcloud_runtime.String_map.t ->
    ?short_name:string ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The ListTagKeys response message.

@canonical Gcloud_cloudresourcemanager_v3.List_tag_keys_response *)
module List_tag_keys_response : sig
  type t = {
    next_page_token : string option;
        (** A pagination token returned from a previous call to [ListTagKeys] that indicates from where listing should continue. *)
    tag_keys : Tag_key.t list option;
        (** List of TagKeys that live under the specified parent in the request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?tag_keys:Tag_key.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

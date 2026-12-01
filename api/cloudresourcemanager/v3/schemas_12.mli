(** Schemas (part 12): see {!Gcloud_cloudresourcemanager_v3}. *)

(** Matches projects based on a specific tag key and a specific tag value.

@canonical Gcloud_cloudresourcemanager_v3.Tag_filter *)
module Tag_filter : sig
  type t = {
    tag_key : string option;
        (** Required. Immutable. The namespaced name of the tag key. Format: [{parent_id}/{tag_key_short_name}] Example: [123456789012/env] (where 123456789012 is the organization ID). *)
    tag_value : string option;
        (** Required. The allowed value for the tag key. A project matches this tag filter if its effective tag value for the given [tag_key] matches this value. Format: short name of the tag value. Example: [production] or [staging]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?tag_key:string -> ?tag_value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Filter to define the criteria for including projects in the Boundary.

@canonical Gcloud_cloudresourcemanager_v3.Resource_filter *)
module Resource_filter : sig
  type t = {
    tag_filter : Tag_filter.t option;
        (** A tag based filter. A project must match it to be included. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?tag_filter:Tag_filter.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The lifecycle state of the Boundary.

@canonical Gcloud_cloudresourcemanager_v3.Boundary_state *)
module Boundary_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Unspecified state. *)
    | CREATING  (** Boundary is being created. *)
    | ACTIVE
        (** Boundary is operational, and the management project is fully active. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A Boundary is a collection of projects defined by a filtering criteria on an organization or a folder.

@canonical Gcloud_cloudresourcemanager_v3.Boundary *)
module Boundary : sig
  type t = {
    create_time : string option;
        (** Output only. The creation time of the Boundary. *)
    display_name : string option;
        (** Optional. Human-readable display name of the Boundary. When present it must be between 4 to 30 characters. Allowed characters are: lowercase and uppercase letters, numbers, hyphen, single-quote, double-quote, space, and exclamation point. Example: [My Production Boundary] *)
    etag : string option;
        (** This checksum is computed by the server based on the value of other fields, and may be sent on update and delete requests to ensure the client has an up-to-date value before proceeding. *)
    management_project : string option;
        (** Output only. The Management Project of the CapabilityConfig this Boundary is associated with. Will be empty if the Boundary is not associated with any CapabilityConfig. Format: [projects/{project_number}] Example: [projects/123456789012] *)
    name : string option;
        (** Identifier. The unique resource name of the Boundary. Format: - [organizations/{organization_id}/boundaries/{boundary_id}] - [folders/{folder_id}/boundaries/{boundary_id}] Example: [folders/123456789/boundaries/my-boundary] *)
    resource_filter : Resource_filter.t option;
        (** Optional. The filter defining the criteria for descendant projects to be included in the Boundary. Descendant projects are dynamically included in the Boundary based on this filter. *)
    state : Boundary_state.t option;
        (** Output only. The lifecycle state of the Boundary. *)
    update_time : string option;
        (** Output only. The most recent time this Boundary was modified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_time:string ->
    ?display_name:string ->
    ?etag:string ->
    ?management_project:string ->
    ?name:string ->
    ?resource_filter:Resource_filter.t ->
    ?state:Boundary_state.t ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A page of the response received from the ListBoundaries method. A paginated response where more pages are available has [next_page_token] set. This token can be used in a subsequent request to retrieve the next page. NOTE: A response may contain fewer elements than the request [page_size] and still have a [next_page_token].

@canonical Gcloud_cloudresourcemanager_v3.List_boundaries_response *)
module List_boundaries_response : sig
  type t = {
    boundaries : Boundary.t list option;
        (** The list of Boundaries under the parent. This list can be paginated. *)
    next_page_token : string option;
        (** Pagination token. If the result set is too large to fit in a single response, this token is returned. It encodes the position of the current result cursor. Feeding this value into a new list request with the [page_token] parameter gives the next page of the results. When [next_page_token] is not filled in, there is no next page and the list returned is the last page in the result set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?boundaries:Boundary.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

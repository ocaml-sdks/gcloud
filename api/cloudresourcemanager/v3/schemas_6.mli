(** Schemas (part 6): see {!Gcloud_cloudresourcemanager_v3}. *)

(** Output only. The type of Management Project. This field is only populated if [is_management_project] is [true].

@canonical Gcloud_cloudresourcemanager_v3.Project_management_type *)
module Project_management_type : sig
  type t =
    | MANAGEMENT_TYPE_UNSPECIFIED  (** Unspecified type. *)
    | SELF_MANAGED
        (** The Management Project is a self-managed project that constitutes its own boundary. *)
    | HUB
        (** The Management Project is a hub project that manages resources across a boundary. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. The project lifecycle state.

@canonical Gcloud_cloudresourcemanager_v3.Project_state *)
module Project_state : sig
  type t =
    | STATE_UNSPECIFIED
        (** Unspecified state. This is only used/useful for distinguishing unset values. *)
    | ACTIVE  (** The normal and active state. *)
    | DELETE_REQUESTED
        (** The project has been marked for deletion by the user (by invoking DeleteProject) or by the system (Google Cloud Platform). This can generally be reversed by invoking UndeleteProject. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A project is a high-level Google Cloud entity. It is a container for ACLs, APIs, App Engine Apps, VMs, and other Google Cloud Platform resources.

@canonical Gcloud_cloudresourcemanager_v3.Project *)
module Project : sig
  type t = {
    configured_capabilities : string list option;
        (** Output only. If this project is a Management Project, list of capabilities configured on the parent folder. Note, presence of any capability implies that this is a Management Project. Example: [folders/123/capabilities/app-management]. OUTPUT ONLY. *)
    create_time : string option;  (** Output only. Creation time. *)
    delete_time : string option;
        (** Output only. The time at which this resource was requested for deletion. *)
    display_name : string option;
        (** Optional. A user-assigned display name of the project. When present it must be between 4 to 30 characters. Allowed characters are: lowercase and uppercase letters, numbers, hyphen, single-quote, double-quote, space, and exclamation point. Example: [My Project] *)
    etag : string option;
        (** Output only. A checksum computed by the server based on the current value of the Project resource. This may be sent on update and delete requests to ensure the client has an up-to-date value before proceeding. *)
    is_management_project : bool option;
        (** Output only. If [true], this project is a Management Project. A Management Project manages dedicated project groups for specific purposes (e.g., agent management or app management). *)
    labels : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. The labels associated with this project. Label keys must \
           be between 1 and 63 characters long and must conform to the \
           following regular expression: \\[a-z\\](\\[-a-z0-9\\]{e \
           \\[a-z0-9\\])?. Label values must be between 0 and 63 characters \
           long and must conform to the regular expression \
           (\\[a-z\\](\\[-a-z0-9\\]}\\[a-z0-9\\])?)?. No more than 64 labels \
           can be associated with a given resource. Clients should store \
           labels in a representation such as JSON that does not depend on \
           specific characters being disallowed. Example: \
           [\"myBusinessDimension\" : \"businessValue\"]"]
    management_type : Project_management_type.t option;
        (** Output only. The type of Management Project. This field is only populated if [is_management_project] is [true]. *)
    name : string option;
        [@ocaml.doc
          "Output only. The unique resource name of the project. It is an \
           int64 generated number prefixed by \"projects/\". Example: \
           [projects/415104041262]"]
    parent : string option;
        (** Optional. A reference to a parent Resource. eg., [organizations/123] or [folders/876]. *)
    project_id : string option;
        (** Immutable. The unique, user-assigned id of the project. It must be 6 to 30 lowercase ASCII letters, digits, or hyphens. It must start with a letter. Trailing hyphens are prohibited. Example: [tokyo-rain-123] *)
    state : Project_state.t option;
        (** Output only. The project lifecycle state. *)
    tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. Input only. Immutable. Tag keys/values directly bound to \
           this project. Each item in the map must be expressed as \" : \". \
           For example: \"123/environment\" : \"production\", \
           \"123/costCenter\" : \"marketing\" Note: Currently this field is in \
           Preview."]
    update_time : string option;
        (** Output only. The most recent time this resource was modified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?configured_capabilities:string list ->
    ?create_time:string ->
    ?delete_time:string ->
    ?display_name:string ->
    ?etag:string ->
    ?is_management_project:bool ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?management_type:Project_management_type.t ->
    ?name:string ->
    ?parent:string ->
    ?project_id:string ->
    ?state:Project_state.t ->
    ?tags:string Gcloud_runtime.String_map.t ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A page of the response received from the ListProjects method. A paginated response where more pages are available has [next_page_token] set. This token can be used in a subsequent request to retrieve the next request page. NOTE: A response may contain fewer elements than the request [page_size] and still have a [next_page_token].

@canonical Gcloud_cloudresourcemanager_v3.List_projects_response *)
module List_projects_response : sig
  type t = {
    next_page_token : string option;
        (** Pagination token. If the result set is too large to fit in a single response, this token is returned. It encodes the position of the current result cursor. Feeding this value into a new list request with the [page_token] parameter gives the next page of the results. When [next_page_token] is not filled in, there is no next page and the list returned is the last page in the result set. Pagination tokens have a limited lifetime. *)
    projects : Project.t list option;
        (** The list of Projects under the parent. This list can be paginated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?projects:Project.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The request sent to MoveProject method.

@canonical Gcloud_cloudresourcemanager_v3.Move_project_request *)
module Move_project_request : sig
  type t = {
    destination_parent : string option;
        (** Required. The new parent to move the Project under. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?destination_parent:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A page of the response received from the SearchProjects method. A paginated response where more pages are available has [next_page_token] set. This token can be used in a subsequent request to retrieve the next request page.

@canonical Gcloud_cloudresourcemanager_v3.Search_projects_response *)
module Search_projects_response : sig
  type t = {
    next_page_token : string option;
        (** Pagination token. If the result set is too large to fit in a single response, this token is returned. It encodes the position of the current result cursor. Feeding this value into a new list request with the [page_token] parameter gives the next page of the results. When [next_page_token] is not filled in, there is no next page and the list returned is the last page in the result set. Pagination tokens have a limited lifetime. *)
    projects : Project.t list option;
        (** The list of Projects that matched the list filter query. This list can be paginated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?projects:Project.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The request sent to the UndeleteProject method.

@canonical Gcloud_cloudresourcemanager_v3.Undelete_project_request *)
module Undelete_project_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

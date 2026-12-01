(** Schemas (part 2): see {!Gcloud_cloudresourcemanager_v3}. *)

(** Output only. The lifecycle state of the folder. Updates to the state must be performed using DeleteFolder and UndeleteFolder.

@canonical Gcloud_cloudresourcemanager_v3.Folder_state *)
module Folder_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Unspecified state. *)
    | ACTIVE  (** The normal and active state. *)
    | DELETE_REQUESTED
        (** The folder has been marked for deletion by the user. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A folder in an organization's resource hierarchy, used to organize that organization's resources.

@canonical Gcloud_cloudresourcemanager_v3.Folder *)
module Folder : sig
  type t = {
    configured_capabilities : string list option;
        (** Output only. Optional capabilities configured for this folder (via UpdateCapability API). Example: [folders/123/capabilities/app-management]. *)
    create_time : string option;
        (** Output only. Timestamp when the folder was created. *)
    delete_time : string option;
        (** Output only. Timestamp when the folder was requested to be deleted. *)
    display_name : string option;
        (** The folder's display name. A folder's display name must be unique amongst its siblings. For example, no two folders with the same parent can share the same display name. The display name must start and end with a letter or digit, may contain letters, digits, spaces, hyphens and underscores and can be no longer than 30 characters. This is captured by the regular expression: [[\\p{L}\\p{N}]([\\p{L}\\p{N}_- ]{0,28}[\\p{L}\\p{N}])?]. *)
    etag : string option;
        (** Output only. A checksum computed by the server based on the current value of the folder resource. This may be sent on update and delete requests to ensure the client has an up-to-date value before proceeding. *)
    management_project : string option;
        (** Output only. Management Project associated with this folder (if app-management capability is enabled). Example: [projects/google-mp-123] OUTPUT ONLY. *)
    name : string option;
        [@ocaml.doc
          "Identifier. The resource name of the folder. Its format is \
           [folders/{folder_id}], for example: \"folders/1234\"."]
    parent : string option;
        (** Required. The folder's parent's resource name. Updates to the folder's parent must be performed using MoveFolder. *)
    state : Folder_state.t option;
        (** Output only. The lifecycle state of the folder. Updates to the state must be performed using DeleteFolder and UndeleteFolder. *)
    tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. Input only. Immutable. Tag keys/values directly bound to \
           this folder. Each item in the map must be expressed as \" : \". For \
           example: \"123/environment\" : \"production\", \"123/costCenter\" : \
           \"marketing\" Note: Currently this field is in Preview."]
    update_time : string option;
        (** Output only. Timestamp when the folder was last modified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?configured_capabilities:string list ->
    ?create_time:string ->
    ?delete_time:string ->
    ?display_name:string ->
    ?etag:string ->
    ?management_project:string ->
    ?name:string ->
    ?parent:string ->
    ?state:Folder_state.t ->
    ?tags:string Gcloud_runtime.String_map.t ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The ListFolders response message.

@canonical Gcloud_cloudresourcemanager_v3.List_folders_response *)
module List_folders_response : sig
  type t = {
    folders : Folder.t list option;
        (** A possibly paginated list of folders that are direct descendants of the specified parent resource. *)
    next_page_token : string option;
        (** A pagination token returned from a previous call to [ListFolders] that indicates from where listing should continue. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?folders:Folder.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The MoveFolder request message.

@canonical Gcloud_cloudresourcemanager_v3.Move_folder_request *)
module Move_folder_request : sig
  type t = {
    destination_parent : string option;
        (** Required. The resource name of the folder or organization which should be the folder's new parent. Must be of the form [folders/{folder_id}] or [organizations/{org_id}]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?destination_parent:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The response message for searching folders.

@canonical Gcloud_cloudresourcemanager_v3.Search_folders_response *)
module Search_folders_response : sig
  type t = {
    folders : Folder.t list option;
        (** A possibly paginated folder search results. the specified parent resource. *)
    next_page_token : string option;
        (** A pagination token returned from a previous call to [SearchFolders] that indicates from where searching should continue. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?folders:Folder.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The UndeleteFolder request message.

@canonical Gcloud_cloudresourcemanager_v3.Undelete_folder_request *)
module Undelete_folder_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

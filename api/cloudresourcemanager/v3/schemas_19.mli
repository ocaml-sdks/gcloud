(** Schemas (part 19): see {!Gcloud_cloudresourcemanager_v3}. *)

(** The type of this operation.

@canonical Gcloud_cloudresourcemanager_v3.Cloudresourcemanager_google_cloud_resourcemanager_v2alpha1_folder_operation_operation_type *)
module
  Cloudresourcemanager_google_cloud_resourcemanager_v2alpha1_folder_operation_operation_type : sig
  type t =
    | OPERATION_TYPE_UNSPECIFIED  (** Operation type not specified. *)
    | CREATE  (** A create folder operation. *)
    | MOVE  (** A move folder operation. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Metadata describing a long running folder operation

@canonical Gcloud_cloudresourcemanager_v3.Cloudresourcemanager_google_cloud_resourcemanager_v2alpha1_folder_operation *)
module
  Cloudresourcemanager_google_cloud_resourcemanager_v2alpha1_folder_operation : sig
  type t = {
    destination_parent : string option;
        (** The resource name of the folder or organization we are either creating the folder under or moving the folder to. *)
    display_name : string option;  (** The display name of the folder. *)
    operation_type :
      Cloudresourcemanager_google_cloud_resourcemanager_v2alpha1_folder_operation_operation_type
      .t
      option;
        (** The type of this operation. *)
    source_parent : string option;
        (** The resource name of the folder's parent. Only applicable when the operation_type is MOVE. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?destination_parent:string ->
    ?display_name:string ->
    ?operation_type:
      Cloudresourcemanager_google_cloud_resourcemanager_v2alpha1_folder_operation_operation_type
      .t ->
    ?source_parent:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The type of this operation.

@canonical Gcloud_cloudresourcemanager_v3.Cloudresourcemanager_google_cloud_resourcemanager_v2beta1_folder_operation_operation_type *)
module
  Cloudresourcemanager_google_cloud_resourcemanager_v2beta1_folder_operation_operation_type : sig
  type t =
    | OPERATION_TYPE_UNSPECIFIED  (** Operation type not specified. *)
    | CREATE  (** A create folder operation. *)
    | MOVE  (** A move folder operation. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Metadata describing a long running folder operation

@canonical Gcloud_cloudresourcemanager_v3.Cloudresourcemanager_google_cloud_resourcemanager_v2beta1_folder_operation *)
module
  Cloudresourcemanager_google_cloud_resourcemanager_v2beta1_folder_operation : sig
  type t = {
    destination_parent : string option;
        (** The resource name of the folder or organization we are either creating the folder under or moving the folder to. *)
    display_name : string option;  (** The display name of the folder. *)
    operation_type :
      Cloudresourcemanager_google_cloud_resourcemanager_v2beta1_folder_operation_operation_type
      .t
      option;
        (** The type of this operation. *)
    source_parent : string option;
        (** The resource name of the folder's parent. Only applicable when the operation_type is MOVE. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?destination_parent:string ->
    ?display_name:string ->
    ?operation_type:
      Cloudresourcemanager_google_cloud_resourcemanager_v2beta1_folder_operation_operation_type
      .t ->
    ?source_parent:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by CreateBoundary. Currently empty.

@canonical Gcloud_cloudresourcemanager_v3.Create_boundary_metadata *)
module Create_boundary_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by CreateCapabilityConfig. Currently empty.

@canonical Gcloud_cloudresourcemanager_v3.Create_capability_config_metadata *)
module Create_capability_config_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Metadata pertaining to the Folder creation process.

@canonical Gcloud_cloudresourcemanager_v3.Create_folder_metadata *)
module Create_folder_metadata : sig
  type t = {
    display_name : string option;  (** The display name of the folder. *)
    parent : string option;
        (** The resource name of the folder or organization we are creating the folder under. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?display_name:string -> ?parent:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by CreateProject. It provides insight for when significant phases of Project creation have completed.

@canonical Gcloud_cloudresourcemanager_v3.Create_project_metadata *)
module Create_project_metadata : sig
  type t = {
    create_time : string option;
        (** Creation time of the project creation workflow. *)
    gettable : bool option;
        (** True if the project can be retrieved using [GetProject]. No other operations on the project are guaranteed to work until the project creation is complete. *)
    ready : bool option;
        (** True if the project creation process is complete. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?create_time:string -> ?gettable:bool -> ?ready:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Metadata for the [CreateSemanticTagBinding] long-running operation.

@canonical Gcloud_cloudresourcemanager_v3.Create_semantic_tag_binding_metadata *)
module Create_semantic_tag_binding_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Runtime operation information for creating a [SemanticTagValue].

@canonical Gcloud_cloudresourcemanager_v3.Create_semantic_tag_value_metadata *)
module Create_semantic_tag_value_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Runtime operation information for creating a TagValue.

@canonical Gcloud_cloudresourcemanager_v3.Create_tag_binding_metadata *)
module Create_tag_binding_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Runtime operation information for creating a TagKey.

@canonical Gcloud_cloudresourcemanager_v3.Create_tag_key_metadata *)
module Create_tag_key_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Runtime operation information for creating a TagValue.

@canonical Gcloud_cloudresourcemanager_v3.Create_tag_value_metadata *)
module Create_tag_value_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by DeleteBoundary. Currently empty.

@canonical Gcloud_cloudresourcemanager_v3.Delete_boundary_metadata *)
module Delete_boundary_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by DeleteCapabilityConfig. Currently empty.

@canonical Gcloud_cloudresourcemanager_v3.Delete_capability_config_metadata *)
module Delete_capability_config_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the [Operation] returned by [DeleteFolder].

@canonical Gcloud_cloudresourcemanager_v3.Delete_folder_metadata *)
module Delete_folder_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the operation returned by DeleteOrganization.

@canonical Gcloud_cloudresourcemanager_v3.Delete_organization_metadata *)
module Delete_organization_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by [DeleteProject].

@canonical Gcloud_cloudresourcemanager_v3.Delete_project_metadata *)
module Delete_project_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Metadata for the [DeleteSemanticTagBinding] long-running operation.

@canonical Gcloud_cloudresourcemanager_v3.Delete_semantic_tag_binding_metadata *)
module Delete_semantic_tag_binding_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Runtime operation information for deleting a [SemanticTagValue].

@canonical Gcloud_cloudresourcemanager_v3.Delete_semantic_tag_value_metadata *)
module Delete_semantic_tag_value_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Runtime operation information for deleting a TagBinding.

@canonical Gcloud_cloudresourcemanager_v3.Delete_tag_binding_metadata *)
module Delete_tag_binding_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Runtime operation information for deleting a TagKey.

@canonical Gcloud_cloudresourcemanager_v3.Delete_tag_key_metadata *)
module Delete_tag_key_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Runtime operation information for deleting a TagValue.

@canonical Gcloud_cloudresourcemanager_v3.Delete_tag_value_metadata *)
module Delete_tag_value_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The type of this operation.

@canonical Gcloud_cloudresourcemanager_v3.Folder_operation_operation_type *)
module Folder_operation_operation_type : sig
  type t =
    | OPERATION_TYPE_UNSPECIFIED  (** Operation type not specified. *)
    | CREATE  (** A create folder operation. *)
    | MOVE  (** A move folder operation. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Metadata describing a long running folder operation

@canonical Gcloud_cloudresourcemanager_v3.Folder_operation *)
module Folder_operation : sig
  type t = {
    destination_parent : string option;
        (** The resource name of the folder or organization we are either creating the folder under or moving the folder to. *)
    display_name : string option;  (** The display name of the folder. *)
    operation_type : Folder_operation_operation_type.t option;
        (** The type of this operation. *)
    source_parent : string option;
        (** The resource name of the folder's parent. Only applicable when the operation_type is MOVE. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?destination_parent:string ->
    ?display_name:string ->
    ?operation_type:Folder_operation_operation_type.t ->
    ?source_parent:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The type of operation error experienced.

@canonical Gcloud_cloudresourcemanager_v3.Folder_operation_error_error_message_id *)
module Folder_operation_error_error_message_id : sig
  type t =
    | ERROR_TYPE_UNSPECIFIED
        (** The error type was unrecognized or unspecified. *)
    | ACTIVE_FOLDER_HEIGHT_VIOLATION
        (** The attempted action would violate the max folder depth constraint. *)
    | MAX_CHILD_FOLDERS_VIOLATION
        (** The attempted action would violate the max child folders constraint. *)
    | FOLDER_NAME_UNIQUENESS_VIOLATION
        (** The attempted action would violate the locally-unique folder display_name constraint. *)
    | RESOURCE_DELETED_VIOLATION
        (** The resource being moved has been deleted. *)
    | PARENT_DELETED_VIOLATION
        (** The resource a folder was being added to has been deleted. *)
    | CYCLE_INTRODUCED_VIOLATION
        (** The attempted action would introduce cycle in resource path. *)
    | FOLDER_BEING_MOVED_VIOLATION
        (** The attempted action would move a folder that is already being moved. *)
    | FOLDER_TO_DELETE_NON_EMPTY_VIOLATION
        (** The folder the caller is trying to delete contains active resources. *)
    | DELETED_FOLDER_HEIGHT_VIOLATION
        (** The attempted action would violate the max deleted folder depth constraint. *)
    | FOLDER_TO_DELETE_CONFIGURED_CAPABILITY_VIOLATION
        (** The folder being deleted has a configured capability. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A classification of the Folder Operation error.

@canonical Gcloud_cloudresourcemanager_v3.Folder_operation_error *)
module Folder_operation_error : sig
  type t = {
    error_message_id : Folder_operation_error_error_message_id.t option;
        (** The type of operation error experienced. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error_message_id:Folder_operation_error_error_message_id.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Metadata pertaining to the folder move process.

@canonical Gcloud_cloudresourcemanager_v3.Move_folder_metadata *)
module Move_folder_metadata : sig
  type t = {
    destination_parent : string option;
        (** The resource name of the folder or organization to move the folder to. *)
    display_name : string option;  (** The display name of the folder. *)
    source_parent : string option;
        (** The resource name of the folder's parent. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?destination_parent:string ->
    ?display_name:string ->
    ?source_parent:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by MoveProject.

@canonical Gcloud_cloudresourcemanager_v3.Move_project_metadata *)
module Move_project_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by CreateProject. It provides insight for when significant phases of Project creation have completed.

@canonical Gcloud_cloudresourcemanager_v3.Project_creation_status *)
module Project_creation_status : sig
  type t = {
    create_time : string option;
        (** Creation time of the project creation workflow. *)
    gettable : bool option;
        (** True if the project can be retrieved using GetProject. No other operations on the project are guaranteed to work until the project creation is complete. *)
    ready : bool option;
        (** True if the project creation process is complete. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?create_time:string -> ?gettable:bool -> ?ready:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A status object which is used as the [metadata] field for the [Operation] returned by [UndeleteFolder].

@canonical Gcloud_cloudresourcemanager_v3.Undelete_folder_metadata *)
module Undelete_folder_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by UndeleteOrganization.

@canonical Gcloud_cloudresourcemanager_v3.Undelete_organization_metadata *)
module Undelete_organization_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by [UndeleteProject].

@canonical Gcloud_cloudresourcemanager_v3.Undelete_project_metadata *)
module Undelete_project_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by UpdateBoundaryConfig. Currently empty.

@canonical Gcloud_cloudresourcemanager_v3.Update_boundary_config_metadata *)
module Update_boundary_config_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by UpdateBoundary. Currently empty.

@canonical Gcloud_cloudresourcemanager_v3.Update_boundary_metadata *)
module Update_boundary_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by UpdateCapabilityConfig. Currently empty.

@canonical Gcloud_cloudresourcemanager_v3.Update_capability_config_metadata *)
module Update_capability_config_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by UpdateFolder.

@canonical Gcloud_cloudresourcemanager_v3.Update_folder_metadata *)
module Update_folder_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A status object which is used as the [metadata] field for the Operation returned by UpdateProject.

@canonical Gcloud_cloudresourcemanager_v3.Update_project_metadata *)
module Update_project_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Runtime operation information for updating a TagKey.

@canonical Gcloud_cloudresourcemanager_v3.Update_tag_key_metadata *)
module Update_tag_key_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Runtime operation information for updating a TagValue.

@canonical Gcloud_cloudresourcemanager_v3.Update_tag_value_metadata *)
module Update_tag_value_metadata : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

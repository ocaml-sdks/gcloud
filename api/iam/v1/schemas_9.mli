(** Schemas (part 9): see {!Gcloud_iam_v1}. *)

(** The current custom role support level.

@canonical Gcloud_iam_v1.Permission_custom_roles_support_level *)
module Permission_custom_roles_support_level : sig
  type t =
    | SUPPORTED
        (** Default state. Permission is fully supported for custom role use. *)
    | TESTING
        (** Permission is being tested to check custom role compatibility. *)
    | NOT_SUPPORTED  (** Permission is not supported for custom role use. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The current launch stage of the permission.

@canonical Gcloud_iam_v1.Permission_stage *)
module Permission_stage : sig
  type t =
    | ALPHA  (** The permission is currently in an alpha phase. *)
    | BETA  (** The permission is currently in a beta phase. *)
    | GA  (** The permission is generally available. *)
    | DEPRECATED  (** The permission is being deprecated. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A permission which can be included by a role.

@canonical Gcloud_iam_v1.Permission *)
module Permission : sig
  type t = {
    api_disabled : bool option;
        (** The service API associated with the permission is not enabled. *)
    custom_roles_support_level : Permission_custom_roles_support_level.t option;
        (** The current custom role support level. *)
    description : string option;
        (** A brief description of what this Permission is used for. *)
    name : string option;  (** The name of this Permission. *)
    only_in_predefined_roles : bool option;  (** {b Deprecated.} *)
    primary_permission : string option;
        (** The preferred name for this permission. If present, then this permission is an alias of, and equivalent to, the listed primary_permission. *)
    stage : Permission_stage.t option;
        (** The current launch stage of the permission. *)
    title : string option;  (** The title of this Permission. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?api_disabled:bool ->
    ?custom_roles_support_level:Permission_custom_roles_support_level.t ->
    ?description:string ->
    ?name:string ->
    ?only_in_predefined_roles:bool ->
    ?primary_permission:string ->
    ?stage:Permission_stage.t ->
    ?title:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A request to get permissions which can be tested on a resource.

@canonical Gcloud_iam_v1.Query_testable_permissions_request *)
module Query_testable_permissions_request : sig
  type t = {
    full_resource_name : string option;
        (** Required. The full resource name to query from the list of testable permissions. The name follows the Google Cloud Platform resource format. For example, a Cloud Platform project with id [my-project] will be named [//cloudresourcemanager.googleapis.com/projects/my-project]. *)
    page_size : int option;
        (** Optional limit on the number of permissions to include in the response. The default is 100, and the maximum is 1,000. *)
    page_token : string option;
        (** Optional pagination token returned in an earlier QueryTestablePermissionsRequest. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?full_resource_name:string ->
    ?page_size:int ->
    ?page_token:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response containing permissions which can be tested on a resource.

@canonical Gcloud_iam_v1.Query_testable_permissions_response *)
module Query_testable_permissions_response : sig
  type t = {
    next_page_token : string option;
        (** To retrieve the next page of results, set [QueryTestableRolesRequest.page_token] to this value. *)
    permissions : Permission.t list option;
        (** The Permissions testable on the requested resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string -> ?permissions:Permission.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

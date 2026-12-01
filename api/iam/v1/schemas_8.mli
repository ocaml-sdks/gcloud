(** Schemas (part 8): see {!Gcloud_iam_v1}. *)

(** The current launch stage of the role. If the [ALPHA] launch stage has been selected for a role, the [stage] field will not be included in the returned definition for the role.

@canonical Gcloud_iam_v1.Role_stage *)
module Role_stage : sig
  type t =
    | ALPHA
        (** The user has indicated this role is currently in an Alpha phase. If this launch stage is selected, the [stage] field will not be included when requesting the definition for a given role. *)
    | BETA
        (** The user has indicated this role is currently in a Beta phase. *)
    | GA  (** The user has indicated this role is generally available. *)
    | DEPRECATED  (** The user has indicated this role is being deprecated. *)
    | DISABLED
        (** This role is disabled and will not contribute permissions to any principals it is granted to in policies. *)
    | EAP  (** The user has indicated this role is currently in an EAP phase. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A role in the Identity and Access Management API.

@canonical Gcloud_iam_v1.Role *)
module Role : sig
  type t = {
    deleted : bool option;
        (** The current deleted state of the role. This field is read only. It will be ignored in calls to CreateRole and UpdateRole. *)
    description : string option;
        (** Optional. A human-readable description for the role. *)
    etag : string option;
        (** Used to perform a consistent read-modify-write. *)
    included_permissions : string list option;
        (** The names of the permissions this role grants when bound in an IAM policy. *)
    name : string option;
        (** The name of the role. When [Role] is used in [CreateRole], the role name must not be set. When [Role] is used in output and other input such as [UpdateRole], the role name is the complete path. For example, [roles/logging.viewer] for predefined roles, [organizations/{ORGANIZATION_ID}/roles/myRole] for organization-level custom roles, and [projects/{PROJECT_ID}/roles/myRole] for project-level custom roles. *)
    stage : Role_stage.t option;
        (** The current launch stage of the role. If the [ALPHA] launch stage has been selected for a role, the [stage] field will not be included in the returned definition for the role. *)
    title : string option;
        (** Optional. A human-readable title for the role. Typically this is limited to 100 UTF-8 bytes. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?deleted:bool ->
    ?description:string ->
    ?etag:string ->
    ?included_permissions:string list ->
    ?name:string ->
    ?stage:Role_stage.t ->
    ?title:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response containing the roles defined under a resource.

@canonical Gcloud_iam_v1.List_roles_response *)
module List_roles_response : sig
  type t = {
    next_page_token : string option;
        (** To retrieve the next page of results, set [ListRolesRequest.page_token] to this value. *)
    roles : Role.t list option;  (** The Roles defined on this resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?roles:Role.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

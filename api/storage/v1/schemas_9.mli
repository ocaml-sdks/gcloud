(** Schemas (part 9): see {!Gcloud_storage_v1}. *)

(** The project team associated with the entity, if any.

@canonical Gcloud_storage_v1.Object_access_control_project_team *)
module Object_access_control_project_team : sig
  type t = {
    project_number : string option;  (** The project number. *)
    team : string option;  (** The team. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?project_number:string -> ?team:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An access-control entry.

@canonical Gcloud_storage_v1.Object_access_control *)
module Object_access_control : sig
  type t = {
    bucket : string option;  (** The name of the bucket. *)
    domain : string option;
        (** The domain associated with the entity, if any. *)
    email : string option;
        (** The email address associated with the entity, if any. *)
    entity : string option;
        (** The entity holding the permission, in one of the following forms:

{ul
{- user-userId}
{- user-email}
{- group-groupId}
{- group-email}
{- domain-domain}
{- project-team-projectId}
{- allUsers}
{- allAuthenticatedUsers Examples:}
{- The user liz\@example.com would be user-liz\@example.com.}
{- The group example\@googlegroups.com would be group-example\@googlegroups.com.}
{- To refer to all members of the Google Apps for Business domain example.com, the entity would be domain-example.com.}} *)
    entity_id : string option;  (** The ID for the entity, if any. *)
    etag : string option;
        (** HTTP 1.1 Entity tag for the access-control entry. *)
    generation : int64 option;
        (** The content generation of the object, if applied to an object. *)
    id : string option;  (** The ID of the access-control entry. *)
    kind : string option;
        (** The kind of item this is. For object access control entries, this is always storage#objectAccessControl. Default: [storage#objectAccessControl]. *)
    object_ : string option;
        (** The name of the object, if applied to an object. *)
    project_team : Object_access_control_project_team.t option;
        (** The project team associated with the entity, if any. *)
    role : string option;  (** The access permission for the entity. *)
    self_link : string option;  (** The link to this access-control entry. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket:string ->
    ?domain:string ->
    ?email:string ->
    ?entity:string ->
    ?entity_id:string ->
    ?etag:string ->
    ?generation:int64 ->
    ?id:string ->
    ?kind:string ->
    ?object_:string ->
    ?project_team:Object_access_control_project_team.t ->
    ?role:string ->
    ?self_link:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

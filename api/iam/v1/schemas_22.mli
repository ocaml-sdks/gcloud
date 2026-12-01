(** Schemas (part 22): see {!Gcloud_iam_v1}. *)

(**/**)

module Role = Schemas_8.Role

(**/**)

(** Type of the [view] member of {!Gcloud_iam_v1.Query_grantable_roles_request.t}.

@canonical Gcloud_iam_v1.Query_grantable_roles_request_view *)
module Query_grantable_roles_request_view : sig
  type t =
    | BASIC
        (** Omits the [included_permissions] field. This is the default value. *)
    | FULL  (** Returns all fields. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The grantable role query request.

@canonical Gcloud_iam_v1.Query_grantable_roles_request *)
module Query_grantable_roles_request : sig
  type t = {
    full_resource_name : string option;
        (** Required. Required. The full resource name to query from the list of grantable roles. The name follows the Google Cloud Platform resource format. For example, a Cloud Platform project with id [my-project] will be named [//cloudresourcemanager.googleapis.com/projects/my-project]. *)
    page_size : int option;
        (** Optional limit on the number of roles to include in the response. The default is 300, and the maximum is 3,000. *)
    page_token : string option;
        (** Optional pagination token returned in an earlier QueryGrantableRolesResponse. *)
    view : Query_grantable_roles_request_view.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?full_resource_name:string ->
    ?page_size:int ->
    ?page_token:string ->
    ?view:Query_grantable_roles_request_view.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The grantable role query response.

@canonical Gcloud_iam_v1.Query_grantable_roles_response *)
module Query_grantable_roles_response : sig
  type t = {
    next_page_token : string option;
        (** To retrieve the next page of results, set [QueryGrantableRolesRequest.page_token] to this value. *)
    roles : Role.t list option;  (** The list of matching roles. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?roles:Role.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

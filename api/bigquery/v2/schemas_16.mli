(** Schemas (part 16): see {!Gcloud_bigquery_v2}. *)

(** Response object of GetServiceAccount

@canonical Gcloud_bigquery_v2.Get_service_account_response *)
module Get_service_account_response : sig
  type t = {
    email : string option;  (** The service account email address. *)
    kind : string option;
        (** The resource type of the response. Default: [bigquery#getServiceAccountResponse]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?email:string -> ?kind:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A unique reference to a project.

@canonical Gcloud_bigquery_v2.Project_reference *)
module Project_reference : sig
  type t = {
    project_id : string option;
        (** Required. ID of the project. Can be either the numeric ID or the assigned ID of the project. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?project_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Information about a single project.

@canonical Gcloud_bigquery_v2.Project_list_projects_item *)
module Project_list_projects_item : sig
  type t = {
    friendly_name : string option;
        (** A descriptive name for this project. A wrapper is used here because friendlyName can be set to the empty string. *)
    id : string option;  (** An opaque ID of this project. *)
    kind : string option;  (** The resource type. *)
    numeric_id : int64 option;  (** The numeric ID of this project. *)
    project_reference : Project_reference.t option;
        (** A unique reference to this project. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?friendly_name:string ->
    ?id:string ->
    ?kind:string ->
    ?numeric_id:int64 ->
    ?project_reference:Project_reference.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response object of ListProjects

@canonical Gcloud_bigquery_v2.Project_list *)
module Project_list : sig
  type t = {
    etag : string option;  (** A hash of the page of results. *)
    kind : string option;
        (** The resource type of the response. Default: [bigquery#projectList]. *)
    next_page_token : string option;
        (** Use this token to request the next page of results. *)
    projects : Project_list_projects_item.t list option;
        (** Projects to which the user has at least READ access. This field can be omitted if [totalItems] is 0. *)
    total_items : int option;
        (** The total number of projects in the page. A wrapper is used here because the field should still be in the response when the value is 0. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?kind:string ->
    ?next_page_token:string ->
    ?projects:Project_list_projects_item.t list ->
    ?total_items:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

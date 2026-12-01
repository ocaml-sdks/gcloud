(** Schemas (part 10): see {!Gcloud_logging_v2}. *)

(** Describes a group of resources to read log entries from.

@canonical Gcloud_logging_v2.Log_scope *)
module Log_scope : sig
  type t = {
    create_time : string option;
        (** Output only. The creation timestamp of the log scope. *)
    description : string option;
        (** Optional. Describes this log scope.The maximum length of the description is 8000 characters. *)
    name : string option;
        (** Output only. The resource name of the log scope.Log scopes are only available in the global location. For example:projects/my-project/locations/global/logScopes/my-log-scope *)
    resource_names : string list option;
        (** Required. Names of one or more parent resources (organizations and folders are not supported.): projects/\[PROJECT_ID\]May alternatively be one or more views: projects/\[PROJECT_ID\]/locations/\[LOCATION_ID\]/buckets/\[BUCKET_ID\]/views/\[VIEW_ID\]A log scope can include a maximum of 5 projects and a maximum of 100 resources in total. *)
    update_time : string option;
        (** Output only. The last update timestamp of the log scope. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_time:string ->
    ?description:string ->
    ?name:string ->
    ?resource_names:string list ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response from ListLogScopes. Every project has a _Default log scope that cannot be modified or deleted.

@canonical Gcloud_logging_v2.List_log_scopes_response *)
module List_log_scopes_response : sig
  type t = {
    log_scopes : Log_scope.t list option;  (** A list of log scopes. *)
    next_page_token : string option;
        (** If there might be more results than appear in this response, then nextPageToken is included. To get the next set of results, call the same method again using the value of nextPageToken as pageToken. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?log_scopes:Log_scope.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

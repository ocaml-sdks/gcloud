(** Schemas (part 22): see {!Gcloud_logging_v2}. *)

(**/**)

module Logging_query = Schemas_21.Logging_query
module Ops_analytics_query = Schemas_21.Ops_analytics_query

(**/**)

(** Required. The visibility status of this query, which determines its ownership.

@canonical Gcloud_logging_v2.Saved_query_visibility *)
module Saved_query_visibility : sig
  type t =
    | VISIBILITY_UNSPECIFIED
        (** The saved query visibility is unspecified. A CreateSavedQuery request with an unspecified visibility will be rejected. *)
    | PRIVATE
        (** The saved query is only visible to the user that created it. *)
    | SHARED  (** The saved query is visible to anyone in the project. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Describes a query that has been saved by a user.

@canonical Gcloud_logging_v2.Saved_query *)
module Saved_query : sig
  type t = {
    create_time : string option;
        (** Output only. The timestamp when the saved query was created. *)
    description : string option;
        (** Optional. A human readable description of the saved query. *)
    display_name : string option;
        (** Required. The user specified title for the SavedQuery. *)
    logging_query : Logging_query.t option;
        (** Logging query that can be executed in Logs Explorer or via Logging API. *)
    name : string option;
        [@ocaml.doc
          "Output only. Resource name of the saved query.In the format: \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]/savedQueries/\\[QUERY_ID\\]\" \
           For a list of supported locations, see Supported Regions \
           (https://docs.cloud.google.com/logging/docs/region-support#bucket-regions)After \
           the saved query is created, the location cannot be changed.If the \
           user doesn't provide a QUERY_ID, the system will generate an \
           alphanumeric ID."]
    ops_analytics_query : Ops_analytics_query.t option;
        (** Analytics query that can be executed in Log Analytics. *)
    update_time : string option;
        (** Output only. The timestamp when the saved query was last updated. *)
    visibility : Saved_query_visibility.t option;
        (** Required. The visibility status of this query, which determines its ownership. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_time:string ->
    ?description:string ->
    ?display_name:string ->
    ?logging_query:Logging_query.t ->
    ?name:string ->
    ?ops_analytics_query:Ops_analytics_query.t ->
    ?update_time:string ->
    ?visibility:Saved_query_visibility.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response from ListSavedQueries.

@canonical Gcloud_logging_v2.List_saved_queries_response *)
module List_saved_queries_response : sig
  type t = {
    next_page_token : string option;
        (** If there might be more results than appear in this response, then nextPageToken is included. To get the next set of results, call the same method again using the value of nextPageToken as pageToken. *)
    saved_queries : Saved_query.t list option;  (** A list of saved queries. *)
    unreachable : string list option;
        [@ocaml.doc
          "The unreachable resources. It can be either 1) a saved query if a \
           specific query is unreachable or 2) a location if a specific \
           location is unreachabe. \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]/savedQueries/\\[QUERY_ID\\]\" \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]\" For \
           example: \
           \"projects/my-project/locations/global/savedQueries/12345678\" \
           \"projects/my-project/locations/global\" If there are unreachable \
           resources, the response will first return pages that contain saved \
           queries, and then return pages that contain the unreachable \
           resources."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?saved_queries:Saved_query.t list ->
    ?unreachable:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

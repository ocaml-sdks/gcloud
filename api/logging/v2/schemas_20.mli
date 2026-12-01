(** Schemas (part 20): see {!Gcloud_logging_v2}. *)

(**/**)

module Logging_query = Schemas_21.Logging_query
module Ops_analytics_query = Schemas_21.Ops_analytics_query

(**/**)

(** Describes a recent query executed on the Logs Explorer or Log Analytics page within the last ~ 30 days.

@canonical Gcloud_logging_v2.Recent_query *)
module Recent_query : sig
  type t = {
    last_run_time : string option;
        (** Output only. The timestamp when this query was last run. *)
    logging_query : Logging_query.t option;
        (** Logging query that can be executed in Logs Explorer or via Logging API. *)
    name : string option;
        [@ocaml.doc
          "Output only. Resource name of the recent query.In the format: \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]/recentQueries/\\[QUERY_ID\\]\" \
           For a list of supported locations, see Supported Regions \
           (https://docs.cloud.google.com/logging/docs/region-support)The \
           QUERY_ID is a system generated alphanumeric ID."]
    ops_analytics_query : Ops_analytics_query.t option;
        (** Analytics query that can be executed in Log Analytics. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?last_run_time:string ->
    ?logging_query:Logging_query.t ->
    ?name:string ->
    ?ops_analytics_query:Ops_analytics_query.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response from ListRecentQueries.

@canonical Gcloud_logging_v2.List_recent_queries_response *)
module List_recent_queries_response : sig
  type t = {
    next_page_token : string option;
        (** If there might be more results than appear in this response, then nextPageToken is included. To get the next set of results, call the same method again using the value of nextPageToken as pageToken. *)
    recent_queries : Recent_query.t list option;
        (** A list of recent queries. *)
    unreachable : string list option;
        [@ocaml.doc
          "The unreachable resources. Each resource can be either 1) a saved \
           query if a specific query is unreachable or 2) a location if a \
           specific location is unreachable. \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]/recentQueries/\\[QUERY_ID\\]\" \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]\" For \
           example:\"projects/my-project/locations/global/recentQueries/12345678\" \
           \"projects/my-project/locations/global\"If there are unreachable \
           resources, the response will first return pages that contain recent \
           queries, and then return pages that contain the unreachable \
           resources."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?recent_queries:Recent_query.t list ->
    ?unreachable:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

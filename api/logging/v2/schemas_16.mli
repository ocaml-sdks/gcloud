(** Schemas (part 16): see {!Gcloud_logging_v2}. *)

(** Describes a view over log entries in a bucket.

@canonical Gcloud_logging_v2.Log_view *)
module Log_view : sig
  type t = {
    create_time : string option;
        (** Output only. The creation timestamp of the view. *)
    description : string option;  (** Optional. Describes this view. *)
    filter : string option;
        [@ocaml.doc
          "Optional. Filter that restricts which log entries in a bucket are \
           visible in this view.Filters must be logical conjunctions that use \
           the AND operator, and they can use any of the following qualifiers: \
           SOURCE(), which specifies a project, folder, organization, or \
           billing account of origin. resource.type, which specifies the \
           resource type. LOG_ID(), which identifies the log.They can also use \
           the negations of these qualifiers with the NOT operator.For \
           example:SOURCE(\"projects/myproject\") AND resource.type = \
           \"gce_instance\" AND NOT LOG_ID(\"stdout\")"]
    name : string option;
        (** Output only. The resource name of the view.For example:projects/my-project/locations/global/buckets/my-bucket/views/my-view *)
    update_time : string option;
        (** Output only. The last update timestamp of the view. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_time:string ->
    ?description:string ->
    ?filter:string ->
    ?name:string ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response from ListViews.

@canonical Gcloud_logging_v2.List_views_response *)
module List_views_response : sig
  type t = {
    next_page_token : string option;
        (** If there might be more results than appear in this response, then nextPageToken is included. To get the next set of results, call the same method again using the value of nextPageToken as pageToken. *)
    views : Log_view.t list option;  (** A list of views. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?views:Log_view.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 15): see {!Gcloud_logging_v2}. *)

(** Describes a BigQuery dataset that was created by a link.

@canonical Gcloud_logging_v2.Big_query_dataset *)
module Big_query_dataset : sig
  type t = {
    dataset_id : string option;
        [@ocaml.doc
          "Output only. The full resource name of the BigQuery dataset. The \
           DATASET_ID will match the ID of the link, so the link must match \
           the naming restrictions of BigQuery datasets (alphanumeric \
           characters and underscores only).The dataset will have a resource \
           path of \
           \"bigquery.googleapis.com/projects/PROJECT_ID/datasets/DATASET_ID\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?dataset_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The resource lifecycle state.

@canonical Gcloud_logging_v2.Link_lifecycle_state *)
module Link_lifecycle_state : sig
  type t =
    | LIFECYCLE_STATE_UNSPECIFIED
        (** Unspecified state. This is only used/useful for distinguishing unset values. *)
    | ACTIVE  (** The normal and active state. *)
    | DELETE_REQUESTED
        (** The resource has been marked for deletion by the user. For some resources (e.g. buckets), this can be reversed by an un-delete operation. *)
    | UPDATING
        (** The resource has been marked for an update by the user. It will remain in this state until the update is complete. *)
    | CREATING
        (** The resource has been marked for creation by the user. It will remain in this state until the creation is complete. *)
    | FAILED  (** The resource is in an INTERNAL error state. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Describes a link connected to an analytics enabled bucket.

@canonical Gcloud_logging_v2.Link *)
module Link : sig
  type t = {
    bigquery_dataset : Big_query_dataset.t option;
        (** Optional. The information of a BigQuery Dataset. When a link is created, a BigQuery dataset is created along with it, in the same project as the LogBucket it's linked to. This dataset will also have BigQuery Views corresponding to the LogViews in the bucket. *)
    create_time : string option;
        (** Output only. The creation timestamp of the link. *)
    description : string option;
        (** Optional. Describes this link.The maximum length of the description is 8000 characters. *)
    lifecycle_state : Link_lifecycle_state.t option;
        (** Output only. The resource lifecycle state. *)
    name : string option;
        [@ocaml.doc
          "Output only. The resource name of the link. The name can have up to \
           100 characters. A valid link id (at the end of the link name) must \
           only have alphanumeric characters and underscores within it. \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]/links/\\[LINK_ID\\]\" \
           \"organizations/\\[ORGANIZATION_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]/links/\\[LINK_ID\\]\" \
           \"billingAccounts/\\[BILLING_ACCOUNT_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]/links/\\[LINK_ID\\]\" \
           \"folders/\\[FOLDER_ID\\]/locations/\\[LOCATION_ID\\]/buckets/\\[BUCKET_ID\\]/links/\\[LINK_ID\\]\" \
           For \
           example:`projects/my-project/locations/global/buckets/my-bucket/links/my_link"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bigquery_dataset:Big_query_dataset.t ->
    ?create_time:string ->
    ?description:string ->
    ?lifecycle_state:Link_lifecycle_state.t ->
    ?name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response from ListLinks.

@canonical Gcloud_logging_v2.List_links_response *)
module List_links_response : sig
  type t = {
    links : Link.t list option;  (** A list of links. *)
    next_page_token : string option;
        (** If there might be more results than those appearing in this response, then nextPageToken is included. To get the next set of results, call the same method again using the value of nextPageToken as pageToken. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?links:Link.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

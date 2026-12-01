(** Schemas (part 21): see {!Gcloud_bigquery_v2}. *)

(**/**)

module Error_proto = Schemas_11.Error_proto
module Table_row = Schemas_13.Table_row

(**/**)

(** Data for a single insertion row.

@canonical Gcloud_bigquery_v2.Table_data_insert_all_request_rows_item *)
module Table_data_insert_all_request_rows_item : sig
  type t = {
    insert_id : string option;
        (** Insertion ID for best-effort deduplication. This feature is not recommended, and users seeking stronger insertion semantics are encouraged to use other mechanisms such as the BigQuery Write API. *)
    json : Jsont.json Gcloud_runtime.String_map.t option;
        (** Data for a single row. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?insert_id:string ->
    ?json:Jsont.json Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request for sending a single streaming insert.

@canonical Gcloud_bigquery_v2.Table_data_insert_all_request *)
module Table_data_insert_all_request : sig
  type t = {
    ignore_unknown_values : bool option;
        (** Optional. Accept rows that contain values that do not match the schema. The unknown values are ignored. Default is false, which treats unknown values as errors. *)
    kind : string option;
        [@ocaml.doc
          "Optional. The resource type of the response. The value is not \
           checked at the backend. Historically, it has been set to \
           \"bigquery#tableDataInsertAllRequest\" but you are not required to \
           set it. Default: [bigquery#tableDataInsertAllRequest]."]
    rows : Table_data_insert_all_request_rows_item.t list option;
    skip_invalid_rows : bool option;
        (** Optional. Insert all valid rows of a request, even if invalid rows exist. The default value is false, which causes the entire request to fail if any invalid rows exist. *)
    template_suffix : string option;
        [@ocaml.doc
          "Optional. If specified, treats the destination table as a base \
           template, and inserts the rows into an instance table named \
           \"\\{destination\\}\\{templateSuffix\\}\". BigQuery will manage \
           creation of the instance table, using the schema of the base \
           template table. See \
           https://cloud.google.com/bigquery/streaming-data-into-bigquery#template-tables \
           for considerations when working with templates tables."]
    trace_id : string option;
        (** Optional. Unique request trace id. Used for debugging purposes only. It is case-sensitive, limited to up to 36 ASCII characters. A UUID is recommended. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ignore_unknown_values:bool ->
    ?kind:string ->
    ?rows:Table_data_insert_all_request_rows_item.t list ->
    ?skip_invalid_rows:bool ->
    ?template_suffix:string ->
    ?trace_id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Error details about a single row's insertion.

@canonical Gcloud_bigquery_v2.Table_data_insert_all_response_insert_errors_item *)
module Table_data_insert_all_response_insert_errors_item : sig
  type t = {
    errors : Error_proto.t list option;
        (** Error information for the row indicated by the index property. *)
    index : int option;  (** The index of the row that error applies to. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?errors:Error_proto.t list -> ?index:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Describes the format of a streaming insert response.

@canonical Gcloud_bigquery_v2.Table_data_insert_all_response *)
module Table_data_insert_all_response : sig
  type t = {
    insert_errors :
      Table_data_insert_all_response_insert_errors_item.t list option;
        (** Describes specific errors encountered while processing the request. *)
    kind : string option;
        [@ocaml.doc
          "Returns \"bigquery#tableDataInsertAllResponse\". Default: \
           [bigquery#tableDataInsertAllResponse]."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?insert_errors:Table_data_insert_all_response_insert_errors_item.t list ->
    ?kind:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_bigquery_v2.Table_data_list *)
module Table_data_list : sig
  type t = {
    etag : string option;  (** A hash of this page of results. *)
    kind : string option;
        (** The resource type of the response. Default: [bigquery#tableDataList]. *)
    page_token : string option;
        (** A token used for paging results. Providing this token instead of the startIndex parameter can help you retrieve stable results when an underlying table is changing. *)
    rows : Table_row.t list option;  (** Rows of results. *)
    total_rows : int64 option;
        (** Total rows of the entire table. In order to show default value 0 we have to present it as string. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?kind:string ->
    ?page_token:string ->
    ?rows:Table_row.t list ->
    ?total_rows:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

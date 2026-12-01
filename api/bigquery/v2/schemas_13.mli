(** Schemas (part 13): see {!Gcloud_bigquery_v2}. *)

(** Type of the [f] member of {!Gcloud_bigquery_v2.Table_row.t}.

@canonical Gcloud_bigquery_v2.Table_cell *)
module Table_cell : sig
  type t = { v : Jsont.json option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?v:Jsont.json -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [rows] member of {!Gcloud_bigquery_v2.Get_query_results_response.t}.

@canonical Gcloud_bigquery_v2.Table_row *)
module Table_row : sig
  type t = {
    f : Table_cell.t list option;
        (** Represents a single row in the result set, consisting of one or more fields. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?f:Table_cell.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

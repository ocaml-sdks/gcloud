(** Schemas (part 6): see {!Gcloud_bigquery_v2}. *)

(** Output only. Specifies the type of dataset/table restriction.

@canonical Gcloud_bigquery_v2.Restriction_config_type *)
module Restriction_config_type : sig
  type t =
    | RESTRICTION_TYPE_UNSPECIFIED  (** Should never be used. *)
    | RESTRICTED_DATA_EGRESS
        (** Restrict data egress. See {{:https://cloud.google.com/bigquery/docs/analytics-hub-introduction#data_egress} Data egress} for more details. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [restrictions] member of {!Gcloud_bigquery_v2.Dataset.t}.

@canonical Gcloud_bigquery_v2.Restriction_config *)
module Restriction_config : sig
  type t = {
    type_ : Restriction_config_type.t option;
        (** Output only. Specifies the type of dataset/table restriction. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?type_:Restriction_config_type.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

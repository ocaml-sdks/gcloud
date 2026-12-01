(** Schemas (part 3): see {!Gcloud_bigquery_v2}. *)

(** Type of the [baseTableReference] member of {!Gcloud_bigquery_v2.Clone_definition.t}.

@canonical Gcloud_bigquery_v2.Table_reference *)
module Table_reference : sig
  type t = {
    dataset_id : string option;
        (** Required. The ID of the dataset containing this table. *)
    project_id : string option;
        (** Required. The ID of the project containing this table. *)
    table_id : string option;
        (** Required. The ID of the table. The ID can contain Unicode characters in category L (letter), M (mark), N (number), Pc (connector, including underscore), Pd (dash), and Zs (space). For more information, see {{:https://wikipedia.org/wiki/Unicode_character_property#General_Category} General Category}. The maximum length is 1,024 characters. Certain operations allow suffixing of the table ID with a partition decorator, such as [sample_table$20190123]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dataset_id:string -> ?project_id:string -> ?table_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for Cloud KMS encryption settings.

@canonical Gcloud_bigquery_v2.Encryption_configuration *)
module Encryption_configuration : sig
  type t = {
    kms_key_name : string option;
        (** Optional. Describes the Cloud KMS encryption key that will be used to protect destination BigQuery table. The BigQuery Service Account associated with your project requires access to this encryption key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?kms_key_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 2): see {!Gcloud_bigquery_v2}. *)

(** Identifier for a dataset.

@canonical Gcloud_bigquery_v2.Dataset_reference *)
module Dataset_reference : sig
  type t = {
    dataset_id : string option;
        (** Required. A unique ID for this dataset, without the project name. The ID must contain only letters (a-z, A-Z), numbers (0-9), or underscores (_). The maximum length is 1,024 characters. *)
    project_id : string option;
        (** Optional. The ID of the project containing this dataset. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?dataset_id:string -> ?project_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

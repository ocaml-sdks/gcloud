(** Schemas (part 12): see {!Gcloud_bigquery_v2}. *)

(** Id path of a row access policy.

@canonical Gcloud_bigquery_v2.Row_access_policy_reference *)
module Row_access_policy_reference : sig
  type t = {
    dataset_id : string option;
        (** Required. The ID of the dataset containing this row access policy. *)
    policy_id : string option;
        (** Required. The ID of the row access policy. The ID must contain only letters (a-z, A-Z), numbers (0-9), or underscores (_). The maximum length is 256 characters. *)
    project_id : string option;
        (** Required. The ID of the project containing this row access policy. *)
    table_id : string option;
        (** Required. The ID of the table containing this row access policy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dataset_id:string ->
    ?policy_id:string ->
    ?project_id:string ->
    ?table_id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

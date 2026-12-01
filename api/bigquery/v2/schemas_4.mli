(** Schemas (part 4): see {!Gcloud_bigquery_v2}. *)

(** Id path of a routine.

@canonical Gcloud_bigquery_v2.Routine_reference *)
module Routine_reference : sig
  type t = {
    dataset_id : string option;
        (** Required. The ID of the dataset containing this routine. *)
    project_id : string option;
        (** Required. The ID of the project containing this routine. *)
    routine_id : string option;
        (** Required. The ID of the routine. The ID must contain only letters (a-z, A-Z), numbers (0-9), or underscores (_). The maximum length is 256 characters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dataset_id:string -> ?project_id:string -> ?routine_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 11): see {!Gcloud_bigquery_v2}. *)

(** Error details.

@canonical Gcloud_bigquery_v2.Error_proto *)
module Error_proto : sig
  type t = {
    debug_info : string option;
        (** Debugging information. This property is internal to Google and should not be used. *)
    location : string option;
        (** Specifies where the error occurred, if present. *)
    message : string option;  (** A human-readable description of the error. *)
    reason : string option;  (** A short error code that summarizes the error. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?debug_info:string ->
    ?location:string ->
    ?message:string ->
    ?reason:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

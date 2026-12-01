(** Schemas (part 4): see {!Gcloud_logging_v2}. *)

(**/**)

module Log_exclusion = Schemas_1.Log_exclusion

(**/**)

(** Result returned from ListExclusions.

@canonical Gcloud_logging_v2.List_exclusions_response *)
module List_exclusions_response : sig
  type t = {
    exclusions : Log_exclusion.t list option;  (** A list of exclusions. *)
    next_page_token : string option;
        (** If there might be more results than appear in this response, then nextPageToken is included. To get the next set of results, call the same method again using the value of nextPageToken as pageToken. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?exclusions:Log_exclusion.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 18): see {!Gcloud_logging_v2}. *)

(** Result returned from ListLogs.

@canonical Gcloud_logging_v2.List_logs_response *)
module List_logs_response : sig
  type t = {
    log_names : string list option;
        [@ocaml.doc
          "A list of log names. For example, \
           \"projects/my-project/logs/syslog\" or \
           \"organizations/123/logs/cloudresourcemanager.googleapis.com%2Factivity\"."]
    next_page_token : string option;
        (** If there might be more results than those appearing in this response, then nextPageToken is included. To get the next set of results, call this method again using the value of nextPageToken as pageToken. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?log_names:string list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

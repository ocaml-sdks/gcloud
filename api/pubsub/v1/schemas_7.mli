(** Schemas (part 7): see {!Gcloud_pubsub_v1}. *)

(** Response for the [ListTopicSnapshots] method.

@canonical Gcloud_pubsub_v1.List_topic_snapshots_response *)
module List_topic_snapshots_response : sig
  type t = {
    next_page_token : string option;
        (** Optional. If not empty, indicates that there may be more snapshots that match the request; this value should be passed in a new [ListTopicSnapshotsRequest] to get more snapshots. *)
    snapshots : string list option;
        (** Optional. The names of the snapshots that match the request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?snapshots:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

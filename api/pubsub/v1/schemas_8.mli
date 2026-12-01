(** Schemas (part 8): see {!Gcloud_pubsub_v1}. *)

(** Response for the [ListTopicSubscriptions] method.

@canonical Gcloud_pubsub_v1.List_topic_subscriptions_response *)
module List_topic_subscriptions_response : sig
  type t = {
    next_page_token : string option;
        (** Optional. If not empty, indicates that there may be more subscriptions that match the request; this value should be passed in a new [ListTopicSubscriptionsRequest] to get more subscriptions. *)
    subscriptions : string list option;
        (** Optional. The names of subscriptions attached to the topic specified in the request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?subscriptions:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 14): see {!Gcloud_storage_v1}. *)

(** A subscription to receive Google PubSub notifications.

@canonical Gcloud_storage_v1.Notification *)
module Notification : sig
  type t = {
    custom_attributes : string Gcloud_runtime.String_map.t option;
        (** An optional list of additional attributes to attach to each Cloud PubSub message published for this notification subscription. *)
    etag : string option;
        (** HTTP 1.1 Entity tag for this subscription notification. *)
    event_types : string list option;
        (** If present, only send notifications about listed event types. If empty, sent notifications for all event types. *)
    id : string option;  (** The ID of the notification. *)
    kind : string option;
        (** The kind of item this is. For notifications, this is always storage#notification. Default: [storage#notification]. *)
    object_name_prefix : string option;
        (** If present, only apply this notification configuration to object names that begin with this prefix. *)
    payload_format : string option;
        (** The desired content of the Payload. Default: [JSON_API_V1]. *)
    self_link : string option;  (** The canonical URL of this notification. *)
    topic : string option;
        (** The Cloud PubSub topic to which this subscription publishes. Formatted as: '//pubsub.googleapis.com/projects/\{project-identifier\}/topics/\{my-topic\}' *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?custom_attributes:string Gcloud_runtime.String_map.t ->
    ?etag:string ->
    ?event_types:string list ->
    ?id:string ->
    ?kind:string ->
    ?object_name_prefix:string ->
    ?payload_format:string ->
    ?self_link:string ->
    ?topic:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of notification subscriptions.

@canonical Gcloud_storage_v1.Notifications_schema *)
module Notifications_schema : sig
  type t = {
    items : Notification.t list option;  (** The list of items. *)
    kind : string option;
        (** The kind of item this is. For lists of notifications, this is always storage#notifications. Default: [storage#notifications]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?items:Notification.t list -> ?kind:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

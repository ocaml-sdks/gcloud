(** Schemas (part 3): see {!Gcloud_pubsub_v1}. *)

(** Request for the [CreateSnapshot] method.

@canonical Gcloud_pubsub_v1.Create_snapshot_request *)
module Create_snapshot_request : sig
  type t = {
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. See {{:https://cloud.google.com/pubsub/docs/labels} Creating and managing labels}. *)
    subscription : string option;
        (** Required. The subscription whose backlog the snapshot retains. Specifically, the created snapshot is guaranteed to retain: (a) The existing backlog on the subscription. More precisely, this is defined as the messages in the subscription's backlog that are unacknowledged upon the successful completion of the [CreateSnapshot] request; as well as: (b) Any messages published to the subscription's topic following the successful completion of the CreateSnapshot request. Format is [projects/{project}/subscriptions/{sub}]. *)
    tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. Input only. Immutable. Tag keys/values directly bound to \
           this resource. For example: \"123/environment\": \"production\", \
           \"123/costCenter\": \"marketing\" See \
           https://\\{$universe.dns_names.final_documentation_domain\\}/pubsub/docs/tags \
           for more information on using tags with Pub/Sub resources."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?labels:string Gcloud_runtime.String_map.t ->
    ?subscription:string ->
    ?tags:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A snapshot resource. Snapshots are used in {{:https://cloud.google.com/pubsub/docs/replay-overview} Seek} operations, which allow you to manage message acknowledgments in bulk. That is, you can set the acknowledgment state of messages in an existing subscription to the state captured by a snapshot.

@canonical Gcloud_pubsub_v1.Snapshot *)
module Snapshot : sig
  type t = {
    expire_time : string option;
        (** Optional. The snapshot is guaranteed to exist up until this time. A newly-created snapshot expires no later than 7 days from the time of its creation. Its exact lifetime is determined at creation by the existing backlog in the source subscription. Specifically, the lifetime of the snapshot is [7 days - (age of oldest unacked message in the subscription)]. For example, consider a subscription whose oldest unacked message is 3 days old. If a snapshot is created from this subscription, the snapshot -- which will always capture this 3-day-old backlog as long as the snapshot exists -- will expire in 4 days. The service will refuse to create a snapshot that would expire in less than 1 hour after creation. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. See {{:https://cloud.google.com/pubsub/docs/labels} Creating and managing labels}. *)
    name : string option;  (** Optional. The name of the snapshot. *)
    topic : string option;
        (** Optional. The name of the topic from which this snapshot is retaining messages. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?expire_time:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?name:string ->
    ?topic:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response for the [ListSnapshots] method.

@canonical Gcloud_pubsub_v1.List_snapshots_response *)
module List_snapshots_response : sig
  type t = {
    next_page_token : string option;
        (** Optional. If not empty, indicates that there may be more snapshot that match the request; this value should be passed in a new [ListSnapshotsRequest]. *)
    snapshots : Snapshot.t list option;
        (** Optional. The resulting snapshots. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?snapshots:Snapshot.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request for the UpdateSnapshot method.

@canonical Gcloud_pubsub_v1.Update_snapshot_request *)
module Update_snapshot_request : sig
  type t = {
    snapshot : Snapshot.t option;  (** Required. The updated snapshot object. *)
    update_mask : string option;
        (** Required. Indicates which fields in the provided snapshot to update. Must be specified and non-empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?snapshot:Snapshot.t -> ?update_mask:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

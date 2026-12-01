(** Schemas (part 9): see {!Gcloud_pubsub_v1}. *)

(** Telemetry about a [Publish] operation which may or may not be common across individual RPCs.

@canonical Gcloud_pubsub_v1.Publish_operation *)
module Publish_operation : sig
  type t = {
    hedged_attempt_count : int option;
        (** Optional. If the publisher client is using publish hedging, provides the attempt count for the hedge (starting at 1). A value of 0 indicates that the request was not hedged. *)
    publish_start_time : string option;
        (** Optional. Time at which the [publish()] call was initiated in the client library, meaning across all RPC retry attempts, see {{:https://grpc.io/docs/guides/retry/} grpc retries}. Provides a sense of the end-to-end publish duration from the client perspective, across retries. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?hedged_attempt_count:int -> ?publish_start_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Client-side telemetry about Pub/Sub requests, useful for debugging purposes. If the client opts to provide this information, it will be passed as a serialized proto in the [x-goog-pubsub-client-telemetry] header.

@canonical Gcloud_pubsub_v1.Pubsub_client_telemetry *)
module Pubsub_client_telemetry : sig
  type t = {
    publish_operation : Publish_operation.t option;
        (** Optional. Telemetry about a [Publish] operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?publish_operation:Publish_operation.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

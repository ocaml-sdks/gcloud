(** Schemas (part 15): see {!Gcloud_run_v2}. *)

(** Output only. Has the image export job finished (regardless of successful or failure).

@canonical Gcloud_run_v2.Image_export_status_export_job_state *)
module Image_export_status_export_job_state : sig
  type t =
    | EXPORT_JOB_STATE_UNSPECIFIED  (** State unspecified. *)
    | IN_PROGRESS  (** Job still in progress. *)
    | FINISHED  (** Job finished. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

module Proto2_bridge_message_set : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "This is proto2's version of MessageSet. DEPRECATED: DO NOT USE FOR NEW \
   FIELDS. If you are using editions or proto2, please make your own \
   extendable messages for your use case. If you are using proto3, please use \
   [Any] instead. MessageSet was the implementation of extensions for proto1. \
   When proto2 was introduced, extensions were implemented as a first-class \
   feature. This schema for MessageSet was meant to be a \"bridge\" solution \
   to migrate MessageSet-bearing messages from proto1 to proto2. This schema \
   has been open-sourced only to facilitate the migration of Google products \
   with MessageSet-bearing messages to open-source environments.\n\n\
   @canonical Gcloud_run_v2.Proto2_bridge_message_set"]

(** Wire-format for a Status object

@canonical Gcloud_run_v2.Util_status_proto *)
module Util_status_proto : sig
  type t = {
    canonical_code : int option;
        (** copybara:strip_begin(b/383363683) copybara:strip_end_and_replace optional int32 canonical_code = 6; *)
    code : int option;
        (** Numeric code drawn from the space specified below. Often, this is the canonical error space, and code is drawn from google3/util/task/codes.proto copybara:strip_begin(b/383363683) copybara:strip_end_and_replace optional int32 code = 1; *)
    message : string option;
        (** Detail message copybara:strip_begin(b/383363683) copybara:strip_end_and_replace optional string message = 3; *)
    message_set : Proto2_bridge_message_set.t option;
        (** message_set associates an arbitrary proto message with the status. copybara:strip_begin(b/383363683) copybara:strip_end_and_replace optional proto2.bridge.MessageSet message_set = 5;

{b Deprecated.} *)
    space : string option;
        (** copybara:strip_begin(b/383363683) Space to which this status belongs copybara:strip_end_and_replace optional string space = 2; // Space to which this status belongs *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?canonical_code:int ->
    ?code:int ->
    ?message:string ->
    ?message_set:Proto2_bridge_message_set.t ->
    ?space:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The status of an image export job.

@canonical Gcloud_run_v2.Image_export_status *)
module Image_export_status : sig
  type t = {
    export_job_state : Image_export_status_export_job_state.t option;
        (** Output only. Has the image export job finished (regardless of successful or failure). *)
    exported_image_digest : string option;
        (** The exported image ID as it will appear in Artifact Registry. *)
    status : Util_status_proto.t option;
        (** The status of the export task if done. *)
    tag : string option;
        (** The image tag as it will appear in Artifact Registry. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?export_job_state:Image_export_status_export_job_state.t ->
    ?exported_image_digest:string ->
    ?status:Util_status_proto.t ->
    ?tag:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The state of the overall export operation.

@canonical Gcloud_run_v2.Export_status_response_operation_state *)
module Export_status_response_operation_state : sig
  type t =
    | OPERATION_STATE_UNSPECIFIED  (** State unspecified. *)
    | IN_PROGRESS  (** Operation still in progress. *)
    | FINISHED  (** Operation finished. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** ExportStatusResponse contains the status of image export operation, with the status of each image export job.

@canonical Gcloud_run_v2.Export_status_response *)
module Export_status_response : sig
  type t = {
    image_export_statuses : Image_export_status.t list option;
        (** The status of each image export job. *)
    operation_id : string option;  (** The operation id. *)
    operation_state : Export_status_response_operation_state.t option;
        (** Output only. The state of the overall export operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?image_export_statuses:Image_export_status.t list ->
    ?operation_id:string ->
    ?operation_state:Export_status_response_operation_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

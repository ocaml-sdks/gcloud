(** Schemas (part 5): see {!Gcloud_pubsub_v1}. *)

(** Configuration for making inferences using arbitrary JSON payloads.

@canonical Gcloud_pubsub_v1.Unstructured_inference *)
module Unstructured_inference : sig
  type t = {
    parameters : Jsont.json Gcloud_runtime.String_map.t option;
        (** Optional. A parameters object to be included in each inference request. The parameters object is combined with the data field of the Pub/Sub message to form the inference request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?parameters:Jsont.json Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for making inference requests against Vertex AI models.

@canonical Gcloud_pubsub_v1.Ai_inference *)
module Ai_inference : sig
  type t = {
    endpoint : string option;
        (** Required. An endpoint to a Vertex AI model of the form [projects/{project}/locations/{location}/endpoints/{endpoint}] or [projects/{project}/locations/{location}/publishers/{publisher}/models/{model}]. Vertex AI API requests will be sent to this endpoint. *)
    service_account_email : string option;
        (** Optional. The service account to use to make prediction requests against endpoints. The resource creator or updater that specifies this field must have [iam.serviceAccounts.actAs] permission on the service account. If not specified, the Pub/Sub {{:https://cloud.google.com/iam/docs/service-agents} service agent}, service-\{project_number\}\@gcp-sa-pubsub.iam.gserviceaccount.com, is used. *)
    unstructured_inference : Unstructured_inference.t option;
        (** Optional. Requests and responses can be any arbitrary JSON object. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?endpoint:string ->
    ?service_account_email:string ->
    ?unstructured_inference:Unstructured_inference.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Required. Specifies the compression algorithm to use.

@canonical Gcloud_pubsub_v1.Compression_compression_algorithm *)
module Compression_compression_algorithm : sig
  type t =
    | COMPRESSION_ALGORITHM_UNSPECIFIED  (** Unspecified algorithm. *)
    | ZLIB  (** ZLIB compression. *)
    | ZSTD  (** Zstd compression. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Required. Specifies whether to compress or decompress the message.

@canonical Gcloud_pubsub_v1.Compression_compression_mode *)
module Compression_compression_mode : sig
  type t =
    | COMPRESSION_MODE_UNSPECIFIED  (** Unspecified mode. *)
    | COMPRESS  (** Compress. *)
    | DECOMPRESS  (** Decompress. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for compressing/decompressing message data using a user-specified compression algorithm.

@canonical Gcloud_pubsub_v1.Compression *)
module Compression : sig
  type t = {
    compression_algorithm : Compression_compression_algorithm.t option;
        (** Required. Specifies the compression algorithm to use. *)
    compression_mode : Compression_compression_mode.t option;
        (** Required. Specifies whether to compress or decompress the message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?compression_algorithm:Compression_compression_algorithm.t ->
    ?compression_mode:Compression_compression_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** User-defined JavaScript function that can transform or filter a Pub/Sub message.

@canonical Gcloud_pubsub_v1.Java_script_udf *)
module Java_script_udf : sig
  type t = {
    code : string option;
        (** Required. JavaScript code that contains a function [function_name] with the below signature: [/** * Transforms a Pub/Sub message. * @return {(Object)>|null)} - To * filter a message, return `null`. To transform a message return a map * with the following keys: * - (required) 'data' : {string} * - (optional) 'attributes' : {Object} * Returning empty `attributes` will remove all attributes from the * message. * * @param {(Object)>} Pub/Sub * message. Keys: * - (required) 'data' : {string} * - (required) 'attributes' : {Object} * * @param {Object} metadata - Pub/Sub message metadata. * Keys: * - (optional) 'message_id' : {string} * - (optional) 'publish_time': {string} YYYY-MM-DDTHH:MM:SSZ format * - (optional) 'ordering_key': {string} */ function (message, metadata) { }] *)
    function_name : string option;
        (** Required. Name of the JavasScript function that should applied to Pub/Sub messages. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?code:string -> ?function_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** All supported message transforms types.

@canonical Gcloud_pubsub_v1.Message_transform *)
module Message_transform : sig
  type t = {
    ai_inference : Ai_inference.t option;
        (** Optional. AI Inference. Specifies the Vertex AI endpoint that inference requests built from the Pub/Sub message data and provided parameters will be sent to. *)
    compression : Compression.t option;
        (** Optional. Compression/Decompression. *)
    disabled : bool option;
        (** Optional. If true, the transform is disabled and will not be applied to messages. Defaults to [false]. *)
    enabled : bool option;
        (** Optional. This field is deprecated, use the [disabled] field to disable transforms.

{b Deprecated.} *)
    javascript_udf : Java_script_udf.t option;
        (** Optional. JavaScript User Defined Function. If multiple JavaScriptUDF's are specified on a resource, each must have a unique [function_name]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ai_inference:Ai_inference.t ->
    ?compression:Compression.t ->
    ?disabled:bool ->
    ?enabled:bool ->
    ?javascript_udf:Java_script_udf.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A message that is published by publishers and consumed by subscribers. The message must contain either a non-empty data field or at least one attribute. Note that client libraries represent this object differently depending on the language. See the corresponding {{:https://cloud.google.com/pubsub/docs/reference/libraries} client library documentation} for more information. See {{:https://cloud.google.com/pubsub/quotas} quotas and limits} for more information about message limits.

@canonical Gcloud_pubsub_v1.Pubsub_message *)
module Pubsub_message : sig
  type t = {
    attributes : string Gcloud_runtime.String_map.t option;
        (** Optional. Attributes for this message. If this field is empty, the message must contain non-empty data. This can be used to filter messages on the subscription. *)
    data : string option;
        (** Optional. The message data field. If this field is empty, the message must contain at least one attribute. *)
    message_id : string option;
        (** ID of this message, assigned by the server when the message is published. Guaranteed to be unique within the topic. This value may be read by a subscriber that receives a [PubsubMessage] via a [Pull] call or a push delivery. It must not be populated by the publisher in a [Publish] call. *)
    ordering_key : string option;
        (** Optional. If non-empty, identifies related messages for which publish order should be respected. If a [Subscription] has [enable_message_ordering] set to [true], messages published with the same non-empty [ordering_key] value will be delivered to subscribers in the order in which they are received by the Pub/Sub system. All [PubsubMessage]s published in a given [PublishRequest] must specify the same [ordering_key] value. For more information, see {{:https://cloud.google.com/pubsub/docs/ordering} ordering messages}. *)
    publish_time : string option;
        (** The time at which the message was published, populated by the server when it receives the [Publish] call. It must not be populated by the publisher in a [Publish] call. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attributes:string Gcloud_runtime.String_map.t ->
    ?data:string ->
    ?message_id:string ->
    ?ordering_key:string ->
    ?publish_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

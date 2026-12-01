(** Schemas (part 6): see {!Gcloud_pubsub_v1}. *)

(**/**)

module Message_transform = Schemas_5.Message_transform
module Pubsub_message = Schemas_5.Pubsub_message

(**/**)

(** Configuration for reading Cloud Storage data in Avro binary format. The bytes of each object will be set to the [data] field of a Pub/Sub message.

@canonical Gcloud_pubsub_v1.Avro_format *)
module Avro_format : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. An output-only field that indicates the state of the Kinesis ingestion source.

@canonical Gcloud_pubsub_v1.Aws_kinesis_state *)
module Aws_kinesis_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE  (** Ingestion is active. *)
    | KINESIS_PERMISSION_DENIED
        (** Permission denied encountered while consuming data from Kinesis. This can happen if: - The provided [aws_role_arn] does not exist or does not have the appropriate permissions attached. - The provided [aws_role_arn] is not set up properly for Identity Federation using [gcp_service_account]. - The Pub/Sub SA is not granted the [iam.serviceAccounts.getOpenIdToken] permission on [gcp_service_account]. *)
    | PUBLISH_PERMISSION_DENIED
        (** Permission denied encountered while publishing to the topic. This can happen if the Pub/Sub SA has not been granted the {{:https://cloud.google.com/pubsub/docs/access-control#pubsub.publisher} appropriate publish permissions} *)
    | STREAM_NOT_FOUND  (** The Kinesis stream does not exist. *)
    | CONSUMER_NOT_FOUND  (** The Kinesis consumer does not exist. *)
    | CONFLICTING_REGION_CONSTRAINTS
        (** Indicates an error state where the ingestion source cannot be processed because the selected ingestion region is not permitted by the Regional Access Boundary (RAB) restrictions on the project's service account. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Ingestion settings for Amazon Kinesis Data Streams.

@canonical Gcloud_pubsub_v1.Aws_kinesis *)
module Aws_kinesis : sig
  type t = {
    aws_role_arn : string option;
        (** Required. AWS role ARN to be used for Federated Identity authentication with Kinesis. Check the Pub/Sub docs for how to set up this role and the required permissions that need to be attached to it. *)
    consumer_arn : string option;
        (** Required. The Kinesis consumer ARN to used for ingestion in Enhanced Fan-Out mode. The consumer must be already created and ready to be used. *)
    gcp_service_account : string option;
        (** Required. The GCP service account to be used for Federated Identity authentication with Kinesis (via a [AssumeRoleWithWebIdentity] call for the provided role). The [aws_role_arn] must be set up with [accounts.google.com:sub] equals to this service account number. *)
    state : Aws_kinesis_state.t option;
        (** Output only. An output-only field that indicates the state of the Kinesis ingestion source. *)
    stream_arn : string option;
        (** Required. The Kinesis stream ARN to ingest data from. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aws_role_arn:string ->
    ?consumer_arn:string ->
    ?gcp_service_account:string ->
    ?state:Aws_kinesis_state.t ->
    ?stream_arn:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. An output-only field that indicates the state of the Amazon MSK ingestion source.

@canonical Gcloud_pubsub_v1.Aws_msk_state *)
module Aws_msk_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE  (** Ingestion is active. *)
    | MSK_PERMISSION_DENIED
        (** Permission denied encountered while consuming data from Amazon MSK. *)
    | PUBLISH_PERMISSION_DENIED
        (** Permission denied encountered while publishing to the topic. *)
    | CLUSTER_NOT_FOUND  (** The provided MSK cluster wasn't found. *)
    | TOPIC_NOT_FOUND  (** The provided topic wasn't found. *)
    | CONFLICTING_REGION_CONSTRAINTS
        (** Indicates an error state where the ingestion source cannot be processed because the selected ingestion region is not permitted by the Regional Access Boundary (RAB) restrictions on the project's service account. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Ingestion settings for Amazon MSK.

@canonical Gcloud_pubsub_v1.Aws_msk *)
module Aws_msk : sig
  type t = {
    aws_role_arn : string option;
        (** Required. AWS role ARN to be used for Federated Identity authentication with Amazon MSK. Check the Pub/Sub docs for how to set up this role and the required permissions that need to be attached to it. *)
    cluster_arn : string option;
        (** Required. The Amazon Resource Name (ARN) that uniquely identifies the cluster. *)
    gcp_service_account : string option;
        (** Required. The GCP service account to be used for Federated Identity authentication with Amazon MSK (via a [AssumeRoleWithWebIdentity] call for the provided role). The [aws_role_arn] must be set up with [accounts.google.com:sub] equals to this service account number. *)
    state : Aws_msk_state.t option;
        (** Output only. An output-only field that indicates the state of the Amazon MSK ingestion source. *)
    topic : string option;
        (** Required. The name of the topic in the Amazon MSK cluster that Pub/Sub will import from. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aws_role_arn:string ->
    ?cluster_arn:string ->
    ?gcp_service_account:string ->
    ?state:Aws_msk_state.t ->
    ?topic:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. An output-only field that indicates the state of the Event Hubs ingestion source.

@canonical Gcloud_pubsub_v1.Azure_event_hubs_state *)
module Azure_event_hubs_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE  (** Ingestion is active. *)
    | EVENT_HUBS_PERMISSION_DENIED
        (** Permission denied encountered while consuming data from Event Hubs. This can happen when [client_id], or [tenant_id] are invalid. Or the right permissions haven't been granted. *)
    | PUBLISH_PERMISSION_DENIED
        (** Permission denied encountered while publishing to the topic. *)
    | NAMESPACE_NOT_FOUND
        (** The provided Event Hubs namespace couldn't be found. *)
    | EVENT_HUB_NOT_FOUND  (** The provided Event Hub couldn't be found. *)
    | SUBSCRIPTION_NOT_FOUND
        (** The provided Event Hubs subscription couldn't be found. *)
    | RESOURCE_GROUP_NOT_FOUND
        (** The provided Event Hubs resource group couldn't be found. *)
    | CONFLICTING_REGION_CONSTRAINTS
        (** Indicates an error state where the ingestion source cannot be processed because the selected ingestion region is not permitted by the Regional Access Boundary (RAB) restrictions on the project's service account. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Ingestion settings for Azure Event Hubs.

@canonical Gcloud_pubsub_v1.Azure_event_hubs *)
module Azure_event_hubs : sig
  type t = {
    client_id : string option;
        (** Optional. The client id of the Azure application that is being used to authenticate Pub/Sub. *)
    event_hub : string option;  (** Optional. The name of the Event Hub. *)
    gcp_service_account : string option;
        (** Optional. The GCP service account to be used for Federated Identity authentication. *)
    namespace : string option;
        (** Optional. The name of the Event Hubs namespace. *)
    resource_group : string option;
        (** Optional. Name of the resource group within the azure subscription. *)
    state : Azure_event_hubs_state.t option;
        (** Output only. An output-only field that indicates the state of the Event Hubs ingestion source. *)
    subscription_id : string option;
        (** Optional. The Azure subscription id. *)
    tenant_id : string option;
        (** Optional. The tenant id of the Azure application that is being used to authenticate Pub/Sub. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?client_id:string ->
    ?event_hub:string ->
    ?gcp_service_account:string ->
    ?namespace:string ->
    ?resource_group:string ->
    ?state:Azure_event_hubs_state.t ->
    ?subscription_id:string ->
    ?tenant_id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for reading Cloud Storage data written via {{:https://cloud.google.com/pubsub/docs/cloudstorage} Cloud Storage subscriptions}. The data and attributes fields of the originally exported Pub/Sub message will be restored when publishing.

@canonical Gcloud_pubsub_v1.Pub_sub_avro_format *)
module Pub_sub_avro_format : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. An output-only field that indicates the state of the Cloud Storage ingestion source.

@canonical Gcloud_pubsub_v1.Cloud_storage_state *)
module Cloud_storage_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE  (** Ingestion is active. *)
    | CLOUD_STORAGE_PERMISSION_DENIED
        (** Permission denied encountered while calling the Cloud Storage API. This can happen if the Pub/Sub SA has not been granted the {{:https://cloud.google.com/storage/docs/access-control/iam-permissions} appropriate permissions}: - storage.objects.list: to list the objects in a bucket. - storage.objects.get: to read the objects in a bucket. - storage.buckets.get: to verify the bucket exists. *)
    | PUBLISH_PERMISSION_DENIED
        (** Permission denied encountered while publishing to the topic. This can happen if the Pub/Sub SA has not been granted the {{:https://cloud.google.com/pubsub/docs/access-control#pubsub.publisher} appropriate publish permissions} *)
    | BUCKET_NOT_FOUND  (** The provided Cloud Storage bucket doesn't exist. *)
    | TOO_MANY_OBJECTS
        (** The Cloud Storage bucket has too many objects, ingestion will be paused. *)
    | CONFLICTING_REGION_CONSTRAINTS
        (** Indicates an error state where the ingestion source cannot be processed because the selected ingestion region is not permitted by the Regional Access Boundary (RAB) restrictions on the project's service account. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for reading Cloud Storage data in text format. Each line of text as specified by the delimiter will be set to the [data] field of a Pub/Sub message.

@canonical Gcloud_pubsub_v1.Text_format *)
module Text_format : sig
  type t = {
    delimiter : string option;  (** Optional. When unset, '\\n' is used. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?delimiter:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Ingestion settings for Cloud Storage.

@canonical Gcloud_pubsub_v1.Cloud_storage *)
module Cloud_storage : sig
  type t = {
    avro_format : Avro_format.t option;
        (** Optional. Data from Cloud Storage will be interpreted in Avro format. *)
    bucket : string option;
        [@ocaml.doc
          "Optional. Cloud Storage bucket. The bucket name must be without any \
           prefix like \"gs://\". See the \
           {{:https://cloud.google.com/storage/docs/buckets#naming} bucket \
           naming requirements}."]
    match_glob : string option;
        (** Optional. Glob pattern used to match objects that will be ingested. If unset, all objects will be ingested. See the {{:https://cloud.google.com/storage/docs/json_api/v1/objects/list#list-objects-and-prefixes-using-glob} supported patterns}. *)
    minimum_object_create_time : string option;
        (** Optional. Only objects with a larger or equal creation timestamp will be ingested. *)
    pubsub_avro_format : Pub_sub_avro_format.t option;
        (** Optional. It will be assumed data from Cloud Storage was written via {{:https://cloud.google.com/pubsub/docs/cloudstorage} Cloud Storage subscriptions}. *)
    state : Cloud_storage_state.t option;
        (** Output only. An output-only field that indicates the state of the Cloud Storage ingestion source. *)
    text_format : Text_format.t option;
        (** Optional. Data from Cloud Storage will be interpreted as text. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?avro_format:Avro_format.t ->
    ?bucket:string ->
    ?match_glob:string ->
    ?minimum_object_create_time:string ->
    ?pubsub_avro_format:Pub_sub_avro_format.t ->
    ?state:Cloud_storage_state.t ->
    ?text_format:Text_format.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. An output-only field that indicates the state of the Confluent Cloud ingestion source.

@canonical Gcloud_pubsub_v1.Confluent_cloud_state *)
module Confluent_cloud_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE  (** Ingestion is active. *)
    | CONFLUENT_CLOUD_PERMISSION_DENIED
        (** Permission denied encountered while consuming data from Confluent Cloud. *)
    | PUBLISH_PERMISSION_DENIED
        (** Permission denied encountered while publishing to the topic. *)
    | UNREACHABLE_BOOTSTRAP_SERVER
        (** The provided bootstrap server address is unreachable. *)
    | CLUSTER_NOT_FOUND  (** The provided cluster wasn't found. *)
    | TOPIC_NOT_FOUND  (** The provided topic wasn't found. *)
    | CONFLICTING_REGION_CONSTRAINTS
        (** Indicates an error state where the ingestion source cannot be processed because the selected ingestion region is not permitted by the Regional Access Boundary (RAB) restrictions on the project's service account. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Ingestion settings for Confluent Cloud.

@canonical Gcloud_pubsub_v1.Confluent_cloud *)
module Confluent_cloud : sig
  type t = {
    bootstrap_server : string option;
        (** Required. The address of the bootstrap server. The format is url:port. *)
    cluster_id : string option;  (** Required. The id of the cluster. *)
    gcp_service_account : string option;
        (** Required. The GCP service account to be used for Federated Identity authentication with [identity_pool_id]. *)
    identity_pool_id : string option;
        (** Required. The id of the identity pool to be used for Federated Identity authentication with Confluent Cloud. See https://docs.confluent.io/cloud/current/security/authenticate/workload-identities/identity-providers/oauth/identity-pools.html#add-oauth-identity-pools. *)
    state : Confluent_cloud_state.t option;
        (** Output only. An output-only field that indicates the state of the Confluent Cloud ingestion source. *)
    topic : string option;
        (** Required. The name of the topic in the Confluent Cloud cluster that Pub/Sub will import from. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bootstrap_server:string ->
    ?cluster_id:string ->
    ?gcp_service_account:string ->
    ?identity_pool_id:string ->
    ?state:Confluent_cloud_state.t ->
    ?topic:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The minimum severity level of Platform Logs that will be written.

@canonical Gcloud_pubsub_v1.Platform_logs_settings_severity *)
module Platform_logs_settings_severity : sig
  type t =
    | SEVERITY_UNSPECIFIED
        (** Default value. Logs level is unspecified. Logs will be disabled. *)
    | DISABLED  (** Logs will be disabled. *)
    | DEBUG  (** Debug logs and higher-severity logs will be written. *)
    | INFO  (** Info logs and higher-severity logs will be written. *)
    | WARNING  (** Warning logs and higher-severity logs will be written. *)
    | ERROR  (** Only error logs will be written. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Settings for Platform Logs produced by Pub/Sub.

@canonical Gcloud_pubsub_v1.Platform_logs_settings *)
module Platform_logs_settings : sig
  type t = {
    severity : Platform_logs_settings_severity.t option;
        (** Optional. The minimum severity level of Platform Logs that will be written. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?severity:Platform_logs_settings_severity.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Settings for an ingestion data source on a topic.

@canonical Gcloud_pubsub_v1.Ingestion_data_source_settings *)
module Ingestion_data_source_settings : sig
  type t = {
    aws_kinesis : Aws_kinesis.t option;
        (** Optional. Amazon Kinesis Data Streams. *)
    aws_msk : Aws_msk.t option;  (** Optional. Amazon MSK. *)
    azure_event_hubs : Azure_event_hubs.t option;
        (** Optional. Azure Event Hubs. *)
    cloud_storage : Cloud_storage.t option;  (** Optional. Cloud Storage. *)
    confluent_cloud : Confluent_cloud.t option;
        (** Optional. Confluent Cloud. *)
    platform_logs_settings : Platform_logs_settings.t option;
        (** Optional. Platform Logs settings. If unset, no Platform Logs will be generated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aws_kinesis:Aws_kinesis.t ->
    ?aws_msk:Aws_msk.t ->
    ?azure_event_hubs:Azure_event_hubs.t ->
    ?cloud_storage:Cloud_storage.t ->
    ?confluent_cloud:Confluent_cloud.t ->
    ?platform_logs_settings:Platform_logs_settings.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A policy constraining the storage of messages published to the topic.

@canonical Gcloud_pubsub_v1.Message_storage_policy *)
module Message_storage_policy : sig
  type t = {
    allowed_persistence_regions : string list option;
        (** Optional. A list of IDs of Google Cloud regions where messages that are published to the topic may be persisted in storage. Messages published by publishers running in non-allowed Google Cloud regions (or running outside of Google Cloud altogether) are routed for storage in one of the allowed regions. An empty list means that no regions are allowed, and is not a valid configuration. *)
    enforce_in_transit : bool option;
        (** Optional. If true, [allowed_persistence_regions] is also used to enforce in-transit guarantees for messages. That is, Pub/Sub will fail Publish operations on this topic and subscribe operations on any subscription attached to this topic in any region that is not in [allowed_persistence_regions]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allowed_persistence_regions:string list ->
    ?enforce_in_transit:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The encoding of messages validated against [schema].

@canonical Gcloud_pubsub_v1.Schema_settings_encoding *)
module Schema_settings_encoding : sig
  type t =
    | ENCODING_UNSPECIFIED  (** Unspecified *)
    | JSON  (** JSON encoding *)
    | BINARY
        (** Binary encoding, as defined by the schema type. For some schema types, binary encoding may not be available. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Settings for validating messages published against a schema.

@canonical Gcloud_pubsub_v1.Schema_settings *)
module Schema_settings : sig
  type t = {
    encoding : Schema_settings_encoding.t option;
        (** Optional. The encoding of messages validated against [schema]. *)
    first_revision_id : string option;
        (** Optional. The minimum (inclusive) revision allowed for validating messages. If empty or not present, allow any revision to be validated against last_revision or any revision created before. *)
    last_revision_id : string option;
        (** Optional. The maximum (inclusive) revision allowed for validating messages. If empty or not present, allow any revision to be validated against first_revision or any revision created after. *)
    schema : string option;
        (** Required. The name of the schema that messages published should be validated against. Format is [projects/{project}/schemas/{schema}]. The value of this field will be [_deleted-schema_] if the schema has been deleted. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?encoding:Schema_settings_encoding.t ->
    ?first_revision_id:string ->
    ?last_revision_id:string ->
    ?schema:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. An output-only field indicating the state of the topic.

@canonical Gcloud_pubsub_v1.Topic_state *)
module Topic_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE  (** The topic does not have any persistent errors. *)
    | INGESTION_RESOURCE_ERROR
        (** Ingestion from the data source has encountered a permanent error. See the more detailed error state in the corresponding ingestion source configuration. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A topic resource.

@canonical Gcloud_pubsub_v1.Topic *)
module Topic : sig
  type t = {
    ingestion_data_source_settings : Ingestion_data_source_settings.t option;
        (** Optional. Settings for ingestion from a data source into this topic. *)
    kms_key_name : string option;
        (** Optional. The resource name of the Cloud KMS CryptoKey to be used to protect access to messages published on this topic. The expected format is [projects/*/locations/*/keyRings/*/cryptoKeys/*]. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. See {{:https://cloud.google.com/pubsub/docs/labels} Creating and managing labels}. *)
    message_retention_duration : string option;
        (** Optional. Indicates the minimum duration to retain a message after it is published to the topic. If this field is set, messages published to the topic in the last [message_retention_duration] are always available to subscribers. For instance, it allows any attached subscription to {{:https://cloud.google.com/pubsub/docs/replay-overview#seek_to_a_time} seek to a timestamp} that is up to [message_retention_duration] in the past. If this field is not set, message retention is controlled by settings on individual subscriptions. Cannot be more than 31 days or less than 10 minutes. *)
    message_storage_policy : Message_storage_policy.t option;
        (** Optional. Policy constraining the set of Google Cloud Platform regions where messages published to the topic may be stored. If not present, then no constraints are in effect. *)
    message_transforms : Message_transform.t list option;
        (** Optional. Transforms to be applied to messages published to the topic. Transforms are applied in the order specified. *)
    name : string option;
        [@ocaml.doc
          "Required. Identifier. The name of the topic. It must have the \
           format [\"projects/{project}/topics/{topic}\"]. [{topic}] must \
           start with a letter, and contain only letters ([[A-Za-z]]), numbers \
           ([[0-9]]), dashes ([-]), underscores ([_]), periods ([.]), tildes \
           ([~]), plus ([+]) or percent signs ([%]). It must be between 3 and \
           255 characters in length, and it must not start with [\"goog\"]."]
    satisfies_pzs : bool option;
        (** Optional. Reserved for future use. This field is set only in responses from the server; it is ignored if it is set in any requests. *)
    schema_settings : Schema_settings.t option;
        (** Optional. Settings for validating messages published against a schema. *)
    state : Topic_state.t option;
        (** Output only. An output-only field indicating the state of the topic. *)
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
    ?ingestion_data_source_settings:Ingestion_data_source_settings.t ->
    ?kms_key_name:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?message_retention_duration:string ->
    ?message_storage_policy:Message_storage_policy.t ->
    ?message_transforms:Message_transform.t list ->
    ?name:string ->
    ?satisfies_pzs:bool ->
    ?schema_settings:Schema_settings.t ->
    ?state:Topic_state.t ->
    ?tags:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response for the [ListTopics] method.

@canonical Gcloud_pubsub_v1.List_topics_response *)
module List_topics_response : sig
  type t = {
    next_page_token : string option;
        (** Optional. If not empty, indicates that there may be more topics that match the request; this value should be passed in a new [ListTopicsRequest]. *)
    topics : Topic.t list option;  (** Optional. The resulting topics. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?topics:Topic.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request for the Publish method.

@canonical Gcloud_pubsub_v1.Publish_request *)
module Publish_request : sig
  type t = {
    messages : Pubsub_message.t list option;
        (** Required. The messages to publish. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?messages:Pubsub_message.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response for the [Publish] method.

@canonical Gcloud_pubsub_v1.Publish_response *)
module Publish_response : sig
  type t = {
    message_ids : string list option;
        (** Optional. The server-assigned ID of each published message, in the same order as the messages in the request. IDs are guaranteed to be unique within the topic. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?message_ids:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request for the UpdateTopic method.

@canonical Gcloud_pubsub_v1.Update_topic_request *)
module Update_topic_request : sig
  type t = {
    topic : Topic.t option;  (** Required. The updated topic object. *)
    update_mask : string option;
        [@ocaml.doc
          "Required. Indicates which fields in the provided topic to update. \
           Must be specified and non-empty. Note that if [update_mask] \
           contains \"message_storage_policy\" but the \
           [message_storage_policy] is not set in the [topic] provided above, \
           then the updated value is determined by the policy configured at \
           the project or organization level."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?topic:Topic.t -> ?update_mask:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

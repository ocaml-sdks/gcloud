(** Schemas (part 4): see {!Gcloud_pubsub_v1}. *)

(**/**)

module Message_transform = Schemas_5.Message_transform
module Pubsub_message = Schemas_5.Pubsub_message

(**/**)

(** Request for the Acknowledge method.

@canonical Gcloud_pubsub_v1.Acknowledge_request *)
module Acknowledge_request : sig
  type t = {
    ack_ids : string list option;
        (** Required. The acknowledgment ID for the messages being acknowledged that was returned by the Pub/Sub system in the [Pull] response. Must not be empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ack_ids:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Information about an associated {{:https://cloud.google.com/bigquery/docs/analytics-hub-manage-subscriptions} Analytics Hub subscription}.

@canonical Gcloud_pubsub_v1.Analytics_hub_subscription_info *)
module Analytics_hub_subscription_info : sig
  type t = {
    listing : string option;
        [@ocaml.doc
          "Optional. The name of the associated Analytics Hub listing \
           resource. Pattern: \
           \"projects/\\{project\\}/locations/\\{location\\}/dataExchanges/\\{data_exchange\\}/listings/\\{listing\\}\""]
    subscription : string option;
        [@ocaml.doc
          "Optional. The name of the associated Analytics Hub subscription \
           resource. Pattern: \
           \"projects/\\{project\\}/locations/\\{location\\}/subscriptions/\\{subscription\\}\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?listing:string -> ?subscription:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for writing message data in Avro format. Message payloads and metadata will be written to files as an Avro binary.

@canonical Gcloud_pubsub_v1.Avro_config *)
module Avro_config : sig
  type t = {
    use_topic_schema : bool option;
        (** Optional. When true, the output Cloud Storage file will be serialized using the topic schema, if it exists. *)
    write_metadata : bool option;
        (** Optional. When true, write the subscription name, message_id, publish_time, attributes, and ordering_key as additional fields in the output. The subscription name, message_id, and publish_time fields are put in their own fields while all other message properties other than data (for example, an ordering_key, if present) are added as entries in the attributes map. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?use_topic_schema:bool -> ?write_metadata:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. An output-only field that indicates whether or not the subscription can receive messages.

@canonical Gcloud_pubsub_v1.Big_query_config_state *)
module Big_query_config_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE  (** The subscription can actively send messages to BigQuery *)
    | PERMISSION_DENIED
        (** Cannot write to the BigQuery table because of permission denied errors. This can happen if - Pub/Sub SA has not been granted the {{:https://cloud.google.com/pubsub/docs/create-subscription#assign_bigquery_service_account} appropriate BigQuery IAM permissions} - bigquery.googleapis.com API is not enabled for the project ({{:https://cloud.google.com/service-usage/docs/enable-disable} instructions}) *)
    | NOT_FOUND
        (** Cannot write to the BigQuery table because it does not exist. *)
    | SCHEMA_MISMATCH
        (** Cannot write to the BigQuery table due to a schema mismatch. *)
    | IN_TRANSIT_LOCATION_RESTRICTION
        (** Cannot write to the destination because enforce_in_transit is set to true and the destination locations are not in the allowed regions. *)
    | VERTEX_AI_LOCATION_RESTRICTION
        (** Cannot write to the BigQuery table because the table is not in the same location as where Vertex AI models used in [message_transform]s are deployed. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for a BigQuery subscription.

@canonical Gcloud_pubsub_v1.Big_query_config *)
module Big_query_config : sig
  type t = {
    drop_unknown_fields : bool option;
        (** Optional. If true and [use_topic_schema] is true, drops any fields that are part of the topic schema that are not part of the BigQuery table schema when writing to BigQuery. Otherwise, the schemas must be kept in sync and any messages with extra fields are not written and remain in the subscription's backlog. If true and [use_table_schema] is true, drops any fields in the message that are not part of the BigQuery table schema when writing to BigQuery. Otherwise, the write to BigQuery will fail. *)
    service_account_email : string option;
        (** Optional. The service account to use to write to BigQuery. The subscription creator or updater that specifies this field must have [iam.serviceAccounts.actAs] permission on the service account. If not specified, the Pub/Sub {{:https://cloud.google.com/iam/docs/service-agents} service agent}, service-\{project_number\}\@gcp-sa-pubsub.iam.gserviceaccount.com, is used. *)
    state : Big_query_config_state.t option;
        (** Output only. An output-only field that indicates whether or not the subscription can receive messages. *)
    table : string option;
        (** Optional. The name of the table to which to write data, of the form \{projectId\}.\{datasetId\}.\{tableId\} *)
    use_table_schema : bool option;
        (** Optional. When true, use the BigQuery table's schema as the columns to write to in BigQuery. [use_table_schema] and [use_topic_schema] cannot be enabled at the same time. *)
    use_topic_schema : bool option;
        (** Optional. When true, use the topic's schema as the columns to write to in BigQuery, if it exists. [use_topic_schema] and [use_table_schema] cannot be enabled at the same time. *)
    write_metadata : bool option;
        (** Optional. When true, write the subscription name, message_id, publish_time, attributes, and ordering_key to additional columns in the table. The subscription name, message_id, and publish_time fields are put in their own columns while all other message properties (other than data) are written to a JSON object in the attributes column. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?drop_unknown_fields:bool ->
    ?service_account_email:string ->
    ?state:Big_query_config_state.t ->
    ?table:string ->
    ?use_table_schema:bool ->
    ?use_topic_schema:bool ->
    ?write_metadata:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Row key definition based on fields from the message.

@canonical Gcloud_pubsub_v1.Delimited_key *)
module Delimited_key : sig
  type t = {
    delimiter : string option;
        (** Optional. Byte sequence used to delimit concatenated fields. Must be specified if multiple key fields are used. The delimiter must contain at least 1 character and at most 50 characters. *)
    key_fields : string list option;
        (** Required. The key fields to construct from the row key. The fields must be present in the message as a top-level field, i.e. JSON path expressions will not traverse into nested objects. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?delimiter:string -> ?key_fields:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Row key definition that reads the input message fields based on the field names of the table's structured row key (\{$universe.dns_names.final_documentation_domain\}/bigtable/docs/manage-row-key-schemas). Note that if the field is nullable in the structured row key, then it need not be present in the message; null will be used instead.

@canonical Gcloud_pubsub_v1.Row_key_schema *)
module Row_key_schema : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for writing a Pub/Sub message to a Bigtable row with a user-defined key and writing to column families. If this field is set: - The subscription messages must be formatted as JSON. - The row key mapping is configured in the [key_definition] section. - The top-level fields will be written either: - By default, they will be written to the [data] column family with the field name as the column qualifier. - But if the field name matches an existing column family (except for the default [data] column), then that field will be written to that column family, either as a scalar or its next level nested fields if it's a JSON object. - The cell timestamp will be the message publish timestamp. If the field is not set, the default behavior is to write: - row key: subscription name, message ID hash, and message ID delimited by [#]. - columns: message bytes written to a single column family [data] with an empty-string column qualifier. - cell timestamp: the message publish timestamp.

@canonical Gcloud_pubsub_v1.Column_family_mapping *)
module Column_family_mapping : sig
  type t = {
    delimited_key : Delimited_key.t option;
        (** Optional. If set, the row key is constructed from the given key fields and delimiter. All key fields must be present in the message; otherwise, the message remains in the subscription backlog. *)
    row_key_schema : Row_key_schema.t option;
        (** Optional. If set, the row key is constructed from the field names of the table's structured row key (\{$universe.dns_names.final_documentation_domain\}/bigtable/docs/manage-row-key-schemas). Note that if the field is nullable in the structured row key, then it need not be present in the message; null will be used instead. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?delimited_key:Delimited_key.t ->
    ?row_key_schema:Row_key_schema.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. An output-only field that indicates whether or not the subscription can receive messages.

@canonical Gcloud_pubsub_v1.Bigtable_config_state *)
module Bigtable_config_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE  (** The subscription can actively send messages to Bigtable. *)
    | NOT_FOUND
        (** Unused in the current implementation. Placeholder for future use. *)
    | APP_PROFILE_MISCONFIGURED
        (** Unused in the current implementation. Placeholder for future use. *)
    | PERMISSION_DENIED
        (** Cannot write to Bigtable because of permission denied errors. This can happen if: - The Bigtable instance, table, or app profile does not exist. - The Pub/Sub service agent has not been granted the appropriate Bigtable IAM permission bigtable.tables.mutateRows - The bigtable.googleapis.com API is not enabled for the project (instructions) *)
    | SCHEMA_MISMATCH
        (** Cannot write to Bigtable because of a missing column family ([data]), or if there is no structured row key for the subscription name + message ID, if because the app profile is not configured for single-cluster routing. *)
    | IN_TRANSIT_LOCATION_RESTRICTION
        (** Cannot write to the destination because enforce_in_transit is set to true and the destination locations are not in the allowed regions. *)
    | VERTEX_AI_LOCATION_RESTRICTION
        (** Cannot write to Bigtable because the table is not in the same location as where Vertex AI models used in [message_transform]s are deployed. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for a Bigtable subscription, which will write a Pub/Sub message to a Bigtable row. See the ColumnFamilyMapping documentation below for details on how the row keys and columns will be written.

@canonical Gcloud_pubsub_v1.Bigtable_config *)
module Bigtable_config : sig
  type t = {
    app_profile_id : string option;
        [@ocaml.doc
          "Optional. The app profile to use for the Bigtable writes. If not \
           specified, the \"default\" application profile will be used. The \
           app profile must use single-cluster routing."]
    column_family_mapping : Column_family_mapping.t option;
        (** Optional. Configuration that allows writing row keys and/or columns based on fields in the input message. The input message format must be JSON if this field is set. *)
    service_account_email : string option;
        (** Optional. The service account to use to write to Bigtable. The subscription creator or updater that specifies this field must have [iam.serviceAccounts.actAs] permission on the service account. If not specified, the Pub/Sub {{:https://cloud.google.com/iam/docs/service-agents} service agent}, service-\{project_number\}\@gcp-sa-pubsub.iam.gserviceaccount.com, is used. *)
    state : Bigtable_config_state.t option;
        (** Output only. An output-only field that indicates whether or not the subscription can receive messages. *)
    table : string option;
        (** Optional. The unique name of the table to write messages to. Values are of the form [projects//instances//tables/]. *)
    write_metadata : bool option;
        (** Optional. When true, write the subscription name, message_id, publish_time, attributes, and ordering_key to additional columns in the table under the pubsub_metadata column family. The subscription name, message_id, and publish_time fields are put in their own columns while all other message properties (other than data) are written to a JSON object in the attributes column. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?app_profile_id:string ->
    ?column_family_mapping:Column_family_mapping.t ->
    ?service_account_email:string ->
    ?state:Bigtable_config_state.t ->
    ?table:string ->
    ?write_metadata:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. An output-only field that indicates whether or not the subscription can receive messages.

@canonical Gcloud_pubsub_v1.Cloud_storage_config_state *)
module Cloud_storage_config_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE
        (** The subscription can actively send messages to Cloud Storage. *)
    | PERMISSION_DENIED
        (** Cannot write to the Cloud Storage bucket because of permission denied errors. *)
    | NOT_FOUND
        (** Cannot write to the Cloud Storage bucket because it does not exist. *)
    | IN_TRANSIT_LOCATION_RESTRICTION
        (** Cannot write to the destination because enforce_in_transit is set to true and the destination locations are not in the allowed regions. *)
    | SCHEMA_MISMATCH
        (** Cannot write to the Cloud Storage bucket due to an incompatibility between the topic schema and subscription settings. *)
    | VERTEX_AI_LOCATION_RESTRICTION
        (** Cannot write to the Cloud Storage bucket because the bucket is not in the same location as where Vertex AI models used in [message_transform]s are deployed. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for writing message data in text format. Message payloads will be written to files as raw text, separated by a newline.

@canonical Gcloud_pubsub_v1.Text_config *)
module Text_config : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for a Cloud Storage subscription.

@canonical Gcloud_pubsub_v1.Cloud_storage_config *)
module Cloud_storage_config : sig
  type t = {
    avro_config : Avro_config.t option;
        (** Optional. If set, message data will be written to Cloud Storage in Avro format. *)
    bucket : string option;
        [@ocaml.doc
          "Required. User-provided name for the Cloud Storage bucket. The \
           bucket must be created by the user. The bucket name must be without \
           any prefix like \"gs://\". See the \\[bucket naming requirements\\] \
           (https://cloud.google.com/storage/docs/buckets#naming)."]
    filename_datetime_format : string option;
        (** Optional. User-provided format string specifying how to represent datetimes in Cloud Storage filenames. See the {{:https://cloud.google.com/pubsub/docs/create-cloudstorage-subscription#file_names} datetime format guidance}. *)
    filename_prefix : string option;
        (** Optional. User-provided prefix for Cloud Storage filename. See the {{:https://cloud.google.com/storage/docs/objects#naming} object naming requirements}. *)
    filename_suffix : string option;
        [@ocaml.doc
          "Optional. User-provided suffix for Cloud Storage filename. See the \
           {{:https://cloud.google.com/storage/docs/objects#naming} object \
           naming requirements}. Must not end in \"/\"."]
    max_bytes : int64 option;
        (** Optional. The maximum bytes that can be written to a Cloud Storage file before a new file is created. Min 1 KB, max 10 GiB. The max_bytes limit may be exceeded in cases where messages are larger than the limit. *)
    max_duration : string option;
        (** Optional. The maximum duration that can elapse before a new Cloud Storage file is created. Min 1 minute, max 10 minutes, default 5 minutes. May not exceed the subscription's acknowledgment deadline. *)
    max_messages : int64 option;
        (** Optional. The maximum number of messages that can be written to a Cloud Storage file before a new file is created. Min 1000 messages. *)
    service_account_email : string option;
        (** Optional. The service account to use to write to Cloud Storage. The subscription creator or updater that specifies this field must have [iam.serviceAccounts.actAs] permission on the service account. If not specified, the Pub/Sub {{:https://cloud.google.com/iam/docs/service-agents} service agent}, service-\{project_number\}\@gcp-sa-pubsub.iam.gserviceaccount.com, is used. *)
    state : Cloud_storage_config_state.t option;
        (** Output only. An output-only field that indicates whether or not the subscription can receive messages. *)
    text_config : Text_config.t option;
        (** Optional. If set, message data will be written to Cloud Storage in text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?avro_config:Avro_config.t ->
    ?bucket:string ->
    ?filename_datetime_format:string ->
    ?filename_prefix:string ->
    ?filename_suffix:string ->
    ?max_bytes:int64 ->
    ?max_duration:string ->
    ?max_messages:int64 ->
    ?service_account_email:string ->
    ?state:Cloud_storage_config_state.t ->
    ?text_config:Text_config.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Dead lettering is done on a best effort basis. The same message might be dead lettered multiple times. If validation on any of the fields fails at subscription creation/updation, the create/update subscription request will fail.

@canonical Gcloud_pubsub_v1.Dead_letter_policy *)
module Dead_letter_policy : sig
  type t = {
    dead_letter_topic : string option;
        (** Optional. The name of the topic to which dead letter messages should be published. Format is [projects/{project}/topics/{topic}].The Pub/Sub service account associated with the enclosing subscription's parent project (i.e., service-\{project_number\}\@gcp-sa-pubsub.iam.gserviceaccount.com) must have permission to Publish() to this topic. The operation will fail if the topic does not exist. Users should ensure that there is a subscription attached to this topic since messages published to a topic with no subscriptions are lost. *)
    max_delivery_attempts : int option;
        (** Optional. The maximum number of delivery attempts for any message. The value must be between 5 and 100. The number of delivery attempts is defined as 1 + (the sum of number of NACKs and number of times the acknowledgment deadline has been exceeded for the message). A NACK is any call to ModifyAckDeadline with a 0 deadline. Note that client libraries may automatically extend ack_deadlines. This field will be honored on a best effort basis. If this parameter is 0, a default value of 5 is used. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dead_letter_topic:string -> ?max_delivery_attempts:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response for the DetachSubscription method. Reserved for future use.

@canonical Gcloud_pubsub_v1.Detach_subscription_response *)
module Detach_subscription_response : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A policy that specifies the conditions for resource expiration (i.e., automatic resource deletion).

@canonical Gcloud_pubsub_v1.Expiration_policy *)
module Expiration_policy : sig
  type t = {
    ttl : string option;
        [@ocaml.doc
          "Optional. Specifies the \"time-to-live\" duration for an associated \
           resource. The resource expires if it is not active for a period of \
           [ttl]. The definition of \"activity\" depends on the type of the \
           associated resource. The minimum and maximum allowed values for \
           [ttl] depend on the type of the associated resource, as well. If \
           [ttl] is not set, the associated resource never expires."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ttl:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Sets the [data] field as the HTTP body for delivery.

@canonical Gcloud_pubsub_v1.No_wrapper *)
module No_wrapper : sig
  type t = {
    write_metadata : bool option;
        (** Optional. When true, writes the Pub/Sub message metadata to [x-goog-pubsub-:] headers of the HTTP request. Writes the Pub/Sub message attributes to [:] headers of the HTTP request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?write_metadata:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Contains information needed for generating an {{:https://developers.google.com/identity/protocols/OpenIDConnect} OpenID Connect token}.

@canonical Gcloud_pubsub_v1.Oidc_token *)
module Oidc_token : sig
  type t = {
    audience : string option;
        (** Optional. Audience to be used when generating OIDC token. The audience claim identifies the recipients that the JWT is intended for. The audience value is a single case-sensitive string. Having multiple values (array) for the audience field is not supported. More info about the OIDC JWT token audience here: https://tools.ietf.org/html/rfc7519#section-4.1.3 Note: if not specified, the Push endpoint URL will be used. *)
    service_account_email : string option;
        (** Optional. {{:https://cloud.google.com/iam/docs/service-accounts} Service account email} used for generating the OIDC token. For more information on setting up authentication, see {{:https://cloud.google.com/pubsub/docs/push} Push subscriptions}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?audience:string -> ?service_account_email:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The payload to the push endpoint is in the form of the JSON representation of a {{:https://cloud.google.com/pubsub/docs/reference/rpc/google.pubsub.v1#pubsubmessage} PubsubMessage}.

@canonical Gcloud_pubsub_v1.Pubsub_wrapper *)
module Pubsub_wrapper : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for a push delivery endpoint.

@canonical Gcloud_pubsub_v1.Push_config *)
module Push_config : sig
  type t = {
    attributes : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. Endpoint configuration attributes that can be used to \
           control different aspects of the message delivery. The only \
           currently supported attribute is [x-goog-version], which you can \
           use to change the format of the pushed message. This attribute \
           indicates the version of the data expected by the endpoint. This \
           controls the shape of the pushed message (i.e., its fields and \
           metadata). If not present during the [CreateSubscription] call, it \
           will default to the version of the Pub/Sub API used to make such \
           call. If not present in a [ModifyPushConfig] call, its value will \
           not be changed. [GetSubscription] calls will always return a valid \
           version, even if the subscription was created without this \
           attribute. The only supported values for the [x-goog-version] \
           attribute are: * [v1beta1]: uses the push format defined in the \
           v1beta1 Pub/Sub API. * [v1] or [v1beta2]: uses the push format \
           defined in the v1 Pub/Sub API. For example: [attributes { \
           \"x-goog-version\": \"v1\" }]"]
    no_wrapper : No_wrapper.t option;
        (** Optional. When set, the payload to the push endpoint is not wrapped. *)
    oidc_token : Oidc_token.t option;
        (** Optional. If specified, Pub/Sub will generate and attach an OIDC JWT token as an [Authorization] header in the HTTP request for every pushed message. *)
    pubsub_wrapper : Pubsub_wrapper.t option;
        (** Optional. When set, the payload to the push endpoint is in the form of the JSON representation of a {{:https://cloud.google.com/pubsub/docs/reference/rpc/google.pubsub.v1#pubsubmessage} PubsubMessage}. *)
    push_endpoint : string option;
        (** Optional. A URL locating the endpoint to which messages should be pushed. For example, a Webhook endpoint might use [https://example.com/push]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attributes:string Gcloud_runtime.String_map.t ->
    ?no_wrapper:No_wrapper.t ->
    ?oidc_token:Oidc_token.t ->
    ?pubsub_wrapper:Pubsub_wrapper.t ->
    ?push_endpoint:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A policy that specifies how Pub/Sub retries message delivery. Retry delay will be exponential based on provided minimum and maximum backoffs. https://en.wikipedia.org/wiki/Exponential_backoff. RetryPolicy will be triggered on NACKs or acknowledgment deadline exceeded events for a given message. Retry Policy is implemented on a best effort basis. At times, the delay between consecutive deliveries may not match the configuration. That is, delay can be more or less than configured backoff.

@canonical Gcloud_pubsub_v1.Retry_policy *)
module Retry_policy : sig
  type t = {
    maximum_backoff : string option;
        (** Optional. The maximum delay between consecutive deliveries of a given message. Value should be between 0 and 600 seconds. Defaults to 600 seconds. *)
    minimum_backoff : string option;
        (** Optional. The minimum delay between consecutive deliveries of a given message. Value should be between 0 and 600 seconds. Defaults to 10 seconds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?maximum_backoff:string -> ?minimum_backoff:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. An output-only field indicating whether or not the subscription can receive messages.

@canonical Gcloud_pubsub_v1.Subscription_state *)
module Subscription_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE  (** The subscription can actively receive messages *)
    | RESOURCE_ERROR
        (** The subscription cannot receive messages because of an error with the resource to which it pushes messages. See the more detailed error state in the corresponding configuration. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A subscription resource. If none of [push_config], [bigquery_config], [cloud_storage_config], or [bigtable_config] is set, then the subscriber will pull and ack messages using API methods. At most one of these fields may be set.

@canonical Gcloud_pubsub_v1.Subscription *)
module Subscription : sig
  type t = {
    ack_deadline_seconds : int option;
        (** Optional. The approximate amount of time (on a best-effort basis) Pub/Sub waits for the subscriber to acknowledge receipt before resending the message. In the interval after the message is delivered and before it is acknowledged, it is considered to be {e outstanding}. During that time period, the message will not be redelivered (on a best-effort basis). For pull subscriptions, this value is used as the initial value for the ack deadline. To override this value for a given message, call [ModifyAckDeadline] with the corresponding [ack_id] if using non-streaming pull or send the [ack_id] in a [StreamingModifyAckDeadlineRequest] if using streaming pull. The minimum custom deadline you can specify is 10 seconds. The maximum custom deadline you can specify is 600 seconds (10 minutes). If this parameter is 0, a default value of 10 seconds is used. For push delivery, this value is also used to set the request timeout for the call to the push endpoint. If the subscriber never acknowledges the message, the Pub/Sub system will eventually redeliver the message. *)
    analytics_hub_subscription_info : Analytics_hub_subscription_info.t option;
        (** Output only. Information about the associated Analytics Hub subscription. Only set if the subscription is created by Analytics Hub. *)
    bigquery_config : Big_query_config.t option;
        (** Optional. If delivery to BigQuery is used with this subscription, this field is used to configure it. *)
    bigtable_config : Bigtable_config.t option;
        (** Optional. If delivery to Bigtable is used with this subscription, this field is used to configure it. *)
    cloud_storage_config : Cloud_storage_config.t option;
        (** Optional. If delivery to Google Cloud Storage is used with this subscription, this field is used to configure it. *)
    dead_letter_policy : Dead_letter_policy.t option;
        (** Optional. A policy that specifies the conditions for dead lettering messages in this subscription. If dead_letter_policy is not set, dead lettering is disabled. The Pub/Sub service account associated with this subscriptions's parent project (i.e., service-\{project_number\}\@gcp-sa-pubsub.iam.gserviceaccount.com) must have permission to Acknowledge() messages on this subscription. *)
    detached : bool option;
        (** Optional. Indicates whether the subscription is detached from its topic. Detached subscriptions don't receive messages from their topic and don't retain any backlog. [Pull] and [StreamingPull] requests will return FAILED_PRECONDITION. If the subscription is a push subscription, pushes to the endpoint will not be made. *)
    enable_exactly_once_delivery : bool option;
        (** Optional. If true, Pub/Sub provides the following guarantees for the delivery of a message with a given value of [message_id] on this subscription: * The message sent to a subscriber is guaranteed not to be resent before the message's acknowledgment deadline expires. * An acknowledged message will not be resent to a subscriber. Note that subscribers may still receive multiple copies of a message when [enable_exactly_once_delivery] is true if the message was published multiple times by a publisher client. These copies are considered distinct by Pub/Sub and have distinct [message_id] values. *)
    enable_message_ordering : bool option;
        (** Optional. If true, messages published with the same [ordering_key] in [PubsubMessage] will be delivered to the subscribers in the order in which they are received by the Pub/Sub system. Otherwise, they may be delivered in any order. *)
    expiration_policy : Expiration_policy.t option;
        (** Optional. A policy that specifies the conditions for this subscription's expiration. A subscription is considered active as long as any connected subscriber is successfully consuming messages from the subscription or is issuing operations on the subscription. If [expiration_policy] is not set, a {e default policy} with [ttl] of 31 days will be used. The minimum allowed value for [expiration_policy.ttl] is 1 day. If [expiration_policy] is set, but [expiration_policy.ttl] is not set, the subscription never expires. *)
    filter : string option;
        (** Optional. An expression written in the Pub/Sub {{:https://cloud.google.com/pubsub/docs/filtering} filter language}. If non-empty, then only [PubsubMessage]s whose [attributes] field matches the filter are delivered on this subscription. If empty, then no messages are filtered out. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. See {{:https://cloud.google.com/pubsub/docs/labels} Creating and managing labels}. *)
    message_retention_duration : string option;
        (** Optional. How long to retain unacknowledged messages in the subscription's backlog, from the moment a message is published. If [retain_acked_messages] is true, then this also configures the retention of acknowledged messages, and thus configures how far back in time a [Seek] can be done. Defaults to 7 days. Cannot be more than 31 days or less than 10 minutes. *)
    message_transforms : Message_transform.t list option;
        (** Optional. Transforms to be applied to messages before they are delivered to subscribers. Transforms are applied in the order specified. *)
    name : string option;
        [@ocaml.doc
          "Required. Identifier. The name of the subscription. It must have \
           the format [\"projects/{project}/subscriptions/{subscription}\"]. \
           [{subscription}] must start with a letter, and contain only letters \
           ([[A-Za-z]]), numbers ([[0-9]]), dashes ([-]), underscores ([_]), \
           periods ([.]), tildes ([~]), plus ([+]) or percent signs ([%]). It \
           must be between 3 and 255 characters in length, and it must not \
           start with [\"goog\"]."]
    push_config : Push_config.t option;
        (** Optional. If push delivery is used with this subscription, this field is used to configure it. *)
    retain_acked_messages : bool option;
        (** Optional. Indicates whether to retain acknowledged messages. If true, then messages are not expunged from the subscription's backlog, even if they are acknowledged, until they fall out of the [message_retention_duration] window. This must be true if you would like to {{:https://cloud.google.com/pubsub/docs/replay-overview#seek_to_a_time} [Seek] to a timestamp} in the past to replay previously-acknowledged messages. *)
    retry_policy : Retry_policy.t option;
        (** Optional. A policy that specifies how Pub/Sub retries message delivery for this subscription. If not set, the default retry policy is applied. This generally implies that messages will be retried as soon as possible for healthy subscribers. RetryPolicy will be triggered on NACKs or acknowledgment deadline exceeded events for a given message. *)
    state : Subscription_state.t option;
        (** Output only. An output-only field indicating whether or not the subscription can receive messages. *)
    tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. Input only. Immutable. Tag keys/values directly bound to \
           this resource. For example: \"123/environment\": \"production\", \
           \"123/costCenter\": \"marketing\" See \
           https://\\{$universe.dns_names.final_documentation_domain\\}/pubsub/docs/tags \
           for more information on using tags with Pub/Sub resources."]
    topic : string option;
        (** Required. The name of the topic from which this subscription is receiving messages. Format is [projects/{project}/topics/{topic}]. The value of this field will be [_deleted-topic_] if the topic has been deleted. *)
    topic_message_retention_duration : string option;
        (** Output only. Indicates the minimum duration for which a message is retained after it is published to the subscription's topic. If this field is set, messages published to the subscription's topic in the last [topic_message_retention_duration] are always available to subscribers. See the [message_retention_duration] field in [Topic]. This field is set only in responses from the server; it is ignored if it is set in any requests. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ack_deadline_seconds:int ->
    ?analytics_hub_subscription_info:Analytics_hub_subscription_info.t ->
    ?bigquery_config:Big_query_config.t ->
    ?bigtable_config:Bigtable_config.t ->
    ?cloud_storage_config:Cloud_storage_config.t ->
    ?dead_letter_policy:Dead_letter_policy.t ->
    ?detached:bool ->
    ?enable_exactly_once_delivery:bool ->
    ?enable_message_ordering:bool ->
    ?expiration_policy:Expiration_policy.t ->
    ?filter:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?message_retention_duration:string ->
    ?message_transforms:Message_transform.t list ->
    ?name:string ->
    ?push_config:Push_config.t ->
    ?retain_acked_messages:bool ->
    ?retry_policy:Retry_policy.t ->
    ?state:Subscription_state.t ->
    ?tags:string Gcloud_runtime.String_map.t ->
    ?topic:string ->
    ?topic_message_retention_duration:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response for the [ListSubscriptions] method.

@canonical Gcloud_pubsub_v1.List_subscriptions_response *)
module List_subscriptions_response : sig
  type t = {
    next_page_token : string option;
        (** Optional. If not empty, indicates that there may be more subscriptions that match the request; this value should be passed in a new [ListSubscriptionsRequest] to get more subscriptions. *)
    subscriptions : Subscription.t list option;
        (** Optional. The subscriptions that match the request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string -> ?subscriptions:Subscription.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request for the ModifyAckDeadline method.

@canonical Gcloud_pubsub_v1.Modify_ack_deadline_request *)
module Modify_ack_deadline_request : sig
  type t = {
    ack_deadline_seconds : int option;
        (** Required. The new ack deadline with respect to the time this request was sent to the Pub/Sub system. For example, if the value is 10, the new ack deadline will expire 10 seconds after the [ModifyAckDeadline] call was made. Specifying zero might immediately make the message available for delivery to another subscriber client. This typically results in an increase in the rate of message redeliveries (that is, duplicates). The minimum deadline you can specify is 0 seconds. The maximum deadline you can specify in a single request is 600 seconds (10 minutes). *)
    ack_ids : string list option;  (** Required. List of acknowledgment IDs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ack_deadline_seconds:int -> ?ack_ids:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request for the ModifyPushConfig method.

@canonical Gcloud_pubsub_v1.Modify_push_config_request *)
module Modify_push_config_request : sig
  type t = {
    push_config : Push_config.t option;
        (** Required. The push configuration for future deliveries. An empty [pushConfig] indicates that the Pub/Sub system should stop pushing messages from the given subscription and allow messages to be pulled and acknowledged - effectively pausing the subscription if [Pull] or [StreamingPull] is not called. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?push_config:Push_config.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request for the [Pull] method.

@canonical Gcloud_pubsub_v1.Pull_request *)
module Pull_request : sig
  type t = {
    max_messages : int option;
        (** Required. The maximum number of messages to return for this request. Must be a positive integer. The Pub/Sub system may return fewer than the number specified. *)
    return_immediately : bool option;
        (** Optional. If this field set to true, the system will respond immediately even if it there are no messages available to return in the [Pull] response. Otherwise, the system may wait (for a bounded amount of time) until at least one message is available, rather than returning no messages. Warning: setting this field to [true] is discouraged because it adversely impacts the performance of [Pull] operations. We recommend that users do not set this field.

{b Deprecated.} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?max_messages:int -> ?return_immediately:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A message and its corresponding acknowledgment ID.

@canonical Gcloud_pubsub_v1.Received_message *)
module Received_message : sig
  type t = {
    ack_id : string option;
        (** Optional. This ID can be used to acknowledge the received message. *)
    delivery_attempt : int option;
        (** Optional. The approximate number of times that Pub/Sub has attempted to deliver the associated message to a subscriber. More precisely, this is 1 + (number of NACKs) + (number of ack_deadline exceeds) for this message. A NACK is any call to ModifyAckDeadline with a 0 deadline. An ack_deadline exceeds event is whenever a message is not acknowledged within ack_deadline. Note that ack_deadline is initially Subscription.ackDeadlineSeconds, but may get extended automatically by the client library. Upon the first delivery of a given message, [delivery_attempt] will have a value of 1. The value is calculated at best effort and is approximate. If a DeadLetterPolicy is not set on the subscription, this will be 0. *)
    message : Pubsub_message.t option;  (** Optional. The message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ack_id:string ->
    ?delivery_attempt:int ->
    ?message:Pubsub_message.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response for the [Pull] method.

@canonical Gcloud_pubsub_v1.Pull_response *)
module Pull_response : sig
  type t = {
    received_messages : Received_message.t list option;
        (** Optional. Received Pub/Sub messages. The list will be empty if there are no more messages available in the backlog, or if no messages could be returned before the request timeout. For JSON, the response can be entirely empty. The Pub/Sub system may return fewer than the [maxMessages] requested even if there are more messages available in the backlog. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?received_messages:Received_message.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request for the [Seek] method.

@canonical Gcloud_pubsub_v1.Seek_request *)
module Seek_request : sig
  type t = {
    snapshot : string option;
        (** Optional. The snapshot to seek to. The snapshot's topic must be the same as that of the provided subscription. Format is [projects/{project}/snapshots/{snap}]. *)
    time : string option;
        (** Optional. The time to seek to. Messages retained in the subscription that were published before this time are marked as acknowledged, and messages retained in the subscription that were published after this time are marked as unacknowledged. Note that this operation affects only those messages retained in the subscription (configured by the combination of [message_retention_duration] and [retain_acked_messages]). For example, if [time] corresponds to a point before the message retention window (or to a point before the system's notion of the subscription creation time), only retained messages will be marked as unacknowledged, and already-expunged messages will not be restored. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?snapshot:string -> ?time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response for the [Seek] method (this response is empty).

@canonical Gcloud_pubsub_v1.Seek_response *)
module Seek_response : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Request for the UpdateSubscription method.

@canonical Gcloud_pubsub_v1.Update_subscription_request *)
module Update_subscription_request : sig
  type t = {
    subscription : Subscription.t option;
        (** Required. The updated subscription object. *)
    update_mask : string option;
        (** Required. Indicates which fields in the provided subscription to update. Must be specified and non-empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?subscription:Subscription.t -> ?update_mask:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 3): see {!Gcloud_secretmanager_v1}. *)

(**/**)

module Secret_payload = Schemas_2.Secret_payload

(**/**)

(** Request message for SecretManagerService.AddSecretVersion.

@canonical Gcloud_secretmanager_v1.Add_secret_version_request *)
module Add_secret_version_request : sig
  type t = {
    payload : Secret_payload.t option;
        (** Required. The secret payload of the SecretVersion. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?payload:Secret_payload.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The log type that this config enables.

@canonical Gcloud_secretmanager_v1.Audit_log_config_log_type *)
module Audit_log_config_log_type : sig
  type t =
    | LOG_TYPE_UNSPECIFIED  (** Default case. Should never be this. *)
    | ADMIN_READ  (** Admin reads. Example: CloudIAM getIamPolicy *)
    | DATA_WRITE  (** Data writes. Example: CloudSQL Users create *)
    | DATA_READ  (** Data reads. Example: CloudSQL Users list *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

module Audit_log_config : sig
  type t = {
    exempted_members : string list option;
        (** Specifies the identities that do not cause logging for this type of permission. Follows the same format of Binding.members. *)
    log_type : Audit_log_config_log_type.t option;
        (** The log type that this config enables. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?exempted_members:string list ->
    ?log_type:Audit_log_config_log_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Provides the configuration for logging a type of permissions. Example: \\{ \
   \"audit_log_configs\": \\[ \\{ \"log_type\": \"DATA_READ\", \
   \"exempted_members\": \\[ \"user:jose\\@example.com\" \\] \\}, \\{ \
   \"log_type\": \"DATA_WRITE\" \\} \\] \\} This enables 'DATA_READ' and \
   'DATA_WRITE' logging, while exempting jose\\@example.com from DATA_READ \
   logging.\n\n\
   @canonical Gcloud_secretmanager_v1.Audit_log_config"]

module Audit_config : sig
  type t = {
    audit_log_configs : Audit_log_config.t list option;
        (** The configuration for logging of each type of permission. *)
    service : string option;
        (** Specifies a service that will be enabled for audit logging. For example, [storage.googleapis.com], [cloudsql.googleapis.com]. [allServices] is a special value that covers all services. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?audit_log_configs:Audit_log_config.t list -> ?service:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Specifies the audit configuration for a service. The configuration \
   determines which permission types are logged, and what identities, if any, \
   are exempted from logging. An AuditConfig must have one or more \
   AuditLogConfigs. If there are AuditConfigs for both [allServices] and a \
   specific service, the union of the two AuditConfigs is used for that \
   service: the log_types specified in each AuditConfig are enabled, and the \
   exempted_members in each AuditLogConfig are exempted. Example Policy with \
   multiple AuditConfigs: \\{ \"audit_configs\": \\[ \\{ \"service\": \
   \"allServices\", \"audit_log_configs\": \\[ \\{ \"log_type\": \
   \"DATA_READ\", \"exempted_members\": \\[ \"user:jose\\@example.com\" \\] \
   \\}, \\{ \"log_type\": \"DATA_WRITE\" \\}, \\{ \"log_type\": \"ADMIN_READ\" \
   \\} \\] \\}, \\{ \"service\": \"sampleservice.googleapis.com\", \
   \"audit_log_configs\": \\[ \\{ \"log_type\": \"DATA_READ\" \\}, \\{ \
   \"log_type\": \"DATA_WRITE\", \"exempted_members\": \\[ \
   \"user:aliya\\@example.com\" \\] \\} \\] \\} \\] \\} For sampleservice, \
   this policy enables DATA_READ, DATA_WRITE and ADMIN_READ logging. It also \
   exempts [jose@example.com] from DATA_READ logging, and [aliya@example.com] \
   from DATA_WRITE logging.\n\n\
   @canonical Gcloud_secretmanager_v1.Audit_config"]

(** Configuration for encrypting secret payloads using customer-managed encryption keys (CMEK).

@canonical Gcloud_secretmanager_v1.Customer_managed_encryption *)
module Customer_managed_encryption : sig
  type t = {
    kms_key_name : string option;
        (** Required. The resource name of the Cloud KMS CryptoKey used to encrypt secret payloads. For secrets using the UserManaged replication policy type, Cloud KMS CryptoKeys must reside in the same location as the replica location. For secrets using the Automatic replication policy type, Cloud KMS CryptoKeys must reside in [global]. The expected format is [projects/*/locations/*/keyRings/*/cryptoKeys/*]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?kms_key_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A replication policy that replicates the Secret payload without any restrictions.

@canonical Gcloud_secretmanager_v1.Automatic *)
module Automatic : sig
  type t = {
    customer_managed_encryption : Customer_managed_encryption.t option;
        (** Optional. The customer-managed encryption configuration of the Secret. If no configuration is provided, Google-managed default encryption is used. Updates to the Secret encryption configuration only apply to SecretVersions added afterwards. They do not apply retroactively to existing SecretVersions. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?customer_managed_encryption:Customer_managed_encryption.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

module Expr : sig
  type t = {
    description : string option;
        (** Optional. Description of the expression. This is a longer text which describes the expression, e.g. when hovered over it in a UI. *)
    expression : string option;
        (** Textual representation of an expression in Common Expression Language syntax. *)
    location : string option;
        (** Optional. String indicating the location of the expression for error reporting, e.g. a file name and a position in the file. *)
    title : string option;
        (** Optional. Title for the expression, i.e. a short string describing its purpose. This can be used e.g. in UIs which allow to enter the expression. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?expression:string ->
    ?location:string ->
    ?title:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Represents a textual expression in the Common Expression Language (CEL) \
   syntax. CEL is a C-like expression language. The syntax and semantics of \
   CEL are documented at https://github.com/google/cel-spec. Example \
   (Comparison): title: \"Summary size limit\" description: \"Determines if a \
   summary is less than 100 chars\" expression: \"document.summary.size() < \
   100\" Example (Equality): title: \"Requestor is owner\" description: \
   \"Determines if requestor is the document owner\" expression: \
   \"document.owner == request.auth.claims.email\" Example (Logic): title: \
   \"Public documents\" description: \"Determine whether the document should \
   be publicly visible\" expression: \"document.type != 'private' && \
   document.type != 'internal'\" Example (Data Manipulation): title: \
   \"Notification string\" description: \"Create a notification string with a \
   timestamp.\" expression: \"'New message received at ' + \
   string(document.create_time)\" The exact variables and functions that may \
   be referenced within an expression are determined by the service that \
   evaluates it. See the service documentation for additional information.\n\n\
   @canonical Gcloud_secretmanager_v1.Expr"]

(** Associates [members], or principals, with a [role].

@canonical Gcloud_secretmanager_v1.Binding *)
module Binding : sig
  type t = {
    condition : Expr.t option;
        (** The condition that is associated with this binding. If the condition evaluates to [true], then this binding applies to the current request. If the condition evaluates to [false], then this binding does not apply to the current request. However, a different role binding might grant the same role to one or more of the principals in this binding. To learn which resources support conditions in their IAM policies, see the {{:https://cloud.google.com/iam/help/conditions/resource-policies} IAM documentation}. *)
    members : string list option;
        (** Specifies the principals requesting access for a Google Cloud resource. [members] can have the following values: * [allUsers]: A special identifier that represents anyone who is on the internet; with or without a Google account. * [allAuthenticatedUsers]: A special identifier that represents anyone who is authenticated with a Google account or a service account. Does not include identities that come from external identity providers (IdPs) through identity federation. * [user:{emailid}]: An email address that represents a specific Google account. For example, [alice@example.com] . * [serviceAccount:{emailid}]: An email address that represents a Google service account. For example, [my-other-app@appspot.gserviceaccount.com]. * [serviceAccount:{projectid}.svc.id.goog[{namespace}/{kubernetes-sa}]]: An identifier for a {{:https://cloud.google.com/kubernetes-engine/docs/how-to/kubernetes-service-accounts} Kubernetes service account}. For example, [my-project.svc.id.goog[my-namespace/my-kubernetes-sa]]. * [group:{emailid}]: An email address that represents a Google group. For example, [admins@example.com]. * [domain:{domain}]: The G Suite domain (primary) that represents all the users of that domain. For example, [google.com] or [example.com]. * [principal://iam.googleapis.com/locations/global/workforcePools/{pool_id}/subject/{subject_attribute_value}]: A single identity in a workforce identity pool. * [principalSet://iam.googleapis.com/locations/global/workforcePools/{pool_id}/group/{group_id}]: All workforce identities in a group. * [principalSet://iam.googleapis.com/locations/global/workforcePools/{pool_id}/attribute.{attribute_name}/{attribute_value}]: All workforce identities with a specific attribute value. * [principalSet://iam.googleapis.com/locations/global/workforcePools/{pool_id}/*]: All identities in a workforce identity pool. * [principal://iam.googleapis.com/projects/{project_number}/locations/global/workloadIdentityPools/{pool_id}/subject/{subject_attribute_value}]: A single identity in a workload identity pool. * [principalSet://iam.googleapis.com/projects/{project_number}/locations/global/workloadIdentityPools/{pool_id}/group/{group_id}]: A workload identity pool group. * [principalSet://iam.googleapis.com/projects/{project_number}/locations/global/workloadIdentityPools/{pool_id}/attribute.{attribute_name}/{attribute_value}]: All identities in a workload identity pool with a certain attribute. * [principalSet://iam.googleapis.com/projects/{project_number}/locations/global/workloadIdentityPools/{pool_id}/*]: All identities in a workload identity pool. * [deleted:user:{emailid}?uid={uniqueid}]: An email address (plus unique identifier) representing a user that has been recently deleted. For example, [alice@example.com?uid=123456789012345678901]. If the user is recovered, this value reverts to [user:{emailid}] and the recovered user retains the role in the binding. * [deleted:serviceAccount:{emailid}?uid={uniqueid}]: An email address (plus unique identifier) representing a service account that has been recently deleted. For example, [my-other-app@appspot.gserviceaccount.com?uid=123456789012345678901]. If the service account is undeleted, this value reverts to [serviceAccount:{emailid}] and the undeleted service account retains the role in the binding. * [deleted:group:{emailid}?uid={uniqueid}]: An email address (plus unique identifier) representing a Google group that has been recently deleted. For example, [admins@example.com?uid=123456789012345678901]. If the group is recovered, this value reverts to [group:{emailid}] and the recovered group retains the role in the binding. * [deleted:principal://iam.googleapis.com/locations/global/workforcePools/{pool_id}/subject/{subject_attribute_value}]: Deleted single identity in a workforce identity pool. For example, [deleted:principal://iam.googleapis.com/locations/global/workforcePools/my-pool-id/subject/my-subject-attribute-value]. *)
    role : string option;
        (** Role that is assigned to the list of [members], or principals. For example, [roles/viewer], [roles/editor], or [roles/owner]. For an overview of the IAM roles and permissions, see the {{:https://cloud.google.com/iam/docs/roles-overview} IAM documentation}. For a list of the available pre-defined roles, see {{:https://cloud.google.com/iam/docs/understanding-roles} here}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?condition:Expr.t -> ?members:string list -> ?role:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** These are the credentials required for Cloud SQL DB for Single user Managed Rotation.

@canonical Gcloud_secretmanager_v1.Cloud_sql_single_user_credentials *)
module Cloud_sql_single_user_credentials : sig
  type t = {
    instance_id : string option;
        (** Required. Instance ID of the Cloud SQL instance. *)
    password : string option;
        (** Optional. Password of the Cloud SQL instance. If this is not provided, a random password will be generated. *)
    username : string option;
        (** Required. Username of the Cloud SQL instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_id:string -> ?password:string -> ?username:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A generic empty message that you can re-use to avoid defining duplicated empty messages in your APIs. A typical example is to use it as the request or the response type of an API method. For instance: service Foo \{ rpc Bar(google.protobuf.Empty) returns (google.protobuf.Empty); \}

@canonical Gcloud_secretmanager_v1.Empty *)
module Empty : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Request message for SecretManagerService.EnableManagedRotation.

@canonical Gcloud_secretmanager_v1.Enable_managed_rotation_request *)
module Enable_managed_rotation_request : sig
  type t = {
    cloud_sql_single_user_credentials :
      Cloud_sql_single_user_credentials.t option;
        (** Credentials required for Cloud SQL DB for Single user Managed Rotation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cloud_sql_single_user_credentials:Cloud_sql_single_user_credentials.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output-only policy member strings of a Google Cloud resource's built-in identity.

@canonical Gcloud_secretmanager_v1.Resource_policy_member *)
module Resource_policy_member : sig
  type t = {
    iam_policy_name_principal : string option;
        (** Output only. IAM policy binding member referring to a Google Cloud resource by user-assigned name (https://google.aip.dev/122). If a resource is deleted and recreated with the same name, the binding will be applicable to the new resource. Example: [principal://parametermanager.googleapis.com/projects/12345/name/locations/us-central1-a/parameters/my-parameter] *)
    iam_policy_uid_principal : string option;
        (** Output only. IAM policy binding member referring to a Google Cloud resource by system-assigned unique identifier (https://google.aip.dev/148#uid). If a resource is deleted and recreated with the same name, the binding will not be applicable to the new resource Example: [principal://parametermanager.googleapis.com/projects/12345/uid/locations/us-central1-a/parameters/a918fed5] *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?iam_policy_name_principal:string ->
    ?iam_policy_uid_principal:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a Replica for this Secret.

@canonical Gcloud_secretmanager_v1.Replica *)
module Replica : sig
  type t = {
    customer_managed_encryption : Customer_managed_encryption.t option;
        (** Optional. The customer-managed encryption configuration of the User-Managed Replica. If no configuration is provided, Google-managed default encryption is used. Updates to the Secret encryption configuration only apply to SecretVersions added afterwards. They do not apply retroactively to existing SecretVersions. *)
    location : string option;
        [@ocaml.doc
          "The canonical IDs of the location to replicate data. For example: \
           [\"us-east1\"]."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?customer_managed_encryption:Customer_managed_encryption.t ->
    ?location:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A replication policy that replicates the Secret payload into the locations specified in Replication.UserManaged.replicas

@canonical Gcloud_secretmanager_v1.User_managed *)
module User_managed : sig
  type t = {
    replicas : Replica.t list option;
        (** Required. The list of Replicas for this Secret. Cannot be empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?replicas:Replica.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A policy that defines the replication and encryption configuration of data.

@canonical Gcloud_secretmanager_v1.Replication *)
module Replication : sig
  type t = {
    automatic : Automatic.t option;
        (** The Secret will automatically be replicated without any restrictions. *)
    user_managed : User_managed.t option;
        (** The Secret will only be replicated into the locations specified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?automatic:Automatic.t -> ?user_managed:User_managed.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The [Status] type defines a logical error model that is suitable for different programming environments, including REST APIs and RPC APIs. It is used by {{:https://github.com/grpc} gRPC}. Each [Status] message contains three pieces of data: error code, error message, and error details. You can find out more about this error model and how to work with it in the {{:https://cloud.google.com/apis/design/errors} API Design Guide}.

@canonical Gcloud_secretmanager_v1.Status *)
module Status : sig
  type t = {
    code : int option;
        (** The status code, which should be an enum value of google.rpc.Code. *)
    details : Jsont.json Gcloud_runtime.String_map.t list option;
        (** A list of messages that carry the error details. There is a common set of message types for APIs to use. *)
    message : string option;
        (** A developer-facing error message, which should be in English. Any user-facing error message should be localized and sent in the google.rpc.Status.details field, or localized by the client. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:int ->
    ?details:Jsont.json Gcloud_runtime.String_map.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Indicates whether the Managed Rotation is active or not.

@canonical Gcloud_secretmanager_v1.Managed_rotation_status_state *)
module Managed_rotation_status_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Not specified. This value is unused and invalid. *)
    | ACTIVE  (** Indicates that the Managed rotation is ACTIVE. *)
    | INACTIVE  (** Indicates that the Managed rotation is INACTIVE. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents the status of a managed rotation. This is applicable only to Typed Secrets. It indicates whether the rotation is active and any errors that may have occurred during the asynchronous managed rotation.

@canonical Gcloud_secretmanager_v1.Managed_rotation_status *)
module Managed_rotation_status : sig
  type t = {
    error : Status.t option;
        (** Output only. Displays customer-facing issues that occurred during an asynchronous managed rotation. For example, if there are some permission errors. *)
    state : Managed_rotation_status_state.t option;
        (** Output only. Indicates whether the Managed Rotation is active or not. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error:Status.t -> ?state:Managed_rotation_status_state.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The rotation time and period for a Secret. At next_rotation_time, Secret Manager will send a Pub/Sub notification to the topics configured on the Secret. Secret.topics must be set to configure rotation.

@canonical Gcloud_secretmanager_v1.Rotation *)
module Rotation : sig
  type t = {
    managed_rotation_status : Managed_rotation_status.t option;
        (** Output only. The current status of the managed rotation. This field is only applicable to Typed Secrets. This field is set by the service and cannot be set by the user. *)
    next_rotation_time : string option;
        (** Optional. Timestamp in UTC at which the Secret is scheduled to rotate. Cannot be set to less than 300s (5 min) in the future and at most 3153600000s (100 years). next_rotation_time MUST be set if rotation_period is set. *)
    rotation_period : string option;
        (** Input only. The Duration between rotation notifications. Must be in seconds and at least 3600s (1h) and at most 3153600000s (100 years). If rotation_period is set, next_rotation_time must be set. next_rotation_time will be advanced by this period when the service automatically sends rotation notifications. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?managed_rotation_status:Managed_rotation_status.t ->
    ?next_rotation_time:string ->
    ?rotation_period:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Immutable. This defines the type of the secret. Enforces certain structural requirements on the SecretVersions. For secret of type UNSPECIFIED, the SecretVersions can be of any type.

@canonical Gcloud_secretmanager_v1.Secret_secret_type *)
module Secret_secret_type : sig
  type t =
    | SECRET_TYPE_UNSPECIFIED
        (** Applicable to all secrets which do not have any restriction on the SecretVersions. *)
    | CLOUD_SQL_DB_CREDENTIALS
        (** Applicable to secrets which are used for the managed rotation feature for Cloud SQL Single User. *)
    | ACCESS_KEY
        (** Applicable to secrets where the payload contains an access key. *)
    | CERTIFICATE
        (** Applicable to secrets where the payload contains a certificate. *)
    | OTHER_DB_CREDENTIALS
        (** Applicable to secrets where the payload contains database credentials. *)
    | OTHER
        (** Applicable to secrets whose type doesn't belong to any of the above defined types. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A Pub/Sub topic which Secret Manager will publish to when control plane events occur on this secret.

@canonical Gcloud_secretmanager_v1.Topic *)
module Topic : sig
  type t = {
    name : string option;
        (** Identifier. The resource name of the Pub/Sub topic that will be published to, in the following format: [projects/*/topics/*]. For publication to succeed, the Secret Manager service agent must have the [pubsub.topic.publish] permission on the topic. The Pub/Sub Publisher role ([roles/pubsub.publisher]) includes this permission. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A Secret is a logical secret whose value and versions can be accessed. A Secret is made up of zero or more SecretVersions that represent the secret data.

@canonical Gcloud_secretmanager_v1.Secret *)
module Secret : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Optional. Custom metadata about the secret. Annotations are distinct from various forms of labels. Annotations exist to allow client tools to store their own state information without requiring a database. Annotation keys must be between 1 and 63 characters long, have a UTF-8 encoding of maximum 128 bytes, begin and end with an alphanumeric character (\[a-z0-9A-Z\]), and may have dashes (-), underscores (_), dots (.), and alphanumerics in between these symbols. The total size of annotation keys and values must be less than 16KiB. *)
    create_time : string option;
        (** Output only. The time at which the Secret was created. *)
    customer_managed_encryption : Customer_managed_encryption.t option;
        (** Optional. The customer-managed encryption configuration of the regionalized secrets. If no configuration is provided, Google-managed default encryption is used. Updates to the Secret encryption configuration only apply to SecretVersions added afterwards. They do not apply retroactively to existing SecretVersions. *)
    etag : string option;  (** Optional. Etag of the currently stored Secret. *)
    expire_time : string option;
        (** Optional. Timestamp in UTC when the Secret is scheduled to expire. This is always provided on output, regardless of what was sent on input. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** The labels assigned to this Secret. Label keys must be between 1 and 63 characters long, have a UTF-8 encoding of maximum 128 bytes, and must conform to the following PCRE regular expression: [\\p{Ll}\\p{Lo}{0,62}] Label values must be between 0 and 63 characters long, have a UTF-8 encoding of maximum 128 bytes, and must conform to the following PCRE regular expression: [[\\p{Ll}\\p{Lo}\\p{N}_-]{0,63}] No more than 64 labels can be assigned to a given resource. *)
    name : string option;
        (** Output only. The resource name of the Secret in the format [projects/*/secrets/*]. *)
    policy_member : Resource_policy_member.t option;
        (** Output only. Defines the policy member for the secret. This will be used to check if the caller has the permission to perform certain operations on the typed secret. *)
    replication : Replication.t option;
        (** Optional. Immutable. The replication policy of the secret data attached to the Secret. The replication policy cannot be changed after the Secret has been created. *)
    rotation : Rotation.t option;
        (** Optional. Rotation policy attached to the Secret. May be excluded if there is no rotation policy. *)
    secret_type : Secret_secret_type.t option;
        (** Optional. Immutable. This defines the type of the secret. Enforces certain structural requirements on the SecretVersions. For secret of type UNSPECIFIED, the SecretVersions can be of any type. *)
    tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. Input only. Immutable. Mapping of Tag keys/values \
           directly bound to this resource. For example: \"123/environment\": \
           \"production\", \"123/costCenter\": \"marketing\" Tags are used to \
           organize and group resources. Tags can be used to control policy \
           evaluation for the resource."]
    topics : Topic.t list option;
        (** Optional. A list of up to 10 Pub/Sub topics to which messages are published when control plane operations are called on the secret or its versions. *)
    ttl : string option;  (** Input only. The TTL for the Secret. *)
    version_aliases : int64 Gcloud_runtime.String_map.t option;
        (** Optional. Mapping from version alias to version name. A version alias is a string with a maximum length of 63 characters and can contain uppercase and lowercase letters, numerals, and the hyphen ([-]) and underscore ('_') characters. An alias string must start with a letter and cannot be the string 'latest' or 'NEW'. No more than 50 aliases can be assigned to a given secret. Version-Alias pairs will be viewable via GetSecret and modifiable via UpdateSecret. Access by alias is only be supported on GetSecretVersion and AccessSecretVersion. *)
    version_destroy_ttl : string option;
        (** Optional. Secret Version TTL after destruction request This is a part of the Delayed secret version destroy feature. For secret with TTL>0, version destruction doesn't happen immediately on calling destroy instead the version goes to a disabled state and destruction happens after the TTL expires. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?create_time:string ->
    ?customer_managed_encryption:Customer_managed_encryption.t ->
    ?etag:string ->
    ?expire_time:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?name:string ->
    ?policy_member:Resource_policy_member.t ->
    ?replication:Replication.t ->
    ?rotation:Rotation.t ->
    ?secret_type:Secret_secret_type.t ->
    ?tags:string Gcloud_runtime.String_map.t ->
    ?topics:Topic.t list ->
    ?ttl:string ->
    ?version_aliases:int64 Gcloud_runtime.String_map.t ->
    ?version_destroy_ttl:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for SecretManagerService.ListSecrets.

@canonical Gcloud_secretmanager_v1.List_secrets_response *)
module List_secrets_response : sig
  type t = {
    next_page_token : string option;
        (** A token to retrieve the next page of results. Pass this value in ListSecretsRequest.page_token to retrieve the next page. *)
    secrets : Secret.t list option;
        (** The list of Secrets sorted in reverse by create_time (newest first). *)
    total_size : int option;
        (** The total number of Secrets but 0 when the ListSecretsRequest.filter field is set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?secrets:Secret.t list ->
    ?total_size:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

module Policy : sig
  type t = {
    audit_configs : Audit_config.t list option;
        (** Specifies cloud audit logging configuration for this policy. *)
    bindings : Binding.t list option;
        (** Associates a list of [members], or principals, with a [role]. Optionally, may specify a [condition] that determines how and when the [bindings] are applied. Each of the [bindings] must contain at least one principal. The [bindings] in a [Policy] can refer to up to 1,500 principals; up to 250 of these principals can be Google groups. Each occurrence of a principal counts towards these limits. For example, if the [bindings] grant 50 different roles to [user:alice@example.com], and not to any other principal, then you can add another 1,450 principals to the [bindings] in the [Policy]. *)
    etag : string option;
        (** [etag] is used for optimistic concurrency control as a way to help prevent simultaneous updates of a policy from overwriting each other. It is strongly suggested that systems make use of the [etag] in the read-modify-write cycle to perform policy updates in order to avoid race conditions: An [etag] is returned in the response to [getIamPolicy], and systems are expected to put that etag in the request to [setIamPolicy] to ensure that their change will be applied to the same version of the policy. {b Important:} If you use IAM Conditions, you must include the [etag] field whenever you call [setIamPolicy]. If you omit this field, then IAM allows you to overwrite a version [3] policy with a version [1] policy, and all of the conditions in the version [3] policy are lost. *)
    version : int option;
        (** Specifies the format of the policy. Valid values are [0], [1], and [3]. Requests that specify an invalid value are rejected. Any operation that affects conditional role bindings must specify version [3]. This requirement applies to the following operations: * Getting a policy that includes a conditional role binding * Adding a conditional role binding to a policy * Changing a conditional role binding in a policy * Removing any role binding, with or without a condition, from a policy that includes conditions {b Important:} If you use IAM Conditions, you must include the [etag] field whenever you call [setIamPolicy]. If you omit this field, then IAM allows you to overwrite a version [3] policy with a version [1] policy, and all of the conditions in the version [3] policy are lost. If a policy does not include any conditions, operations on that policy may specify any valid version or leave the field unset. To learn which resources support conditions in their IAM policies, see the {{:https://cloud.google.com/iam/help/conditions/resource-policies} IAM documentation}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?audit_configs:Audit_config.t list ->
    ?bindings:Binding.t list ->
    ?etag:string ->
    ?version:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "An Identity and Access Management (IAM) policy, which specifies access \
   controls for Google Cloud resources. A [Policy] is a collection of \
   [bindings]. A [binding] binds one or more [members], or principals, to a \
   single [role]. Principals can be user accounts, service accounts, Google \
   groups, and domains (such as G Suite). A [role] is a named list of \
   permissions; each [role] can be an IAM predefined role or a user-created \
   custom role. For some types of Google Cloud resources, a [binding] can also \
   specify a [condition], which is a logical expression that allows access to \
   a resource only if the expression evaluates to [true]. A condition can add \
   constraints based on attributes of the request, the resource, or both. To \
   learn which resources support conditions in their IAM policies, see the \
   {{:https://cloud.google.com/iam/help/conditions/resource-policies} IAM \
   documentation}. {b JSON example:} [{ \"bindings\": [ { \"role\": \
   \"roles/resourcemanager.organizationAdmin\", \"members\": [ \
   \"user:mike@example.com\", \"group:admins@example.com\", \
   \"domain:google.com\", \
   \"serviceAccount:my-project-id@appspot.gserviceaccount.com\" ] }, { \
   \"role\": \"roles/resourcemanager.organizationViewer\", \"members\": [ \
   \"user:eve@example.com\" ], \"condition\": { \"title\": \"expirable \
   access\", \"description\": \"Does not grant access after Sep 2020\", \
   \"expression\": \"request.time < timestamp('2020-10-01T00:00:00.000Z')\", } \
   } ], \"etag\": \"BwWWja0YfJA=\", \"version\": 3 }] {b YAML example:} \
   [bindings: - members: - user:mike@example.com - group:admins@example.com - \
   domain:google.com - \
   serviceAccount:my-project-id@appspot.gserviceaccount.com role: \
   roles/resourcemanager.organizationAdmin - members: - user:eve@example.com \
   role: roles/resourcemanager.organizationViewer condition: title: expirable \
   access description: Does not grant access after Sep 2020 expression: \
   request.time < timestamp('2020-10-01T00:00:00.000Z') etag: BwWWja0YfJA= \
   version: 3] For a description of IAM and its features, see the \
   {{:https://cloud.google.com/iam/docs/} IAM documentation}.\n\n\
   @canonical Gcloud_secretmanager_v1.Policy"]

(** Request message for SecretManagerService.RotateSecret.

@canonical Gcloud_secretmanager_v1.Rotate_secret_request *)
module Rotate_secret_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Request message for [SetIamPolicy] method.

@canonical Gcloud_secretmanager_v1.Set_iam_policy_request *)
module Set_iam_policy_request : sig
  type t = {
    policy : Policy.t option;
        (** REQUIRED: The complete policy to be applied to the [resource]. The size of the policy is limited to a few 10s of KB. An empty policy is a valid policy but certain Google Cloud services (such as Projects) might reject them. *)
    update_mask : string option;
        [@ocaml.doc
          "OPTIONAL: A FieldMask specifying which fields of the policy to \
           modify. Only the fields in the mask will be modified. If no mask is \
           provided, the following default mask is used: [paths: \"bindings, \
           etag\"]"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?policy:Policy.t -> ?update_mask:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request message for [TestIamPermissions] method.

@canonical Gcloud_secretmanager_v1.Test_iam_permissions_request *)
module Test_iam_permissions_request : sig
  type t = {
    permissions : string list option;
        (** The set of permissions to check for the [resource]. Permissions with wildcards (such as [*] or [storage.*]) are not allowed. For more information see {{:https://cloud.google.com/iam/docs/overview#permissions} IAM Overview}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?permissions:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response message for [TestIamPermissions] method.

@canonical Gcloud_secretmanager_v1.Test_iam_permissions_response *)
module Test_iam_permissions_response : sig
  type t = {
    permissions : string list option;
        (** A subset of [TestPermissionsRequest.permissions] that the caller is allowed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?permissions:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

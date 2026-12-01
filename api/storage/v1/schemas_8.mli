(** Schemas (part 8): see {!Gcloud_storage_v1}. *)

(**/**)

module Bucket_access_control = Schemas_4.Bucket_access_control
module Object_access_control = Schemas_9.Object_access_control

(**/**)

(** The bucket's Autoclass configuration.

@canonical Gcloud_storage_v1.Bucket_autoclass *)
module Bucket_autoclass : sig
  type t = {
    enabled : bool option;
        (** Whether or not Autoclass is enabled on this bucket *)
    terminal_storage_class : string option;
        (** The storage class that objects in the bucket eventually transition to if they are not read for a certain length of time. Valid values are NEARLINE and ARCHIVE. *)
    terminal_storage_class_update_time : string option;
        [@ocaml.doc
          "A date and time in RFC 3339 format representing the time of the \
           most recent update to \"terminalStorageClass\"."]
    toggle_time : string option;
        [@ocaml.doc
          "A date and time in RFC 3339 format representing the instant at \
           which \"enabled\" was last toggled."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enabled:bool ->
    ?terminal_storage_class:string ->
    ?terminal_storage_class_update_time:string ->
    ?toggle_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's billing configuration.

@canonical Gcloud_storage_v1.Bucket_billing *)
module Bucket_billing : sig
  type t = {
    requester_pays : bool option;
        (** When set to true, Requester Pays is enabled for this bucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?requester_pays:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [cors] member of {!Gcloud_storage_v1.Bucket.t}.

@canonical Gcloud_storage_v1.Bucket_cors_item *)
module Bucket_cors_item : sig
  type t = {
    max_age_seconds : int option;
        (** The value, in seconds, to return in the  Access-Control-Max-Age header used in preflight responses. *)
    method_ : string list option;
        [@ocaml.doc
          "The list of HTTP methods on which to include CORS response headers, \
           (GET, OPTIONS, POST, etc) Note: \"*\" is permitted in the list of \
           methods, and means \"any method\"."]
    origin : string list option;
        [@ocaml.doc
          "The list of Origins eligible to receive CORS response headers. \
           Note: \"*\" is permitted in the list of origins, and means \"any \
           Origin\"."]
    response_header : string list option;
        (** The list of HTTP headers other than the simple response headers to give permission for the user-agent to share across domains. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?max_age_seconds:int ->
    ?method_:string list ->
    ?origin:string list ->
    ?response_header:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's custom placement configuration for Custom Dual Regions.

@canonical Gcloud_storage_v1.Bucket_custom_placement_config *)
module Bucket_custom_placement_config : sig
  type t = {
    data_locations : string list option;
        (** The list of regional locations in which data is placed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?data_locations:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Restriction mode for Customer-Managed Encryption Keys. Defaults to NotRestricted.

@canonical Gcloud_storage_v1.Bucket_encryption_customer_managed_encryption_enforcement_config_restriction_mode *)
module
  Bucket_encryption_customer_managed_encryption_enforcement_config_restriction_mode : sig
  type t =
    | Not_restricted
        (** Creation of new objects with Customer-Managed Encryption is not restricted. *)
    | Fully_restricted
        (** Creation of new objects with Customer-Managed Encryption is fully restricted. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** If set, the new objects created in this bucket must comply with this enforcement config. Changing this has no effect on existing objects; it applies to new objects only. If omitted, the new objects are allowed to be encrypted with Customer Managed Encryption type by default.

@canonical Gcloud_storage_v1.Bucket_encryption_customer_managed_encryption_enforcement_config *)
module Bucket_encryption_customer_managed_encryption_enforcement_config : sig
  type t = {
    effective_time : string option;
        (** Server-determined value that indicates the time from which configuration was enforced and effective. This value is in RFC 3339 format. *)
    restriction_mode :
      Bucket_encryption_customer_managed_encryption_enforcement_config_restriction_mode
      .t
      option;
        (** Restriction mode for Customer-Managed Encryption Keys. Defaults to NotRestricted. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?effective_time:string ->
    ?restriction_mode:
      Bucket_encryption_customer_managed_encryption_enforcement_config_restriction_mode
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Restriction mode for Customer-Supplied Encryption Keys. Defaults to NotRestricted.

@canonical Gcloud_storage_v1.Bucket_encryption_customer_supplied_encryption_enforcement_config_restriction_mode *)
module
  Bucket_encryption_customer_supplied_encryption_enforcement_config_restriction_mode : sig
  type t =
    | Not_restricted
        (** Creation of new objects with Customer-Supplied Encryption is not restricted. *)
    | Fully_restricted
        (** Creation of new objects with Customer-Supplied Encryption is fully restricted. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** If set, the new objects created in this bucket must comply with this enforcement config. Changing this has no effect on existing objects; it applies to new objects only. If omitted, the new objects are allowed to be encrypted with Customer Supplied Encryption type by default.

@canonical Gcloud_storage_v1.Bucket_encryption_customer_supplied_encryption_enforcement_config *)
module Bucket_encryption_customer_supplied_encryption_enforcement_config : sig
  type t = {
    effective_time : string option;
        (** Server-determined value that indicates the time from which configuration was enforced and effective. This value is in RFC 3339 format. *)
    restriction_mode :
      Bucket_encryption_customer_supplied_encryption_enforcement_config_restriction_mode
      .t
      option;
        (** Restriction mode for Customer-Supplied Encryption Keys. Defaults to NotRestricted. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?effective_time:string ->
    ?restriction_mode:
      Bucket_encryption_customer_supplied_encryption_enforcement_config_restriction_mode
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Restriction mode for Google-Managed Encryption Keys. Defaults to NotRestricted.

@canonical Gcloud_storage_v1.Bucket_encryption_google_managed_encryption_enforcement_config_restriction_mode *)
module
  Bucket_encryption_google_managed_encryption_enforcement_config_restriction_mode : sig
  type t =
    | Not_restricted
        (** Creation of new objects with Google Managed Encryption is not restricted. *)
    | Fully_restricted
        (** Creation of new objects with Google Managed Encryption is fully restricted. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** If set, the new objects created in this bucket must comply with this enforcement config. Changing this has no effect on existing objects; it applies to new objects only. If omitted, the new objects are allowed to be encrypted with Google Managed Encryption type by default.

@canonical Gcloud_storage_v1.Bucket_encryption_google_managed_encryption_enforcement_config *)
module Bucket_encryption_google_managed_encryption_enforcement_config : sig
  type t = {
    effective_time : string option;
        (** Server-determined value that indicates the time from which configuration was enforced and effective. This value is in RFC 3339 format. *)
    restriction_mode :
      Bucket_encryption_google_managed_encryption_enforcement_config_restriction_mode
      .t
      option;
        (** Restriction mode for Google-Managed Encryption Keys. Defaults to NotRestricted. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?effective_time:string ->
    ?restriction_mode:
      Bucket_encryption_google_managed_encryption_enforcement_config_restriction_mode
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Encryption configuration for a bucket.

@canonical Gcloud_storage_v1.Bucket_encryption *)
module Bucket_encryption : sig
  type t = {
    customer_managed_encryption_enforcement_config :
      Bucket_encryption_customer_managed_encryption_enforcement_config.t option;
        (** If set, the new objects created in this bucket must comply with this enforcement config. Changing this has no effect on existing objects; it applies to new objects only. If omitted, the new objects are allowed to be encrypted with Customer Managed Encryption type by default. *)
    customer_supplied_encryption_enforcement_config :
      Bucket_encryption_customer_supplied_encryption_enforcement_config.t option;
        (** If set, the new objects created in this bucket must comply with this enforcement config. Changing this has no effect on existing objects; it applies to new objects only. If omitted, the new objects are allowed to be encrypted with Customer Supplied Encryption type by default. *)
    default_kms_key_name : string option;
        (** A Cloud KMS key that will be used to encrypt objects inserted into this bucket, if no encryption method is specified. *)
    google_managed_encryption_enforcement_config :
      Bucket_encryption_google_managed_encryption_enforcement_config.t option;
        (** If set, the new objects created in this bucket must comply with this enforcement config. Changing this has no effect on existing objects; it applies to new objects only. If omitted, the new objects are allowed to be encrypted with Google Managed Encryption type by default. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?customer_managed_encryption_enforcement_config:
      Bucket_encryption_customer_managed_encryption_enforcement_config.t ->
    ?customer_supplied_encryption_enforcement_config:
      Bucket_encryption_customer_supplied_encryption_enforcement_config.t ->
    ?default_kms_key_name:string ->
    ?google_managed_encryption_enforcement_config:
      Bucket_encryption_google_managed_encryption_enforcement_config.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's hierarchical namespace configuration.

@canonical Gcloud_storage_v1.Bucket_hierarchical_namespace *)
module Bucket_hierarchical_namespace : sig
  type t = {
    enabled : bool option;
        (** When set to true, hierarchical namespace is enabled for this bucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?enabled:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's uniform bucket-level access configuration. The feature was formerly known as Bucket Policy Only. For backward compatibility, this field will be populated with identical information as the uniformBucketLevelAccess field. We recommend using the uniformBucketLevelAccess field to enable and disable the feature.

@canonical Gcloud_storage_v1.Bucket_iam_configuration_bucket_policy_only *)
module Bucket_iam_configuration_bucket_policy_only : sig
  type t = {
    enabled : bool option;
        (** If set, access is controlled only by bucket-level or above IAM policies. *)
    locked_time : string option;
        (** The deadline for changing iamConfiguration.bucketPolicyOnly.enabled from true to false in RFC 3339 format. iamConfiguration.bucketPolicyOnly.enabled may be changed from true to false until the locked time, after which the field is immutable. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?enabled:bool -> ?locked_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's uniform bucket-level access configuration.

@canonical Gcloud_storage_v1.Bucket_iam_configuration_uniform_bucket_level_access *)
module Bucket_iam_configuration_uniform_bucket_level_access : sig
  type t = {
    enabled : bool option;
        (** If set, access is controlled only by bucket-level or above IAM policies. *)
    locked_time : string option;
        (** The deadline for changing iamConfiguration.uniformBucketLevelAccess.enabled from true to false in RFC 3339  format. iamConfiguration.uniformBucketLevelAccess.enabled may be changed from true to false until the locked time, after which the field is immutable. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?enabled:bool -> ?locked_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's IAM configuration.

@canonical Gcloud_storage_v1.Bucket_iam_configuration *)
module Bucket_iam_configuration : sig
  type t = {
    bucket_policy_only : Bucket_iam_configuration_bucket_policy_only.t option;
        (** The bucket's uniform bucket-level access configuration. The feature was formerly known as Bucket Policy Only. For backward compatibility, this field will be populated with identical information as the uniformBucketLevelAccess field. We recommend using the uniformBucketLevelAccess field to enable and disable the feature. *)
    public_access_prevention : string option;
        (** The bucket's Public Access Prevention configuration. Currently, 'inherited' and 'enforced' are supported. *)
    uniform_bucket_level_access :
      Bucket_iam_configuration_uniform_bucket_level_access.t option;
        (** The bucket's uniform bucket-level access configuration. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket_policy_only:Bucket_iam_configuration_bucket_policy_only.t ->
    ?public_access_prevention:string ->
    ?uniform_bucket_level_access:
      Bucket_iam_configuration_uniform_bucket_level_access.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The public network source of the bucket's IP filter.

@canonical Gcloud_storage_v1.Bucket_ip_filter_public_network_source *)
module Bucket_ip_filter_public_network_source : sig
  type t = {
    allowed_ip_cidr_ranges : string list option;
        (** The list of public IPv4, IPv6 cidr ranges that are allowed to access the bucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?allowed_ip_cidr_ranges:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [vpcNetworkSources] member of {!Gcloud_storage_v1.Bucket_ip_filter.t}.

@canonical Gcloud_storage_v1.Bucket_ip_filter_vpc_network_sources_item *)
module Bucket_ip_filter_vpc_network_sources_item : sig
  type t = {
    allowed_ip_cidr_ranges : string list option;
        (** The list of IPv4, IPv6 cidr ranges subnetworks that are allowed to access the bucket. *)
    network : string option;
        (** Name of the network. Format: projects/\{PROJECT_ID\}/global/networks/\{NETWORK_NAME\} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?allowed_ip_cidr_ranges:string list -> ?network:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's IP filter configuration. Specifies the network sources that are allowed to access the operations on the bucket, as well as its underlying objects. Only enforced when the mode is set to 'Enabled'.

@canonical Gcloud_storage_v1.Bucket_ip_filter *)
module Bucket_ip_filter : sig
  type t = {
    allow_all_service_agent_access : bool option;
        (** Whether to allow all service agents to access the bucket regardless of the IP filter configuration. *)
    allow_cross_org_vpcs : bool option;
        (** Whether to allow cross-org VPCs in the bucket's IP filter configuration. *)
    mode : string option;
        (** The mode of the IP filter. Valid values are 'Enabled' and 'Disabled'. *)
    public_network_source : Bucket_ip_filter_public_network_source.t option;
        (** The public network source of the bucket's IP filter. *)
    vpc_network_sources :
      Bucket_ip_filter_vpc_network_sources_item.t list option;
        (** The list of {{:https://cloud.google.com/vpc/docs/vpc} VPC network} sources of the bucket's IP filter. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allow_all_service_agent_access:bool ->
    ?allow_cross_org_vpcs:bool ->
    ?mode:string ->
    ?public_network_source:Bucket_ip_filter_public_network_source.t ->
    ?vpc_network_sources:Bucket_ip_filter_vpc_network_sources_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The action to take.

@canonical Gcloud_storage_v1.Bucket_lifecycle_rule_item_action *)
module Bucket_lifecycle_rule_item_action : sig
  type t = {
    storage_class : string option;
        (** Target storage class. Required iff the type of the action is SetStorageClass. *)
    type_ : string option;
        (** Type of the action. Currently, only Delete, SetStorageClass, and AbortIncompleteMultipartUpload are supported. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?storage_class:string -> ?type_:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The condition(s) under which the action will be taken.

@canonical Gcloud_storage_v1.Bucket_lifecycle_rule_item_condition *)
module Bucket_lifecycle_rule_item_condition : sig
  type t = {
    age : int option;
        (** Age of an object (in days). This condition is satisfied when an object reaches the specified age. *)
    created_before : string option;
        [@ocaml.doc
          "A date in RFC 3339 format with only the date part (for instance, \
           \"2013-01-15\"). This condition is satisfied when an object is \
           created before midnight of the specified date in UTC."]
    custom_time_before : string option;
        [@ocaml.doc
          "A date in RFC 3339 format with only the date part (for instance, \
           \"2013-01-15\"). This condition is satisfied when the custom time \
           on an object is before this date in UTC."]
    days_since_custom_time : int option;
        (** Number of days elapsed since the user-specified timestamp set on an object. The condition is satisfied if the days elapsed is at least this number. If no custom timestamp is specified on an object, the condition does not apply. *)
    days_since_noncurrent_time : int option;
        (** Number of days elapsed since the noncurrent timestamp of an object. The condition is satisfied if the days elapsed is at least this number. This condition is relevant only for versioned objects. The value of the field must be a nonnegative integer. If it's zero, the object version will become eligible for Lifecycle action as soon as it becomes noncurrent. *)
    is_live : bool option;
        (** Relevant only for versioned objects. If the value is true, this condition matches live objects; if the value is false, it matches archived objects. *)
    matches_pattern : string option;
        [@ocaml.doc
          "A regular expression that satisfies the RE2 syntax. This condition \
           is satisfied when the name of the object matches the RE2 pattern. \
           Note: This feature is currently in the \"Early Access\" launch \
           stage and is only available to a whitelisted set of users; that \
           means that this feature may be changed in backward-incompatible \
           ways and that it is not guaranteed to be released."]
    matches_prefix : string list option;
        (** List of object name prefixes. This condition will be satisfied when at least one of the prefixes exactly matches the beginning of the object name. *)
    matches_storage_class : string list option;
        (** Objects having any of the storage classes specified by this condition will be matched. Values include MULTI_REGIONAL, REGIONAL, NEARLINE, COLDLINE, ARCHIVE, STANDARD, and DURABLE_REDUCED_AVAILABILITY. *)
    matches_suffix : string list option;
        (** List of object name suffixes. This condition will be satisfied when at least one of the suffixes exactly matches the end of the object name. *)
    noncurrent_time_before : string option;
        [@ocaml.doc
          "A date in RFC 3339 format with only the date part (for instance, \
           \"2013-01-15\"). This condition is satisfied when the noncurrent \
           time on an object is before this date in UTC. This condition is \
           relevant only for versioned objects."]
    num_newer_versions : int option;
        (** Relevant only for versioned objects. If the value is N, this condition is satisfied when there are at least N versions (including the live version) newer than this version of the object. *)
    size_above_bytes : int64 option;
        (** Objects having a size greater than this value in bytes will be matched. *)
    size_below_bytes : int64 option;
        (** Objects having a size less than this value in bytes will be matched. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?age:int ->
    ?created_before:string ->
    ?custom_time_before:string ->
    ?days_since_custom_time:int ->
    ?days_since_noncurrent_time:int ->
    ?is_live:bool ->
    ?matches_pattern:string ->
    ?matches_prefix:string list ->
    ?matches_storage_class:string list ->
    ?matches_suffix:string list ->
    ?noncurrent_time_before:string ->
    ?num_newer_versions:int ->
    ?size_above_bytes:int64 ->
    ?size_below_bytes:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [rule] member of {!Gcloud_storage_v1.Bucket_lifecycle.t}.

@canonical Gcloud_storage_v1.Bucket_lifecycle_rule_item *)
module Bucket_lifecycle_rule_item : sig
  type t = {
    action : Bucket_lifecycle_rule_item_action.t option;
        (** The action to take. *)
    condition : Bucket_lifecycle_rule_item_condition.t option;
        (** The condition(s) under which the action will be taken. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?action:Bucket_lifecycle_rule_item_action.t ->
    ?condition:Bucket_lifecycle_rule_item_condition.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's lifecycle configuration. See {{:https://cloud.google.com/storage/docs/lifecycle} Lifecycle Management} for more information.

@canonical Gcloud_storage_v1.Bucket_lifecycle *)
module Bucket_lifecycle : sig
  type t = {
    rule : Bucket_lifecycle_rule_item.t list option;
        (** A lifecycle management rule, which is made of an action to take and the condition(s) under which the action will be taken. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?rule:Bucket_lifecycle_rule_item.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's logging configuration, which defines the destination bucket and optional name prefix for the current bucket's logs.

@canonical Gcloud_storage_v1.Bucket_logging *)
module Bucket_logging : sig
  type t = {
    log_bucket : string option;
        (** The destination bucket where the current bucket's logs should be placed. *)
    log_object_prefix : string option;  (** A prefix for log object names. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?log_bucket:string -> ?log_object_prefix:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's object retention config.

@canonical Gcloud_storage_v1.Bucket_object_retention *)
module Bucket_object_retention : sig
  type t = {
    mode : string option;
        (** The bucket's object retention mode. Can be Enabled. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?mode:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The owner of the bucket. This is always the project team's owner group.

@canonical Gcloud_storage_v1.Bucket_owner *)
module Bucket_owner : sig
  type t = {
    entity : string option;
        (** The entity, in the form project-owner-projectId. *)
    entity_id : string option;  (** The ID for the entity. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?entity:string -> ?entity_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's retention policy. The retention policy enforces a minimum retention time for all objects contained in the bucket, based on their creation time. Any attempt to overwrite or delete objects younger than the retention period will result in a PERMISSION_DENIED error. An unlocked retention policy can be modified or removed from the bucket via a storage.buckets.update operation. A locked retention policy cannot be removed or shortened in duration for the lifetime of the bucket. Attempting to remove or decrease period of a locked retention policy will result in a PERMISSION_DENIED error.

@canonical Gcloud_storage_v1.Bucket_retention_policy *)
module Bucket_retention_policy : sig
  type t = {
    effective_time : string option;
        (** Server-determined value that indicates the time from which policy was enforced and effective. This value is in RFC 3339 format. *)
    is_locked : bool option;
        (** Once locked, an object retention policy cannot be modified. *)
    retention_period : int64 option;
        (** The duration in seconds that objects need to be retained. Retention duration must be greater than zero and less than 100 years. Note that enforcement of retention periods less than a day is not guaranteed. Such periods should only be used for testing purposes. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?effective_time:string ->
    ?is_locked:bool ->
    ?retention_period:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's hard delete pause configuration. If set, soft-deleted objects in the bucket will not be permanently deleted until the hard delete pause is disabled.

@canonical Gcloud_storage_v1.Bucket_soft_delete_policy_hard_delete_pause *)
module Bucket_soft_delete_policy_hard_delete_pause : sig
  type t = {
    effective_time : string option;
        (** Server-determined value that indicates the time from which the hard delete pause became effective. This value is in RFC 3339 format. *)
    enabled : bool option;  (** Whether hard deletions are paused. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?effective_time:string -> ?enabled:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's soft delete policy, which defines the period of time that soft-deleted objects will be retained, and cannot be permanently deleted.

@canonical Gcloud_storage_v1.Bucket_soft_delete_policy *)
module Bucket_soft_delete_policy : sig
  type t = {
    effective_time : string option;
        (** Server-determined value that indicates the time from which the policy, or one with a greater retention, was effective. This value is in RFC 3339 format. *)
    hard_delete_pause : Bucket_soft_delete_policy_hard_delete_pause.t option;
        (** The bucket's hard delete pause configuration. If set, soft-deleted objects in the bucket will not be permanently deleted until the hard delete pause is disabled. *)
    retention_duration_seconds : int64 option;
        (** The duration in seconds that soft-deleted objects in the bucket will be retained and cannot be permanently deleted. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?effective_time:string ->
    ?hard_delete_pause:Bucket_soft_delete_policy_hard_delete_pause.t ->
    ?retention_duration_seconds:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's versioning configuration.

@canonical Gcloud_storage_v1.Bucket_versioning *)
module Bucket_versioning : sig
  type t = {
    enabled : bool option;
        (** While set to true, versioning is fully enabled for this bucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?enabled:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's website configuration, controlling how the service behaves when accessing bucket contents as a web site. See the {{:https://cloud.google.com/storage/docs/static-website} Static Website Examples} for more information.

@canonical Gcloud_storage_v1.Bucket_website *)
module Bucket_website : sig
  type t = {
    main_page_suffix : string option;
        (** If the requested object path is missing, the service will ensure the path has a trailing '/', append this suffix, and attempt to retrieve the resulting object. This allows the creation of index.html objects to represent directory pages. *)
    not_found_page : string option;
        (** If the requested object path is missing, and any mainPageSuffix object is missing, if applicable, the service will return the named object from this bucket as the content for a 404 Not Found result. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?main_page_suffix:string -> ?not_found_page:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A bucket.

@canonical Gcloud_storage_v1.Bucket *)
module Bucket : sig
  type t = {
    acl : Bucket_access_control.t list option;
        (** Access controls on the bucket. *)
    autoclass : Bucket_autoclass.t option;
        (** The bucket's Autoclass configuration. *)
    billing : Bucket_billing.t option;
        (** The bucket's billing configuration. *)
    cors : Bucket_cors_item.t list option;
        (** The bucket's Cross-Origin Resource Sharing (CORS) configuration. *)
    custom_placement_config : Bucket_custom_placement_config.t option;
        (** The bucket's custom placement configuration for Custom Dual Regions. *)
    default_event_based_hold : bool option;
        (** The default value for event-based hold on newly created objects in this bucket. Event-based hold is a way to retain objects indefinitely until an event occurs, signified by the hold's release. After being released, such objects will be subject to bucket-level retention (if any). One sample use case of this flag is for banks to hold loan documents for at least 3 years after loan is paid in full. Here, bucket-level retention is 3 years and the event is loan being paid in full. In this example, these objects will be held intact for any number of years until the event has occurred (event-based hold on the object is released) and then 3 more years after that. That means retention duration of the objects begins from the moment event-based hold transitioned from true to false. Objects under event-based hold cannot be deleted, overwritten or archived until the hold is removed. *)
    default_object_acl : Object_access_control.t list option;
        (** Default access controls to apply to new objects when no ACL is provided. *)
    encryption : Bucket_encryption.t option;
        (** Encryption configuration for a bucket. *)
    etag : string option;  (** HTTP 1.1 Entity tag for the bucket. *)
    generation : int64 option;  (** The generation of this bucket. *)
    hard_delete_time : string option;
        (** The hard delete time of the bucket in RFC 3339 format. *)
    hierarchical_namespace : Bucket_hierarchical_namespace.t option;
        (** The bucket's hierarchical namespace configuration. *)
    iam_configuration : Bucket_iam_configuration.t option;
        (** The bucket's IAM configuration. *)
    id : string option;
        (** The ID of the bucket. For buckets, the id and name properties are the same. *)
    ip_filter : Bucket_ip_filter.t option;
        (** The bucket's IP filter configuration. Specifies the network sources that are allowed to access the operations on the bucket, as well as its underlying objects. Only enforced when the mode is set to 'Enabled'. *)
    kind : string option;
        (** The kind of item this is. For buckets, this is always storage#bucket. Default: [storage#bucket]. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** User-provided labels, in key/value pairs. *)
    lifecycle : Bucket_lifecycle.t option;
        (** The bucket's lifecycle configuration. See {{:https://cloud.google.com/storage/docs/lifecycle} Lifecycle Management} for more information. *)
    location : string option;
        (** The location of the bucket. Object data for objects in the bucket resides in physical storage within this region. Defaults to US. See the {{:https://cloud.google.com/storage/docs/locations} Developer's Guide} for the authoritative list. *)
    location_type : string option;  (** The type of the bucket location. *)
    logging : Bucket_logging.t option;
        (** The bucket's logging configuration, which defines the destination bucket and optional name prefix for the current bucket's logs. *)
    metageneration : int64 option;
        (** The metadata generation of this bucket. *)
    name : string option;  (** The name of the bucket. *)
    object_retention : Bucket_object_retention.t option;
        (** The bucket's object retention config. *)
    owner : Bucket_owner.t option;
        (** The owner of the bucket. This is always the project team's owner group. *)
    project_number : int64 option;
        (** The project number of the project the bucket belongs to. *)
    retention_policy : Bucket_retention_policy.t option;
        (** The bucket's retention policy. The retention policy enforces a minimum retention time for all objects contained in the bucket, based on their creation time. Any attempt to overwrite or delete objects younger than the retention period will result in a PERMISSION_DENIED error. An unlocked retention policy can be modified or removed from the bucket via a storage.buckets.update operation. A locked retention policy cannot be removed or shortened in duration for the lifetime of the bucket. Attempting to remove or decrease period of a locked retention policy will result in a PERMISSION_DENIED error. *)
    rpo : string option;
        (** The Recovery Point Objective (RPO) of this bucket. Set to ASYNC_TURBO to turn on Turbo Replication on a bucket. *)
    satisfies_pzi : bool option;  (** Reserved for future use. *)
    satisfies_pzs : bool option;  (** Reserved for future use. *)
    self_link : string option;  (** The URI of this bucket. *)
    soft_delete_policy : Bucket_soft_delete_policy.t option;
        (** The bucket's soft delete policy, which defines the period of time that soft-deleted objects will be retained, and cannot be permanently deleted. *)
    soft_delete_time : string option;
        (** The soft delete time of the bucket in RFC 3339 format. *)
    storage_class : string option;
        (** The bucket's default storage class, used whenever no storageClass is specified for a newly-created object. This defines how objects in the bucket are stored and determines the SLA and the cost of storage. Values include MULTI_REGIONAL, REGIONAL, STANDARD, NEARLINE, COLDLINE, ARCHIVE, and DURABLE_REDUCED_AVAILABILITY. If this value is not specified when the bucket is created, it will default to STANDARD. For more information, see {{:https://cloud.google.com/storage/docs/storage-classes} Storage Classes}. *)
    time_created : string option;
        (** The creation time of the bucket in RFC 3339 format. *)
    updated : string option;
        (** The modification time of the bucket in RFC 3339 format. *)
    versioning : Bucket_versioning.t option;
        (** The bucket's versioning configuration. *)
    website : Bucket_website.t option;
        (** The bucket's website configuration, controlling how the service behaves when accessing bucket contents as a web site. See the {{:https://cloud.google.com/storage/docs/static-website} Static Website Examples} for more information. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?acl:Bucket_access_control.t list ->
    ?autoclass:Bucket_autoclass.t ->
    ?billing:Bucket_billing.t ->
    ?cors:Bucket_cors_item.t list ->
    ?custom_placement_config:Bucket_custom_placement_config.t ->
    ?default_event_based_hold:bool ->
    ?default_object_acl:Object_access_control.t list ->
    ?encryption:Bucket_encryption.t ->
    ?etag:string ->
    ?generation:int64 ->
    ?hard_delete_time:string ->
    ?hierarchical_namespace:Bucket_hierarchical_namespace.t ->
    ?iam_configuration:Bucket_iam_configuration.t ->
    ?id:string ->
    ?ip_filter:Bucket_ip_filter.t ->
    ?kind:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?lifecycle:Bucket_lifecycle.t ->
    ?location:string ->
    ?location_type:string ->
    ?logging:Bucket_logging.t ->
    ?metageneration:int64 ->
    ?name:string ->
    ?object_retention:Bucket_object_retention.t ->
    ?owner:Bucket_owner.t ->
    ?project_number:int64 ->
    ?retention_policy:Bucket_retention_policy.t ->
    ?rpo:string ->
    ?satisfies_pzi:bool ->
    ?satisfies_pzs:bool ->
    ?self_link:string ->
    ?soft_delete_policy:Bucket_soft_delete_policy.t ->
    ?soft_delete_time:string ->
    ?storage_class:string ->
    ?time_created:string ->
    ?updated:string ->
    ?versioning:Bucket_versioning.t ->
    ?website:Bucket_website.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's custom placement configuration for Custom Dual Regions.

@canonical Gcloud_storage_v1.Bucket_storage_layout_custom_placement_config *)
module Bucket_storage_layout_custom_placement_config : sig
  type t = {
    data_locations : string list option;
        (** The list of regional locations in which data is placed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?data_locations:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's hierarchical namespace configuration.

@canonical Gcloud_storage_v1.Bucket_storage_layout_hierarchical_namespace *)
module Bucket_storage_layout_hierarchical_namespace : sig
  type t = {
    enabled : bool option;
        (** When set to true, hierarchical namespace is enabled for this bucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?enabled:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The Rapid Cache configuration for the bucket.

@canonical Gcloud_storage_v1.Bucket_storage_layout_rapid_cache_info *)
module Bucket_storage_layout_rapid_cache_info : sig
  type t = {
    cache_type : string option;
        (** The type of cache in the bucket. Set to [rapid-cache] or [rapid-cache-ultra], only if there is a cache present. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?cache_type:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The storage layout configuration of a bucket.

@canonical Gcloud_storage_v1.Bucket_storage_layout *)
module Bucket_storage_layout : sig
  type t = {
    bucket : string option;  (** The name of the bucket. *)
    custom_placement_config :
      Bucket_storage_layout_custom_placement_config.t option;
        (** The bucket's custom placement configuration for Custom Dual Regions. *)
    hierarchical_namespace :
      Bucket_storage_layout_hierarchical_namespace.t option;
        (** The bucket's hierarchical namespace configuration. *)
    kind : string option;
        (** The kind of item this is. For storage layout, this is always storage#storageLayout. Default: [storage#storageLayout]. *)
    location : string option;  (** The location of the bucket. *)
    location_type : string option;  (** The type of the bucket location. *)
    rapid_cache_info : Bucket_storage_layout_rapid_cache_info.t option;
        (** The Rapid Cache configuration for the bucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket:string ->
    ?custom_placement_config:Bucket_storage_layout_custom_placement_config.t ->
    ?hierarchical_namespace:Bucket_storage_layout_hierarchical_namespace.t ->
    ?kind:string ->
    ?location:string ->
    ?location_type:string ->
    ?rapid_cache_info:Bucket_storage_layout_rapid_cache_info.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of buckets.

@canonical Gcloud_storage_v1.Buckets_schema *)
module Buckets_schema : sig
  type t = {
    items : Bucket.t list option;  (** The list of items. *)
    kind : string option;
        (** The kind of item this is. For lists of buckets, this is always storage#buckets. Default: [storage#buckets]. *)
    next_page_token : string option;
        (** The continuation token, used to page through large result sets. Provide this value in a subsequent request to return the next page of results. *)
    unreachable : string list option;
        (** The list of bucket resource names that could not be reached during the listing operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?items:Bucket.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?unreachable:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The bucket's new custom placement configuration if relocating to a Custom Dual Region.

@canonical Gcloud_storage_v1.Relocate_bucket_request_destination_custom_placement_config *)
module Relocate_bucket_request_destination_custom_placement_config : sig
  type t = {
    data_locations : string list option;
        (** The list of regional locations in which data is placed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?data_locations:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A Relocate Bucket request.

@canonical Gcloud_storage_v1.Relocate_bucket_request *)
module Relocate_bucket_request : sig
  type t = {
    destination_custom_placement_config :
      Relocate_bucket_request_destination_custom_placement_config.t option;
        (** The bucket's new custom placement configuration if relocating to a Custom Dual Region. *)
    destination_kms_key_name : string option;
        (** Resource name of a Cloud KMS key, of the form projects/my-project/locations/global/keyRings/my-kr/cryptoKeys/my-key. If set, is used to encrypt all objects in the destination bucket. *)
    destination_location : string option;
        (** The new location the bucket will be relocated to. *)
    validate_only : bool option;
        (** If true, validate the operation, but do not actually relocate the bucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?destination_custom_placement_config:
      Relocate_bucket_request_destination_custom_placement_config.t ->
    ?destination_kms_key_name:string ->
    ?destination_location:string ->
    ?validate_only:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

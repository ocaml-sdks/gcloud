(** Schemas (part 1): see {!Gcloud_bigquery_v2}. *)

(**/**)

module Dataset_reference = Schemas_2.Dataset_reference
module Encryption_configuration = Schemas_3.Encryption_configuration
module Expr = Schemas_5.Expr
module Restriction_config = Schemas_6.Restriction_config
module Routine_reference = Schemas_4.Routine_reference
module Table_reference = Schemas_3.Table_reference

(**/**)

(** Type of the [targetTypes] member of {!Gcloud_bigquery_v2.Dataset_access_entry.t}.

@canonical Gcloud_bigquery_v2.Dataset_access_entry_target_types_item *)
module Dataset_access_entry_target_types_item : sig
  type t =
    | TARGET_TYPE_UNSPECIFIED
        (** Do not use. You must set a target type explicitly. *)
    | VIEWS  (** This entry applies to views in the dataset. *)
    | ROUTINES  (** This entry applies to routines in the dataset. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Grants all resources of particular types in a particular dataset read access to the current dataset. Similar to how individually authorized views work, updates to any resource granted through its dataset (including creation of new resources) requires read permission to referenced resources, plus write permission to the authorizing dataset.

@canonical Gcloud_bigquery_v2.Dataset_access_entry *)
module Dataset_access_entry : sig
  type t = {
    dataset : Dataset_reference.t option;
        (** The dataset this entry applies to *)
    target_types : Dataset_access_entry_target_types_item.t list option;
        (** Which resources in the dataset this entry applies to. Currently, only views are supported, but additional target types may be added in the future. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dataset:Dataset_reference.t ->
    ?target_types:Dataset_access_entry_target_types_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** An object that defines dataset access for an entity.

@canonical Gcloud_bigquery_v2.Dataset_access_item *)
module Dataset_access_item : sig
  type t = {
    condition : Expr.t option;
        (** Optional. condition for the binding. If CEL expression in this field is true, this access binding will be considered *)
    dataset : Dataset_access_entry.t option;
        (** \[Pick one\] A grant authorizing all resources of a particular type in a particular dataset access to this dataset. Only views are supported for now. The role field is not required when this field is set. If that dataset is deleted and re-created, its access needs to be granted again via an update operation. *)
    domain : string option;
        [@ocaml.doc
          "\\[Pick one\\] A domain to grant access to. Any users signed in \
           with the domain specified will be granted the specified access. \
           Example: \"example.com\". Maps to IAM policy member \
           \"domain:DOMAIN\"."]
    group_by_email : string option;
        [@ocaml.doc
          "\\[Pick one\\] An email address of a Google Group to grant access \
           to. Maps to IAM policy member \"group:GROUP\"."]
    iam_member : string option;
        (** \[Pick one\] Some other type of member that appears in the IAM Policy but isn't a user, group, domain, or special group. *)
    role : string option;
        [@ocaml.doc
          "An IAM role ID that should be granted to the user, group, or domain \
           specified in this access entry. The following legacy mappings will \
           be applied: * [OWNER]: [roles/bigquery.dataOwner] * [WRITER]: \
           [roles/bigquery.dataEditor] * [READER]: [roles/bigquery.dataViewer] \
           This field will accept any of the above formats, but will return \
           only the legacy format. For example, if you set this field to \
           \"roles/bigquery.dataOwner\", it will be returned back as \
           \"OWNER\"."]
    routine : Routine_reference.t option;
        (** \[Pick one\] A routine from a different dataset to grant access to. Queries executed against that routine will have read access to views/tables/routines in this dataset. Only UDF is supported for now. The role field is not required when this field is set. If that routine is updated by any user, access to the routine needs to be granted again via an update operation. *)
    special_group : string option;
        (** \[Pick one\] A special group to grant access to. Possible values include: * projectOwners: Owners of the enclosing project. * projectReaders: Readers of the enclosing project. * projectWriters: Writers of the enclosing project. * allAuthenticatedUsers: All authenticated BigQuery users. Maps to similarly-named IAM members. *)
    user_by_email : string option;
        [@ocaml.doc
          "\\[Pick one\\] An email address of a user to grant access to. For \
           example: fred\\@example.com. Maps to IAM policy member \
           \"user:EMAIL\" or \"serviceAccount:EMAIL\"."]
    view : Table_reference.t option;
        (** \[Pick one\] A view from a different dataset to grant access to. Queries executed against that view will have read access to views/tables/routines in this dataset. The role field is not required when this field is set. If that view is updated by any user, access to the view needs to be granted again via an update operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?condition:Expr.t ->
    ?dataset:Dataset_access_entry.t ->
    ?domain:string ->
    ?group_by_email:string ->
    ?iam_member:string ->
    ?role:string ->
    ?routine:Routine_reference.t ->
    ?special_group:string ->
    ?user_by_email:string ->
    ?view:Table_reference.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Defines the default rounding mode specification of new tables created within this dataset. During table creation, if this field is specified, the table within this dataset will inherit the default rounding mode of the dataset. Setting the default rounding mode on a table overrides this option. Existing tables in the dataset are unaffected. If columns are defined during that table creation, they will immediately inherit the table's default rounding mode, unless otherwise specified.

@canonical Gcloud_bigquery_v2.Dataset_default_rounding_mode *)
module Dataset_default_rounding_mode : sig
  type t =
    | ROUNDING_MODE_UNSPECIFIED
        (** Unspecified will default to using ROUND_HALF_AWAY_FROM_ZERO. *)
    | ROUND_HALF_AWAY_FROM_ZERO
        (** ROUND_HALF_AWAY_FROM_ZERO rounds half values away from zero when applying precision and scale upon writing of NUMERIC and BIGNUMERIC values. For Scale: 0 1.1, 1.2, 1.3, 1.4 => 1 1.5, 1.6, 1.7, 1.8, 1.9 => 2 *)
    | ROUND_HALF_EVEN
        (** ROUND_HALF_EVEN rounds half values to the nearest even value when applying precision and scale upon writing of NUMERIC and BIGNUMERIC values. For Scale: 0 1.1, 1.2, 1.3, 1.4 => 1 1.5 => 2 1.6, 1.7, 1.8, 1.9 => 2 2.5 => 2 *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Options defining open source compatible datasets living in the BigQuery catalog. Contains metadata of open source database, schema, or namespace represented by the current dataset.

@canonical Gcloud_bigquery_v2.External_catalog_dataset_options *)
module External_catalog_dataset_options : sig
  type t = {
    default_storage_location_uri : string option;
        (** Optional. The storage location URI for all tables in the dataset. Equivalent to hive metastore's database locationUri. Maximum length of 1024 characters. *)
    parameters : string Gcloud_runtime.String_map.t option;
        (** Optional. A map of key value pairs defining the parameters and properties of the open source schema. Maximum size of 2MiB. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?default_storage_location_uri:string ->
    ?parameters:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configures the access a dataset defined in an external metadata storage.

@canonical Gcloud_bigquery_v2.External_dataset_reference *)
module External_dataset_reference : sig
  type t = {
    connection : string option;
        (** Required. The connection id that is used to access the external_source. Format: projects/\{project_id\}/locations/\{location_id\}/connections/\{connection_id\} *)
    external_source : string option;
        (** Required. External source that backs this dataset. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?connection:string -> ?external_source:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Specifies whether Linked Dataset is currently in a linked state or not.

@canonical Gcloud_bigquery_v2.Linked_dataset_metadata_link_state *)
module Linked_dataset_metadata_link_state : sig
  type t =
    | LINK_STATE_UNSPECIFIED
        (** The default value. Default to the LINKED state. *)
    | LINKED
        (** Normal Linked Dataset state. Data is queryable via the Linked Dataset. *)
    | UNLINKED
        (** Data publisher or owner has unlinked this Linked Dataset. It means you can no longer query or see the data in the Linked Dataset. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Metadata about the Linked Dataset.

@canonical Gcloud_bigquery_v2.Linked_dataset_metadata *)
module Linked_dataset_metadata : sig
  type t = {
    link_state : Linked_dataset_metadata_link_state.t option;
        (** Output only. Specifies whether Linked Dataset is currently in a linked state or not. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?link_state:Linked_dataset_metadata_link_state.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A dataset source type which refers to another BigQuery dataset.

@canonical Gcloud_bigquery_v2.Linked_dataset_source *)
module Linked_dataset_source : sig
  type t = {
    source_dataset : Dataset_reference.t option;
        (** The source dataset reference contains project numbers and not project ids. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?source_dataset:Dataset_reference.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Options set by the user when creating the replica. These include region-specific dataset values, for example default KMS key name. When a resource is replicated, the destination region's replica contains values that should be overwritten in the destination region.

@canonical Gcloud_bigquery_v2.Replica_options *)
module Replica_options : sig
  type t = {
    default_kms_key_name : string option;
        (** Optional. Default KMS encryption key name. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?default_kms_key_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Gives an explicit indicator of the replica primary state.

@canonical Gcloud_bigquery_v2.Replica_replica_state *)
module Replica_replica_state : sig
  type t =
    | REPLICA_STATE_UNSPECIFIED  (** Should never be set. *)
    | PRIMARY
        (** Denotes that the replica is the primary. All routing by default goes to the primary and only the primary is writable. *)
    | SECONDARY
        (** Denotes that the replica is the secondary and is only readable. *)
    | ASSIGNED_PRIMARY
        (** This value for the replica where the new primary is going to be. At most one replica can have this value, and its only present when the dataset has a primary switch in progress. *)
    | PREVIOUSLY_ASSIGNED_PRIMARY
        (** This value for the replica where the last primary was, but is no longer assigned the primary. All routing still goes to this replica, but it is no longer writable. Only set on the old primary during a primary switch. At most one replica at any moment can have this value. *)
    | BACKFILLING
        (** The replica is not queriable yet since it's still backfilling. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The replica metadata of the dataset. If the dataset has two or more replicas, it's considered a cross region replicated (CRR) dataset.

@canonical Gcloud_bigquery_v2.Replica *)
module Replica : sig
  type t = {
    backfill_completion_time : string option;
        (** Output only. The time when the backfill was completed and replica is ready to use. *)
    creation_time : string option;
        (** Output only. The timestamp when the replica was created. For any dataset's first replica, this should be set to the dataset's creation_time. *)
    failover_reservation_uri : string option;
        [@ocaml.doc
          "Output only. Failover reservation ID for the replica's region if \
           this replica is used for DR. Fully-qualified format, e.g. \
           \"projects/some-project/locations/US/reservations/some-reservation\" \
           The location portion of the format is upper case if \"US\" or \
           \"EU\", otherwise a lower case cloud region like \
           \"asia-northeast1\"."]
    id : string option;
        (** Required. The user-visible string identifier for this dataset replica. This is generally named after the region. *)
    location : string option;
        [@ocaml.doc
          "Required. The logical bigquery region where this replica is \
           located. This is upper case if \"US\" or \"EU\", otherwise a lower \
           case cloud region like \"asia-northeast1\"."]
    primary_assignment_completion_time : string option;
        (** Output only. After a new primary assignment is made, this is the time that the dataset's data has been fully replicated to the replica, and after which the system will use current reads in the new primary replica. *)
    primary_assignment_time : string option;
        (** Output only. The time at which the replica was assigned primary. Only one replica will have this field populated at any point. *)
    replica_options : Replica_options.t option;
        (** Optional. Contains modify options on the replica such as set a kms key on the replica. *)
    replica_state : Replica_replica_state.t option;
        (** Output only. Gives an explicit indicator of the replica primary state. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?backfill_completion_time:string ->
    ?creation_time:string ->
    ?failover_reservation_uri:string ->
    ?id:string ->
    ?location:string ->
    ?primary_assignment_completion_time:string ->
    ?primary_assignment_time:string ->
    ?replica_options:Replica_options.t ->
    ?replica_state:Replica_replica_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Updates storage_billing_model for the dataset.

@canonical Gcloud_bigquery_v2.Dataset_storage_billing_model *)
module Dataset_storage_billing_model : sig
  type t =
    | STORAGE_BILLING_MODEL_UNSPECIFIED  (** Value not set. *)
    | LOGICAL  (** Billing for logical bytes. *)
    | PHYSICAL  (** Billing for physical bytes. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A global tag managed by Resource Manager. https://cloud.google.com/iam/docs/tags-access-control#definitions

@canonical Gcloud_bigquery_v2.Dataset_tags_item *)
module Dataset_tags_item : sig
  type t = {
    tag_key : string option;
        [@ocaml.doc
          "Required. The namespaced friendly name of the tag key, e.g. \
           \"12345/environment\" where 12345 is org id."]
    tag_value : string option;
        [@ocaml.doc
          "Required. The friendly short name of the tag value, e.g. \
           \"production\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?tag_key:string -> ?tag_value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a BigQuery dataset.

@canonical Gcloud_bigquery_v2.Dataset *)
module Dataset : sig
  type t = {
    access : Dataset_access_item.t list option;
        (** Optional. An array of objects that define dataset access for one or more entities. You can set this property when inserting or updating a dataset in order to control who is allowed to access the data. If unspecified at dataset creation time, BigQuery adds default dataset access for the following entities: access.specialGroup: projectReaders; access.role: READER; access.specialGroup: projectWriters; access.role: WRITER; access.specialGroup: projectOwners; access.role: OWNER; access.userByEmail: \[dataset creator email\]; access.role: OWNER; If you patch a dataset, then this field is overwritten by the patched dataset's access field. To add entities, you must supply the entire existing access array in addition to any new entities that you want to add. *)
    catalog_source : string option;
        (** Output only. The origin of the dataset, one of: * (Unset) - Native BigQuery Dataset * BIGLAKE - Dataset is backed by a namespace stored natively in Biglake *)
    creation_time : int64 option;
        (** Output only. The time when this dataset was created, in milliseconds since the epoch. *)
    dataset_reference : Dataset_reference.t option;
        (** Required. A reference that identifies the dataset. *)
    default_collation : string option;
        (** Optional. Defines the default collation specification of future tables created in the dataset. If a table is created in this dataset without table-level default collation, then the table inherits the dataset default collation, which is applied to the string fields that do not have explicit collation specified. A change to this field affects only tables created afterwards, and does not alter the existing tables. The following values are supported: * 'und:ci': undetermined locale, case insensitive. * '': empty string. Default to case-sensitive behavior. *)
    default_encryption_configuration : Encryption_configuration.t option;
        (** The default encryption key for all tables in the dataset. After this property is set, the encryption key of all newly-created tables in the dataset is set to this value unless the table creation request or query explicitly overrides the key. *)
    default_partition_expiration_ms : int64 option;
        (** This default partition expiration, expressed in milliseconds. When new time-partitioned tables are created in a dataset where this property is set, the table will inherit this value, propagated as the [TimePartitioning.expirationMs] property on the new table. If you set [TimePartitioning.expirationMs] explicitly when creating a table, the [defaultPartitionExpirationMs] of the containing dataset is ignored. When creating a partitioned table, if [defaultPartitionExpirationMs] is set, the [defaultTableExpirationMs] value is ignored and the table will not be inherit a table expiration deadline. *)
    default_rounding_mode : Dataset_default_rounding_mode.t option;
        (** Optional. Defines the default rounding mode specification of new tables created within this dataset. During table creation, if this field is specified, the table within this dataset will inherit the default rounding mode of the dataset. Setting the default rounding mode on a table overrides this option. Existing tables in the dataset are unaffected. If columns are defined during that table creation, they will immediately inherit the table's default rounding mode, unless otherwise specified. *)
    default_table_expiration_ms : int64 option;
        (** Optional. The default lifetime of all tables in the dataset, in milliseconds. The minimum lifetime value is 3600000 milliseconds (one hour). To clear an existing default expiration with a PATCH request, set to 0. Once this property is set, all newly-created tables in the dataset will have an expirationTime property set to the creation time plus the value in this property, and changing the value will only affect new tables, not existing ones. When the expirationTime for a given table is reached, that table will be deleted automatically. If a table's expirationTime is modified or removed before the table expires, or if you provide an explicit expirationTime when creating a table, that value takes precedence over the default expiration time indicated by this property. *)
    description : string option;
        (** Optional. A user-friendly description of the dataset. *)
    etag : string option;  (** Output only. A hash of the resource. *)
    external_catalog_dataset_options :
      External_catalog_dataset_options.t option;
        (** Optional. Options defining open source compatible datasets living in the BigQuery catalog. Contains metadata of open source database, schema or namespace represented by the current dataset. *)
    external_dataset_reference : External_dataset_reference.t option;
        (** Optional. Reference to a read-only external dataset defined in data catalogs outside of BigQuery. Filled out when the dataset type is EXTERNAL. *)
    failover_reservation_id : string option;
        (** Optional. The failover reservation associated with the dataset in the regionless format. Example: .. To learn about about failover reservations see: https://docs.cloud.google.com/bigquery/docs/managed-disaster-recovery#overview *)
    friendly_name : string option;
        (** Optional. A descriptive name for the dataset. *)
    id : string option;
        (** Output only. The fully-qualified unique name of the dataset in the format projectId:datasetId. The dataset name without the project name is given in the datasetId field. When creating a new dataset, leave this field blank, and instead specify the datasetId field. *)
    is_case_insensitive : bool option;
        (** Optional. TRUE if the dataset and its table names are case-insensitive, otherwise FALSE. By default, this is FALSE, which means the dataset and its table names are case-sensitive. This field does not affect routine references. *)
    kind : string option;
        (** Output only. The resource type. Default: [bigquery#dataset]. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** The labels associated with this dataset. You can use these to organize and group your datasets. You can set this property when inserting or updating a dataset. See {{:https://cloud.google.com/bigquery/docs/creating-managing-labels#creating_and_updating_dataset_labels} Creating and Updating Dataset Labels} for more information. *)
    last_modified_time : int64 option;
        (** Output only. The date when this dataset was last modified, in milliseconds since the epoch. *)
    linked_dataset_metadata : Linked_dataset_metadata.t option;
        (** Output only. Metadata about the LinkedDataset. Filled out when the dataset type is LINKED. *)
    linked_dataset_source : Linked_dataset_source.t option;
        (** Optional. The source dataset reference when the dataset is of type LINKED. For all other dataset types it is not set. This field cannot be updated once it is set. Any attempt to update this field using Update and Patch API Operations will be ignored. *)
    location : string option;
        (** The geographic location where the dataset should reside. See https://cloud.google.com/bigquery/docs/locations for supported locations. *)
    max_time_travel_hours : int64 option;
        (** Optional. Defines the time travel window in hours. The value can be from 48 to 168 hours (2 to 7 days). The default value is 168 hours if this is not set. *)
    replicas : Replica.t list option;
        (** Optional. The list of replicas in a cross region replicated or disaster recovery dataset. *)
    resource_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. The {{:https://cloud.google.com/bigquery/docs/tags} tags} \
           attached to this dataset. Tag keys are globally unique. Tag key is \
           expected to be in the namespaced format, for example \
           \"123456789012/environment\" where 123456789012 is the ID of the \
           parent organization or project resource for this tag key. Tag value \
           is expected to be the short name, for example \"Production\". See \
           {{:https://cloud.google.com/iam/docs/tags-access-control#definitions} \
           Tag definitions} for more details."]
    restrictions : Restriction_config.t option;
        (** Optional. Output only. Restriction config for all tables and dataset. If set, restrict certain accesses on the dataset and all its tables based on the config. See {{:https://cloud.google.com/bigquery/docs/analytics-hub-introduction#data_egress} Data egress} for more details. *)
    satisfies_pzi : bool option;  (** Output only. Reserved for future use. *)
    satisfies_pzs : bool option;  (** Output only. Reserved for future use. *)
    self_link : string option;
        (** Output only. A URL that can be used to access the resource again. You can use this URL in Get or Update requests to the resource. *)
    storage_billing_model : Dataset_storage_billing_model.t option;
        (** Optional. Updates storage_billing_model for the dataset. *)
    tags : Dataset_tags_item.t list option;
        (** Output only. Tags for the dataset. To provide tags as inputs, use the [resourceTags] field.

{b Deprecated.} *)
    type_ : string option;
        (** Output only. Same as [type] in [ListFormatDataset]. The type of the dataset, one of: * DEFAULT - only accessible by owner and authorized accounts, * PUBLIC - accessible by everyone, * LINKED - linked dataset, * EXTERNAL - dataset with definition in external metadata catalog, * BIGLAKE_ICEBERG - a Biglake dataset accessible through the Iceberg API, * BIGLAKE_HIVE - a Biglake dataset accessible through the Hive API. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access:Dataset_access_item.t list ->
    ?catalog_source:string ->
    ?creation_time:int64 ->
    ?dataset_reference:Dataset_reference.t ->
    ?default_collation:string ->
    ?default_encryption_configuration:Encryption_configuration.t ->
    ?default_partition_expiration_ms:int64 ->
    ?default_rounding_mode:Dataset_default_rounding_mode.t ->
    ?default_table_expiration_ms:int64 ->
    ?description:string ->
    ?etag:string ->
    ?external_catalog_dataset_options:External_catalog_dataset_options.t ->
    ?external_dataset_reference:External_dataset_reference.t ->
    ?failover_reservation_id:string ->
    ?friendly_name:string ->
    ?id:string ->
    ?is_case_insensitive:bool ->
    ?kind:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?last_modified_time:int64 ->
    ?linked_dataset_metadata:Linked_dataset_metadata.t ->
    ?linked_dataset_source:Linked_dataset_source.t ->
    ?location:string ->
    ?max_time_travel_hours:int64 ->
    ?replicas:Replica.t list ->
    ?resource_tags:string Gcloud_runtime.String_map.t ->
    ?restrictions:Restriction_config.t ->
    ?satisfies_pzi:bool ->
    ?satisfies_pzs:bool ->
    ?self_link:string ->
    ?storage_billing_model:Dataset_storage_billing_model.t ->
    ?tags:Dataset_tags_item.t list ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A dataset resource with only a subset of fields, to be returned in a list of datasets.

@canonical Gcloud_bigquery_v2.Dataset_list_datasets_item *)
module Dataset_list_datasets_item : sig
  type t = {
    catalog_source : string option;
        (** Output only. The origin of the dataset, one of: * (Unset) - Native BigQuery Dataset. * BIGLAKE - Dataset is backed by a namespace stored natively in Biglake. *)
    dataset_reference : Dataset_reference.t option;
        (** The dataset reference. Use this property to access specific parts of the dataset's ID, such as project ID or dataset ID. *)
    external_dataset_reference : External_dataset_reference.t option;
        (** Output only. Reference to a read-only external dataset defined in data catalogs outside of BigQuery. Filled out when the dataset type is EXTERNAL. *)
    friendly_name : string option;
        (** An alternate name for the dataset. The friendly name is purely decorative in nature. *)
    id : string option;
        (** The fully-qualified, unique, opaque ID of the dataset. *)
    kind : string option;
        [@ocaml.doc
          "The resource type. This property always returns the value \
           \"bigquery#dataset\""]
    labels : string Gcloud_runtime.String_map.t option;
        (** The labels associated with this dataset. You can use these to organize and group your datasets. *)
    location : string option;
        (** The geographic location where the dataset resides. *)
    type_ : string option;
        (** Output only. Same as [type] in [Dataset]. The type of the dataset, one of: * DEFAULT - only accessible by owner and authorized accounts, * PUBLIC - accessible by everyone, * LINKED - linked dataset, * EXTERNAL - dataset with definition in external metadata catalog, * BIGLAKE_ICEBERG - a Biglake dataset accessible through the Iceberg API, * BIGLAKE_HIVE - a Biglake dataset accessible through the Hive API. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?catalog_source:string ->
    ?dataset_reference:Dataset_reference.t ->
    ?external_dataset_reference:External_dataset_reference.t ->
    ?friendly_name:string ->
    ?id:string ->
    ?kind:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?location:string ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response format for a page of results when listing datasets.

@canonical Gcloud_bigquery_v2.Dataset_list *)
module Dataset_list : sig
  type t = {
    datasets : Dataset_list_datasets_item.t list option;
        (** An array of the dataset resources in the project. Each resource contains basic information. For full information about a particular dataset resource, use the Datasets: get method. This property is omitted when there are no datasets in the project. *)
    etag : string option;
        (** Output only. A hash value of the results page. You can use this property to determine if the page has changed since the last request. *)
    kind : string option;
        [@ocaml.doc
          "Output only. The resource type. This property always returns the \
           value \"bigquery#datasetList\" Default: [bigquery#datasetList]."]
    next_page_token : string option;
        (** A token that can be used to request the next results page. This property is omitted on the final results page. *)
    unreachable : string list option;
        [@ocaml.doc
          "A list of skipped locations that were unreachable. For more \
           information about BigQuery locations, see: \
           https://cloud.google.com/bigquery/docs/locations. Example: \
           \"europe-west5\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?datasets:Dataset_list_datasets_item.t list ->
    ?etag:string ->
    ?kind:string ->
    ?next_page_token:string ->
    ?unreachable:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request format for undeleting a dataset.

@canonical Gcloud_bigquery_v2.Undelete_dataset_request *)
module Undelete_dataset_request : sig
  type t = {
    deletion_time : string option;
        (** Optional. The exact time when the dataset was deleted. If not specified, the most recently deleted version is undeleted. Undeleting a dataset using deletion time is not supported. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?deletion_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

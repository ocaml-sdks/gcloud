(** Schemas (part 29): see {!Gcloud_compute_v1}. *)

(**/**)

module Storage_pool_exapool_provisioned_capacity_gb =
  Schemas_50.Storage_pool_exapool_provisioned_capacity_gb

(**/**)

(** Provisioning type of the byte capacity of the pool.

@canonical Gcloud_compute_v1.Storage_pool_capacity_provisioning_type *)
module Storage_pool_capacity_provisioning_type : sig
  type t =
    | ADVANCED
        [@ocaml.doc
          "Advanced provisioning \"thinly\" allocates the related resource."]
    | STANDARD
        (** Standard provisioning allocates the related resource for the pool disks' exclusive use. *)
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Additional storage pool params.

@canonical Gcloud_compute_v1.Storage_pool_params *)
module Storage_pool_params : sig
  type t = {
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the storage pool. \
           Tag keys and values have the same definition as resource manager \
           tags. Keys and values can be either in numeric format, such as \
           [tagKeys/{tag_key_id}] and [tagValues/{tag_value_id}] or in \
           namespaced format such as \
           [{org_id|project_id}/{tag_key_short_name}] and \
           [{tag_value_short_name}]. The field is ignored (both PUT & PATCH) \
           when empty."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?resource_manager_tags:string Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Provisioning type of the performance-related parameters of the pool, such as throughput and IOPS.

@canonical Gcloud_compute_v1.Storage_pool_performance_provisioning_type *)
module Storage_pool_performance_provisioning_type : sig
  type t =
    | ADVANCED
        [@ocaml.doc
          "Advanced provisioning \"thinly\" allocates the related resource."]
    | STANDARD
        (** Standard provisioning allocates the related resource for the pool disks' exclusive use. *)
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] Contains output only fields.

@canonical Gcloud_compute_v1.Storage_pool_resource_status *)
module Storage_pool_resource_status : sig
  type t = {
    disk_count : int64 option;  (** \[Output Only\] Number of disks used. *)
    exapool_max_read_iops : int64 option;
        (** Output only. \[Output Only\] Maximum allowed read IOPS for this Exapool. *)
    exapool_max_read_throughput : int64 option;
        (** Output only. \[Output Only\] Maximum allowed read throughput in MiB/s for this Exapool. *)
    exapool_max_write_iops : int64 option;
        (** Output only. \[Output Only\] Maximum allowed write IOPS for this Exapool. *)
    exapool_max_write_throughput : int64 option;
        (** Output only. \[Output Only\] Maximum allowed write throughput in MiB/s for this Exapool. *)
    last_resize_timestamp : string option;
        (** Output only. \[Output Only\] Timestamp of the last successful resize inRFC3339 text format. *)
    max_total_provisioned_disk_capacity_gb : int64 option;
        (** \[Output Only\] Maximum allowed aggregate disk size in GiB. *)
    pool_used_capacity_bytes : int64 option;
        (** \[Output Only\] Space used by data stored in disks within the storage pool (in bytes). This will reflect the total number of bytes written to the disks in the pool, in contrast to the capacity of those disks. *)
    pool_used_iops : int64 option;
        (** \[Output Only\] Sum of all the disks' provisioned IOPS, minus some amount that is allowed per disk that is not counted towards pool's IOPS capacity. For more information, see https://cloud.google.com/compute/docs/disks/storage-pools. *)
    pool_used_throughput : int64 option;
        (** \[Output Only\] Sum of all the disks' provisioned throughput in MiB/s. *)
    pool_user_written_bytes : int64 option;
        (** \[Output Only\] Amount of data written into the pool, before it is compacted. *)
    total_provisioned_disk_capacity_gb : int64 option;
        (** \[Output Only\] Sum of all the disks' provisioned capacity (in GiB) in this storage pool. A disk's provisioned capacity is the same as its total capacity. *)
    total_provisioned_disk_iops : int64 option;
        (** \[Output Only\] Sum of all the disks' provisioned IOPS. *)
    total_provisioned_disk_throughput : int64 option;
        (** \[Output Only\] Sum of all the disks' provisioned throughput in MiB/s, minus some amount that is allowed per disk that is not counted towards pool's throughput capacity. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disk_count:int64 ->
    ?exapool_max_read_iops:int64 ->
    ?exapool_max_read_throughput:int64 ->
    ?exapool_max_write_iops:int64 ->
    ?exapool_max_write_throughput:int64 ->
    ?last_resize_timestamp:string ->
    ?max_total_provisioned_disk_capacity_gb:int64 ->
    ?pool_used_capacity_bytes:int64 ->
    ?pool_used_iops:int64 ->
    ?pool_used_throughput:int64 ->
    ?pool_user_written_bytes:int64 ->
    ?total_provisioned_disk_capacity_gb:int64 ->
    ?total_provisioned_disk_iops:int64 ->
    ?total_provisioned_disk_throughput:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Config for each project in the share settings.

@canonical Gcloud_compute_v1.Storage_pool_share_settings_project_config *)
module Storage_pool_share_settings_project_config : sig
  type t = {
    project_id : string option;
        (** The project ID, should be same as the key of this project config in the parent map. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?project_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Share settings for the storage pool.

@canonical Gcloud_compute_v1.Storage_pool_share_settings *)
module Storage_pool_share_settings : sig
  type t = {
    project_map :
      Storage_pool_share_settings_project_config.t Gcloud_runtime.String_map.t
      option;
        (** A map of project id and project config. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?project_map:
      Storage_pool_share_settings_project_config.t Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The status of storage pool creation.

{[
 - CREATING: Storage pool is provisioning.
 storagePool.
 - FAILED: Storage pool creation failed.
 - READY: Storage pool is ready for use.
 - DELETING: Storage pool is deleting.
]}

@canonical Gcloud_compute_v1.Storage_pool_state *)
module Storage_pool_state : sig
  type t =
    | CREATING  (** StoragePool is provisioning *)
    | DELETING  (** StoragePool is deleting. *)
    | FAILED  (** StoragePool creation failed. *)
    | READY  (** StoragePool is ready for use. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a zonal storage pool resource.

@canonical Gcloud_compute_v1.Storage_pool *)
module Storage_pool : sig
  type t = {
    capacity_provisioning_type :
      Storage_pool_capacity_provisioning_type.t option;
        (** Provisioning type of the byte capacity of the pool. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    exapool_provisioned_capacity_gb :
      Storage_pool_exapool_provisioned_capacity_gb.t option;
        (** Provisioned capacities for each SKU for this Exapool in GiB *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#storagePool for storage pools. Default: [compute#storagePool]. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this storage pool, which is essentially a hash of the labels set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve a storage pool. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels to apply to this storage pool. These can be later modified by the setLabels method. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    params : Storage_pool_params.t option;
        (** Input only. Additional params passed with the request, but not persisted as part of resource payload. *)
    performance_provisioning_type :
      Storage_pool_performance_provisioning_type.t option;
        (** Provisioning type of the performance-related parameters of the pool, such as throughput and IOPS. *)
    pool_provisioned_capacity_gb : int64 option;
        (** Size of the storage pool in GiB. For more information about the size limits, see https://cloud.google.com/compute/docs/disks/storage-pools. *)
    pool_provisioned_iops : int64 option;
        (** Provisioned IOPS of the storage pool. Only relevant if the storage pool type is hyperdisk-balanced. *)
    pool_provisioned_throughput : int64 option;
        (** Provisioned throughput of the storage pool in MiB/s. Only relevant if the storage pool type is hyperdisk-balanced or hyperdisk-throughput. *)
    resource_status : Storage_pool_resource_status.t option;
        (** Output only. \[Output Only\] Status information for the storage pool resource. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource's resource id. *)
    share_settings : Storage_pool_share_settings.t option;
        (** Share settings for the storage pool. *)
    state : Storage_pool_state.t option;
        (** Output only. \[Output Only\] The status of storage pool creation.

{[
 - CREATING: Storage pool is provisioning.
 storagePool.
 - FAILED: Storage pool creation failed.
 - READY: Storage pool is ready for use.
 - DELETING: Storage pool is deleting.
]} *)
    status : Storage_pool_resource_status.t option;
        (** Output only. \[Output Only\] Status information for the storage pool resource. *)
    storage_pool_type : string option;  (** Type of the storage pool. *)
    zone : string option;
        (** Output only. \[Output Only\] URL of the zone where the storage pool resides. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?capacity_provisioning_type:Storage_pool_capacity_provisioning_type.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?exapool_provisioned_capacity_gb:
      Storage_pool_exapool_provisioned_capacity_gb.t ->
    ?id:int64 ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?name:string ->
    ?params:Storage_pool_params.t ->
    ?performance_provisioning_type:Storage_pool_performance_provisioning_type.t ->
    ?pool_provisioned_capacity_gb:int64 ->
    ?pool_provisioned_iops:int64 ->
    ?pool_provisioned_throughput:int64 ->
    ?resource_status:Storage_pool_resource_status.t ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?share_settings:Storage_pool_share_settings.t ->
    ?state:Storage_pool_state.t ->
    ?status:Storage_pool_resource_status.t ->
    ?storage_pool_type:string ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Storage_pools_scoped_list_warning_code *)
module Storage_pools_scoped_list_warning_code : sig
  type t =
    | CLEANUP_FAILED
        (** Warning about failed cleanup of transient changes made by a failed operation. *)
    | DEPRECATED_RESOURCE_USED
        (** A link to a deprecated resource was created. *)
    | DEPRECATED_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as deprecated *)
    | DISK_SIZE_LARGER_THAN_IMAGE_SIZE
        (** The user created a boot disk that is larger than image size. *)
    | EXPERIMENTAL_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as experimental *)
    | EXTERNAL_API_WARNING
        (** Warning that is present in an external api call *)
    | FIELD_VALUE_OVERRIDEN
        (** Warning that value of a field has been overridden. Deprecated unused field.

{b Deprecated.} *)
    | INJECTED_KERNELS_DEPRECATED
        (** The operation involved use of an injected kernel, which is deprecated. *)
    | INVALID_HEALTH_CHECK_FOR_DYNAMIC_WIEGHTED_LB
        (** A WEIGHTED_MAGLEV backend service is associated with a health check that is not of type HTTP/HTTPS/HTTP2. *)
    | LARGE_DEPLOYMENT_WARNING
        (** When deploying a deployment with a exceedingly large number of resources *)
    | LIST_OVERHEAD_QUOTA_EXCEED
        (** Resource can't be retrieved due to list overhead quota exceed which captures the amount of resources filtered out by user-defined list filter. *)
    | MISSING_TYPE_DEPENDENCY  (** A resource depends on a missing type *)
    | NEXT_HOP_ADDRESS_NOT_ASSIGNED
        (** The route's nextHopIp address is not assigned to an instance on the network. *)
    | NEXT_HOP_CANNOT_IP_FORWARD
        (** The route's next hop instance cannot ip forward. *)
    | NEXT_HOP_INSTANCE_HAS_NO_IPV6_INTERFACE
        (** The route's nextHopInstance URL refers to an instance that does not have an ipv6 interface on the same network as the route. *)
    | NEXT_HOP_INSTANCE_NOT_FOUND
        (** The route's nextHopInstance URL refers to an instance that does not exist. *)
    | NEXT_HOP_INSTANCE_NOT_ON_NETWORK
        (** The route's nextHopInstance URL refers to an instance that is not on the same network as the route. *)
    | NEXT_HOP_NOT_RUNNING
        (** The route's next hop instance does not have a status of RUNNING. *)
    | NOT_CRITICAL_ERROR
        (** Error which is not critical. We decided to continue the process despite the mentioned error. *)
    | NO_RESULTS_ON_PAGE
        (** No results are present on a particular list page. *)
    | PARTIAL_SUCCESS
        (** Success is reported, but some results may be missing due to errors *)
    | QUOTA_INFO_UNAVAILABLE
        (** Quota information is not available to client requests (e.g: regions.list). *)
    | REQUIRED_TOS_AGREEMENT
        (** The user attempted to use a resource that requires a TOS they have not accepted. *)
    | RESOURCE_IN_USE_BY_OTHER_RESOURCE_WARNING
        (** Warning that a resource is in use. *)
    | RESOURCE_NOT_DELETED
        (** One or more of the resources set to auto-delete could not be deleted because they were in use. *)
    | SCHEMA_VALIDATION_IGNORED
        (** When a resource schema validation is ignored. *)
    | SINGLE_INSTANCE_PROPERTY_TEMPLATE
        (** Instance template used in instance group manager is valid as such, but its application does not make a lot of sense, because it allows only single instance in instance group. *)
    | UNDECLARED_PROPERTIES
        (** When undeclared properties in the schema are present *)
    | UNREACHABLE  (** A given scope cannot be reached. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [data] member of {!Gcloud_compute_v1.Storage_pools_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Storage_pools_scoped_list_warning_data_item *)
module Storage_pools_scoped_list_warning_data_item : sig
  type t = {
    key : string option;
        (** \[Output Only\] A key that provides more detail on the warning being returned. For example, for warnings where there are no results in a list request for a particular zone, this key might be scope and the key value might be the zone name. Other examples might be a key indicating a deprecated resource and a suggested replacement, or a warning about invalid network settings (for example, if an instance attempts to perform IP forwarding but is not enabled for IP forwarding). *)
    value : string option;
        (** \[Output Only\] A warning data value corresponding to the key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] Informational warning which replaces the list of storage pool when the list is empty.

@canonical Gcloud_compute_v1.Storage_pools_scoped_list_warning *)
module Storage_pools_scoped_list_warning : sig
  type t = {
    code : Storage_pools_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Storage_pools_scoped_list_warning_data_item.t list option;
        [@ocaml.doc
          "\\[Output Only\\] Metadata about this warning in key: value format. \
           For example:\n\n\
           \"data\": \\[ \\{ \"key\": \"scope\", \"value\": \
           \"zones/us-east1-d\" \\}\\]"]
    message : string option;
        (** \[Output Only\] A human-readable description of the warning code. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:Storage_pools_scoped_list_warning_code.t ->
    ?data:Storage_pools_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Storage_pool_aggregated_list.t}.

@canonical Gcloud_compute_v1.Storage_pools_scoped_list *)
module Storage_pools_scoped_list : sig
  type t = {
    storage_pools : Storage_pool.t list option;
        (** \[Output Only\] A list of storage pool contained in this scope. *)
    warning : Storage_pools_scoped_list_warning.t option;
        (** \[Output Only\] Informational warning which replaces the list of storage pool when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?storage_pools:Storage_pool.t list ->
    ?warning:Storage_pools_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Storage_pool_aggregated_list_warning_code *)
module Storage_pool_aggregated_list_warning_code : sig
  type t =
    | CLEANUP_FAILED
        (** Warning about failed cleanup of transient changes made by a failed operation. *)
    | DEPRECATED_RESOURCE_USED
        (** A link to a deprecated resource was created. *)
    | DEPRECATED_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as deprecated *)
    | DISK_SIZE_LARGER_THAN_IMAGE_SIZE
        (** The user created a boot disk that is larger than image size. *)
    | EXPERIMENTAL_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as experimental *)
    | EXTERNAL_API_WARNING
        (** Warning that is present in an external api call *)
    | FIELD_VALUE_OVERRIDEN
        (** Warning that value of a field has been overridden. Deprecated unused field.

{b Deprecated.} *)
    | INJECTED_KERNELS_DEPRECATED
        (** The operation involved use of an injected kernel, which is deprecated. *)
    | INVALID_HEALTH_CHECK_FOR_DYNAMIC_WIEGHTED_LB
        (** A WEIGHTED_MAGLEV backend service is associated with a health check that is not of type HTTP/HTTPS/HTTP2. *)
    | LARGE_DEPLOYMENT_WARNING
        (** When deploying a deployment with a exceedingly large number of resources *)
    | LIST_OVERHEAD_QUOTA_EXCEED
        (** Resource can't be retrieved due to list overhead quota exceed which captures the amount of resources filtered out by user-defined list filter. *)
    | MISSING_TYPE_DEPENDENCY  (** A resource depends on a missing type *)
    | NEXT_HOP_ADDRESS_NOT_ASSIGNED
        (** The route's nextHopIp address is not assigned to an instance on the network. *)
    | NEXT_HOP_CANNOT_IP_FORWARD
        (** The route's next hop instance cannot ip forward. *)
    | NEXT_HOP_INSTANCE_HAS_NO_IPV6_INTERFACE
        (** The route's nextHopInstance URL refers to an instance that does not have an ipv6 interface on the same network as the route. *)
    | NEXT_HOP_INSTANCE_NOT_FOUND
        (** The route's nextHopInstance URL refers to an instance that does not exist. *)
    | NEXT_HOP_INSTANCE_NOT_ON_NETWORK
        (** The route's nextHopInstance URL refers to an instance that is not on the same network as the route. *)
    | NEXT_HOP_NOT_RUNNING
        (** The route's next hop instance does not have a status of RUNNING. *)
    | NOT_CRITICAL_ERROR
        (** Error which is not critical. We decided to continue the process despite the mentioned error. *)
    | NO_RESULTS_ON_PAGE
        (** No results are present on a particular list page. *)
    | PARTIAL_SUCCESS
        (** Success is reported, but some results may be missing due to errors *)
    | QUOTA_INFO_UNAVAILABLE
        (** Quota information is not available to client requests (e.g: regions.list). *)
    | REQUIRED_TOS_AGREEMENT
        (** The user attempted to use a resource that requires a TOS they have not accepted. *)
    | RESOURCE_IN_USE_BY_OTHER_RESOURCE_WARNING
        (** Warning that a resource is in use. *)
    | RESOURCE_NOT_DELETED
        (** One or more of the resources set to auto-delete could not be deleted because they were in use. *)
    | SCHEMA_VALIDATION_IGNORED
        (** When a resource schema validation is ignored. *)
    | SINGLE_INSTANCE_PROPERTY_TEMPLATE
        (** Instance template used in instance group manager is valid as such, but its application does not make a lot of sense, because it allows only single instance in instance group. *)
    | UNDECLARED_PROPERTIES
        (** When undeclared properties in the schema are present *)
    | UNREACHABLE  (** A given scope cannot be reached. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [data] member of {!Gcloud_compute_v1.Storage_pool_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Storage_pool_aggregated_list_warning_data_item *)
module Storage_pool_aggregated_list_warning_data_item : sig
  type t = {
    key : string option;
        (** \[Output Only\] A key that provides more detail on the warning being returned. For example, for warnings where there are no results in a list request for a particular zone, this key might be scope and the key value might be the zone name. Other examples might be a key indicating a deprecated resource and a suggested replacement, or a warning about invalid network settings (for example, if an instance attempts to perform IP forwarding but is not enabled for IP forwarding). *)
    value : string option;
        (** \[Output Only\] A warning data value corresponding to the key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] Informational warning message.

@canonical Gcloud_compute_v1.Storage_pool_aggregated_list_warning *)
module Storage_pool_aggregated_list_warning : sig
  type t = {
    code : Storage_pool_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Storage_pool_aggregated_list_warning_data_item.t list option;
        [@ocaml.doc
          "\\[Output Only\\] Metadata about this warning in key: value format. \
           For example:\n\n\
           \"data\": \\[ \\{ \"key\": \"scope\", \"value\": \
           \"zones/us-east1-d\" \\}\\]"]
    message : string option;
        (** \[Output Only\] A human-readable description of the warning code. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:Storage_pool_aggregated_list_warning_code.t ->
    ?data:Storage_pool_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Storage_pool_aggregated_list *)
module Storage_pool_aggregated_list : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Storage_pools_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of StoragePoolsScopedList resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#storagePoolAggregatedList for aggregated lists of storage pools. Default: [compute#storagePoolAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Storage_pool_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Storage_pools_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Storage_pool_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The disk status.

@canonical Gcloud_compute_v1.Storage_pool_disk_status *)
module Storage_pool_disk_status : sig
  type t =
    | CREATING  (** Disk is provisioning *)
    | DELETING  (** Disk is deleting. *)
    | FAILED  (** Disk creation failed. *)
    | READY  (** Disk is ready for use. *)
    | RESTORING  (** Source data is being copied into the disk. *)
    | UNAVAILABLE
        (** Disk is currently unavailable and cannot be accessed, attached or detached. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Storage_pool_list_disks.t}.

@canonical Gcloud_compute_v1.Storage_pool_disk *)
module Storage_pool_disk : sig
  type t = {
    attached_instances : string list option;
        (** Output only. \[Output Only\] Instances this disk is attached to. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    disk : string option;
        (** Output only. \[Output Only\] The URL of the disk. *)
    name : string option;
        (** Output only. \[Output Only\] The name of the disk. *)
    provisioned_iops : int64 option;
        (** Output only. \[Output Only\] The number of IOPS provisioned for the disk. *)
    provisioned_throughput : int64 option;
        (** Output only. \[Output Only\] The throughput provisioned for the disk. *)
    resource_policies : string list option;
        (** Output only. \[Output Only\] Resource policies applied to disk for automatic snapshot creations. *)
    size_gb : int64 option;
        (** Output only. \[Output Only\] The disk size, in GB. *)
    status : Storage_pool_disk_status.t option;
        (** Output only. \[Output Only\] The disk status. *)
    type_ : string option;  (** Output only. \[Output Only\] The disk type. *)
    used_bytes : int64 option;
        (** Output only. \[Output Only\] Amount of disk space used. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attached_instances:string list ->
    ?creation_timestamp:string ->
    ?disk:string ->
    ?name:string ->
    ?provisioned_iops:int64 ->
    ?provisioned_throughput:int64 ->
    ?resource_policies:string list ->
    ?size_gb:int64 ->
    ?status:Storage_pool_disk_status.t ->
    ?type_:string ->
    ?used_bytes:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Storage_pool_list_warning_code *)
module Storage_pool_list_warning_code : sig
  type t =
    | CLEANUP_FAILED
        (** Warning about failed cleanup of transient changes made by a failed operation. *)
    | DEPRECATED_RESOURCE_USED
        (** A link to a deprecated resource was created. *)
    | DEPRECATED_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as deprecated *)
    | DISK_SIZE_LARGER_THAN_IMAGE_SIZE
        (** The user created a boot disk that is larger than image size. *)
    | EXPERIMENTAL_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as experimental *)
    | EXTERNAL_API_WARNING
        (** Warning that is present in an external api call *)
    | FIELD_VALUE_OVERRIDEN
        (** Warning that value of a field has been overridden. Deprecated unused field.

{b Deprecated.} *)
    | INJECTED_KERNELS_DEPRECATED
        (** The operation involved use of an injected kernel, which is deprecated. *)
    | INVALID_HEALTH_CHECK_FOR_DYNAMIC_WIEGHTED_LB
        (** A WEIGHTED_MAGLEV backend service is associated with a health check that is not of type HTTP/HTTPS/HTTP2. *)
    | LARGE_DEPLOYMENT_WARNING
        (** When deploying a deployment with a exceedingly large number of resources *)
    | LIST_OVERHEAD_QUOTA_EXCEED
        (** Resource can't be retrieved due to list overhead quota exceed which captures the amount of resources filtered out by user-defined list filter. *)
    | MISSING_TYPE_DEPENDENCY  (** A resource depends on a missing type *)
    | NEXT_HOP_ADDRESS_NOT_ASSIGNED
        (** The route's nextHopIp address is not assigned to an instance on the network. *)
    | NEXT_HOP_CANNOT_IP_FORWARD
        (** The route's next hop instance cannot ip forward. *)
    | NEXT_HOP_INSTANCE_HAS_NO_IPV6_INTERFACE
        (** The route's nextHopInstance URL refers to an instance that does not have an ipv6 interface on the same network as the route. *)
    | NEXT_HOP_INSTANCE_NOT_FOUND
        (** The route's nextHopInstance URL refers to an instance that does not exist. *)
    | NEXT_HOP_INSTANCE_NOT_ON_NETWORK
        (** The route's nextHopInstance URL refers to an instance that is not on the same network as the route. *)
    | NEXT_HOP_NOT_RUNNING
        (** The route's next hop instance does not have a status of RUNNING. *)
    | NOT_CRITICAL_ERROR
        (** Error which is not critical. We decided to continue the process despite the mentioned error. *)
    | NO_RESULTS_ON_PAGE
        (** No results are present on a particular list page. *)
    | PARTIAL_SUCCESS
        (** Success is reported, but some results may be missing due to errors *)
    | QUOTA_INFO_UNAVAILABLE
        (** Quota information is not available to client requests (e.g: regions.list). *)
    | REQUIRED_TOS_AGREEMENT
        (** The user attempted to use a resource that requires a TOS they have not accepted. *)
    | RESOURCE_IN_USE_BY_OTHER_RESOURCE_WARNING
        (** Warning that a resource is in use. *)
    | RESOURCE_NOT_DELETED
        (** One or more of the resources set to auto-delete could not be deleted because they were in use. *)
    | SCHEMA_VALIDATION_IGNORED
        (** When a resource schema validation is ignored. *)
    | SINGLE_INSTANCE_PROPERTY_TEMPLATE
        (** Instance template used in instance group manager is valid as such, but its application does not make a lot of sense, because it allows only single instance in instance group. *)
    | UNDECLARED_PROPERTIES
        (** When undeclared properties in the schema are present *)
    | UNREACHABLE  (** A given scope cannot be reached. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [data] member of {!Gcloud_compute_v1.Storage_pool_list_warning.t}.

@canonical Gcloud_compute_v1.Storage_pool_list_warning_data_item *)
module Storage_pool_list_warning_data_item : sig
  type t = {
    key : string option;
        (** \[Output Only\] A key that provides more detail on the warning being returned. For example, for warnings where there are no results in a list request for a particular zone, this key might be scope and the key value might be the zone name. Other examples might be a key indicating a deprecated resource and a suggested replacement, or a warning about invalid network settings (for example, if an instance attempts to perform IP forwarding but is not enabled for IP forwarding). *)
    value : string option;
        (** \[Output Only\] A warning data value corresponding to the key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] Informational warning message.

@canonical Gcloud_compute_v1.Storage_pool_list_warning *)
module Storage_pool_list_warning : sig
  type t = {
    code : Storage_pool_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Storage_pool_list_warning_data_item.t list option;
        [@ocaml.doc
          "\\[Output Only\\] Metadata about this warning in key: value format. \
           For example:\n\n\
           \"data\": \\[ \\{ \"key\": \"scope\", \"value\": \
           \"zones/us-east1-d\" \\}\\]"]
    message : string option;
        (** \[Output Only\] A human-readable description of the warning code. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:Storage_pool_list_warning_code.t ->
    ?data:Storage_pool_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of StoragePool resources.

@canonical Gcloud_compute_v1.Storage_pool_list *)
module Storage_pool_list : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Storage_pool.t list option;  (** A list of StoragePool resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#storagePoolList for lists of storagePools. Default: [compute#storagePoolList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. end_interface: MixerListResponseWithEtagBuilder *)
    warning : Storage_pool_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Storage_pool.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Storage_pool_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Storage_pool_list_disks_warning_code *)
module Storage_pool_list_disks_warning_code : sig
  type t =
    | CLEANUP_FAILED
        (** Warning about failed cleanup of transient changes made by a failed operation. *)
    | DEPRECATED_RESOURCE_USED
        (** A link to a deprecated resource was created. *)
    | DEPRECATED_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as deprecated *)
    | DISK_SIZE_LARGER_THAN_IMAGE_SIZE
        (** The user created a boot disk that is larger than image size. *)
    | EXPERIMENTAL_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as experimental *)
    | EXTERNAL_API_WARNING
        (** Warning that is present in an external api call *)
    | FIELD_VALUE_OVERRIDEN
        (** Warning that value of a field has been overridden. Deprecated unused field.

{b Deprecated.} *)
    | INJECTED_KERNELS_DEPRECATED
        (** The operation involved use of an injected kernel, which is deprecated. *)
    | INVALID_HEALTH_CHECK_FOR_DYNAMIC_WIEGHTED_LB
        (** A WEIGHTED_MAGLEV backend service is associated with a health check that is not of type HTTP/HTTPS/HTTP2. *)
    | LARGE_DEPLOYMENT_WARNING
        (** When deploying a deployment with a exceedingly large number of resources *)
    | LIST_OVERHEAD_QUOTA_EXCEED
        (** Resource can't be retrieved due to list overhead quota exceed which captures the amount of resources filtered out by user-defined list filter. *)
    | MISSING_TYPE_DEPENDENCY  (** A resource depends on a missing type *)
    | NEXT_HOP_ADDRESS_NOT_ASSIGNED
        (** The route's nextHopIp address is not assigned to an instance on the network. *)
    | NEXT_HOP_CANNOT_IP_FORWARD
        (** The route's next hop instance cannot ip forward. *)
    | NEXT_HOP_INSTANCE_HAS_NO_IPV6_INTERFACE
        (** The route's nextHopInstance URL refers to an instance that does not have an ipv6 interface on the same network as the route. *)
    | NEXT_HOP_INSTANCE_NOT_FOUND
        (** The route's nextHopInstance URL refers to an instance that does not exist. *)
    | NEXT_HOP_INSTANCE_NOT_ON_NETWORK
        (** The route's nextHopInstance URL refers to an instance that is not on the same network as the route. *)
    | NEXT_HOP_NOT_RUNNING
        (** The route's next hop instance does not have a status of RUNNING. *)
    | NOT_CRITICAL_ERROR
        (** Error which is not critical. We decided to continue the process despite the mentioned error. *)
    | NO_RESULTS_ON_PAGE
        (** No results are present on a particular list page. *)
    | PARTIAL_SUCCESS
        (** Success is reported, but some results may be missing due to errors *)
    | QUOTA_INFO_UNAVAILABLE
        (** Quota information is not available to client requests (e.g: regions.list). *)
    | REQUIRED_TOS_AGREEMENT
        (** The user attempted to use a resource that requires a TOS they have not accepted. *)
    | RESOURCE_IN_USE_BY_OTHER_RESOURCE_WARNING
        (** Warning that a resource is in use. *)
    | RESOURCE_NOT_DELETED
        (** One or more of the resources set to auto-delete could not be deleted because they were in use. *)
    | SCHEMA_VALIDATION_IGNORED
        (** When a resource schema validation is ignored. *)
    | SINGLE_INSTANCE_PROPERTY_TEMPLATE
        (** Instance template used in instance group manager is valid as such, but its application does not make a lot of sense, because it allows only single instance in instance group. *)
    | UNDECLARED_PROPERTIES
        (** When undeclared properties in the schema are present *)
    | UNREACHABLE  (** A given scope cannot be reached. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [data] member of {!Gcloud_compute_v1.Storage_pool_list_disks_warning.t}.

@canonical Gcloud_compute_v1.Storage_pool_list_disks_warning_data_item *)
module Storage_pool_list_disks_warning_data_item : sig
  type t = {
    key : string option;
        (** \[Output Only\] A key that provides more detail on the warning being returned. For example, for warnings where there are no results in a list request for a particular zone, this key might be scope and the key value might be the zone name. Other examples might be a key indicating a deprecated resource and a suggested replacement, or a warning about invalid network settings (for example, if an instance attempts to perform IP forwarding but is not enabled for IP forwarding). *)
    value : string option;
        (** \[Output Only\] A warning data value corresponding to the key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] Informational warning message.

@canonical Gcloud_compute_v1.Storage_pool_list_disks_warning *)
module Storage_pool_list_disks_warning : sig
  type t = {
    code : Storage_pool_list_disks_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Storage_pool_list_disks_warning_data_item.t list option;
        [@ocaml.doc
          "\\[Output Only\\] Metadata about this warning in key: value format. \
           For example:\n\n\
           \"data\": \\[ \\{ \"key\": \"scope\", \"value\": \
           \"zones/us-east1-d\" \\}\\]"]
    message : string option;
        (** \[Output Only\] A human-readable description of the warning code. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:Storage_pool_list_disks_warning_code.t ->
    ?data:Storage_pool_list_disks_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Storage_pool_list_disks *)
module Storage_pool_list_disks : sig
  type t = {
    etag : string option;
    id : string option;
        (** Output only. \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Storage_pool_disk.t list option;
        (** A list of StoragePoolDisk resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#storagePoolListDisks for lists of disks in a storagePool. Default: [compute#storagePoolListDisks]. *)
    next_page_token : string option;
        (** Output only. \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. end_interface: MixerListResponseWithEtagBuilder *)
    warning : Storage_pool_list_disks_warning.t option;
        (** Output only. \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Storage_pool_disk.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Storage_pool_list_disks_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

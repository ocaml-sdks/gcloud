(** Schemas (part 117): see {!Gcloud_compute_v1}. *)

(**/**)

module Deprecation_status = Schemas_3.Deprecation_status

(**/**)

(** Type of the [bundledLocalSsds] member of {!Gcloud_compute_v1.Machine_type.t}.

@canonical Gcloud_compute_v1.Bundled_local_ssds *)
module Bundled_local_ssds : sig
  type t = {
    default_interface : string option;
        (** The default disk interface if the interface is not specified. *)
    partition_count : int option;  (** The number of partitions. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?default_interface:string -> ?partition_count:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [accelerators] member of {!Gcloud_compute_v1.Machine_type.t}.

@canonical Gcloud_compute_v1.Machine_type_accelerators_item *)
module Machine_type_accelerators_item : sig
  type t = {
    guest_accelerator_count : int option;
        (** Number of accelerator cards exposed to the guest. *)
    guest_accelerator_type : string option;
        (** The accelerator type resource name, not a full URL, e.g.nvidia-tesla-t4. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?guest_accelerator_count:int -> ?guest_accelerator_type:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The architecture of the machine type.

@canonical Gcloud_compute_v1.Machine_type_architecture *)
module Machine_type_architecture : sig
  type t =
    | ARCHITECTURE_UNSPECIFIED
        (** Default value indicating Architecture is not set. *)
    | ARM64  (** Machines with architecture ARM64 *)
    | X86_64  (** Machines with architecture X86_64 *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a Machine Type resource.

You can use specific machine types for your VM instances based on performance and pricing requirements. For more information, readMachine Types.

@canonical Gcloud_compute_v1.Machine_type *)
module Machine_type : sig
  type t = {
    accelerators : Machine_type_accelerators_item.t list option;
        (** \[Output Only\] A list of accelerator configurations assigned to this machine type. *)
    architecture : Machine_type_architecture.t option;
        (** \[Output Only\] The architecture of the machine type. *)
    bundled_local_ssds : Bundled_local_ssds.t option;
        (** \[Output Only\] The configuration of bundled local SSD for the machine type. *)
    creation_timestamp : string option;
        (** \[Output Only\] Creation timestamp inRFC3339 text format. *)
    deprecated : Deprecation_status.t option;
        (** \[Output Only\] The deprecation status associated with this machine type. Only applicable if the machine type is unavailable. *)
    description : string option;
        (** \[Output Only\] An optional textual description of the resource. *)
    guest_cpus : int option;
        (** \[Output Only\] The number of virtual CPUs that are available to the instance. *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    image_space_gb : int option;
        (** \[Deprecated\] This property is deprecated and will never be populated with any relevant values. *)
    is_shared_cpu : bool option;
        (** \[Output Only\] Whether this machine type has a shared CPU. SeeShared-core machine types for more information. *)
    kind : string option;
        (** Output only. \[Output Only\] The type of the resource. Alwayscompute#machineType for machine types. Default: [compute#machineType]. *)
    maximum_persistent_disks : int option;
        (** \[Output Only\] Maximum persistent disks allowed. *)
    maximum_persistent_disks_size_gb : int64 option;
        (** \[Output Only\] Maximum total persistent disks size (GB) allowed. *)
    memory_mb : int option;
        (** \[Output Only\] The amount of physical memory available to the instance, defined in MB. *)
    name : string option;
        (** \[Output Only\] Name of the resource. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    zone : string option;
        (** \[Output Only\] The name of the zone where the machine type resides, such as us-central1-a. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerators:Machine_type_accelerators_item.t list ->
    ?architecture:Machine_type_architecture.t ->
    ?bundled_local_ssds:Bundled_local_ssds.t ->
    ?creation_timestamp:string ->
    ?deprecated:Deprecation_status.t ->
    ?description:string ->
    ?guest_cpus:int ->
    ?id:int64 ->
    ?image_space_gb:int ->
    ?is_shared_cpu:bool ->
    ?kind:string ->
    ?maximum_persistent_disks:int ->
    ?maximum_persistent_disks_size_gb:int64 ->
    ?memory_mb:int ->
    ?name:string ->
    ?self_link:string ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Machine_types_scoped_list_warning_code *)
module Machine_types_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Machine_types_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Machine_types_scoped_list_warning_data_item *)
module Machine_types_scoped_list_warning_data_item : sig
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

(** \[Output Only\] An informational warning that appears when the machine types list is empty.

@canonical Gcloud_compute_v1.Machine_types_scoped_list_warning *)
module Machine_types_scoped_list_warning : sig
  type t = {
    code : Machine_types_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Machine_types_scoped_list_warning_data_item.t list option;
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
    ?code:Machine_types_scoped_list_warning_code.t ->
    ?data:Machine_types_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Machine_type_aggregated_list.t}.

@canonical Gcloud_compute_v1.Machine_types_scoped_list *)
module Machine_types_scoped_list : sig
  type t = {
    machine_types : Machine_type.t list option;
        (** \[Output Only\] A list of machine types contained in this scope. *)
    warning : Machine_types_scoped_list_warning.t option;
        (** \[Output Only\] An informational warning that appears when the machine types list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?machine_types:Machine_type.t list ->
    ?warning:Machine_types_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Machine_type_aggregated_list_warning_code *)
module Machine_type_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Machine_type_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Machine_type_aggregated_list_warning_data_item *)
module Machine_type_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Machine_type_aggregated_list_warning *)
module Machine_type_aggregated_list_warning : sig
  type t = {
    code : Machine_type_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Machine_type_aggregated_list_warning_data_item.t list option;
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
    ?code:Machine_type_aggregated_list_warning_code.t ->
    ?data:Machine_type_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Machine_type_aggregated_list *)
module Machine_type_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Machine_types_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of MachineTypesScopedList resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#machineTypeAggregatedList for aggregated lists of machine types. Default: [compute#machineTypeAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Machine_type_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Machine_types_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Machine_type_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Machine_type_list_warning_code *)
module Machine_type_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Machine_type_list_warning.t}.

@canonical Gcloud_compute_v1.Machine_type_list_warning_data_item *)
module Machine_type_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Machine_type_list_warning *)
module Machine_type_list_warning : sig
  type t = {
    code : Machine_type_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Machine_type_list_warning_data_item.t list option;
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
    ?code:Machine_type_list_warning_code.t ->
    ?data:Machine_type_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of machine types.

@canonical Gcloud_compute_v1.Machine_type_list *)
module Machine_type_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Machine_type.t list option;  (** A list of MachineType resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#machineTypeList for lists of machine types. Default: [compute#machineTypeList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Machine_type_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Machine_type.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Machine_type_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

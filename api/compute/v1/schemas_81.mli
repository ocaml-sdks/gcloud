(** Schemas (part 81): see {!Gcloud_compute_v1}. *)

(**/**)

module Instance_group_manager = Schemas_84.Instance_group_manager
module Instance_managed_by_igm_error = Schemas_84.Instance_managed_by_igm_error
module Managed_instance = Schemas_84.Managed_instance
module Per_instance_config = Schemas_76.Per_instance_config

(**/**)

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Instance_group_managers_scoped_list_warning_code *)
module Instance_group_managers_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Instance_group_managers_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Instance_group_managers_scoped_list_warning_data_item *)
module Instance_group_managers_scoped_list_warning_data_item : sig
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

(** Output only. The warning that replaces the list of managed instance groups when the list is empty.

@canonical Gcloud_compute_v1.Instance_group_managers_scoped_list_warning *)
module Instance_group_managers_scoped_list_warning : sig
  type t = {
    code : Instance_group_managers_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Instance_group_managers_scoped_list_warning_data_item.t list option;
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
    ?code:Instance_group_managers_scoped_list_warning_code.t ->
    ?data:Instance_group_managers_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Instance_group_manager_aggregated_list.t}.

@canonical Gcloud_compute_v1.Instance_group_managers_scoped_list *)
module Instance_group_managers_scoped_list : sig
  type t = {
    instance_group_managers : Instance_group_manager.t list option;
        (** Output only. The list of managed instance groups that are contained in the specified project and zone. *)
    warning : Instance_group_managers_scoped_list_warning.t option;
        (** Output only. The warning that replaces the list of managed instance groups when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_group_managers:Instance_group_manager.t list ->
    ?warning:Instance_group_managers_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Instance_group_manager_aggregated_list_warning_code *)
module Instance_group_manager_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Instance_group_manager_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_aggregated_list_warning_data_item *)
module Instance_group_manager_aggregated_list_warning_data_item : sig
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

(** Output only. Informational warning message.

@canonical Gcloud_compute_v1.Instance_group_manager_aggregated_list_warning *)
module Instance_group_manager_aggregated_list_warning : sig
  type t = {
    code : Instance_group_manager_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data :
      Instance_group_manager_aggregated_list_warning_data_item.t list option;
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
    ?code:Instance_group_manager_aggregated_list_warning_code.t ->
    ?data:Instance_group_manager_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_manager_aggregated_list *)
module Instance_group_manager_aggregated_list : sig
  type t = {
    id : string option;
        (** Output only. Unique identifier for the resource; defined by the server. *)
    items :
      Instance_group_managers_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of InstanceGroupManagersScopedList resources. *)
    kind : string option;
        (** Output only. The resource type, which is alwayscompute#instanceGroupManagerAggregatedList for an aggregated list of managed instance groups. Default: [compute#instanceGroupManagerAggregatedList]. *)
    next_page_token : string option;
        (** Output only. This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. Unreachable resources. *)
    warning : Instance_group_manager_aggregated_list_warning.t option;
        (** Output only. Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Instance_group_managers_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Instance_group_manager_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Instance_group_manager_list_warning_code *)
module Instance_group_manager_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Instance_group_manager_list_warning.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_list_warning_data_item *)
module Instance_group_manager_list_warning_data_item : sig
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

(** Output only. Informational warning message.

@canonical Gcloud_compute_v1.Instance_group_manager_list_warning *)
module Instance_group_manager_list_warning : sig
  type t = {
    code : Instance_group_manager_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Instance_group_manager_list_warning_data_item.t list option;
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
    ?code:Instance_group_manager_list_warning_code.t ->
    ?data:Instance_group_manager_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A list of managed instance groups.

@canonical Gcloud_compute_v1.Instance_group_manager_list *)
module Instance_group_manager_list : sig
  type t = {
    id : string option;
        (** Output only. Unique identifier for the resource; defined by the server. *)
    items : Instance_group_manager.t list option;
        (** A list of InstanceGroupManager resources. *)
    kind : string option;
        (** Output only. The resource type, which is always compute#instanceGroupManagerList for a list of managed instance groups. Default: [compute#instanceGroupManagerList]. *)
    next_page_token : string option;
        (** Output only. This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. Server-defined URL for this resource. *)
    warning : Instance_group_manager_list_warning.t option;
        (** Output only. Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Instance_group_manager.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Instance_group_manager_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_abandon_instances_request *)
module Instance_group_managers_abandon_instances_request : sig
  type t = {
    instances : string list option;
        (** The URLs of one or more instances to abandon. This can be a full URL or a partial URL, such as zones/\[ZONE\]/instances/\[INSTANCE_NAME\]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instances:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The minimal action that you want to perform on each instance during the update:

{[
 - REPLACE: At minimum, delete the instance and create it
 again. 
]}

{ul
{- RESTART: Stop the instance and start it again.}
{- REFRESH: Do not stop the instance and limit disruption as much as possible.}
{- NONE: Do not disrupt the instance at all.}}

By default, the minimum action is NONE. If your update requires a more disruptive action than you set with this flag, the necessary action is performed to execute the update.

@canonical Gcloud_compute_v1.Instance_group_managers_apply_updates_request_minimal_action *)
module Instance_group_managers_apply_updates_request_minimal_action : sig
  type t =
    | NONE  (** Do not perform any action. *)
    | REFRESH  (** Do not stop the instance. *)
    | REPLACE
        (** (Default.) Replace the instance according to the replacement method option. *)
    | RESTART  (** Stop the instance and start it again. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The most disruptive action that you want to perform on each instance during the update:

{[
 - REPLACE: Delete the instance and create it again.
 - RESTART: Stop the instance and start it again.
 - REFRESH: Do not stop the instance and limit disruption
 as much as possible. 
]}

{ul
{- NONE: Do not disrupt the instance at all.}}

By default, the most disruptive allowed action is REPLACE. If your update requires a more disruptive action than you set with this flag, the update request will fail.

@canonical Gcloud_compute_v1.Instance_group_managers_apply_updates_request_most_disruptive_allowed_action *)
module
  Instance_group_managers_apply_updates_request_most_disruptive_allowed_action : sig
  type t =
    | NONE  (** Do not perform any action. *)
    | REFRESH  (** Do not stop the instance. *)
    | REPLACE
        (** (Default.) Replace the instance according to the replacement method option. *)
    | RESTART  (** Stop the instance and start it again. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** InstanceGroupManagers.applyUpdatesToInstances

@canonical Gcloud_compute_v1.Instance_group_managers_apply_updates_request *)
module Instance_group_managers_apply_updates_request : sig
  type t = {
    all_instances : bool option;
        [@ocaml.doc
          "Flag to update all instances instead of specified list of \
           \"instances\". If the flag is set to true then the instances may \
           not be specified in the request."]
    instances : string list option;
        (** The list of URLs of one or more instances for which you want to apply updates. Each URL can be a full URL or a partial URL, such aszones/\[ZONE\]/instances/\[INSTANCE_NAME\]. *)
    minimal_action :
      Instance_group_managers_apply_updates_request_minimal_action.t option;
        (** The minimal action that you want to perform on each instance during the update:

{[
 - REPLACE: At minimum, delete the instance and create it
 again. 
]}

{ul
{- RESTART: Stop the instance and start it again.}
{- REFRESH: Do not stop the instance and limit disruption as much as possible.}
{- NONE: Do not disrupt the instance at all.}}

By default, the minimum action is NONE. If your update requires a more disruptive action than you set with this flag, the necessary action is performed to execute the update. *)
    most_disruptive_allowed_action :
      Instance_group_managers_apply_updates_request_most_disruptive_allowed_action
      .t
      option;
        (** The most disruptive action that you want to perform on each instance during the update:

{[
 - REPLACE: Delete the instance and create it again.
 - RESTART: Stop the instance and start it again.
 - REFRESH: Do not stop the instance and limit disruption
 as much as possible. 
]}

{ul
{- NONE: Do not disrupt the instance at all.}}

By default, the most disruptive allowed action is REPLACE. If your update requires a more disruptive action than you set with this flag, the update request will fail. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?all_instances:bool ->
    ?instances:string list ->
    ?minimal_action:
      Instance_group_managers_apply_updates_request_minimal_action.t ->
    ?most_disruptive_allowed_action:
      Instance_group_managers_apply_updates_request_most_disruptive_allowed_action
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** InstanceGroupManagers.createInstances

@canonical Gcloud_compute_v1.Instance_group_managers_create_instances_request *)
module Instance_group_managers_create_instances_request : sig
  type t = {
    instances : Per_instance_config.t list option;
        (** \[Required\] List of specifications of per-instance configs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instances:Per_instance_config.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_delete_instances_request *)
module Instance_group_managers_delete_instances_request : sig
  type t = {
    instances : string list option;
        (** The URLs of one or more instances to delete. This can be a full URL or a partial URL, such as zones/\[ZONE\]/instances/\[INSTANCE_NAME\]. Queued instances do not have URL and can be deleted only by name. One cannot specify both URLs and names in a single request. *)
    skip_instances_on_validation_error : bool option;
        (** Specifies whether the request should proceed despite the inclusion of instances that are not members of the group or that are already in the process of being deleted or abandoned. If this field is set to [false] and such an instance is specified in the request, the operation fails. The operation always fails if the request contains a malformed instance URL or a reference to an instance that exists in a zone or region other than the group's zone or region. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instances:string list ->
    ?skip_instances_on_validation_error:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** InstanceGroupManagers.deletePerInstanceConfigs

@canonical Gcloud_compute_v1.Instance_group_managers_delete_per_instance_configs_req *)
module Instance_group_managers_delete_per_instance_configs_req : sig
  type t = {
    names : string list option;
        (** The list of instance names for which we want to delete per-instance configs on this managed instance group. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?names:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_list_errors_response *)
module Instance_group_managers_list_errors_response : sig
  type t = {
    items : Instance_managed_by_igm_error.t list option;
        (** Output only. The list of errors of the managed instance group. *)
    next_page_token : string option;
        (** Output only. This token allows you to get the next page of results for list requests. If the number of results is larger than maxResults , then use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?items:Instance_managed_by_igm_error.t list ->
    ?next_page_token:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_list_managed_instances_response *)
module Instance_group_managers_list_managed_instances_response : sig
  type t = {
    managed_instances : Managed_instance.t list option;
        (** Output only. \[Output Only\] The list of instances in the managed instance group. *)
    next_page_token : string option;
        (** Output only. \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?managed_instances:Managed_instance.t list ->
    ?next_page_token:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Instance_group_managers_list_per_instance_configs_resp_warning_code *)
module Instance_group_managers_list_per_instance_configs_resp_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Instance_group_managers_list_per_instance_configs_resp_warning.t}.

@canonical Gcloud_compute_v1.Instance_group_managers_list_per_instance_configs_resp_warning_data_item *)
module Instance_group_managers_list_per_instance_configs_resp_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Instance_group_managers_list_per_instance_configs_resp_warning *)
module Instance_group_managers_list_per_instance_configs_resp_warning : sig
  type t = {
    code :
      Instance_group_managers_list_per_instance_configs_resp_warning_code.t
      option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data :
      Instance_group_managers_list_per_instance_configs_resp_warning_data_item.t
      list
      option;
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
    ?code:Instance_group_managers_list_per_instance_configs_resp_warning_code.t ->
    ?data:
      Instance_group_managers_list_per_instance_configs_resp_warning_data_item.t
      list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_list_per_instance_configs_resp *)
module Instance_group_managers_list_per_instance_configs_resp : sig
  type t = {
    items : Per_instance_config.t list option;
        (** Output only. \[Output Only\] The list of PerInstanceConfig. *)
    next_page_token : string option;
        (** Output only. \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    warning :
      Instance_group_managers_list_per_instance_configs_resp_warning.t option;
        (** Output only. \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?items:Per_instance_config.t list ->
    ?next_page_token:string ->
    ?warning:Instance_group_managers_list_per_instance_configs_resp_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** InstanceGroupManagers.patchPerInstanceConfigs

@canonical Gcloud_compute_v1.Instance_group_managers_patch_per_instance_configs_req *)
module Instance_group_managers_patch_per_instance_configs_req : sig
  type t = {
    per_instance_configs : Per_instance_config.t list option;
        (** The list of per-instance configurations to insert or patch on this managed instance group. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?per_instance_configs:Per_instance_config.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_recreate_instances_request *)
module Instance_group_managers_recreate_instances_request : sig
  type t = {
    instances : string list option;
        (** The URLs of one or more instances to recreate. This can be a full URL or a partial URL, such as zones/\[ZONE\]/instances/\[INSTANCE_NAME\]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instances:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_resume_instances_request *)
module Instance_group_managers_resume_instances_request : sig
  type t = {
    instances : string list option;
        (** The URLs of one or more instances to resume. This can be a full URL or a partial URL, such as zones/\[ZONE\]/instances/\[INSTANCE_NAME\]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instances:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_set_instance_template_request *)
module Instance_group_managers_set_instance_template_request : sig
  type t = {
    instance_template : string option;
        (** The URL of the instance template that is specified for this managed instance group. The group uses this template to create all new instances in the managed instance group. The templates for existing instances in the group do not change unless you run recreateInstances, runapplyUpdatesToInstances, or set the group'supdatePolicy.type to PROACTIVE. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instance_template:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_set_target_pools_request *)
module Instance_group_managers_set_target_pools_request : sig
  type t = {
    fingerprint : string option;
        (** The fingerprint of the target pools information. Use this optional property to prevent conflicts when multiple users change the target pools settings concurrently. Obtain the fingerprint with theinstanceGroupManagers.get method. Then, include the fingerprint in your request to ensure that you do not overwrite changes that were applied from another concurrent request. *)
    target_pools : string list option;
        (** The list of target pool URLs that instances in this managed instance group belong to. The managed instance group applies these target pools to all of the instances in the group. Existing instances and new instances in the group all receive these target pool settings. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?fingerprint:string -> ?target_pools:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_start_instances_request *)
module Instance_group_managers_start_instances_request : sig
  type t = {
    instances : string list option;
        (** The URLs of one or more instances to start. This can be a full URL or a partial URL, such as zones/\[ZONE\]/instances/\[INSTANCE_NAME\]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instances:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_stop_instances_request *)
module Instance_group_managers_stop_instances_request : sig
  type t = {
    force_stop : bool option;
        (** If this flag is set to true, the Instance Group Manager will proceed to stop the instances, skipping initialization on them. *)
    instances : string list option;
        (** The URLs of one or more instances to stop. This can be a full URL or a partial URL, such as zones/\[ZONE\]/instances/\[INSTANCE_NAME\]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?force_stop:bool -> ?instances:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_group_managers_suspend_instances_request *)
module Instance_group_managers_suspend_instances_request : sig
  type t = {
    force_suspend : bool option;
        (** If this flag is set to true, the Instance Group Manager will proceed to suspend the instances, skipping initialization on them. *)
    instances : string list option;
        (** The URLs of one or more instances to suspend. This can be a full URL or a partial URL, such as zones/\[ZONE\]/instances/\[INSTANCE_NAME\]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?force_suspend:bool -> ?instances:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** InstanceGroupManagers.updatePerInstanceConfigs

@canonical Gcloud_compute_v1.Instance_group_managers_update_per_instance_configs_req *)
module Instance_group_managers_update_per_instance_configs_req : sig
  type t = {
    per_instance_configs : Per_instance_config.t list option;
        (** The list of per-instance configurations to insert or patch on this managed instance group. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?per_instance_configs:Per_instance_config.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

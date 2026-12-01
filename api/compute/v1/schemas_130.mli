(** Schemas (part 130): see {!Gcloud_compute_v1}. *)

(**/**)

module Accelerator_config = Schemas_61.Accelerator_config
module Duration = Schemas_123.Duration
module Local_disk = Schemas_131.Local_disk
module Server_binding = Schemas_131.Server_binding
module Share_settings = Schemas_51.Share_settings
module Upcoming_maintenance = Schemas_94.Upcoming_maintenance

(**/**)

(** Type of the [consumptionInfo] member of {!Gcloud_compute_v1.Instance_consumption_data.t}.

@canonical Gcloud_compute_v1.Instance_consumption_info *)
module Instance_consumption_info : sig
  type t = {
    guest_cpus : int option;
        (** Output only. The number of virtual CPUs that are available to the instance. *)
    local_ssd_gb : int option;
        (** Output only. The amount of local SSD storage available to the instance, defined in GiB. *)
    memory_mb : int option;
        (** Output only. The amount of physical memory available to the instance, defined in MiB. *)
    min_node_cpus : int option;
        (** Output only. The minimal guaranteed number of virtual CPUs that are reserved. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?guest_cpus:int ->
    ?local_ssd_gb:int ->
    ?memory_mb:int ->
    ?min_node_cpus:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [instanceConsumptionData] member of {!Gcloud_compute_v1.Node_group_node.t}.

@canonical Gcloud_compute_v1.Instance_consumption_data *)
module Instance_consumption_data : sig
  type t = {
    consumption_info : Instance_consumption_info.t option;
        (** Output only. Resources consumed by the instance. *)
    instance : string option;
        (** Output only. Server-defined URL for the instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?consumption_info:Instance_consumption_info.t ->
    ?instance:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The autoscaling mode. Set to one of: ON, OFF, or ONLY_SCALE_OUT. For more information, see Autoscaler modes.

@canonical Gcloud_compute_v1.Node_group_autoscaling_policy_mode *)
module Node_group_autoscaling_policy_mode : sig
  type t =
    | MODE_UNSPECIFIED
    | OFF  (** Autoscaling is disabled. *)
    | ON  (** Autocaling is fully enabled. *)
    | ONLY_SCALE_OUT
        (** Autoscaling will only scale out and will not remove nodes. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [autoscalingPolicy] member of {!Gcloud_compute_v1.Node_group.t}.

@canonical Gcloud_compute_v1.Node_group_autoscaling_policy *)
module Node_group_autoscaling_policy : sig
  type t = {
    max_nodes : int option;
        (** The maximum number of nodes that the group should have. Must be set if autoscaling is enabled. Maximum value allowed is 100. *)
    min_nodes : int option;
        (** The minimum number of nodes that the group should have. *)
    mode : Node_group_autoscaling_policy_mode.t option;
        (** The autoscaling mode. Set to one of: ON, OFF, or ONLY_SCALE_OUT. For more information, see Autoscaler modes. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?max_nodes:int ->
    ?min_nodes:int ->
    ?mode:Node_group_autoscaling_policy_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the frequency of planned maintenance events. The accepted values are: [AS_NEEDED] and [RECURRENT].

@canonical Gcloud_compute_v1.Node_group_maintenance_interval *)
module Node_group_maintenance_interval : sig
  type t =
    | AS_NEEDED
        (** VMs are eligible to receive infrastructure and hypervisor updates as they become available.  This may result in more maintenance operations (live migrations or terminations) for the VM than the PERIODIC andRECURRENT options. *)
    | RECURRENT
        (** VMs receive infrastructure and hypervisor updates on a periodic basis, minimizing the number of maintenance operations (live migrations or terminations) on an individual VM.  This may mean a VM will take longer to receive an update than if it was configured forAS_NEEDED.  Security updates will still be applied as soon as they are available. RECURRENT is used for GEN3 and Slice of Hardware VMs. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies how to handle instances when a node in the group undergoes maintenance. Set to one of: DEFAULT,RESTART_IN_PLACE, or MIGRATE_WITHIN_NODE_GROUP. The default value is DEFAULT. For more information, see Maintenance policies.

@canonical Gcloud_compute_v1.Node_group_maintenance_policy *)
module Node_group_maintenance_policy : sig
  type t =
    | DEFAULT
        (** Allow the node and corresponding instances to retain default maintenance behavior. *)
    | MAINTENANCE_POLICY_UNSPECIFIED
    | MIGRATE_WITHIN_NODE_GROUP
        (** When maintenance must be done on a node, the instances on that node will be moved to other nodes in the group. Instances with onHostMaintenance = MIGRATE will live migrate to their destinations while instances with onHostMaintenance = TERMINATE will terminate and then restart on their destination nodes if automaticRestart = true. *)
    | RESTART_IN_PLACE
        (** Instances in this group will restart on the same node when maintenance has completed. Instances must have onHostMaintenance = TERMINATE, and they will only restart if automaticRestart = true. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Time window specified for daily maintenance operations. GCE's internal maintenance will be performed within this window.

@canonical Gcloud_compute_v1.Node_group_maintenance_window *)
module Node_group_maintenance_window : sig
  type t = {
    maintenance_duration : Duration.t option;
        (** Output only. \[Output only\] A predetermined duration for the window, automatically chosen to be the smallest possible in the given scenario. *)
    start_time : string option;
        (** Start time of the window. This must be in UTC format that resolves to one of 00:00, 04:00, 08:00,12:00, 16:00, or 20:00. For example, both 13:00-5 and 08:00 are valid. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?maintenance_duration:Duration.t -> ?start_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [status] member of {!Gcloud_compute_v1.Node_group.t}.

@canonical Gcloud_compute_v1.Node_group_status *)
module Node_group_status : sig
  type t =
    | CREATING
    | DELETING
    | INVALID
    | READY
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a sole-tenant Node Group resource.

A sole-tenant node is a physical server that is dedicated to hosting VM instances only for your specific project. Use sole-tenant nodes to keep your instances physically separated from instances in other projects, or to group your instances together on the same host hardware. For more information, readSole-tenant nodes.

@canonical Gcloud_compute_v1.Node_group *)
module Node_group : sig
  type t = {
    autoscaling_policy : Node_group_autoscaling_policy.t option;
        (** Specifies how autoscaling should behave. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    fingerprint : string option;
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] The type of the resource. Alwayscompute#nodeGroup for node group. Default: [compute#nodeGroup]. *)
    location_hint : string option;
        (** An opaque location hint used to place the Node close to other resources. This field is for use by internal tools that use the public API. The location hint here on the NodeGroup overrides any location_hint present in the NodeTemplate. *)
    maintenance_interval : Node_group_maintenance_interval.t option;
        (** Specifies the frequency of planned maintenance events. The accepted values are: [AS_NEEDED] and [RECURRENT]. *)
    maintenance_policy : Node_group_maintenance_policy.t option;
        (** Specifies how to handle instances when a node in the group undergoes maintenance. Set to one of: DEFAULT,RESTART_IN_PLACE, or MIGRATE_WITHIN_NODE_GROUP. The default value is DEFAULT. For more information, see Maintenance policies. *)
    maintenance_window : Node_group_maintenance_window.t option;
        (** Time window specified for daily maintenance operations. GCE's internal maintenance will be performed within this window. *)
    name : string option;
        (** The name of the resource, provided by the client when initially creating the resource. The resource name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. *)
    node_template : string option;
        (** URL of the node template to create the node group from. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    share_settings : Share_settings.t option;
        (** Share-settings for the node group *)
    size : int option;
        (** Output only. \[Output Only\] The total number of nodes in the node group. *)
    status : Node_group_status.t option;
    zone : string option;
        (** Output only. \[Output Only\] The name of the zone where the node group resides, such as us-central1-a. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?autoscaling_policy:Node_group_autoscaling_policy.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?fingerprint:string ->
    ?id:int64 ->
    ?kind:string ->
    ?location_hint:string ->
    ?maintenance_interval:Node_group_maintenance_interval.t ->
    ?maintenance_policy:Node_group_maintenance_policy.t ->
    ?maintenance_window:Node_group_maintenance_window.t ->
    ?name:string ->
    ?node_template:string ->
    ?self_link:string ->
    ?share_settings:Share_settings.t ->
    ?size:int ->
    ?status:Node_group_status.t ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Node_groups_scoped_list_warning_code *)
module Node_groups_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Node_groups_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Node_groups_scoped_list_warning_data_item *)
module Node_groups_scoped_list_warning_data_item : sig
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

(** \[Output Only\] An informational warning that appears when the nodeGroup list is empty.

@canonical Gcloud_compute_v1.Node_groups_scoped_list_warning *)
module Node_groups_scoped_list_warning : sig
  type t = {
    code : Node_groups_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Node_groups_scoped_list_warning_data_item.t list option;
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
    ?code:Node_groups_scoped_list_warning_code.t ->
    ?data:Node_groups_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Node_group_aggregated_list.t}.

@canonical Gcloud_compute_v1.Node_groups_scoped_list *)
module Node_groups_scoped_list : sig
  type t = {
    node_groups : Node_group.t list option;
        (** \[Output Only\] A list of node groups contained in this scope. *)
    warning : Node_groups_scoped_list_warning.t option;
        (** \[Output Only\] An informational warning that appears when the nodeGroup list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?node_groups:Node_group.t list ->
    ?warning:Node_groups_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Node_group_aggregated_list_warning_code *)
module Node_group_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Node_group_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Node_group_aggregated_list_warning_data_item *)
module Node_group_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Node_group_aggregated_list_warning *)
module Node_group_aggregated_list_warning : sig
  type t = {
    code : Node_group_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Node_group_aggregated_list_warning_data_item.t list option;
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
    ?code:Node_group_aggregated_list_warning_code.t ->
    ?data:Node_group_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Node_group_aggregated_list *)
module Node_group_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Node_groups_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of NodeGroupsScopedList resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource.Alwayscompute#nodeGroupAggregatedList for aggregated lists of node groups. Default: [compute#nodeGroupAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Node_group_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Node_groups_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Node_group_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Node_group_list_warning_code *)
module Node_group_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Node_group_list_warning.t}.

@canonical Gcloud_compute_v1.Node_group_list_warning_data_item *)
module Node_group_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Node_group_list_warning *)
module Node_group_list_warning : sig
  type t = {
    code : Node_group_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Node_group_list_warning_data_item.t list option;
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
    ?code:Node_group_list_warning_code.t ->
    ?data:Node_group_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of nodeGroups.

@canonical Gcloud_compute_v1.Node_group_list *)
module Node_group_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Node_group.t list option;  (** A list of NodeGroup resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource.Always compute#nodeGroupList for lists of node groups. Default: [compute#nodeGroupList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Node_group_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Node_group.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Node_group_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** CPU overcommit.

@canonical Gcloud_compute_v1.Node_group_node_cpu_overcommit_type *)
module Node_group_node_cpu_overcommit_type : sig
  type t =
    | CPU_OVERCOMMIT_TYPE_UNSPECIFIED
    | ENABLED
    | NONE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [status] member of {!Gcloud_compute_v1.Node_group_node.t}.

@canonical Gcloud_compute_v1.Node_group_node_status *)
module Node_group_node_status : sig
  type t =
    | CREATING
    | DELETING
    | INVALID
    | READY
    | REPAIRING
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Node_groups_list_nodes.t}.

@canonical Gcloud_compute_v1.Node_group_node *)
module Node_group_node : sig
  type t = {
    accelerators : Accelerator_config.t list option;
        (** Accelerators for this node. *)
    consumed_resources : Instance_consumption_info.t option;
        (** Output only. Node resources that are reserved by all instances. *)
    cpu_overcommit_type : Node_group_node_cpu_overcommit_type.t option;
        (** CPU overcommit. *)
    disks : Local_disk.t list option;  (** Local disk configurations. *)
    instance_consumption_data : Instance_consumption_data.t list option;
        (** Output only. Instance data that shows consumed resources on the node. *)
    instances : string list option;  (** Instances scheduled on this node. *)
    name : string option;  (** The name of the node. *)
    node_type : string option;  (** The type of this node. *)
    satisfies_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
    server_binding : Server_binding.t option;
        (** Binding properties for the physical server. *)
    server_id : string option;  (** Server ID associated with this node. *)
    status : Node_group_node_status.t option;
    total_resources : Instance_consumption_info.t option;
        (** Output only. Total amount of available resources on the node. *)
    upcoming_maintenance : Upcoming_maintenance.t option;
        (** Output only. \[Output Only\] The information about an upcoming maintenance event. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerators:Accelerator_config.t list ->
    ?consumed_resources:Instance_consumption_info.t ->
    ?cpu_overcommit_type:Node_group_node_cpu_overcommit_type.t ->
    ?disks:Local_disk.t list ->
    ?instance_consumption_data:Instance_consumption_data.t list ->
    ?instances:string list ->
    ?name:string ->
    ?node_type:string ->
    ?satisfies_pzs:bool ->
    ?server_binding:Server_binding.t ->
    ?server_id:string ->
    ?status:Node_group_node_status.t ->
    ?total_resources:Instance_consumption_info.t ->
    ?upcoming_maintenance:Upcoming_maintenance.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Node_groups_add_nodes_request *)
module Node_groups_add_nodes_request : sig
  type t = {
    additional_node_count : int option;
        (** Count of additional nodes to be added to the node group. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?additional_node_count:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Node_groups_delete_nodes_request *)
module Node_groups_delete_nodes_request : sig
  type t = { nodes : string list option  (** Names of the nodes to delete. *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?nodes:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Node_groups_list_nodes_warning_code *)
module Node_groups_list_nodes_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Node_groups_list_nodes_warning.t}.

@canonical Gcloud_compute_v1.Node_groups_list_nodes_warning_data_item *)
module Node_groups_list_nodes_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Node_groups_list_nodes_warning *)
module Node_groups_list_nodes_warning : sig
  type t = {
    code : Node_groups_list_nodes_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Node_groups_list_nodes_warning_data_item.t list option;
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
    ?code:Node_groups_list_nodes_warning_code.t ->
    ?data:Node_groups_list_nodes_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Node_groups_list_nodes *)
module Node_groups_list_nodes : sig
  type t = {
    id : string option;
        (** Output only. \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Node_group_node.t list option;  (** A list of Node resources. *)
    kind : string option;
        (** Output only. \[Output Only\] The resource type, which is alwayscompute.nodeGroupsListNodes for the list of nodes in the specified node group. Default: [compute#nodeGroupsListNodes]. *)
    next_page_token : string option;
        (** Output only. \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Node_groups_list_nodes_warning.t option;
        (** Output only. \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Node_group_node.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Node_groups_list_nodes_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Node_groups_perform_maintenance_request *)
module Node_groups_perform_maintenance_request : sig
  type t = {
    nodes : string list option;
        (** \[Required\] List of nodes affected by the call. *)
    start_time : string option;
        (** The start time of the schedule. The timestamp is an RFC3339 string. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?nodes:string list -> ?start_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Node_groups_set_node_template_request *)
module Node_groups_set_node_template_request : sig
  type t = {
    node_template : string option;
        (** Full or partial URL of the node template resource to be updated for this node group. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?node_template:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Node_groups_simulate_maintenance_event_request *)
module Node_groups_simulate_maintenance_event_request : sig
  type t = {
    nodes : string list option;
        (** Names of the nodes to go under maintenance simulation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?nodes:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

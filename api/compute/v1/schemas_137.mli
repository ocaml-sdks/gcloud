(** Schemas (part 137): see {!Gcloud_compute_v1}. *)

(** Type of the [collectorIlb] member of {!Gcloud_compute_v1.Packet_mirroring.t}.

@canonical Gcloud_compute_v1.Packet_mirroring_forwarding_rule_info *)
module Packet_mirroring_forwarding_rule_info : sig
  type t = {
    canonical_url : string option;
        (** Output only. \[Output Only\] Unique identifier for the forwarding rule; defined by the server. *)
    url : string option;
        (** Resource URL to the forwarding rule representing the ILB configured as destination of the mirrored traffic. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?canonical_url:string -> ?url:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Indicates whether or not this packet mirroring takes effect. If set to FALSE, this packet mirroring policy will not be enforced on the network.

The default is TRUE.

@canonical Gcloud_compute_v1.Packet_mirroring_enable *)
module Packet_mirroring_enable : sig
  type t =
    | FALSE
    | TRUE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Direction of traffic to mirror, either INGRESS, EGRESS, or BOTH. The default is BOTH.

@canonical Gcloud_compute_v1.Packet_mirroring_filter_direction *)
module Packet_mirroring_filter_direction : sig
  type t =
    | BOTH  (** Default, both directions are mirrored. *)
    | EGRESS  (** Only egress traffic is mirrored. *)
    | INGRESS  (** Only ingress traffic is mirrored. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [filter] member of {!Gcloud_compute_v1.Packet_mirroring.t}.

@canonical Gcloud_compute_v1.Packet_mirroring_filter *)
module Packet_mirroring_filter : sig
  type t = {
    ip_protocols : string list option;
        (** Protocols that apply as filter on mirrored traffic. If no protocols are specified, all traffic that matches the specified CIDR ranges is mirrored. If neither cidrRanges nor IPProtocols is specified, all IPv4 traffic is mirrored. *)
    cidr_ranges : string list option;
        [@ocaml.doc
          "One or more IPv4 or IPv6 CIDR ranges that apply as filters on the \
           source (ingress) or destination (egress) IP in the IP header. If no \
           ranges are specified, all IPv4 traffic that matches the specified \
           IPProtocols is mirrored. If neither cidrRanges nor IPProtocols is \
           specified, all IPv4 traffic is mirrored. To mirror all IPv4 and \
           IPv6 traffic, use \"0.0.0.0/0,::/0\"."]
    direction : Packet_mirroring_filter_direction.t option;
        (** Direction of traffic to mirror, either INGRESS, EGRESS, or BOTH. The default is BOTH. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ip_protocols:string list ->
    ?cidr_ranges:string list ->
    ?direction:Packet_mirroring_filter_direction.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [instances] member of {!Gcloud_compute_v1.Packet_mirroring_mirrored_resource_info.t}.

@canonical Gcloud_compute_v1.Packet_mirroring_mirrored_resource_info_instance_info *)
module Packet_mirroring_mirrored_resource_info_instance_info : sig
  type t = {
    canonical_url : string option;
        (** Output only. \[Output Only\] Unique identifier for the instance; defined by the server. *)
    url : string option;
        (** Resource URL to the virtual machine instance which is being mirrored. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?canonical_url:string -> ?url:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [subnetworks] member of {!Gcloud_compute_v1.Packet_mirroring_mirrored_resource_info.t}.

@canonical Gcloud_compute_v1.Packet_mirroring_mirrored_resource_info_subnet_info *)
module Packet_mirroring_mirrored_resource_info_subnet_info : sig
  type t = {
    canonical_url : string option;
        (** Output only. \[Output Only\] Unique identifier for the subnetwork; defined by the server. *)
    url : string option;
        (** Resource URL to the subnetwork for which traffic from/to all VM instances will be mirrored. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?canonical_url:string -> ?url:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [mirroredResources] member of {!Gcloud_compute_v1.Packet_mirroring.t}.

@canonical Gcloud_compute_v1.Packet_mirroring_mirrored_resource_info *)
module Packet_mirroring_mirrored_resource_info : sig
  type t = {
    instances :
      Packet_mirroring_mirrored_resource_info_instance_info.t list option;
        (** A set of virtual machine instances that are being mirrored. They must live in zones contained in the same region as this packetMirroring.

Note that this config will apply only to those network interfaces of the Instances that belong to the network specified in this packetMirroring.

You may specify a maximum of 50 Instances. *)
    subnetworks :
      Packet_mirroring_mirrored_resource_info_subnet_info.t list option;
        (** A set of subnetworks for which traffic from/to all VM instances will be mirrored. They must live in the same region as this packetMirroring.

You may specify a maximum of 5 subnetworks. *)
    tags : string list option;
        (** A set of mirrored tags. Traffic from/to all VM instances that have one or more of these tags will be mirrored. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instances:Packet_mirroring_mirrored_resource_info_instance_info.t list ->
    ?subnetworks:Packet_mirroring_mirrored_resource_info_subnet_info.t list ->
    ?tags:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [network] member of {!Gcloud_compute_v1.Packet_mirroring.t}.

@canonical Gcloud_compute_v1.Packet_mirroring_network_info *)
module Packet_mirroring_network_info : sig
  type t = {
    canonical_url : string option;
        (** Output only. \[Output Only\] Unique identifier for the network; defined by the server. *)
    url : string option;  (** URL of the network resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?canonical_url:string -> ?url:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a Packet Mirroring resource.

Packet Mirroring clones the traffic of specified instances in your Virtual Private Cloud (VPC) network and forwards it to a collector destination, such as an instance group of an internal TCP/UDP load balancer, for analysis or examination. For more information about setting up Packet Mirroring, seeUsing Packet Mirroring.

@canonical Gcloud_compute_v1.Packet_mirroring *)
module Packet_mirroring : sig
  type t = {
    collector_ilb : Packet_mirroring_forwarding_rule_info.t option;
        (** The Forwarding Rule resource of typeloadBalancingScheme=INTERNAL that will be used as collector for mirrored traffic. The specified forwarding rule must have isMirroringCollector set to true. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    enable : Packet_mirroring_enable.t option;
        (** Indicates whether or not this packet mirroring takes effect. If set to FALSE, this packet mirroring policy will not be enforced on the network.

The default is TRUE. *)
    filter : Packet_mirroring_filter.t option;
        (** Filter for mirrored traffic. If unspecified, all IPv4 traffic is mirrored. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#packetMirroring for packet mirrorings. Default: [compute#packetMirroring]. *)
    mirrored_resources : Packet_mirroring_mirrored_resource_info.t option;
        (** PacketMirroring mirroredResourceInfos. MirroredResourceInfo specifies a set of mirrored VM instances, subnetworks and/or tags for which traffic from/to all VM instances will be mirrored. *)
    name : string option;
        (** Name of the resource; provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    network : Packet_mirroring_network_info.t option;
        (** Specifies the mirrored VPC network. Only packets in this network will be mirrored. All mirrored VMs should have a NIC in the given network. All mirrored subnetworks should belong to the given network. *)
    priority : int option;
        (** The priority of applying this configuration. Priority is used to break ties in cases where there is more than one matching rule. In the case of two rules that apply for a given Instance, the one with the lowest-numbered priority value wins.

Default value is 1000. Valid range is 0 through 65535. *)
    region : string option;
        (** \[Output Only\] URI of the region where the packetMirroring resides. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?collector_ilb:Packet_mirroring_forwarding_rule_info.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?enable:Packet_mirroring_enable.t ->
    ?filter:Packet_mirroring_filter.t ->
    ?id:int64 ->
    ?kind:string ->
    ?mirrored_resources:Packet_mirroring_mirrored_resource_info.t ->
    ?name:string ->
    ?network:Packet_mirroring_network_info.t ->
    ?priority:int ->
    ?region:string ->
    ?self_link:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Packet_mirrorings_scoped_list_warning_code *)
module Packet_mirrorings_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Packet_mirrorings_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Packet_mirrorings_scoped_list_warning_data_item *)
module Packet_mirrorings_scoped_list_warning_data_item : sig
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

(** Informational warning which replaces the list of packetMirrorings when the list is empty.

@canonical Gcloud_compute_v1.Packet_mirrorings_scoped_list_warning *)
module Packet_mirrorings_scoped_list_warning : sig
  type t = {
    code : Packet_mirrorings_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Packet_mirrorings_scoped_list_warning_data_item.t list option;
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
    ?code:Packet_mirrorings_scoped_list_warning_code.t ->
    ?data:Packet_mirrorings_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Packet_mirroring_aggregated_list.t}.

@canonical Gcloud_compute_v1.Packet_mirrorings_scoped_list *)
module Packet_mirrorings_scoped_list : sig
  type t = {
    packet_mirrorings : Packet_mirroring.t list option;
        (** A list of packetMirrorings contained in this scope. *)
    warning : Packet_mirrorings_scoped_list_warning.t option;
        (** Informational warning which replaces the list of packetMirrorings when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?packet_mirrorings:Packet_mirroring.t list ->
    ?warning:Packet_mirrorings_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Packet_mirroring_aggregated_list_warning_code *)
module Packet_mirroring_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Packet_mirroring_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Packet_mirroring_aggregated_list_warning_data_item *)
module Packet_mirroring_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Packet_mirroring_aggregated_list_warning *)
module Packet_mirroring_aggregated_list_warning : sig
  type t = {
    code : Packet_mirroring_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Packet_mirroring_aggregated_list_warning_data_item.t list option;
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
    ?code:Packet_mirroring_aggregated_list_warning_code.t ->
    ?data:Packet_mirroring_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of packetMirrorings.

@canonical Gcloud_compute_v1.Packet_mirroring_aggregated_list *)
module Packet_mirroring_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Packet_mirrorings_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of PacketMirroring resources. *)
    kind : string option;
        (** Output only. Type of resource. Default: [compute#packetMirroringAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Packet_mirroring_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Packet_mirrorings_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Packet_mirroring_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Packet_mirroring_list_warning_code *)
module Packet_mirroring_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Packet_mirroring_list_warning.t}.

@canonical Gcloud_compute_v1.Packet_mirroring_list_warning_data_item *)
module Packet_mirroring_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Packet_mirroring_list_warning *)
module Packet_mirroring_list_warning : sig
  type t = {
    code : Packet_mirroring_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Packet_mirroring_list_warning_data_item.t list option;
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
    ?code:Packet_mirroring_list_warning_code.t ->
    ?data:Packet_mirroring_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of PacketMirroring resources.

@canonical Gcloud_compute_v1.Packet_mirroring_list *)
module Packet_mirroring_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Packet_mirroring.t list option;
        (** A list of PacketMirroring resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#packetMirroring for packetMirrorings. Default: [compute#packetMirroringList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Packet_mirroring_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Packet_mirroring.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Packet_mirroring_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

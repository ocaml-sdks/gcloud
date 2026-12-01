(** Schemas (part 18): see {!Gcloud_compute_v1}. *)

(** \[Output Only\] The type of the AS Path, which can be one of the following values:

{ul
{- 'AS_SET': unordered set of autonomous systems that the route in has traversed}
{- 'AS_SEQUENCE': ordered set of autonomous systems that the route has traversed}
{- 'AS_CONFED_SEQUENCE': ordered set of Member Autonomous Systems in the local confederation that the route has traversed}
{- 'AS_CONFED_SET': unordered set of Member Autonomous Systems in the local confederation that the route has traversed}}

@canonical Gcloud_compute_v1.Route_as_path_path_segment_type *)
module Route_as_path_path_segment_type : sig
  type t =
    | AS_CONFED_SEQUENCE
    | AS_CONFED_SET
    | AS_SEQUENCE
    | AS_SET
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [asPaths] member of {!Gcloud_compute_v1.Route.t}.

@canonical Gcloud_compute_v1.Route_as_path *)
module Route_as_path : sig
  type t = {
    as_lists : int list option;
        (** \[Output Only\] The AS numbers of the AS Path. *)
    path_segment_type : Route_as_path_path_segment_type.t option;
        (** \[Output Only\] The type of the AS Path, which can be one of the following values:

{ul
{- 'AS_SET': unordered set of autonomous systems that the route in has traversed}
{- 'AS_SEQUENCE': ordered set of autonomous systems that the route has traversed}
{- 'AS_CONFED_SEQUENCE': ordered set of Member Autonomous Systems in the local confederation that the route has traversed}
{- 'AS_CONFED_SET': unordered set of Member Autonomous Systems in the local confederation that the route has traversed}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?as_lists:int list ->
    ?path_segment_type:Route_as_path_path_segment_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] Indicates the origin of the route. Can be IGP (Interior Gateway Protocol), EGP (Exterior Gateway Protocol), or INCOMPLETE.

@canonical Gcloud_compute_v1.Route_next_hop_origin *)
module Route_next_hop_origin : sig
  type t =
    | EGP
    | IGP
    | INCOMPLETE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Additional route parameters.

@canonical Gcloud_compute_v1.Route_params *)
module Route_params : sig
  type t = {
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Tag keys/values directly bound to this resource. Tag keys and \
           values have the same definition as resource manager tags. The field \
           is allowed for INSERT only. The keys/values to set on the resource \
           should be specified in either ID \\{ : \\} or Namespaced format \\{ \
           : \\}. For example the following are valid inputs:\n\n\
           {ul\n\
           {- \\{\"tagKeys/333\" : \"tagValues/444\", \"tagKeys/123\" : \
           \"tagValues/456\"\\}}\n\
           {- \\{\"123/environment\" : \"production\", \"345/abc\" : \
           \"xyz\"\\} Note:}\n\
           {- Invalid combinations of ID & namespaced format is not supported. \
           For instance: \\{\"123/environment\" : \"tagValues/444\"\\} is \
           invalid.}}"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?resource_manager_tags:string Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output only\] The status of the route. This status applies to dynamic routes learned by Cloud Routers. It is also applicable to routes undergoing migration.

@canonical Gcloud_compute_v1.Route_route_status *)
module Route_route_status : sig
  type t =
    | ACTIVE  (** This route is processed and active. *)
    | DROPPED
        (** The route is dropped due to the VPC exceeding the dynamic route limit. For dynamic route limit, please refer to the Learned route example *)
    | INACTIVE
        (** This route is processed but inactive due to failure from the backend. The backend may have rejected the route *)
    | PENDING
        (** This route is being processed internally. The status will change once processed. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The type of this route, which can be one of the following values:

{ul
{- 'TRANSIT' for a transit route that this router learned from another Cloud Router and will readvertise to one of its BGP peers}
{- 'SUBNET' for a route from a subnet of the VPC}
{- 'BGP' for a route learned from a BGP peer of this router}
{- 'STATIC' for a static route}}

@canonical Gcloud_compute_v1.Route_route_type *)
module Route_route_type : sig
  type t =
    | BGP
    | STATIC
    | SUBNET
    | TRANSIT
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Route_warnings_item_code *)
module Route_warnings_item_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Route_warnings_item.t}.

@canonical Gcloud_compute_v1.Route_warnings_item_data_item *)
module Route_warnings_item_data_item : sig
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

(** Type of the [warnings] member of {!Gcloud_compute_v1.Route.t}.

@canonical Gcloud_compute_v1.Route_warnings_item *)
module Route_warnings_item : sig
  type t = {
    code : Route_warnings_item_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Route_warnings_item_data_item.t list option;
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
    ?code:Route_warnings_item_code.t ->
    ?data:Route_warnings_item_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a Route resource.

A route defines a path from VM instances in the VPC network to a specific destination. This destination can be inside or outside the VPC network. For more information, read theRoutes overview.

@canonical Gcloud_compute_v1.Route *)
module Route : sig
  type t = {
    as_paths : Route_as_path.t list option;
        (** Output only. \[Output Only\] AS path. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this field when you create the resource. *)
    dest_range : string option;
        (** The destination range of outgoing packets that this route applies to. Both IPv4 and IPv6 are supported. Must specify an IPv4 range (e.g. 192.0.2.0/24) or an IPv6 range in RFC 4291 format (e.g. 2001:db8::/32). IPv6 range will be displayed using RFC 5952 compressed format. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of this resource. Always compute#routes for Route resources. Default: [compute#route]. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?]. The first character must be a lowercase letter, and all following characters (except for the last character) must be a dash, lowercase letter, or digit. The last character must be a lowercase letter or digit. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    network : string option;
        (** Fully-qualified URL of the network that this route applies to. *)
    next_hop_gateway : string option;
        (** The URL to a gateway that should handle matching packets. You can only specify the internet gateway using a full or partial valid URL: projects/project/global/gateways/default-internet-gateway *)
    next_hop_hub : string option;
        (** Output only. \[Output Only\] The full resource name of the Network Connectivity Center hub that will handle matching packets. *)
    next_hop_ilb : string option;
        (** The URL to a forwarding rule of typeloadBalancingScheme=INTERNAL that should handle matching packets or the IP address of the forwarding Rule. For example, the following are all valid URLs:

{[
  - https://www.googleapis.com/compute/v1/projects/project/regions/region/forwardingRules/forwardingRule 
]}

{ul
{- regions/region/forwardingRules/forwardingRule}}

If an IP address is provided, must specify an IPv4 address in dot-decimal notation or an IPv6 address in RFC 4291 format. For example, the following are all valid IP addresses:

{[
  - 10.128.0.56
  - 2001:db8::2d9:51:0:0
  - 2001:db8:0:0:2d9:51:0:0
]}

IPv6 addresses will be displayed using RFC 5952 compressed format (e.g. 2001:db8::2d9:51:0:0). Should never be an IPv4-mapped IPv6 address. *)
    next_hop_instance : string option;
        (** The URL to an instance that should handle matching packets. You can specify this as a full or partial URL. For example: https://www.googleapis.com/compute/v1/projects/project/zones/zone/instances/ *)
    next_hop_inter_region_cost : int option;
        (** Output only. \[Output only\] Internal fixed region-to-region cost that Google Cloud calculates based on factors such as network performance, distance, and available bandwidth between regions. *)
    next_hop_interconnect_attachment : string option;
        (** Output only. \[Output Only\] The URL to an InterconnectAttachment which is the next hop for the route. This field will only be populated for dynamic routes generated by Cloud Router with a linked interconnectAttachment or the static route generated by each L2 Interconnect Attachment. *)
    next_hop_ip : string option;
        (** The network IP address of an instance that should handle matching packets. Both IPv6 address and IPv4 addresses are supported. Must specify an IPv4 address in dot-decimal notation (e.g. 192.0.2.99) or an IPv6 address in RFC 4291 format (e.g. 2001:db8::2d9:51:0:0 or 2001:db8:0:0:2d9:51:0:0). IPv6 addresses will be displayed using RFC 5952 compressed format (e.g. 2001:db8::2d9:51:0:0). Should never be an IPv4-mapped IPv6 address. *)
    next_hop_med : int option;
        (** Output only. \[Output Only\] Multi-Exit Discriminator, a BGP route metric that indicates the desirability of a particular route in a network. *)
    next_hop_network : string option;
        (** The URL of the local network if it should handle matching packets. *)
    next_hop_origin : Route_next_hop_origin.t option;
        (** Output only. \[Output Only\] Indicates the origin of the route. Can be IGP (Interior Gateway Protocol), EGP (Exterior Gateway Protocol), or INCOMPLETE. *)
    next_hop_peering : string option;
        (** Output only. \[Output Only\] The network peering name that should handle matching packets, which should conform to RFC1035. *)
    next_hop_vpn_tunnel : string option;
        (** The URL to a VpnTunnel that should handle matching packets. *)
    params : Route_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    priority : int option;
        (** The priority of this route. Priority is used to break ties in cases where there is more than one matching route of equal prefix length. In cases where multiple routes have equal prefix length, the one with the lowest-numbered priority value wins. The default value is [1000]. The priority value must be from [0] to [65535], inclusive. *)
    route_status : Route_route_status.t option;
        (** \[Output only\] The status of the route. This status applies to dynamic routes learned by Cloud Routers. It is also applicable to routes undergoing migration. *)
    route_type : Route_route_type.t option;
        (** Output only. \[Output Only\] The type of this route, which can be one of the following values:

{ul
{- 'TRANSIT' for a transit route that this router learned from another Cloud Router and will readvertise to one of its BGP peers}
{- 'SUBNET' for a route from a subnet of the VPC}
{- 'BGP' for a route learned from a BGP peer of this router}
{- 'STATIC' for a static route}} *)
    self_link : string option;
        (** \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    tags : string list option;
        (** A list of instance tags to which this route applies. *)
    warnings : Route_warnings_item.t list option;
        (** Output only. \[Output Only\] If potential misconfigurations are detected for this route, this field will be populated with warning messages. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?as_paths:Route_as_path.t list ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?dest_range:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?network:string ->
    ?next_hop_gateway:string ->
    ?next_hop_hub:string ->
    ?next_hop_ilb:string ->
    ?next_hop_instance:string ->
    ?next_hop_inter_region_cost:int ->
    ?next_hop_interconnect_attachment:string ->
    ?next_hop_ip:string ->
    ?next_hop_med:int ->
    ?next_hop_network:string ->
    ?next_hop_origin:Route_next_hop_origin.t ->
    ?next_hop_peering:string ->
    ?next_hop_vpn_tunnel:string ->
    ?params:Route_params.t ->
    ?priority:int ->
    ?route_status:Route_route_status.t ->
    ?route_type:Route_route_type.t ->
    ?self_link:string ->
    ?tags:string list ->
    ?warnings:Route_warnings_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

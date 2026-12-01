(** Schemas (part 30): see {!Gcloud_compute_v1}. *)

(**/**)

module Uint128 = Schemas_22.Uint128

(**/**)

(** The access type of IPv6 address this subnet holds. It's immutable and can only be specified during creation or the first time the subnet is updated into IPV4_IPV6 dual stack.

@canonical Gcloud_compute_v1.Subnetwork_ipv6_access_type *)
module Subnetwork_ipv6_access_type : sig
  type t =
    | EXTERNAL
        (** VMs on this subnet will be assigned IPv6 addresses that are accessible via the Internet, as well as the VPC network. *)
    | INTERNAL
        (** VMs on this subnet will be assigned IPv6 addresses that are only accessible over the VPC network. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] Possible endpoints of this subnetwork. It can be one of the following:

{ul
{- VM_ONLY: The subnetwork can be used for creating instances and IPv6 addresses with VM endpoint type. Such a subnetwork gets external IPv6 ranges from a public delegated prefix and cannot be used to create NetLb.}
{- VM_AND_FR: The subnetwork can be used for creating both VM instances and Forwarding Rules. It can also be used to reserve IPv6 addresses with both VM and FR endpoint types. Such a subnetwork gets its IPv6 range from Google IP Pool directly.}}

@canonical Gcloud_compute_v1.Subnetwork_ipv6_gce_endpoint *)
module Subnetwork_ipv6_gce_endpoint : sig
  type t =
    | VM_AND_FR
    | VM_ONLY
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Can only be specified if VPC flow logging for this subnetwork is enabled. Toggles the aggregation interval for collecting flow logs. Increasing the interval time will reduce the amount of generated flow logs for long lasting connections. Default is an interval of 5 seconds per connection.

@canonical Gcloud_compute_v1.Subnetwork_log_config_aggregation_interval *)
module Subnetwork_log_config_aggregation_interval : sig
  type t =
    | INTERVAL_10_MIN
    | INTERVAL_15_MIN
    | INTERVAL_1_MIN
    | INTERVAL_30_SEC
    | INTERVAL_5_MIN
    | INTERVAL_5_SEC
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Can only be specified if VPC flow logs for this subnetwork is enabled. Configures whether all, none or a subset of metadata fields should be added to the reported VPC flow logs. Default isEXCLUDE_ALL_METADATA.

@canonical Gcloud_compute_v1.Subnetwork_log_config_metadata *)
module Subnetwork_log_config_metadata : sig
  type t =
    | CUSTOM_METADATA
    | EXCLUDE_ALL_METADATA
    | INCLUDE_ALL_METADATA
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The available logging options for this subnetwork.

@canonical Gcloud_compute_v1.Subnetwork_log_config *)
module Subnetwork_log_config : sig
  type t = {
    aggregation_interval : Subnetwork_log_config_aggregation_interval.t option;
        (** Can only be specified if VPC flow logging for this subnetwork is enabled. Toggles the aggregation interval for collecting flow logs. Increasing the interval time will reduce the amount of generated flow logs for long lasting connections. Default is an interval of 5 seconds per connection. *)
    enable : bool option;
        (** Whether to enable flow logging for this subnetwork. If this field is not explicitly set, it will not appear in get listings. If not set the default behavior is determined by the org policy, if there is no org policy specified, then it will default to disabled. Flow logging isn't supported if the subnet purpose field is set to REGIONAL_MANAGED_PROXY. *)
    filter_expr : string option;
        (** Can only be specified if VPC flow logs for this subnetwork is enabled. The filter expression is used to define which VPC flow logs should be exported to Cloud Logging. *)
    flow_sampling : float option;
        (** Can only be specified if VPC flow logging for this subnetwork is enabled. The value of the field must be in \[0, 1\]. Set the sampling rate of VPC flow logs within the subnetwork where 1.0 means all collected logs are reported and 0.0 means no logs are reported. Default is 0.5 unless otherwise specified by the org policy, which means half of all collected logs are reported. *)
    metadata : Subnetwork_log_config_metadata.t option;
        (** Can only be specified if VPC flow logs for this subnetwork is enabled. Configures whether all, none or a subset of metadata fields should be added to the reported VPC flow logs. Default isEXCLUDE_ALL_METADATA. *)
    metadata_fields : string list option;
        [@ocaml.doc
          "Can only be specified if VPC flow logs for this subnetwork is \
           enabled and \"metadata\" was set to CUSTOM_METADATA."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aggregation_interval:Subnetwork_log_config_aggregation_interval.t ->
    ?enable:bool ->
    ?filter_expr:string ->
    ?flow_sampling:float ->
    ?metadata:Subnetwork_log_config_metadata.t ->
    ?metadata_fields:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Additional subnetwork parameters.

@canonical Gcloud_compute_v1.Subnetwork_params *)
module Subnetwork_params : sig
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

(** This field is for internal use.

This field can be both set at resource creation time and updated usingpatch.

@canonical Gcloud_compute_v1.Subnetwork_private_ipv6_google_access *)
module Subnetwork_private_ipv6_google_access : sig
  type t =
    | DISABLE_GOOGLE_ACCESS
        (** Disable private IPv6 access to/from Google services. *)
    | ENABLE_BIDIRECTIONAL_ACCESS_TO_GOOGLE
        (** Bidirectional private IPv6 access to/from Google services. *)
    | ENABLE_OUTBOUND_VM_ACCESS_TO_GOOGLE
        (** Outbound private IPv6 access from VMs in this subnet to Google services. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [purpose] member of {!Gcloud_compute_v1.Subnetwork.t}.

@canonical Gcloud_compute_v1.Subnetwork_purpose *)
module Subnetwork_purpose : sig
  type t =
    | GLOBAL_MANAGED_PROXY
        (** Subnet reserved for Global Envoy-based Load Balancing. *)
    | INTERNAL_HTTPS_LOAD_BALANCER
        (** Subnet reserved for Internal HTTP(S) Load Balancing. This is a legacy purpose, please use REGIONAL_MANAGED_PROXY instead. *)
    | PEER_MIGRATION
        (** Subnetwork will be used for Migration from one peered VPC to another. (a transient state of subnetwork while migrating resources from one project to another). *)
    | PRIVATE  (** Regular user created or automatically created subnet. *)
    | PRIVATE_NAT
        (** Subnetwork used as source range for Private NAT Gateways. *)
    | PRIVATE_RFC_1918
        (** Regular user created or automatically created subnet. *)
    | PRIVATE_SERVICE_CONNECT
        (** Subnetworks created for Private Service Connect in the producer network. *)
    | REGIONAL_MANAGED_PROXY
        (** Subnetwork used for Regional Envoy-based Load Balancing. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configures subnet mask resolution for this subnetwork.

@canonical Gcloud_compute_v1.Subnetwork_resolve_subnet_mask *)
module Subnetwork_resolve_subnet_mask : sig
  type t =
    | ARP_ALL_RANGES
        (** All ranges assigned to the VM NIC will respond to ARP. *)
    | ARP_BROADCAST_PRIMARY_RANGE
        (** VMs will receive an ARP response from a VM instance owning the target IP address within the subnetwork's primary CIDR range, if such a VM instance exists and is running. *)
    | ARP_BROADCAST_PRIMARY_RANGE_WITH_LEARNING
        (** Combines ARP_BROADCAST_PRIMARY_RANGE with MAC learning. Enables cache mapping between IP addresses and custom MAC addresses of instances and use of it to set the correct destination MAC address. If this option is chosen, the subnetwork must have /24 or a smaller CIDR range. *)
    | ARP_PRIMARY_RANGE
        (** Only the primary range of the VM NIC will respond to ARP. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The role of subnetwork. Currently, this field is only used when purpose is set to GLOBAL_MANAGED_PROXY orREGIONAL_MANAGED_PROXY. The value can be set toACTIVE or BACKUP. An ACTIVE subnetwork is one that is currently being used for Envoy-based load balancers in a region. A BACKUP subnetwork is one that is ready to be promoted to ACTIVE or is currently draining. This field can be updated with a patch request.

@canonical Gcloud_compute_v1.Subnetwork_role *)
module Subnetwork_role : sig
  type t =
    | ACTIVE  (** The ACTIVE subnet that is currently used. *)
    | BACKUP  (** The BACKUP subnet that could be promoted to ACTIVE. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [ipVersion] member of {!Gcloud_compute_v1.Subnetwork_secondary_range.t}.

@canonical Gcloud_compute_v1.Subnetwork_secondary_range_ip_version *)
module Subnetwork_secondary_range_ip_version : sig
  type t =
    | IPV4
    | IPV6
    | IP_VERSION_UNSPECIFIED  (** Treated as IPV4 for backward-compatibility. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a secondary IP range of a subnetwork.

@canonical Gcloud_compute_v1.Subnetwork_secondary_range *)
module Subnetwork_secondary_range : sig
  type t = {
    ip_cidr_range : string option;
        (** The range of IP addresses belonging to this subnetwork secondary range. Provide this property when you create the subnetwork. Ranges must be unique and non-overlapping with all primary and secondary IP ranges within a network. Both IPv4 and IPv6 ranges are supported. For IPv4, the range can be any range listed in theValid ranges list.

For IPv6: The range must have a /64 prefix length. The range must be omitted, for auto-allocation from Google-defined ULA IPv6 range. For BYOGUA internal IPv6 secondary range, the range may be specified along with the [ipCollection] field. If an [ipCollection] is specified, the requested ip_cidr_range must lie within the range of the PDP referenced by the [ipCollection] field for allocation. If [ipCollection] field is specified, but ip_cidr_range is not, the range is auto-allocated from the PDP referenced by the [ipCollection] field. *)
    ip_collection : string option;
        (** Reference to a Public Delegated Prefix (PDP) for BYOIP. This field should be specified for configuring BYOGUA internal IPv6 secondary range. When specified along with the ip_cidr_range, the ip_cidr_range must lie within the PDP referenced by the [ipCollection] field. When specified without the ip_cidr_range, the range is auto-allocated from the PDP referenced by the [ipCollection] field. *)
    ip_version : Subnetwork_secondary_range_ip_version.t option;
    range_name : string option;
        (** The name associated with this subnetwork secondary range, used when adding an alias IP/IPv6 range to a VM instance. The name must be 1-63 characters long, and comply withRFC1035. The name must be unique within the subnetwork. *)
    reserved_internal_range : string option;
        (** The URL of the reserved internal range. Only IPv4 is supported. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ip_cidr_range:string ->
    ?ip_collection:string ->
    ?ip_version:Subnetwork_secondary_range_ip_version.t ->
    ?range_name:string ->
    ?reserved_internal_range:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The stack type for the subnet. If set to IPV4_ONLY, new VMs in the subnet are assigned IPv4 addresses only. If set toIPV4_IPV6, new VMs in the subnet can be assigned both IPv4 and IPv6 addresses. If not specified, IPV4_ONLY is used.

This field can be both set at resource creation time and updated usingpatch.

@canonical Gcloud_compute_v1.Subnetwork_stack_type *)
module Subnetwork_stack_type : sig
  type t =
    | IPV4_IPV6
        (** New VMs in this subnet can have both IPv4 and IPv6 addresses. *)
    | IPV4_ONLY
        (** New VMs in this subnet will only be assigned IPv4 addresses. *)
    | IPV6_ONLY
        (** New VMs in this subnet will only  be assigned IPv6 addresses. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The state of the subnetwork, which can be one of the following values:READY: Subnetwork is created and ready to useDRAINING: only applicable to subnetworks that have the purpose set to INTERNAL_HTTPS_LOAD_BALANCER and indicates that connections to the load balancer are being drained. A subnetwork that is draining cannot be used or modified until it reaches a status ofREADY

@canonical Gcloud_compute_v1.Subnetwork_state *)
module Subnetwork_state : sig
  type t =
    | DRAINING  (** Subnetwork is being drained. *)
    | READY  (** Subnetwork is ready for use. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The IPV6 utilization of a single IP range.

@canonical Gcloud_compute_v1.Subnetwork_utilization_details_ipv6_utilization *)
module Subnetwork_utilization_details_ipv6_utilization : sig
  type t = {
    total_allocated_ip : Uint128.t option;
    total_free_ip : Uint128.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?total_allocated_ip:Uint128.t -> ?total_free_ip:Uint128.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The IPV4 utilization of a single IP range.

@canonical Gcloud_compute_v1.Subnetwork_utilization_details_ipv4_utilization *)
module Subnetwork_utilization_details_ipv4_utilization : sig
  type t = {
    range_name : string option;
        (** Will be set for secondary range. Empty for primary IPv4 range. *)
    total_allocated_ip : int64 option;
    total_free_ip : int64 option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?range_name:string ->
    ?total_allocated_ip:int64 ->
    ?total_free_ip:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The current IP utilization of all subnetwork ranges. Contains the total number of allocated and free IPs in each range.

@canonical Gcloud_compute_v1.Subnetwork_utilization_details *)
module Subnetwork_utilization_details : sig
  type t = {
    external_ipv6_instance_utilization :
      Subnetwork_utilization_details_ipv6_utilization.t option;
        (** Utilizations of external IPV6 IP range. *)
    external_ipv6_lb_utilization :
      Subnetwork_utilization_details_ipv6_utilization.t option;
        (** Utilizations of external IPV6 IP range for NetLB. *)
    internal_ipv6_utilization :
      Subnetwork_utilization_details_ipv6_utilization.t option;
        (** Utilizations of internal IPV6 IP range. *)
    ipv4_utilizations :
      Subnetwork_utilization_details_ipv4_utilization.t list option;
        (** Utilizations of all IPV4 IP ranges. For primary ranges, the range name will be empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?external_ipv6_instance_utilization:
      Subnetwork_utilization_details_ipv6_utilization.t ->
    ?external_ipv6_lb_utilization:
      Subnetwork_utilization_details_ipv6_utilization.t ->
    ?internal_ipv6_utilization:Subnetwork_utilization_details_ipv6_utilization.t ->
    ?ipv4_utilizations:Subnetwork_utilization_details_ipv4_utilization.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a Subnetwork resource.

A subnetwork (also known as a subnet) is a logical partition of a Virtual Private Cloud network with one primary IP range and zero or more secondary IP ranges. For more information, read Virtual Private Cloud (VPC) Network.

@canonical Gcloud_compute_v1.Subnetwork *)
module Subnetwork : sig
  type t = {
    allow_subnet_cidr_routes_overlap : bool option;
        (** Whether this subnetwork's ranges can conflict with existing custom routes. Setting this to true allows this subnetwork's primary and secondary ranges to overlap with (and contain) custom routes that have already been configured on the corresponding network.

For example if a static route has range 10.1.0.0/16, a subnet range 10.0.0.0/8 could only be created if allow_conflicting_routes=true.

Overlapping is only allowed on subnetwork operations; routes whose ranges conflict with this subnetwork's ranges won't be allowed unless route.allow_conflicting_subnetworks is set to true.

Typically packets destined to IPs within the subnetwork (which may contain private/sensitive data) are prevented from leaving the virtual network. Setting this field to true will disable this feature.

The default value is false and applies to all existing subnetworks and automatically created subnetworks. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. This field can be set only at resource creation time. *)
    enable_flow_logs : bool option;
        (** Whether to enable flow logging for this subnetwork. If this field is not explicitly set, it will not appear in get listings. If not set the default behavior is determined by the org policy, if there is no org policy specified, then it will default to disabled. This field isn't supported if the subnet purpose field is set toREGIONAL_MANAGED_PROXY. It is recommended to uselogConfig.enable field instead. *)
    external_ipv6_prefix : string option;
        (** The external IPv6 address range that is owned by this subnetwork. *)
    fingerprint : string option;
        (** Fingerprint of this resource. A hash of the contents stored in this object. This field is used in optimistic locking. This field will be ignored when inserting a Subnetwork. An up-to-date fingerprint must be provided in order to update the Subnetwork, otherwise the request will fail with error 412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve a Subnetwork. *)
    gateway_address : string option;
        (** Output only. \[Output Only\] The gateway address for default routes to reach destination addresses outside this subnetwork. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    internal_ipv6_prefix : string option;
        (** The internal IPv6 address range that is owned by this subnetwork. *)
    ip_cidr_range : string option;
        (** The range of internal addresses that are owned by this subnetwork. Provide this property when you create the subnetwork. For example,10.0.0.0/8 or 100.64.0.0/10. Ranges must be unique and non-overlapping within a network. Only IPv4 is supported. This field is set at resource creation time. The range can be any range listed in theValid ranges list. The range can be expanded after creation usingexpandIpCidrRange. *)
    ip_collection : string option;
        (** Reference to the source of IP, like a PublicDelegatedPrefix (PDP) for BYOIP. The PDP must be a sub-PDP in EXTERNAL_IPV6_SUBNETWORK_CREATION or INTERNAL_IPV6_SUBNETWORK_CREATION mode.

Use one of the following formats to specify a sub-PDP when creating a dual stack or IPv6-only subnetwork with external access using BYOIP:

{ul
{- Full resource URL, as inhttps://www.googleapis.com/compute/v1/projects/projectId/regions/region/publicDelegatedPrefixes/sub-pdp-name}
{- Partial URL, as in

{[
 - projects/projectId/regions/region/publicDelegatedPrefixes/sub-pdp-name
 - regions/region/publicDelegatedPrefixes/sub-pdp-name
]}}} *)
    ipv6_access_type : Subnetwork_ipv6_access_type.t option;
        (** The access type of IPv6 address this subnet holds. It's immutable and can only be specified during creation or the first time the subnet is updated into IPV4_IPV6 dual stack. *)
    ipv6_cidr_range : string option;
        (** Output only. \[Output Only\] This field is for internal use. *)
    ipv6_gce_endpoint : Subnetwork_ipv6_gce_endpoint.t option;
        (** Output only. \[Output Only\] Possible endpoints of this subnetwork. It can be one of the following:

{ul
{- VM_ONLY: The subnetwork can be used for creating instances and IPv6 addresses with VM endpoint type. Such a subnetwork gets external IPv6 ranges from a public delegated prefix and cannot be used to create NetLb.}
{- VM_AND_FR: The subnetwork can be used for creating both VM instances and Forwarding Rules. It can also be used to reserve IPv6 addresses with both VM and FR endpoint types. Such a subnetwork gets its IPv6 range from Google IP Pool directly.}} *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#subnetwork for Subnetwork resources. Default: [compute#subnetwork]. *)
    log_config : Subnetwork_log_config.t option;
        (** This field denotes the VPC flow logging options for this subnetwork. If logging is enabled, logs are exported to Cloud Logging. *)
    name : string option;
        (** The name of the resource, provided by the client when initially creating the resource. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    network : string option;
        (** The URL of the network to which this subnetwork belongs, provided by the client when initially creating the subnetwork. This field can be set only at resource creation time. *)
    params : Subnetwork_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    private_ip_google_access : bool option;
        (** Whether the VMs in this subnet can access Google services without assigned external IP addresses. This field can be both set at resource creation time and updated using setPrivateIpGoogleAccess. *)
    private_ipv6_google_access : Subnetwork_private_ipv6_google_access.t option;
        (** This field is for internal use.

This field can be both set at resource creation time and updated usingpatch. *)
    purpose : Subnetwork_purpose.t option;
    region : string option;
        (** URL of the region where the Subnetwork resides. This field can be set only at resource creation time. *)
    reserved_internal_range : string option;
        (** The URL of the reserved internal range. *)
    resolve_subnet_mask : Subnetwork_resolve_subnet_mask.t option;
        (** Configures subnet mask resolution for this subnetwork. *)
    role : Subnetwork_role.t option;
        (** The role of subnetwork. Currently, this field is only used when purpose is set to GLOBAL_MANAGED_PROXY orREGIONAL_MANAGED_PROXY. The value can be set toACTIVE or BACKUP. An ACTIVE subnetwork is one that is currently being used for Envoy-based load balancers in a region. A BACKUP subnetwork is one that is ready to be promoted to ACTIVE or is currently draining. This field can be updated with a patch request. *)
    secondary_ip_ranges : Subnetwork_secondary_range.t list option;
        (** An array of configurations for secondary IP ranges for VM instances contained in this subnetwork. The primary IP of such VM must belong to the primary ipCidrRange of the subnetwork. The alias IPs may belong to either primary or secondary ranges. This field can be updated with apatch request. Supports both IPv4 and IPv6 ranges. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    stack_type : Subnetwork_stack_type.t option;
        (** The stack type for the subnet. If set to IPV4_ONLY, new VMs in the subnet are assigned IPv4 addresses only. If set toIPV4_IPV6, new VMs in the subnet can be assigned both IPv4 and IPv6 addresses. If not specified, IPV4_ONLY is used.

This field can be both set at resource creation time and updated usingpatch. *)
    state : Subnetwork_state.t option;
        (** Output only. \[Output Only\] The state of the subnetwork, which can be one of the following values:READY: Subnetwork is created and ready to useDRAINING: only applicable to subnetworks that have the purpose set to INTERNAL_HTTPS_LOAD_BALANCER and indicates that connections to the load balancer are being drained. A subnetwork that is draining cannot be used or modified until it reaches a status ofREADY *)
    system_reserved_external_ipv6_ranges : string list option;
        (** Output only. \[Output Only\] The array of external IPv6 network ranges reserved from the subnetwork's external IPv6 range for system use. *)
    system_reserved_internal_ipv6_ranges : string list option;
        (** Output only. \[Output Only\] The array of internal IPv6 network ranges reserved from the subnetwork's internal IPv6 range for system use. *)
    utilization_details : Subnetwork_utilization_details.t option;
        (** Output only. \[Output Only\] The current IP utilization of all subnetwork ranges. Contains the total number of allocated and free IPs in each range. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allow_subnet_cidr_routes_overlap:bool ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?enable_flow_logs:bool ->
    ?external_ipv6_prefix:string ->
    ?fingerprint:string ->
    ?gateway_address:string ->
    ?id:int64 ->
    ?internal_ipv6_prefix:string ->
    ?ip_cidr_range:string ->
    ?ip_collection:string ->
    ?ipv6_access_type:Subnetwork_ipv6_access_type.t ->
    ?ipv6_cidr_range:string ->
    ?ipv6_gce_endpoint:Subnetwork_ipv6_gce_endpoint.t ->
    ?kind:string ->
    ?log_config:Subnetwork_log_config.t ->
    ?name:string ->
    ?network:string ->
    ?params:Subnetwork_params.t ->
    ?private_ip_google_access:bool ->
    ?private_ipv6_google_access:Subnetwork_private_ipv6_google_access.t ->
    ?purpose:Subnetwork_purpose.t ->
    ?region:string ->
    ?reserved_internal_range:string ->
    ?resolve_subnet_mask:Subnetwork_resolve_subnet_mask.t ->
    ?role:Subnetwork_role.t ->
    ?secondary_ip_ranges:Subnetwork_secondary_range.t list ->
    ?self_link:string ->
    ?stack_type:Subnetwork_stack_type.t ->
    ?state:Subnetwork_state.t ->
    ?system_reserved_external_ipv6_ranges:string list ->
    ?system_reserved_internal_ipv6_ranges:string list ->
    ?utilization_details:Subnetwork_utilization_details.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Subnetworks_scoped_list_warning_code *)
module Subnetworks_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Subnetworks_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Subnetworks_scoped_list_warning_data_item *)
module Subnetworks_scoped_list_warning_data_item : sig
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

(** An informational warning that appears when the list of addresses is empty.

@canonical Gcloud_compute_v1.Subnetworks_scoped_list_warning *)
module Subnetworks_scoped_list_warning : sig
  type t = {
    code : Subnetworks_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Subnetworks_scoped_list_warning_data_item.t list option;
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
    ?code:Subnetworks_scoped_list_warning_code.t ->
    ?data:Subnetworks_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Subnetwork_aggregated_list.t}.

@canonical Gcloud_compute_v1.Subnetworks_scoped_list *)
module Subnetworks_scoped_list : sig
  type t = {
    subnetworks : Subnetwork.t list option;
        (** A list of subnetworks contained in this scope. *)
    warning : Subnetworks_scoped_list_warning.t option;
        (** An informational warning that appears when the list of addresses is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?subnetworks:Subnetwork.t list ->
    ?warning:Subnetworks_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Subnetwork_aggregated_list_warning_code *)
module Subnetwork_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Subnetwork_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Subnetwork_aggregated_list_warning_data_item *)
module Subnetwork_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Subnetwork_aggregated_list_warning *)
module Subnetwork_aggregated_list_warning : sig
  type t = {
    code : Subnetwork_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Subnetwork_aggregated_list_warning_data_item.t list option;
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
    ?code:Subnetwork_aggregated_list_warning_code.t ->
    ?data:Subnetwork_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Subnetwork_aggregated_list *)
module Subnetwork_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Subnetworks_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of SubnetworksScopedList resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#subnetworkAggregatedList for aggregated lists of subnetworks. Default: [compute#subnetworkAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Subnetwork_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Subnetworks_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Subnetwork_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Subnetwork_list_warning_code *)
module Subnetwork_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Subnetwork_list_warning.t}.

@canonical Gcloud_compute_v1.Subnetwork_list_warning_data_item *)
module Subnetwork_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Subnetwork_list_warning *)
module Subnetwork_list_warning : sig
  type t = {
    code : Subnetwork_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Subnetwork_list_warning_data_item.t list option;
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
    ?code:Subnetwork_list_warning_code.t ->
    ?data:Subnetwork_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of Subnetwork resources.

@canonical Gcloud_compute_v1.Subnetwork_list *)
module Subnetwork_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Subnetwork.t list option;  (** A list of Subnetwork resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#subnetworkList for lists of subnetworks. Default: [compute#subnetworkList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Subnetwork_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Subnetwork.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Subnetwork_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Subnetworks_expand_ip_cidr_range_request *)
module Subnetworks_expand_ip_cidr_range_request : sig
  type t = {
    ip_cidr_range : string option;
        (** The IP (in CIDR format or netmask) of internal addresses that are legal on this Subnetwork. This range should be disjoint from other subnetworks within this network. This range can only be larger than (i.e. a superset of) the range previously defined before the update. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ip_cidr_range:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Subnetworks_scoped_warning_warning_code *)
module Subnetworks_scoped_warning_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Subnetworks_scoped_warning_warning.t}.

@canonical Gcloud_compute_v1.Subnetworks_scoped_warning_warning_data_item *)
module Subnetworks_scoped_warning_warning_data_item : sig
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

(** An informational warning about unreachable scope

@canonical Gcloud_compute_v1.Subnetworks_scoped_warning_warning *)
module Subnetworks_scoped_warning_warning : sig
  type t = {
    code : Subnetworks_scoped_warning_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Subnetworks_scoped_warning_warning_data_item.t list option;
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
    ?code:Subnetworks_scoped_warning_warning_code.t ->
    ?data:Subnetworks_scoped_warning_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [scopedWarnings] member of {!Gcloud_compute_v1.Usable_subnetworks_aggregated_list.t}.

@canonical Gcloud_compute_v1.Subnetworks_scoped_warning *)
module Subnetworks_scoped_warning : sig
  type t = {
    scope_name : string option;
        (** Name of the scope containing this set of Subnetworks. *)
    warning : Subnetworks_scoped_warning_warning.t option;
        (** An informational warning about unreachable scope *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?scope_name:string ->
    ?warning:Subnetworks_scoped_warning_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Subnetworks_set_private_ip_google_access_request *)
module Subnetworks_set_private_ip_google_access_request : sig
  type t = { private_ip_google_access : bool option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?private_ip_google_access:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The access type of IPv6 address this subnet holds. It's immutable and can only be specified during creation or the first time the subnet is updated into IPV4_IPV6 dual stack.

@canonical Gcloud_compute_v1.Usable_subnetwork_ipv6_access_type *)
module Usable_subnetwork_ipv6_access_type : sig
  type t =
    | EXTERNAL
        (** VMs on this subnet will be assigned IPv6 addresses that are accessible via the Internet, as well as the VPC network. *)
    | INTERNAL
        (** VMs on this subnet will be assigned IPv6 addresses that are only accessible over the VPC network. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [purpose] member of {!Gcloud_compute_v1.Usable_subnetwork.t}.

@canonical Gcloud_compute_v1.Usable_subnetwork_purpose *)
module Usable_subnetwork_purpose : sig
  type t =
    | GLOBAL_MANAGED_PROXY
        (** Subnet reserved for Global Envoy-based Load Balancing. *)
    | INTERNAL_HTTPS_LOAD_BALANCER
        (** Subnet reserved for Internal HTTP(S) Load Balancing. This is a legacy purpose, please use REGIONAL_MANAGED_PROXY instead. *)
    | PEER_MIGRATION
        (** Subnetwork will be used for Migration from one peered VPC to another. (a transient state of subnetwork while migrating resources from one project to another). *)
    | PRIVATE  (** Regular user created or automatically created subnet. *)
    | PRIVATE_NAT
        (** Subnetwork used as source range for Private NAT Gateways. *)
    | PRIVATE_RFC_1918
        (** Regular user created or automatically created subnet. *)
    | PRIVATE_SERVICE_CONNECT
        (** Subnetworks created for Private Service Connect in the producer network. *)
    | REGIONAL_MANAGED_PROXY
        (** Subnetwork used for Regional Envoy-based Load Balancing. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The role of subnetwork. Currently, this field is only used when purpose is set to GLOBAL_MANAGED_PROXY orREGIONAL_MANAGED_PROXY. The value can be set toACTIVE or BACKUP. An ACTIVE subnetwork is one that is currently being used for Envoy-based load balancers in a region. A BACKUP subnetwork is one that is ready to be promoted to ACTIVE or is currently draining. This field can be updated with a patch request.

@canonical Gcloud_compute_v1.Usable_subnetwork_role *)
module Usable_subnetwork_role : sig
  type t =
    | ACTIVE  (** The ACTIVE subnet that is currently used. *)
    | BACKUP  (** The BACKUP subnet that could be promoted to ACTIVE. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Secondary IP range of a usable subnetwork.

@canonical Gcloud_compute_v1.Usable_subnetwork_secondary_range *)
module Usable_subnetwork_secondary_range : sig
  type t = {
    ip_cidr_range : string option;
        (** The range of IP addresses belonging to this subnetwork secondary range. Can be Ipv4 or Ipv6 range. *)
    range_name : string option;
        (** The name associated with this subnetwork secondary range, used when adding an alias IP range to a VM instance. The name must be 1-63 characters long, and comply withRFC1035. The name must be unique within the subnetwork. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ip_cidr_range:string -> ?range_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The stack type for the subnet. If set to IPV4_ONLY, new VMs in the subnet are assigned IPv4 addresses only. If set toIPV4_IPV6, new VMs in the subnet can be assigned both IPv4 and IPv6 addresses. If not specified, IPV4_ONLY is used.

This field can be both set at resource creation time and updated usingpatch.

@canonical Gcloud_compute_v1.Usable_subnetwork_stack_type *)
module Usable_subnetwork_stack_type : sig
  type t =
    | IPV4_IPV6
        (** New VMs in this subnet can have both IPv4 and IPv6 addresses. *)
    | IPV4_ONLY
        (** New VMs in this subnet will only be assigned IPv4 addresses. *)
    | IPV6_ONLY
        (** New VMs in this subnet will only be assigned IPv6 addresses. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Subnetwork which the current user has compute.subnetworks.use permission on.

@canonical Gcloud_compute_v1.Usable_subnetwork *)
module Usable_subnetwork : sig
  type t = {
    external_ipv6_prefix : string option;
        (** Output only. \[Output Only\] The external IPv6 address range that is assigned to this subnetwork. *)
    internal_ipv6_prefix : string option;
        (** Output only. \[Output Only\] The internal IPv6 address range that is assigned to this subnetwork. *)
    ip_cidr_range : string option;
        (** The range of internal addresses that are owned by this subnetwork. *)
    ipv6_access_type : Usable_subnetwork_ipv6_access_type.t option;
        (** The access type of IPv6 address this subnet holds. It's immutable and can only be specified during creation or the first time the subnet is updated into IPV4_IPV6 dual stack. *)
    network : string option;  (** Network URL. *)
    purpose : Usable_subnetwork_purpose.t option;
    role : Usable_subnetwork_role.t option;
        (** The role of subnetwork. Currently, this field is only used when purpose is set to GLOBAL_MANAGED_PROXY orREGIONAL_MANAGED_PROXY. The value can be set toACTIVE or BACKUP. An ACTIVE subnetwork is one that is currently being used for Envoy-based load balancers in a region. A BACKUP subnetwork is one that is ready to be promoted to ACTIVE or is currently draining. This field can be updated with a patch request. *)
    secondary_ip_ranges : Usable_subnetwork_secondary_range.t list option;
        (** Secondary IP ranges. *)
    stack_type : Usable_subnetwork_stack_type.t option;
        (** The stack type for the subnet. If set to IPV4_ONLY, new VMs in the subnet are assigned IPv4 addresses only. If set toIPV4_IPV6, new VMs in the subnet can be assigned both IPv4 and IPv6 addresses. If not specified, IPV4_ONLY is used.

This field can be both set at resource creation time and updated usingpatch. *)
    subnetwork : string option;  (** Subnetwork URL. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?external_ipv6_prefix:string ->
    ?internal_ipv6_prefix:string ->
    ?ip_cidr_range:string ->
    ?ipv6_access_type:Usable_subnetwork_ipv6_access_type.t ->
    ?network:string ->
    ?purpose:Usable_subnetwork_purpose.t ->
    ?role:Usable_subnetwork_role.t ->
    ?secondary_ip_ranges:Usable_subnetwork_secondary_range.t list ->
    ?stack_type:Usable_subnetwork_stack_type.t ->
    ?subnetwork:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Usable_subnetworks_aggregated_list_warning_code *)
module Usable_subnetworks_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Usable_subnetworks_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Usable_subnetworks_aggregated_list_warning_data_item *)
module Usable_subnetworks_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Usable_subnetworks_aggregated_list_warning *)
module Usable_subnetworks_aggregated_list_warning : sig
  type t = {
    code : Usable_subnetworks_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Usable_subnetworks_aggregated_list_warning_data_item.t list option;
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
    ?code:Usable_subnetworks_aggregated_list_warning_code.t ->
    ?data:Usable_subnetworks_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Usable_subnetworks_aggregated_list *)
module Usable_subnetworks_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    items : Usable_subnetwork.t list option;
        (** \[Output\] A list of usable subnetwork URLs. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#usableSubnetworksAggregatedList for aggregated lists of usable subnetworks. Default: [compute#usableSubnetworksAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. In special cases listUsable may return 0 subnetworks andnextPageToken which still should be used to get the next page of results. *)
    scoped_warnings : Subnetworks_scoped_warning.t list option;
        (** Output only. \[Output Only\] Informational warning messages for failures encountered from scopes. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Usable_subnetworks_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Usable_subnetwork.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?scoped_warnings:Subnetworks_scoped_warning.t list ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Usable_subnetworks_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

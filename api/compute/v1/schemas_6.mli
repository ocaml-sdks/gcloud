(** Schemas (part 6): see {!Gcloud_compute_v1}. *)

(** The type of address to reserve, either INTERNAL orEXTERNAL. If unspecified, defaults to EXTERNAL.

@canonical Gcloud_compute_v1.Address_address_type *)
module Address_address_type : sig
  type t =
    | EXTERNAL  (** A publicly visible external IP address. *)
    | INTERNAL
        (** A private network IP address, for use with an Instance or Internal Load Balancer forwarding rule. *)
    | UNSPECIFIED_TYPE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The IP version that will be used by this address. Valid options areIPV4 or IPV6.

@canonical Gcloud_compute_v1.Address_ip_version *)
module Address_ip_version : sig
  type t =
    | IPV4
    | IPV6
    | UNSPECIFIED_VERSION
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The endpoint type of this address, which should be VM or NETLB. This is used for deciding which type of endpoint this address can be used after the external IPv6 address reservation.

@canonical Gcloud_compute_v1.Address_ipv6_endpoint_type *)
module Address_ipv6_endpoint_type : sig
  type t =
    | NETLB  (** Reserved IPv6 address can be used on network load balancer. *)
    | VM  (** Reserved IPv6 address can be used on VM. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** This signifies the networking tier used for configuring this address and can only take the following values: PREMIUM orSTANDARD. Internal IP addresses are always Premium Tier; global external IP addresses are always Premium Tier; regional external IP addresses can be either Standard or Premium Tier.

If this field is not specified, it is assumed to be PREMIUM.

@canonical Gcloud_compute_v1.Address_network_tier *)
module Address_network_tier : sig
  type t =
    | FIXED_STANDARD  (** Public internet quality with fixed bandwidth. *)
    | PREMIUM
        (** High quality, Google-grade network tier, support for all networking products. *)
    | STANDARD
        (** Public internet quality, only limited support for other networking products. *)
    | STANDARD_OVERRIDES_FIXED_STANDARD
        (** (Output only) Temporary tier for FIXED_STANDARD when fixed standard tier is expired or not configured. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The purpose of this resource, which can be one of the following values:

{[
 - GCE_ENDPOINT for addresses that are used by VM
 instances, alias IP ranges, load balancers, and similar resources.
 - DNS_RESOLVER for a DNS resolver address in a subnetwork
   for a Cloud DNS  inbound
   forwarder IP addresses (regional internal IP address in a subnet of
   a VPC network)
 - VPC_PEERING for global internal IP addresses used for
  
      private services access allocated ranges.
 - NAT_AUTO for the regional external IP addresses used by
      Cloud NAT when allocating addresses using
      
      automatic NAT IP address allocation.
 - IPSEC_INTERCONNECT for addresses created from a private
 IP range that are reserved for a VLAN attachment in an
 *HA VPN over Cloud Interconnect* configuration. These addresses
 are regional resources.
 - `SHARED_LOADBALANCER_VIP` for an internal IP address that is assigned
 to multiple internal forwarding rules.
 - `PRIVATE_SERVICE_CONNECT` for a private network address that is
 used to configure Private Service Connect. Only global internal addresses
 can use this purpose.
 - `PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP0` for addresses
 that can only be assigned to global external Passthrough Network Load
 Balancer forwarding rules, as an Availability Group 0 address.
 - `PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP1` for addresses that
 can only be assigned to global external Passthrough Network Load Balancer
 forwarding rules, as an Availability Group 1 address.
]}

@canonical Gcloud_compute_v1.Address_purpose *)
module Address_purpose : sig
  type t =
    | DNS_RESOLVER  (** DNS resolver address in the subnetwork. *)
    | GCE_ENDPOINT  (** VM internal/alias IP, Internal LB service IP, etc. *)
    | IPSEC_INTERCONNECT
        (** A regional internal IP address range reserved for the VLAN attachment that is used in HA VPN over Cloud Interconnect. This regional internal IP address range must not overlap with any IP address range of subnet/route in the VPC network and its peering networks. After the VLAN attachment is created with the reserved IP address range, when creating a new VPN gateway, its interface IP address is allocated from the associated VLAN attachment's IP address range. *)
    | NAT_AUTO  (** External IP automatically reserved for Cloud NAT. *)
    | PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP0
        (** The global external address can only be assigned to Global External Passthrough Network Load Balancer forwarding rules, as an Availability Group 0 address. *)
    | PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP1
        (** The global external address can only be assigned to Global External Passthrough Network Load Balancer forwarding rules, as an Availability Group 1 address. *)
    | PRIVATE_SERVICE_CONNECT
        (** A private network IP address that can be used to configure Private Service Connect. This purpose can be specified only forGLOBAL addresses of Type INTERNAL *)
    | SERVERLESS
        (** A regional internal IP address range reserved for Serverless. *)
    | SHARED_LOADBALANCER_VIP
        (** A private network IP address that can be shared by multiple Internal Load Balancer forwarding rules. *)
    | VPC_PEERING  (** IP range for peer networks. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The status of the address, which can be one ofRESERVING, RESERVED, or IN_USE. An address that is RESERVING is currently in the process of being reserved. A RESERVED address is currently reserved and available to use. An IN_USE address is currently being used by another resource and is not available.

@canonical Gcloud_compute_v1.Address_status *)
module Address_status : sig
  type t =
    | IN_USE
        (** Address is being used by another resource and is not available. *)
    | RESERVED  (** Address is reserved and available to use. *)
    | RESERVING  (** Address is being reserved. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents an IP Address resource.

Google Compute Engine has two IP Address resources:

{ul
{- {{:https://cloud.google.com/compute/docs/reference/rest/v1/globalAddresses} Global (external and internal)}}
{- {{:https://cloud.google.com/compute/docs/reference/rest/v1/addresses} Regional (external and internal)}}}

For more information, see Reserving a static external IP address.

@canonical Gcloud_compute_v1.Address *)
module Address : sig
  type t = {
    address : string option;
        (** The static IP address represented by this resource. *)
    address_type : Address_address_type.t option;
        (** The type of address to reserve, either INTERNAL orEXTERNAL. If unspecified, defaults to EXTERNAL. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this field when you create the resource. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    ip_collection : string option;
        (** Reference to the source of IP addresses.

It supports the following cases:

{ul
{- Case 1: PublicDelegatedPrefix (PDP) for BYOIP external addresses. If an IPv4 PDP is used, the PDP must support enhanced IPv4 allocations. If an IPv6 PDP is used, the PDP must be in EXTERNAL_IPV6_FORWARDING_RULE_CREATION mode.}
{- Case 2: Internal Range for global internal addresses.}}

Use one of the following formats to specify the resource:

For a Public Delegated Prefix:

{ul
{- Full resource URL:https://www.googleapis.com/compute/v1/projects/projectId/regions/region/publicDelegatedPrefixes/pdp}
{- Partial URL:

{ul
{- projects/projectId/regions/region/publicDelegatedPrefixes/pdp-name}
{- regions/region/publicDelegatedPrefixes/pdp-name}}}}

For an Internal Range:

{ul
{- Full URL:https://networkconnectivity.googleapis.com/v1/projects/project/locations/global/internalRanges/internal-range}
{- Partial URL:projects/project/locations/global/internalRanges/internal-range}} *)
    ip_version : Address_ip_version.t option;
        (** The IP version that will be used by this address. Valid options areIPV4 or IPV6. *)
    ipv6_endpoint_type : Address_ipv6_endpoint_type.t option;
        (** The endpoint type of this address, which should be VM or NETLB. This is used for deciding which type of endpoint this address can be used after the external IPv6 address reservation. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#address for addresses. Default: [compute#address]. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this Address, which is essentially a hash of the labels set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve an Address. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels for this resource. These can only be added or modified by thesetLabels method. Each label key/value pair must comply withRFC1035. Label values may be empty. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?]. The first character must be a lowercase letter, and all following characters (except for the last character) must be a dash, lowercase letter, or digit. The last character must be a lowercase letter or digit. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    network : string option;
        (** The URL of the network in which to reserve the address. This field can only be used with INTERNAL type with theVPC_PEERING purpose. *)
    network_attachment : string option;
        (** Optional. The URL of the network attachment that this address comes from in the following format: projects/\{project\}/regions/\{region_name\}/networkAttachments/\{network_attachment_name\}. *)
    network_tier : Address_network_tier.t option;
        (** This signifies the networking tier used for configuring this address and can only take the following values: PREMIUM orSTANDARD. Internal IP addresses are always Premium Tier; global external IP addresses are always Premium Tier; regional external IP addresses can be either Standard or Premium Tier.

If this field is not specified, it is assumed to be PREMIUM. *)
    prefix_length : int option;
        (** The prefix length if the resource represents an IP range. *)
    purpose : Address_purpose.t option;
        (** The purpose of this resource, which can be one of the following values:

{[
 - GCE_ENDPOINT for addresses that are used by VM
 instances, alias IP ranges, load balancers, and similar resources.
 - DNS_RESOLVER for a DNS resolver address in a subnetwork
   for a Cloud DNS  inbound
   forwarder IP addresses (regional internal IP address in a subnet of
   a VPC network)
 - VPC_PEERING for global internal IP addresses used for
  
      private services access allocated ranges.
 - NAT_AUTO for the regional external IP addresses used by
      Cloud NAT when allocating addresses using
      
      automatic NAT IP address allocation.
 - IPSEC_INTERCONNECT for addresses created from a private
 IP range that are reserved for a VLAN attachment in an
 *HA VPN over Cloud Interconnect* configuration. These addresses
 are regional resources.
 - `SHARED_LOADBALANCER_VIP` for an internal IP address that is assigned
 to multiple internal forwarding rules.
 - `PRIVATE_SERVICE_CONNECT` for a private network address that is
 used to configure Private Service Connect. Only global internal addresses
 can use this purpose.
 - `PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP0` for addresses
 that can only be assigned to global external Passthrough Network Load
 Balancer forwarding rules, as an Availability Group 0 address.
 - `PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP1` for addresses that
 can only be assigned to global external Passthrough Network Load Balancer
 forwarding rules, as an Availability Group 1 address.
]} *)
    region : string option;
        (** Output only. \[Output Only\] The URL of the region where a regional address resides. For regional addresses, you must specify the region as a path parameter in the HTTP request URL. {e This field is not applicable to global addresses.} *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    service_class_id : string option;
        (** Optional. Producer Service's Service class ID for the region of this address. Can only be used with network_attachment. It is not possible to use on its own; however, network_attachment can be used without service_class_id. *)
    status : Address_status.t option;
        (** Output only. \[Output Only\] The status of the address, which can be one ofRESERVING, RESERVED, or IN_USE. An address that is RESERVING is currently in the process of being reserved. A RESERVED address is currently reserved and available to use. An IN_USE address is currently being used by another resource and is not available. *)
    subnetwork : string option;
        (** The URL of the subnetwork in which to reserve the address. If an IP address is specified, it must be within the subnetwork's IP range. This field can only be used with INTERNAL type with aGCE_ENDPOINT or DNS_RESOLVER purpose. *)
    users : string list option;
        (** \[Output Only\] The URLs of the resources that are using this address. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?address:string ->
    ?address_type:Address_address_type.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?id:int64 ->
    ?ip_collection:string ->
    ?ip_version:Address_ip_version.t ->
    ?ipv6_endpoint_type:Address_ipv6_endpoint_type.t ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?name:string ->
    ?network:string ->
    ?network_attachment:string ->
    ?network_tier:Address_network_tier.t ->
    ?prefix_length:int ->
    ?purpose:Address_purpose.t ->
    ?region:string ->
    ?self_link:string ->
    ?service_class_id:string ->
    ?status:Address_status.t ->
    ?subnetwork:string ->
    ?users:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Address_list_warning_code *)
module Address_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Address_list_warning.t}.

@canonical Gcloud_compute_v1.Address_list_warning_data_item *)
module Address_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Address_list_warning *)
module Address_list_warning : sig
  type t = {
    code : Address_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Address_list_warning_data_item.t list option;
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
    ?code:Address_list_warning_code.t ->
    ?data:Address_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of addresses.

@canonical Gcloud_compute_v1.Address_list *)
module Address_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Address.t list option;  (** A list of Address resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#addressList for lists of addresses. Default: [compute#addressList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Address_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Address.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Address_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

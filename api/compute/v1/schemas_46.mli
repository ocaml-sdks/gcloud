(** Schemas (part 46): see {!Gcloud_compute_v1}. *)

(** Type of the [phase1] member of {!Gcloud_compute_v1.Vpn_tunnel_cipher_suite.t}.

@canonical Gcloud_compute_v1.Vpn_tunnel_phase1_algorithms *)
module Vpn_tunnel_phase1_algorithms : sig
  type t = {
    dh : string list option;  (** Diffie-Hellman groups for IKE phase 1. *)
    encryption : string list option;
        (** Encryption algorithms for IKE phase 1. *)
    integrity : string list option;
        (** Integrity algorithms for IKE phase 1. *)
    prf : string list option;
        (** Pseudo-random functions (PRF) for IKE phase 1. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dh:string list ->
    ?encryption:string list ->
    ?integrity:string list ->
    ?prf:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [phase2] member of {!Gcloud_compute_v1.Vpn_tunnel_cipher_suite.t}.

@canonical Gcloud_compute_v1.Vpn_tunnel_phase2_algorithms *)
module Vpn_tunnel_phase2_algorithms : sig
  type t = {
    encryption : string list option;
        (** Encryption algorithms for IKE phase 2. *)
    integrity : string list option;
        (** Integrity algorithms for IKE phase 2. *)
    pfs : string list option;
        (** Perfect Forward Secrecy (PFS) groups for IKE phase 2. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?encryption:string list ->
    ?integrity:string list ->
    ?pfs:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [cipherSuite] member of {!Gcloud_compute_v1.Vpn_tunnel.t}.

@canonical Gcloud_compute_v1.Vpn_tunnel_cipher_suite *)
module Vpn_tunnel_cipher_suite : sig
  type t = {
    phase1 : Vpn_tunnel_phase1_algorithms.t option;
        (** Cipher algorithms for IKE phase 1. *)
    phase2 : Vpn_tunnel_phase2_algorithms.t option;
        (** Cipher algorithms for IKE phase 2. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?phase1:Vpn_tunnel_phase1_algorithms.t ->
    ?phase2:Vpn_tunnel_phase2_algorithms.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [params] member of {!Gcloud_compute_v1.Vpn_tunnel.t}.

@canonical Gcloud_compute_v1.Vpn_tunnel_params *)
module Vpn_tunnel_params : sig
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
           invalid.}\n\
           {- Inconsistent format is not supported. For instance: \
           \\{\"tagKeys/333\" : \"tagValues/444\", \"123/env\" : \"prod\"\\} \
           is invalid.}}"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?resource_manager_tags:string Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The status of the VPN tunnel, which can be one of the following:

{ul
{- PROVISIONING: Resource is being allocated for the VPN tunnel.}
{- WAITING_FOR_FULL_CONFIG: Waiting to receive all VPN-related configs from the user. Network, TargetVpnGateway, VpnTunnel, ForwardingRule, and Route resources are needed to setup the VPN tunnel.}
{- FIRST_HANDSHAKE: Successful first handshake with the peer VPN.}
{- ESTABLISHED: Secure session is successfully established with the peer VPN.}
{- NETWORK_ERROR: Deprecated, replaced by NO_INCOMING_PACKETS}
{- AUTHORIZATION_ERROR: Auth error (for example, bad shared secret).}
{- NEGOTIATION_FAILURE: Handshake failed.}
{- DEPROVISIONING: Resources are being deallocated for the VPN tunnel.}
{- FAILED: Tunnel creation has failed and the tunnel is not ready to be used.}
{- NO_INCOMING_PACKETS: No incoming packets from peer.}
{- REJECTED: Tunnel configuration was rejected, can be result of being denied access.}
{- ALLOCATING_RESOURCES: Cloud VPN is in the process of allocating all required resources.}
{- STOPPED: Tunnel is stopped due to its Forwarding Rules being deleted for Classic VPN tunnels or the project is in frozen state.}
{- PEER_IDENTITY_MISMATCH: Peer identity does not match peer IP, probably behind NAT.}
{- TS_NARROWING_NOT_ALLOWED: Traffic selector narrowing not allowed for an HA-VPN tunnel.}}

@canonical Gcloud_compute_v1.Vpn_tunnel_status *)
module Vpn_tunnel_status : sig
  type t =
    | ALLOCATING_RESOURCES
        (** Cloud VPN is in the process of allocating all required resources (specifically, a borg task). *)
    | AUTHORIZATION_ERROR  (** Auth error (e.g. bad shared secret). *)
    | DEPROVISIONING  (** Resources is being deallocated for the VPN tunnel. *)
    | ESTABLISHED
        (** Secure session is successfully established with peer VPN. *)
    | FAILED
        (** Tunnel creation has failed and the tunnel is not ready to be used. *)
    | FIRST_HANDSHAKE  (** Successful first handshake with peer VPN. *)
    | NEGOTIATION_FAILURE  (** Handshake failed. *)
    | NETWORK_ERROR  (** Deprecated, replaced by NO_INCOMING_PACKETS *)
    | NO_INCOMING_PACKETS  (** No incoming packets from peer *)
    | PROVISIONING  (** Resource is being allocated for the VPN tunnel. *)
    | REJECTED
        (** Tunnel configuration was rejected, can be result of being denylisted. *)
    | STOPPED
        (** Tunnel is stopped due to its Forwarding Rules being deleted. *)
    | WAITING_FOR_FULL_CONFIG
        (** Waiting to receive all VPN-related configs from user. Network, TargetVpnGateway, VpnTunnel, ForwardingRule and Route resources are needed to setup VPN tunnel. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a Cloud VPN Tunnel resource.

For more information about VPN, read the the Cloud VPN Overview.

@canonical Gcloud_compute_v1.Vpn_tunnel *)
module Vpn_tunnel : sig
  type t = {
    cipher_suite : Vpn_tunnel_cipher_suite.t option;
        (** User specified list of ciphers to use for the phase 1 and phase 2 of the IKE protocol. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    detailed_status : string option;
        (** \[Output Only\] Detailed status message for the VPN tunnel. *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    ike_version : int option;
        (** IKE protocol version to use when establishing the VPN tunnel with the peer VPN gateway. Acceptable IKE versions are 1 or 2. The default version is 2. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#vpnTunnel for VPN tunnels. Default: [compute#vpnTunnel]. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this VpnTunnel, which is essentially a hash of the labels set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve a VpnTunnel. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels for this resource. These can only be added or modified by thesetLabels method. Each label key/value pair must comply withRFC1035. Label values may be empty. *)
    local_traffic_selector : string list option;
        (** Local traffic selector to use when establishing the VPN tunnel with the peer VPN gateway. The value should be a CIDR formatted string, for example: 192.168.0.0/16. The ranges must be disjoint. Only IPv4 is supported for Classic VPN tunnels. This field is output only for HA VPN tunnels. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    params : Vpn_tunnel_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    peer_external_gateway : string option;
        (** URL of the peer side external VPN gateway to which this VPN tunnel is connected. Provided by the client when the VPN tunnel is created. This field is exclusive with the field peerGcpGateway. *)
    peer_external_gateway_interface : int option;
        (** The interface ID of the external VPN gateway to which this VPN tunnel is connected. Provided by the client when the VPN tunnel is created. Possible values are: [0], [1], [2], [3]. The number of IDs in use depends on the external VPN gateway redundancy type. *)
    peer_gcp_gateway : string option;
        (** URL of the peer side HA VPN gateway to which this VPN tunnel is connected. Provided by the client when the VPN tunnel is created. This field can be used when creating highly available VPN from VPC network to VPC network, the field is exclusive with the field peerExternalGateway. If provided, the VPN tunnel will automatically use the same vpnGatewayInterface ID in the peer Google Cloud VPN gateway. *)
    peer_ip : string option;
        (** IP address of the peer VPN gateway. Only IPv4 is supported. This field can be set only for Classic VPN tunnels. *)
    region : string option;
        (** \[Output Only\] URL of the region where the VPN tunnel resides. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    remote_traffic_selector : string list option;
        (** Remote traffic selectors to use when establishing the VPN tunnel with the peer VPN gateway. The value should be a CIDR formatted string, for example: 192.168.0.0/16. The ranges should be disjoint. Only IPv4 is supported for Classic VPN tunnels. This field is output only for HA VPN tunnels. *)
    router : string option;
        (** URL of the router resource to be used for dynamic routing. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    shared_secret : string option;
        (** Shared secret used to set the secure session between the Cloud VPN gateway and the peer VPN gateway. *)
    shared_secret_hash : string option;  (** Hash of the shared secret. *)
    status : Vpn_tunnel_status.t option;
        (** \[Output Only\] The status of the VPN tunnel, which can be one of the following:

{ul
{- PROVISIONING: Resource is being allocated for the VPN tunnel.}
{- WAITING_FOR_FULL_CONFIG: Waiting to receive all VPN-related configs from the user. Network, TargetVpnGateway, VpnTunnel, ForwardingRule, and Route resources are needed to setup the VPN tunnel.}
{- FIRST_HANDSHAKE: Successful first handshake with the peer VPN.}
{- ESTABLISHED: Secure session is successfully established with the peer VPN.}
{- NETWORK_ERROR: Deprecated, replaced by NO_INCOMING_PACKETS}
{- AUTHORIZATION_ERROR: Auth error (for example, bad shared secret).}
{- NEGOTIATION_FAILURE: Handshake failed.}
{- DEPROVISIONING: Resources are being deallocated for the VPN tunnel.}
{- FAILED: Tunnel creation has failed and the tunnel is not ready to be used.}
{- NO_INCOMING_PACKETS: No incoming packets from peer.}
{- REJECTED: Tunnel configuration was rejected, can be result of being denied access.}
{- ALLOCATING_RESOURCES: Cloud VPN is in the process of allocating all required resources.}
{- STOPPED: Tunnel is stopped due to its Forwarding Rules being deleted for Classic VPN tunnels or the project is in frozen state.}
{- PEER_IDENTITY_MISMATCH: Peer identity does not match peer IP, probably behind NAT.}
{- TS_NARROWING_NOT_ALLOWED: Traffic selector narrowing not allowed for an HA-VPN tunnel.}} *)
    target_vpn_gateway : string option;
        (** URL of the Target VPN gateway with which this VPN tunnel is associated. Provided by the client when the VPN tunnel is created. This field can be set only for Classic VPN tunnels. *)
    vpn_gateway : string option;
        (** URL of the VPN gateway with which this VPN tunnel is associated. Provided by the client when the VPN tunnel is created. This must be used (instead of target_vpn_gateway) if a High Availability VPN gateway resource is created. *)
    vpn_gateway_interface : int option;
        (** The interface ID of the VPN gateway with which this VPN tunnel is associated. Possible values are: [0], [1]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cipher_suite:Vpn_tunnel_cipher_suite.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?detailed_status:string ->
    ?id:int64 ->
    ?ike_version:int ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?local_traffic_selector:string list ->
    ?name:string ->
    ?params:Vpn_tunnel_params.t ->
    ?peer_external_gateway:string ->
    ?peer_external_gateway_interface:int ->
    ?peer_gcp_gateway:string ->
    ?peer_ip:string ->
    ?region:string ->
    ?remote_traffic_selector:string list ->
    ?router:string ->
    ?self_link:string ->
    ?shared_secret:string ->
    ?shared_secret_hash:string ->
    ?status:Vpn_tunnel_status.t ->
    ?target_vpn_gateway:string ->
    ?vpn_gateway:string ->
    ?vpn_gateway_interface:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Vpn_tunnels_scoped_list_warning_code *)
module Vpn_tunnels_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Vpn_tunnels_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Vpn_tunnels_scoped_list_warning_data_item *)
module Vpn_tunnels_scoped_list_warning_data_item : sig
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

(** Informational warning which replaces the list of addresses when the list is empty.

@canonical Gcloud_compute_v1.Vpn_tunnels_scoped_list_warning *)
module Vpn_tunnels_scoped_list_warning : sig
  type t = {
    code : Vpn_tunnels_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Vpn_tunnels_scoped_list_warning_data_item.t list option;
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
    ?code:Vpn_tunnels_scoped_list_warning_code.t ->
    ?data:Vpn_tunnels_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Vpn_tunnel_aggregated_list.t}.

@canonical Gcloud_compute_v1.Vpn_tunnels_scoped_list *)
module Vpn_tunnels_scoped_list : sig
  type t = {
    vpn_tunnels : Vpn_tunnel.t list option;
        (** A list of VPN tunnels contained in this scope. *)
    warning : Vpn_tunnels_scoped_list_warning.t option;
        (** Informational warning which replaces the list of addresses when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?vpn_tunnels:Vpn_tunnel.t list ->
    ?warning:Vpn_tunnels_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Vpn_tunnel_aggregated_list_warning_code *)
module Vpn_tunnel_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Vpn_tunnel_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Vpn_tunnel_aggregated_list_warning_data_item *)
module Vpn_tunnel_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Vpn_tunnel_aggregated_list_warning *)
module Vpn_tunnel_aggregated_list_warning : sig
  type t = {
    code : Vpn_tunnel_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Vpn_tunnel_aggregated_list_warning_data_item.t list option;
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
    ?code:Vpn_tunnel_aggregated_list_warning_code.t ->
    ?data:Vpn_tunnel_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Vpn_tunnel_aggregated_list *)
module Vpn_tunnel_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Vpn_tunnels_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of VpnTunnelsScopedList resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#vpnTunnel for VPN tunnels. Default: [compute#vpnTunnelAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Vpn_tunnel_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Vpn_tunnels_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Vpn_tunnel_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Vpn_tunnel_list_warning_code *)
module Vpn_tunnel_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Vpn_tunnel_list_warning.t}.

@canonical Gcloud_compute_v1.Vpn_tunnel_list_warning_data_item *)
module Vpn_tunnel_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Vpn_tunnel_list_warning *)
module Vpn_tunnel_list_warning : sig
  type t = {
    code : Vpn_tunnel_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Vpn_tunnel_list_warning_data_item.t list option;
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
    ?code:Vpn_tunnel_list_warning_code.t ->
    ?data:Vpn_tunnel_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of VpnTunnel resources.

@canonical Gcloud_compute_v1.Vpn_tunnel_list *)
module Vpn_tunnel_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Vpn_tunnel.t list option;  (** A list of VpnTunnel resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#vpnTunnel for VPN tunnels. Default: [compute#vpnTunnelList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Vpn_tunnel_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Vpn_tunnel.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Vpn_tunnel_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 128): see {!Gcloud_compute_v1}. *)

(** Type of the [addressPurposes] member of {!Gcloud_compute_v1.Network_profile_network_features.t}.

@canonical Gcloud_compute_v1.Network_profile_network_features_address_purposes_item *)
module Network_profile_network_features_address_purposes_item : sig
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

(** Specifies whether address creation is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_address_creation *)
module Network_profile_network_features_allow_address_creation : sig
  type t =
    | ADDRESS_CREATION_ALLOWED
    | ADDRESS_CREATION_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether alias IP ranges (and secondary address ranges) are allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_alias_ip_ranges *)
module Network_profile_network_features_allow_alias_ip_ranges : sig
  type t =
    | ALIAS_IP_RANGES_ALLOWED
    | ALIAS_IP_RANGES_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether auto mode subnet creation is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_auto_mode_subnet *)
module Network_profile_network_features_allow_auto_mode_subnet : sig
  type t =
    | AUTO_MODE_SUBNET_ALLOWED
    | AUTO_MODE_SUBNET_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether firewalls for Class D address ranges are supported.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_class_d_firewalls *)
module Network_profile_network_features_allow_class_d_firewalls : sig
  type t =
    | CLASS_D_FIREWALLS_ALLOWED
    | CLASS_D_FIREWALLS_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether cloud NAT creation is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_cloud_nat *)
module Network_profile_network_features_allow_cloud_nat : sig
  type t =
    | CLOUD_NAT_ALLOWED
    | CLOUD_NAT_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether cloud router creation is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_cloud_router *)
module Network_profile_network_features_allow_cloud_router : sig
  type t =
    | CLOUD_ROUTER_ALLOWED
    | CLOUD_ROUTER_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether default NIC attachment is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_default_nic_attachment *)
module Network_profile_network_features_allow_default_nic_attachment : sig
  type t =
    | DEFAULT_NIC_ATTACHMENT_ALLOWED
    | DEFAULT_NIC_ATTACHMENT_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether VMs are allowed to have external IP access on network interfaces connected to this VPC.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_external_ip_access *)
module Network_profile_network_features_allow_external_ip_access : sig
  type t =
    | EXTERNAL_IP_ACCESS_ALLOWED
    | EXTERNAL_IP_ACCESS_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether firewall policy can be attached to the network.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_firewall_policy *)
module Network_profile_network_features_allow_firewall_policy : sig
  type t =
    | FIREWALL_POLICY_ALLOWED
    | FIREWALL_POLICY_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether Cloud Interconnect creation is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_interconnect *)
module Network_profile_network_features_allow_interconnect : sig
  type t =
    | INTERCONNECT_ALLOWED
    | INTERCONNECT_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether IP forwarding is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_ip_forwarding *)
module Network_profile_network_features_allow_ip_forwarding : sig
  type t =
    | IP_FORWARDING_ALLOWED
    | IP_FORWARDING_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether cloud load balancing is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_load_balancing *)
module Network_profile_network_features_allow_load_balancing : sig
  type t =
    | LOAD_BALANCING_ALLOWED
    | LOAD_BALANCING_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether multi-nic in the same network is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_multi_nic_in_same_network *)
module Network_profile_network_features_allow_multi_nic_in_same_network : sig
  type t =
    | MULTI_NIC_IN_SAME_NETWORK_ALLOWED
    | MULTI_NIC_IN_SAME_NETWORK_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether multi-nic in the same subnetwork is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_multi_nic_in_same_subnetwork *)
module Network_profile_network_features_allow_multi_nic_in_same_subnetwork : sig
  type t =
    | MULTI_NIC_IN_SAME_SUBNETWORK_ALLOWED
    | MULTI_NIC_IN_SAME_SUBNETWORK_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether multicast is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_multicast *)
module Network_profile_network_features_allow_multicast : sig
  type t =
    | MULTICAST_ALLOWED
    | MULTICAST_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether NCC is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_ncc *)
module Network_profile_network_features_allow_ncc : sig
  type t =
    | NCC_ALLOWED
    | NCC_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether VM network migration is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_network_migration *)
module Network_profile_network_features_allow_network_migration : sig
  type t =
    | NETWORK_MIGRATION_ALLOWED
    | NETWORK_MIGRATION_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether Packet Mirroring 1.0 is supported.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_packet_mirroring *)
module Network_profile_network_features_allow_packet_mirroring : sig
  type t =
    | PACKET_MIRRORING_ALLOWED
    | PACKET_MIRRORING_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether private Google access is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_private_google_access *)
module Network_profile_network_features_allow_private_google_access : sig
  type t =
    | PRIVATE_GOOGLE_ACCESS_ALLOWED
    | PRIVATE_GOOGLE_ACCESS_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether PSC creation is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_psc *)
module Network_profile_network_features_allow_psc : sig
  type t =
    | PSC_ALLOWED
    | PSC_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether unicast within the same network is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_same_network_unicast *)
module Network_profile_network_features_allow_same_network_unicast : sig
  type t =
    | SAME_NETWORK_UNICAST_ALLOWED
    | SAME_NETWORK_UNICAST_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether static route creation is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_static_routes *)
module Network_profile_network_features_allow_static_routes : sig
  type t =
    | STATIC_ROUTES_ALLOWED
    | STATIC_ROUTES_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether sub interfaces are allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_sub_interfaces *)
module Network_profile_network_features_allow_sub_interfaces : sig
  type t =
    | SUBINTERFACES_ALLOWED
    | SUBINTERFACES_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether subnetwork creation is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_subnetwork_creation *)
module Network_profile_network_features_allow_subnetwork_creation : sig
  type t =
    | SUBNETWORK_CREATION_ALLOWED
    | SUBNETWORK_CREATION_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether VPC firewall rules can be created under the network.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_vpc_firewall_rules *)
module Network_profile_network_features_allow_vpc_firewall_rules : sig
  type t =
    | VPC_FIREWALL_RULES_ALLOWED
    | VPC_FIREWALL_RULES_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether VPC peering is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_vpc_peering *)
module Network_profile_network_features_allow_vpc_peering : sig
  type t =
    | VPC_PEERING_ALLOWED
    | VPC_PEERING_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether VPN creation is allowed.

@canonical Gcloud_compute_v1.Network_profile_network_features_allow_vpn *)
module Network_profile_network_features_allow_vpn : sig
  type t =
    | VPN_ALLOWED
    | VPN_BLOCKED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [firewallPolicyTypes] member of {!Gcloud_compute_v1.Network_profile_network_features.t}.

@canonical Gcloud_compute_v1.Network_profile_network_features_firewall_policy_types_item *)
module Network_profile_network_features_firewall_policy_types_item : sig
  type t =
    | RDMA_ROCE_POLICY
    | ULL_POLICY
    | VPC_POLICY
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [interfaceTypes] member of {!Gcloud_compute_v1.Network_profile_network_features.t}.

@canonical Gcloud_compute_v1.Network_profile_network_features_interface_types_item *)
module Network_profile_network_features_interface_types_item : sig
  type t =
    | GVNIC  (** GVNIC *)
    | IDPF  (** IDPF *)
    | IRDMA  (** IRDMA *)
    | MRDMA  (** MRDMA *)
    | UNSPECIFIED_NIC_TYPE  (** No type specified. *)
    | VIRTIO_NET  (** VIRTIO *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies which type of multicast is supported.

@canonical Gcloud_compute_v1.Network_profile_network_features_multicast *)
module Network_profile_network_features_multicast : sig
  type t =
    | MULTICAST_SDN
    | MULTICAST_ULL
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [predefinedSubnetworkRanges] member of {!Gcloud_compute_v1.Network_profile_network_features.t}.

@canonical Gcloud_compute_v1.Network_profile_network_features_predefined_subnetwork_range *)
module Network_profile_network_features_predefined_subnetwork_range : sig
  type t = {
    ipv6_range : string option;
        (** The IPv6 range of the predefined subnetwork. *)
    name_prefix : string option;
        (** The naming prefix of the predefined subnetwork. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ipv6_range:string -> ?name_prefix:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [subnetPurposes] member of {!Gcloud_compute_v1.Network_profile_network_features.t}.

@canonical Gcloud_compute_v1.Network_profile_network_features_subnet_purposes_item *)
module Network_profile_network_features_subnet_purposes_item : sig
  type t =
    | SUBNET_PURPOSE_CUSTOM_HARDWARE
    | SUBNET_PURPOSE_PRIVATE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [subnetStackTypes] member of {!Gcloud_compute_v1.Network_profile_network_features.t}.

@canonical Gcloud_compute_v1.Network_profile_network_features_subnet_stack_types_item *)
module Network_profile_network_features_subnet_stack_types_item : sig
  type t =
    | SUBNET_STACK_TYPE_IPV4_IPV6
    | SUBNET_STACK_TYPE_IPV4_ONLY
    | SUBNET_STACK_TYPE_IPV6_ONLY
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [subnetworkPurposes] member of {!Gcloud_compute_v1.Network_profile_network_features.t}.

@canonical Gcloud_compute_v1.Network_profile_network_features_subnetwork_purposes_item *)
module Network_profile_network_features_subnetwork_purposes_item : sig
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

(** Type of the [subnetworkStackTypes] member of {!Gcloud_compute_v1.Network_profile_network_features.t}.

@canonical Gcloud_compute_v1.Network_profile_network_features_subnetwork_stack_types_item *)
module Network_profile_network_features_subnetwork_stack_types_item : sig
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

(** Specifies which type of unicast is supported.

@canonical Gcloud_compute_v1.Network_profile_network_features_unicast *)
module Network_profile_network_features_unicast : sig
  type t =
    | UNICAST_SDN
    | UNICAST_ULL
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [features] member of {!Gcloud_compute_v1.Network_profile.t}.

@canonical Gcloud_compute_v1.Network_profile_network_features *)
module Network_profile_network_features : sig
  type t = {
    address_purposes :
      Network_profile_network_features_address_purposes_item.t list option;
        (** Specifies what address purposes are supported. If empty, all address purposes are supported. *)
    allow_address_creation :
      Network_profile_network_features_allow_address_creation.t option;
        (** Specifies whether address creation is allowed. *)
    allow_alias_ip_ranges :
      Network_profile_network_features_allow_alias_ip_ranges.t option;
        (** Specifies whether alias IP ranges (and secondary address ranges) are allowed. *)
    allow_auto_mode_subnet :
      Network_profile_network_features_allow_auto_mode_subnet.t option;
        (** Specifies whether auto mode subnet creation is allowed. *)
    allow_class_d_firewalls :
      Network_profile_network_features_allow_class_d_firewalls.t option;
        (** Specifies whether firewalls for Class D address ranges are supported. *)
    allow_cloud_nat : Network_profile_network_features_allow_cloud_nat.t option;
        (** Specifies whether cloud NAT creation is allowed. *)
    allow_cloud_router :
      Network_profile_network_features_allow_cloud_router.t option;
        (** Specifies whether cloud router creation is allowed. *)
    allow_default_nic_attachment :
      Network_profile_network_features_allow_default_nic_attachment.t option;
        (** Specifies whether default NIC attachment is allowed. *)
    allow_external_ip_access :
      Network_profile_network_features_allow_external_ip_access.t option;
        (** Specifies whether VMs are allowed to have external IP access on network interfaces connected to this VPC. *)
    allow_firewall_policy :
      Network_profile_network_features_allow_firewall_policy.t option;
        (** Specifies whether firewall policy can be attached to the network. *)
    allow_interconnect :
      Network_profile_network_features_allow_interconnect.t option;
        (** Specifies whether Cloud Interconnect creation is allowed. *)
    allow_ip_forwarding :
      Network_profile_network_features_allow_ip_forwarding.t option;
        (** Specifies whether IP forwarding is allowed. *)
    allow_load_balancing :
      Network_profile_network_features_allow_load_balancing.t option;
        (** Specifies whether cloud load balancing is allowed. *)
    allow_multi_nic_in_same_network :
      Network_profile_network_features_allow_multi_nic_in_same_network.t option;
        (** Specifies whether multi-nic in the same network is allowed. *)
    allow_multi_nic_in_same_subnetwork :
      Network_profile_network_features_allow_multi_nic_in_same_subnetwork.t
      option;
        (** Specifies whether multi-nic in the same subnetwork is allowed. *)
    allow_multicast : Network_profile_network_features_allow_multicast.t option;
        (** Specifies whether multicast is allowed. *)
    allow_ncc : Network_profile_network_features_allow_ncc.t option;
        (** Specifies whether NCC is allowed. *)
    allow_network_migration :
      Network_profile_network_features_allow_network_migration.t option;
        (** Specifies whether VM network migration is allowed. *)
    allow_packet_mirroring :
      Network_profile_network_features_allow_packet_mirroring.t option;
        (** Specifies whether Packet Mirroring 1.0 is supported. *)
    allow_private_google_access :
      Network_profile_network_features_allow_private_google_access.t option;
        (** Specifies whether private Google access is allowed. *)
    allow_psc : Network_profile_network_features_allow_psc.t option;
        (** Specifies whether PSC creation is allowed. *)
    allow_same_network_unicast :
      Network_profile_network_features_allow_same_network_unicast.t option;
        (** Specifies whether unicast within the same network is allowed. *)
    allow_static_routes :
      Network_profile_network_features_allow_static_routes.t option;
        (** Specifies whether static route creation is allowed. *)
    allow_sub_interfaces :
      Network_profile_network_features_allow_sub_interfaces.t option;
        (** Specifies whether sub interfaces are allowed. *)
    allow_subnetwork_creation :
      Network_profile_network_features_allow_subnetwork_creation.t option;
        (** Specifies whether subnetwork creation is allowed. *)
    allow_vpc_firewall_rules :
      Network_profile_network_features_allow_vpc_firewall_rules.t option;
        (** Specifies whether VPC firewall rules can be created under the network. *)
    allow_vpc_peering :
      Network_profile_network_features_allow_vpc_peering.t option;
        (** Specifies whether VPC peering is allowed. *)
    allow_vpn : Network_profile_network_features_allow_vpn.t option;
        (** Specifies whether VPN creation is allowed. *)
    firewall_policy_types :
      Network_profile_network_features_firewall_policy_types_item.t list option;
    interface_types :
      Network_profile_network_features_interface_types_item.t list option;
        (** If set, limits the interface types that the network supports. If empty, all interface types are supported. *)
    multicast : Network_profile_network_features_multicast.t option;
        (** Specifies which type of multicast is supported. *)
    predefined_network_internal_ipv6_range : string option;
        (** Specifies a predefined internal IPv6 range for the network. *)
    predefined_subnetwork_ranges :
      Network_profile_network_features_predefined_subnetwork_range.t list option;
        (** Predefined subnetwork ranges for the network. *)
    subnet_purposes :
      Network_profile_network_features_subnet_purposes_item.t list option;
        (** Specifies which subnetwork purposes are supported. *)
    subnet_stack_types :
      Network_profile_network_features_subnet_stack_types_item.t list option;
        (** Specifies which subnetwork stack types are supported. *)
    subnetwork_purposes :
      Network_profile_network_features_subnetwork_purposes_item.t list option;
        (** Output only. Specifies which subnetwork purposes are supported. *)
    subnetwork_stack_types :
      Network_profile_network_features_subnetwork_stack_types_item.t list option;
        (** Output only. Specifies which subnetwork stack types are supported. *)
    unicast : Network_profile_network_features_unicast.t option;
        (** Specifies which type of unicast is supported. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?address_purposes:
      Network_profile_network_features_address_purposes_item.t list ->
    ?allow_address_creation:
      Network_profile_network_features_allow_address_creation.t ->
    ?allow_alias_ip_ranges:
      Network_profile_network_features_allow_alias_ip_ranges.t ->
    ?allow_auto_mode_subnet:
      Network_profile_network_features_allow_auto_mode_subnet.t ->
    ?allow_class_d_firewalls:
      Network_profile_network_features_allow_class_d_firewalls.t ->
    ?allow_cloud_nat:Network_profile_network_features_allow_cloud_nat.t ->
    ?allow_cloud_router:Network_profile_network_features_allow_cloud_router.t ->
    ?allow_default_nic_attachment:
      Network_profile_network_features_allow_default_nic_attachment.t ->
    ?allow_external_ip_access:
      Network_profile_network_features_allow_external_ip_access.t ->
    ?allow_firewall_policy:
      Network_profile_network_features_allow_firewall_policy.t ->
    ?allow_interconnect:Network_profile_network_features_allow_interconnect.t ->
    ?allow_ip_forwarding:Network_profile_network_features_allow_ip_forwarding.t ->
    ?allow_load_balancing:
      Network_profile_network_features_allow_load_balancing.t ->
    ?allow_multi_nic_in_same_network:
      Network_profile_network_features_allow_multi_nic_in_same_network.t ->
    ?allow_multi_nic_in_same_subnetwork:
      Network_profile_network_features_allow_multi_nic_in_same_subnetwork.t ->
    ?allow_multicast:Network_profile_network_features_allow_multicast.t ->
    ?allow_ncc:Network_profile_network_features_allow_ncc.t ->
    ?allow_network_migration:
      Network_profile_network_features_allow_network_migration.t ->
    ?allow_packet_mirroring:
      Network_profile_network_features_allow_packet_mirroring.t ->
    ?allow_private_google_access:
      Network_profile_network_features_allow_private_google_access.t ->
    ?allow_psc:Network_profile_network_features_allow_psc.t ->
    ?allow_same_network_unicast:
      Network_profile_network_features_allow_same_network_unicast.t ->
    ?allow_static_routes:Network_profile_network_features_allow_static_routes.t ->
    ?allow_sub_interfaces:
      Network_profile_network_features_allow_sub_interfaces.t ->
    ?allow_subnetwork_creation:
      Network_profile_network_features_allow_subnetwork_creation.t ->
    ?allow_vpc_firewall_rules:
      Network_profile_network_features_allow_vpc_firewall_rules.t ->
    ?allow_vpc_peering:Network_profile_network_features_allow_vpc_peering.t ->
    ?allow_vpn:Network_profile_network_features_allow_vpn.t ->
    ?firewall_policy_types:
      Network_profile_network_features_firewall_policy_types_item.t list ->
    ?interface_types:
      Network_profile_network_features_interface_types_item.t list ->
    ?multicast:Network_profile_network_features_multicast.t ->
    ?predefined_network_internal_ipv6_range:string ->
    ?predefined_subnetwork_ranges:
      Network_profile_network_features_predefined_subnetwork_range.t list ->
    ?subnet_purposes:
      Network_profile_network_features_subnet_purposes_item.t list ->
    ?subnet_stack_types:
      Network_profile_network_features_subnet_stack_types_item.t list ->
    ?subnetwork_purposes:
      Network_profile_network_features_subnetwork_purposes_item.t list ->
    ?subnetwork_stack_types:
      Network_profile_network_features_subnetwork_stack_types_item.t list ->
    ?unicast:Network_profile_network_features_unicast.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [scope] member of {!Gcloud_compute_v1.Network_profile_location.t}.

@canonical Gcloud_compute_v1.Network_profile_location_scope *)
module Network_profile_location_scope : sig
  type t =
    | REGION
    | ZONE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [location] member of {!Gcloud_compute_v1.Network_profile.t}.

@canonical Gcloud_compute_v1.Network_profile_location *)
module Network_profile_location : sig
  type t = {
    name : string option;
    scope : Network_profile_location_scope.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string -> ?scope:Network_profile_location_scope.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [networkType] member of {!Gcloud_compute_v1.Network_profile_profile_type.t}.

@canonical Gcloud_compute_v1.Network_profile_profile_type_network_type *)
module Network_profile_profile_type_network_type : sig
  type t =
    | RDMA  (** RDMA network. *)
    | ULL  (** ULL network. *)
    | VPC  (** VPC network. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [rdmaSubtype] member of {!Gcloud_compute_v1.Network_profile_profile_type.t}.

@canonical Gcloud_compute_v1.Network_profile_profile_type_rdma_subtype *)
module Network_profile_profile_type_rdma_subtype : sig
  type t =
    | FALCON  (** RDMA over Falcon. *)
    | ROCE  (** RDMA over Converged Ethernet (RoCE). *)
    | ROCE_METAL  (** RDMA over Converged Ethernet (RoCE) for Bare Metal. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [ullSubtype] member of {!Gcloud_compute_v1.Network_profile_profile_type.t}.

@canonical Gcloud_compute_v1.Network_profile_profile_type_ull_subtype *)
module Network_profile_profile_type_ull_subtype : sig
  type t =
    | OPERATOR  (** Exchange operator. *)
    | PARTICIPANT  (** Exchange participant. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [profileType] member of {!Gcloud_compute_v1.Network_profile.t}.

@canonical Gcloud_compute_v1.Network_profile_profile_type *)
module Network_profile_profile_type : sig
  type t = {
    network_type : Network_profile_profile_type_network_type.t option;
    rdma_subtype : Network_profile_profile_type_rdma_subtype.t option;
    ull_subtype : Network_profile_profile_type_ull_subtype.t option;
    vpc_subtype : string option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?network_type:Network_profile_profile_type_network_type.t ->
    ?rdma_subtype:Network_profile_profile_type_rdma_subtype.t ->
    ?ull_subtype:Network_profile_profile_type_ull_subtype.t ->
    ?vpc_subtype:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** NetworkProfile represents a Google managed network profile resource.

@canonical Gcloud_compute_v1.Network_profile *)
module Network_profile : sig
  type t = {
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** Output only. \[Output Only\] An optional description of this resource. *)
    features : Network_profile_network_features.t option;
        (** Output only. \[Output Only\] Features supported by the network. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#networkProfile for network profiles. Default: [compute#networkProfile]. *)
    location : Network_profile_location.t option;
        (** Output only. \[Output Only\] Location to which the network is restricted. *)
    name : string option;
        (** Output only. \[Output Only\] Name of the resource. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    profile_type : Network_profile_profile_type.t option;
        (** Output only. \[Output Only\] Type of the network profile. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource with the resource id. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?description:string ->
    ?features:Network_profile_network_features.t ->
    ?id:int64 ->
    ?kind:string ->
    ?location:Network_profile_location.t ->
    ?name:string ->
    ?profile_type:Network_profile_profile_type.t ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Network_profiles_list_response_warning_code *)
module Network_profiles_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Network_profiles_list_response_warning.t}.

@canonical Gcloud_compute_v1.Network_profiles_list_response_warning_data_item *)
module Network_profiles_list_response_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Network_profiles_list_response_warning *)
module Network_profiles_list_response_warning : sig
  type t = {
    code : Network_profiles_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Network_profiles_list_response_warning_data_item.t list option;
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
    ?code:Network_profiles_list_response_warning_code.t ->
    ?data:Network_profiles_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of network profiles.

@canonical Gcloud_compute_v1.Network_profiles_list_response *)
module Network_profiles_list_response : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Network_profile.t list option;
        (** A list of NetworkProfile resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#networkProfileList for network profiles. Default: [compute#networkProfileList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. end_interface: MixerListResponseWithEtagBuilder *)
    warning : Network_profiles_list_response_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Network_profile.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Network_profiles_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

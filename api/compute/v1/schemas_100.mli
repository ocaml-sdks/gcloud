(** Schemas (part 100): see {!Gcloud_compute_v1}. *)

(**/**)

module Interconnect_attachment_configuration_constraints =
  Schemas_101.Interconnect_attachment_configuration_constraints

(**/**)

(** Provisioned bandwidth capacity for the interconnect attachment. For attachments of type DEDICATED, the user can set the bandwidth. For attachments of type PARTNER, the Google Partner that is operating the interconnect must set the bandwidth. Output only for PARTNER type, mutable for PARTNER_PROVIDER and DEDICATED, and can take one of the following values:

{ul
{- BPS_50M: 50 Mbit/s}
{- BPS_100M: 100 Mbit/s}
{- BPS_200M: 200 Mbit/s}
{- BPS_300M: 300 Mbit/s}
{- BPS_400M: 400 Mbit/s}
{- BPS_500M: 500 Mbit/s}
{- BPS_1G: 1 Gbit/s}
{- BPS_2G: 2 Gbit/s}
{- BPS_5G: 5 Gbit/s}
{- BPS_10G: 10 Gbit/s}
{- BPS_20G: 20 Gbit/s}
{- BPS_50G: 50 Gbit/s}
{- BPS_100G: 100 Gbit/s}
{- BPS_400G: 400 Gbit/s}}

@canonical Gcloud_compute_v1.Interconnect_attachment_bandwidth *)
module Interconnect_attachment_bandwidth : sig
  type t =
    | BPS_100G  (** 100 Gbit/s *)
    | BPS_100M  (** 100 Mbit/s *)
    | BPS_10G  (** 10 Gbit/s *)
    | BPS_1G  (** 1 Gbit/s *)
    | BPS_200M  (** 200 Mbit/s *)
    | BPS_20G  (** 20 Gbit/s *)
    | BPS_2G  (** 2 Gbit/s *)
    | BPS_300M  (** 300 Mbit/s *)
    | BPS_400G  (** 400 Gbit/s *)
    | BPS_400M  (** 400 Mbit/s *)
    | BPS_500M  (** 500 Mbit/s *)
    | BPS_50G  (** 50 Gbit/s *)
    | BPS_50M  (** 50 Mbit/s *)
    | BPS_5G  (** 5 Gbit/s *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Input only. Desired availability domain for the attachment. Only available for type PARTNER, at creation time, and can take one of the following values:

{ul
{- AVAILABILITY_DOMAIN_ANY}
{- AVAILABILITY_DOMAIN_1}
{- AVAILABILITY_DOMAIN_2}}

For improved reliability, customers should configure a pair of attachments, one per availability domain. The selected availability domain will be provided to the Partner via the pairing key, so that the provisioned circuit will lie in the specified domain. If not specified, the value will default to AVAILABILITY_DOMAIN_ANY.

@canonical Gcloud_compute_v1.Interconnect_attachment_edge_availability_domain *)
module Interconnect_attachment_edge_availability_domain : sig
  type t =
    | AVAILABILITY_DOMAIN_1
    | AVAILABILITY_DOMAIN_2
    | AVAILABILITY_DOMAIN_ANY
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Indicates the user-supplied encryption option of this VLAN attachment (interconnectAttachment). Can only be specified at attachment creation for PARTNER or DEDICATED attachments. Possible values are:

{ul
{- NONE - This is the default value, which means that the VLAN attachment carries unencrypted traffic. VMs are able to send traffic to, or receive traffic from, such a VLAN attachment.}
{- IPSEC - The VLAN attachment carries only encrypted traffic that is encrypted by an IPsec device, such as an HA VPN gateway or third-party IPsec VPN. VMs cannot directly send traffic to, or receive traffic from, such a VLAN attachment. To use {e HA VPN over Cloud Interconnect}, the VLAN attachment must be created with this option.}}

@canonical Gcloud_compute_v1.Interconnect_attachment_encryption *)
module Interconnect_attachment_encryption : sig
  type t =
    | IPSEC
        (** The interconnect attachment will carry only encrypted traffic that is encrypted by an IPsec device such as HA VPN gateway; VMs cannot directly send traffic to or receive traffic from such an interconnect attachment.  To use HA VPN over Cloud Interconnect, the interconnect attachment must be created with this option. *)
    | NONE
        (** This is the default value, which means the Interconnect Attachment will carry unencrypted traffic. VMs will be able to send traffic to or receive traffic from such interconnect attachment. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The inner VLAN-to-Appliance mapping.

@canonical Gcloud_compute_v1.Interconnect_attachment_l2_forwarding_appliance_mapping_inner_vlan_to_appliance_mapping *)
module
  Interconnect_attachment_l2_forwarding_appliance_mapping_inner_vlan_to_appliance_mapping : sig
  type t = {
    inner_appliance_ip_address : string option;
        (** Required in this object. A single IPv4 or IPv6 address used as the destination IP address for ingress packets that match on both VLAN tags. *)
    inner_vlan_tags : string list option;
        [@ocaml.doc
          "Required in this object. Used to match the inner VLAN tag on the \
           packet. Each entry can be a single number or a range of numbers in \
           the range of 1 to 4094, e.g., \\[\"1\", \"4001-4094\"\\] is valid. \
           Non-empty and Non-overlapping VLAN tag ranges are enforced, and \
           violating operations will be rejected.\n\n\
           The inner VLAN tags must have an ethertype value of 0x8100."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?inner_appliance_ip_address:string ->
    ?inner_vlan_tags:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Two-level VLAN-to-Appliance mapping rule.

@canonical Gcloud_compute_v1.Interconnect_attachment_l2_forwarding_appliance_mapping *)
module Interconnect_attachment_l2_forwarding_appliance_mapping : sig
  type t = {
    appliance_ip_address : string option;
        (** Optional. A single IPv4 or IPv6 address used as the destination IP address for ingress packets that match on a VLAN tag, but do not match a more specific inner VLAN tag.

Unset field (null-value) indicates both VLAN tags are required to be mapped. Otherwise, defaultApplianceIpAddress is used. *)
    inner_vlan_to_appliance_mappings :
      Interconnect_attachment_l2_forwarding_appliance_mapping_inner_vlan_to_appliance_mapping
      .t
      list
      option;
        (** Optional. Used to match against the inner VLAN when the packet contains two VLAN tags.

A list of mapping rules from inner VLAN tags to IP addresses. If the inner VLAN is not explicitly mapped to an IP address range, the applianceIpAddress is used. *)
    name : string option;
        (** Optional. The name of this appliance mapping rule. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?appliance_ip_address:string ->
    ?inner_vlan_to_appliance_mappings:
      Interconnect_attachment_l2_forwarding_appliance_mapping_inner_vlan_to_appliance_mapping
      .t
      list ->
    ?name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** GeneveHeader related configurations.

@canonical Gcloud_compute_v1.Interconnect_attachment_l2_forwarding_geneve_header *)
module Interconnect_attachment_l2_forwarding_geneve_header : sig
  type t = {
    vni : int option;
        (** Optional. VNI is a 24-bit unique virtual network identifier, from 0 to 16,777,215. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?vni:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** L2 Interconnect Attachment related configuration.

@canonical Gcloud_compute_v1.Interconnect_attachment_l2_forwarding *)
module Interconnect_attachment_l2_forwarding : sig
  type t = {
    appliance_mappings :
      Interconnect_attachment_l2_forwarding_appliance_mapping.t
      Gcloud_runtime.String_map.t
      option;
        [@ocaml.doc
          "Optional. A map of VLAN tags to appliances and optional inner \
           mapping rules. If VLANs are not explicitly mapped to any appliance, \
           the defaultApplianceIpAddress is used.\n\n\
           Each VLAN tag can be a single number or a range of numbers in the \
           range of 1 to 4094, e.g., \"1\" or \"4001-4094\". Non-empty and \
           non-overlapping VLAN tag ranges are enforced, and violating \
           operations will be rejected.\n\n\
           The VLAN tags in the Ethernet header must use an ethertype value of \
           0x88A8 or 0x8100."]
    default_appliance_ip_address : string option;
        (** Optional. A single IPv4 or IPv6 address used as the default destination IP when there is no VLAN mapping result found.

Unset field (null-value) indicates the unmatched packet should be dropped. *)
    geneve_header :
      Interconnect_attachment_l2_forwarding_geneve_header.t option;
        (** Optional. It represents the structure of a Geneve (Generic Network Virtualization Encapsulation) header, as defined in RFC8926. It encapsulates packets from various protocols (e.g., Ethernet, IPv4, IPv6) for use in network virtualization environments. *)
    network : string option;
        (** Required. Resource URL of the network to which this attachment belongs. *)
    tunnel_endpoint_ip_address : string option;
        (** Required. A single IPv4 or IPv6 address. This address will be used as the source IP address for packets sent to the appliances, and must be used as the destination IP address for packets that should be sent out through this attachment. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?appliance_mappings:
      Interconnect_attachment_l2_forwarding_appliance_mapping.t
      Gcloud_runtime.String_map.t ->
    ?default_appliance_ip_address:string ->
    ?geneve_header:Interconnect_attachment_l2_forwarding_geneve_header.t ->
    ?network:string ->
    ?tunnel_endpoint_ip_address:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The current status of whether or not this interconnect attachment is functional, which can take one of the following values:

{ul
{- OS_ACTIVE: The attachment has been turned up and is ready to use.}
{- OS_UNPROVISIONED: The attachment is not ready to use yet, because turnup is not complete.}}

@canonical Gcloud_compute_v1.Interconnect_attachment_operational_status *)
module Interconnect_attachment_operational_status : sig
  type t =
    | OS_ACTIVE
        (** Indicates that attachment has been turned up and is ready to use. *)
    | OS_UNPROVISIONED
        (** Indicates that attachment is not ready to use yet, because turnup is not complete. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Additional interconnect attachment parameters.

@canonical Gcloud_compute_v1.Interconnect_attachment_params *)
module Interconnect_attachment_params : sig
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

(** Informational metadata about Partner attachments from Partners to display to customers.  These fields are propagated from PARTNER_PROVIDER attachments to their corresponding PARTNER attachments.

@canonical Gcloud_compute_v1.Interconnect_attachment_partner_metadata *)
module Interconnect_attachment_partner_metadata : sig
  type t = {
    interconnect_name : string option;
        [@ocaml.doc
          "Plain text name of the Interconnect this attachment is connected \
           to, as displayed in the Partner's portal. For instance \"Chicago \
           1\". This value may be validated to match approved Partner values."]
    partner_name : string option;
        (** Plain text name of the Partner providing this attachment. This value may be validated to match approved Partner values. *)
    portal_url : string option;
        (** URL of the Partner's portal for this Attachment. Partners may customise this to be a deep link to the specific resource on the Partner portal. This value may be validated to match approved Partner values. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?interconnect_name:string ->
    ?partner_name:string ->
    ?portal_url:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Information for an interconnect attachment when this belongs to an interconnect of type DEDICATED.

@canonical Gcloud_compute_v1.Interconnect_attachment_private_info *)
module Interconnect_attachment_private_info : sig
  type t = {
    tag8021q : int option;
        (** \[Output Only\] 802.1q encapsulation tag to be used for traffic between Google and the customer, going to and from this network and region. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?tag8021q:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The stack type for this interconnect attachment to identify whether the IPv6 feature is enabled or not. If not specified, IPV4_ONLY will be used.

This field can be both set at interconnect attachments creation and update interconnect attachment operations.

@canonical Gcloud_compute_v1.Interconnect_attachment_stack_type *)
module Interconnect_attachment_stack_type : sig
  type t =
    | IPV4_IPV6
        (** The interconnect attachment can have both IPv4 and IPv6 addresses. *)
    | IPV4_ONLY
        (** The interconnect attachment will only be assigned IPv4 addresses. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The current state of this attachment's functionality. Enum values ACTIVE and UNPROVISIONED are shared by DEDICATED/PRIVATE, PARTNER, and PARTNER_PROVIDER interconnect attachments, while enum values PENDING_PARTNER, PARTNER_REQUEST_RECEIVED, and PENDING_CUSTOMER are used for only PARTNER and PARTNER_PROVIDER interconnect attachments. This state can take one of the following values:

{ul
{- ACTIVE: The attachment has been turned up and is ready to use.}
{- UNPROVISIONED: The attachment is not ready to use yet, because turnup is not complete.}
{- PENDING_PARTNER: A newly-created PARTNER attachment that has not yet been configured on the Partner side.}
{- PARTNER_REQUEST_RECEIVED: A PARTNER attachment is in the process of provisioning after a PARTNER_PROVIDER attachment was created that references it.}
{- PENDING_CUSTOMER: A PARTNER or PARTNER_PROVIDER attachment that is waiting for a customer to activate it.}
{- DEFUNCT: The attachment was deleted externally and is no longer functional. This could be because the associated Interconnect was removed, or because the other side of a Partner attachment was deleted.}}

@canonical Gcloud_compute_v1.Interconnect_attachment_state *)
module Interconnect_attachment_state : sig
  type t =
    | ACTIVE
        (** Indicates that attachment has been turned up and is ready to use. *)
    | DEFUNCT
        (** The attachment was deleted externally and is no longer functional. This could be because the associated Interconnect was wiped out, or because the other side of a Partner attachment was deleted. *)
    | PARTNER_REQUEST_RECEIVED
        (** A PARTNER attachment is in the process of provisioning after a PARTNER_PROVIDER attachment was created that references it. *)
    | PENDING_CUSTOMER
        (** PARTNER or PARTNER_PROVIDER attachment that is waiting for the customer to activate. *)
    | PENDING_PARTNER
        (** A newly created PARTNER attachment that has not yet been configured on the Partner side. *)
    | STATE_UNSPECIFIED
    | UNPROVISIONED
        (** Indicates that attachment is not ready to use yet, because turnup is not complete. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The type of interconnect attachment this is, which can take one of the following values:

{ul
{- DEDICATED: an attachment to a Dedicated Interconnect.}
{- PARTNER: an attachment to a Partner Interconnect, created by the customer.}
{- PARTNER_PROVIDER: an attachment to a Partner Interconnect, created by the partner.}
{- L2_DEDICATED: a L2 attachment to a Dedicated Interconnect.}}

@canonical Gcloud_compute_v1.Interconnect_attachment_type *)
module Interconnect_attachment_type : sig
  type t =
    | DEDICATED  (** Attachment to a dedicated interconnect. *)
    | L2_DEDICATED
        (** Attachment to a dedicated interconnect, forwarding L2 packets. *)
    | PARTNER
        (** Attachment to a partner interconnect, created by the customer. *)
    | PARTNER_PROVIDER
        (** Attachment to a partner interconnect, created by the partner. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents an Interconnect Attachment (VLAN) resource.

You can use Interconnect attachments (VLANS) to connect your Virtual Private Cloud networks to your on-premises networks through an Interconnect. For more information, read Creating VLAN Attachments.

@canonical Gcloud_compute_v1.Interconnect_attachment *)
module Interconnect_attachment : sig
  type t = {
    admin_enabled : bool option;
        (** Determines whether this Attachment will carry packets. Not present for PARTNER_PROVIDER. *)
    attachment_group : string option;
        (** Output only. \[Output Only\] URL of the AttachmentGroup that includes this Attachment. *)
    bandwidth : Interconnect_attachment_bandwidth.t option;
        (** Provisioned bandwidth capacity for the interconnect attachment. For attachments of type DEDICATED, the user can set the bandwidth. For attachments of type PARTNER, the Google Partner that is operating the interconnect must set the bandwidth. Output only for PARTNER type, mutable for PARTNER_PROVIDER and DEDICATED, and can take one of the following values:

{ul
{- BPS_50M: 50 Mbit/s}
{- BPS_100M: 100 Mbit/s}
{- BPS_200M: 200 Mbit/s}
{- BPS_300M: 300 Mbit/s}
{- BPS_400M: 400 Mbit/s}
{- BPS_500M: 500 Mbit/s}
{- BPS_1G: 1 Gbit/s}
{- BPS_2G: 2 Gbit/s}
{- BPS_5G: 5 Gbit/s}
{- BPS_10G: 10 Gbit/s}
{- BPS_20G: 20 Gbit/s}
{- BPS_50G: 50 Gbit/s}
{- BPS_100G: 100 Gbit/s}
{- BPS_400G: 400 Gbit/s}} *)
    candidate_cloud_router_ip_address : string option;
        (** Single IPv4 address + prefix length to be configured on the cloud router interface for this interconnect attachment.

{ul
{- Both candidate_cloud_router_ip_address and candidate_customer_router_ip_address fields must be set or both must be unset.}
{- Prefix length of both candidate_cloud_router_ip_address and candidate_customer_router_ip_address must be the same.}
{- Max prefix length is 31.}} *)
    candidate_cloud_router_ipv6_address : string option;
        (** Single IPv6 address + prefix length to be configured on the cloud router interface for this interconnect attachment.

{ul
{- Both candidate_cloud_router_ipv6_address and candidate_customer_router_ipv6_address fields must be set or both must be unset.}
{- Prefix length of both candidate_cloud_router_ipv6_address and candidate_customer_router_ipv6_address must be the same.}
{- Max prefix length is 126.}} *)
    candidate_customer_router_ip_address : string option;
        (** Single IPv4 address + prefix length to be configured on the customer router interface for this interconnect attachment. *)
    candidate_customer_router_ipv6_address : string option;
        (** Single IPv6 address + prefix length to be configured on the customer router interface for this interconnect attachment. *)
    candidate_ipv6_subnets : string list option;
        (** This field is not available. *)
    candidate_subnets : string list option;
        (** Input only. Up to 16 candidate prefixes that can be used to restrict the allocation of cloudRouterIpAddress and customerRouterIpAddress for this attachment. All prefixes must be within link-local address space (169.254.0.0/16) and must be /29 or shorter (/28, /27, etc). Google will attempt to select an unused /29 from the supplied candidate prefix(es). The request will fail if all possible /29s are in use on Google's edge. If not supplied, Google will randomly select an unused /29 from all of link-local space. *)
    cloud_router_ip_address : string option;
        (** Output only. \[Output Only\] IPv4 address + prefix length to be configured on Cloud Router Interface for this interconnect attachment. *)
    cloud_router_ipv6_address : string option;
        (** Output only. \[Output Only\] IPv6 address + prefix length to be configured on Cloud Router Interface for this interconnect attachment. *)
    cloud_router_ipv6_interface_id : string option;
        (** This field is not available. *)
    configuration_constraints :
      Interconnect_attachment_configuration_constraints.t option;
        (** Output only. \[Output Only\] Constraints for this attachment, if any. The attachment does not work if these constraints are not met. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    customer_router_ip_address : string option;
        (** Output only. \[Output Only\] IPv4 address + prefix length to be configured on the customer router subinterface for this interconnect attachment. *)
    customer_router_ipv6_address : string option;
        (** Output only. \[Output Only\] IPv6 address + prefix length to be configured on the customer router subinterface for this interconnect attachment. *)
    customer_router_ipv6_interface_id : string option;
        (** This field is not available. *)
    dataplane_version : int option;
        (** Output only. \[Output Only\] Dataplane version for this InterconnectAttachment. This field is only present for Dataplane version 2 and higher. Absence of this field in the API output indicates that the Dataplane is version 1. *)
    description : string option;
        (** An optional description of this resource. *)
    edge_availability_domain :
      Interconnect_attachment_edge_availability_domain.t option;
        (** Input only. Desired availability domain for the attachment. Only available for type PARTNER, at creation time, and can take one of the following values:

{ul
{- AVAILABILITY_DOMAIN_ANY}
{- AVAILABILITY_DOMAIN_1}
{- AVAILABILITY_DOMAIN_2}}

For improved reliability, customers should configure a pair of attachments, one per availability domain. The selected availability domain will be provided to the Partner via the pairing key, so that the provisioned circuit will lie in the specified domain. If not specified, the value will default to AVAILABILITY_DOMAIN_ANY. *)
    encryption : Interconnect_attachment_encryption.t option;
        (** Indicates the user-supplied encryption option of this VLAN attachment (interconnectAttachment). Can only be specified at attachment creation for PARTNER or DEDICATED attachments. Possible values are:

{ul
{- NONE - This is the default value, which means that the VLAN attachment carries unencrypted traffic. VMs are able to send traffic to, or receive traffic from, such a VLAN attachment.}
{- IPSEC - The VLAN attachment carries only encrypted traffic that is encrypted by an IPsec device, such as an HA VPN gateway or third-party IPsec VPN. VMs cannot directly send traffic to, or receive traffic from, such a VLAN attachment. To use {e HA VPN over Cloud Interconnect}, the VLAN attachment must be created with this option.}} *)
    google_reference_id : string option;
        (** Output only. \[Output Only\] Google reference ID, to be used when raising support tickets with Google or otherwise to debug backend connectivity issues. \[Deprecated\] This field is not used.

{b Deprecated.} *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    interconnect : string option;
        (** URL of the underlying Interconnect object that this attachment's traffic will traverse through. *)
    ipsec_internal_addresses : string list option;
        (** A list of URLs of addresses that have been reserved for the VLAN attachment. Used only for the VLAN attachment that has the encryption option as IPSEC. The addresses must be regional internal IP address ranges. When creating an HA VPN gateway over the VLAN attachment, if the attachment is configured to use a regional internal IP address, then the VPN gateway's IP address is allocated from the IP address range specified here. For example, if the HA VPN gateway's interface 0 is paired to this VLAN attachment, then a regional internal IP address for the VPN gateway interface 0 will be allocated from the IP address specified for this VLAN attachment. If this field is not specified when creating the VLAN attachment, then later on when creating an HA VPN gateway on this VLAN attachment, the HA VPN gateway's IP address is allocated from the regional external IP address pool. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#interconnectAttachment for interconnect attachments. Default: [compute#interconnectAttachment]. *)
    l2_forwarding : Interconnect_attachment_l2_forwarding.t option;
        (** L2 Interconnect Attachment related config. This field is required if the type is L2_DEDICATED.

The configuration specifies how VLAN tags (like dot1q, qinq, or dot1ad) within L2 packets are mapped to the destination appliances IP addresses. The packet is then encapsulated with the appliance IP address and sent to the edge appliance. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this InterconnectAttachment, which is essentially a hash of the labels set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve an InterconnectAttachment. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels for this resource. These can only be added or modified by thesetLabels method. Each label key/value pair must comply withRFC1035. Label values may be empty. *)
    mtu : int option;
        (** Maximum Transmission Unit (MTU), in bytes, of packets passing through this interconnect attachment. Valid values are 1440, 1460, 1500, and 8896. If not specified, the value will default to 1440. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    operational_status : Interconnect_attachment_operational_status.t option;
        (** Output only. \[Output Only\] The current status of whether or not this interconnect attachment is functional, which can take one of the following values:

{ul
{- OS_ACTIVE: The attachment has been turned up and is ready to use.}
{- OS_UNPROVISIONED: The attachment is not ready to use yet, because turnup is not complete.}} *)
    pairing_key : string option;
        [@ocaml.doc
          "\\[Output only for type PARTNER. Input only for PARTNER_PROVIDER. \
           Not present for DEDICATED\\]. The opaque identifier of a PARTNER \
           attachment used to initiate provisioning with a selected partner. \
           Of the form \"XXXXX/region/domain\""]
    params : Interconnect_attachment_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    partner_asn : int64 option;
        (** Optional BGP ASN for the router supplied by a Layer 3 Partner if they configured BGP on behalf of the customer. Output only for PARTNER type, input only for PARTNER_PROVIDER, not available for DEDICATED. *)
    partner_metadata : Interconnect_attachment_partner_metadata.t option;
        (** Informational metadata about Partner attachments from Partners to display to customers. Output only for PARTNER type, mutable for PARTNER_PROVIDER, not available for DEDICATED. *)
    private_interconnect_info : Interconnect_attachment_private_info.t option;
        (** Output only. \[Output Only\] Information specific to an InterconnectAttachment. This property is populated if the interconnect that this is attached to is of type DEDICATED. *)
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the regional interconnect attachment resides. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    remote_service : string option;
        [@ocaml.doc
          "Output only. \\[Output Only\\] If the attachment is on a \
           Cross-Cloud Interconnect connection, this field contains the \
           interconnect's remote location service provider. Example values: \
           \"Amazon Web Services\" \"Microsoft Azure\".\n\n\
           The field is set only for attachments on Cross-Cloud Interconnect \
           connections. Its value is copied from the \
           InterconnectRemoteLocation remoteService field."]
    router : string option;
        (** URL of the Cloud Router to be used for dynamic routing. This router must be in the same region as this InterconnectAttachment. The InterconnectAttachment will automatically connect the Interconnect to the network & region within which the Cloud Router is configured. *)
    satisfies_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    stack_type : Interconnect_attachment_stack_type.t option;
        (** The stack type for this interconnect attachment to identify whether the IPv6 feature is enabled or not. If not specified, IPV4_ONLY will be used.

This field can be both set at interconnect attachments creation and update interconnect attachment operations. *)
    state : Interconnect_attachment_state.t option;
        (** Output only. \[Output Only\] The current state of this attachment's functionality. Enum values ACTIVE and UNPROVISIONED are shared by DEDICATED/PRIVATE, PARTNER, and PARTNER_PROVIDER interconnect attachments, while enum values PENDING_PARTNER, PARTNER_REQUEST_RECEIVED, and PENDING_CUSTOMER are used for only PARTNER and PARTNER_PROVIDER interconnect attachments. This state can take one of the following values:

{ul
{- ACTIVE: The attachment has been turned up and is ready to use.}
{- UNPROVISIONED: The attachment is not ready to use yet, because turnup is not complete.}
{- PENDING_PARTNER: A newly-created PARTNER attachment that has not yet been configured on the Partner side.}
{- PARTNER_REQUEST_RECEIVED: A PARTNER attachment is in the process of provisioning after a PARTNER_PROVIDER attachment was created that references it.}
{- PENDING_CUSTOMER: A PARTNER or PARTNER_PROVIDER attachment that is waiting for a customer to activate it.}
{- DEFUNCT: The attachment was deleted externally and is no longer functional. This could be because the associated Interconnect was removed, or because the other side of a Partner attachment was deleted.}} *)
    subnet_length : int option;
        (** Input only. Length of the IPv4 subnet mask. Allowed values:

{[
- 29 (default)
- 30
]}

The default value is 29, except for Cross-Cloud Interconnect connections that use an InterconnectRemoteLocation with a constraints.subnetLengthRange.min equal to 30. For example, connections that use an Azure remote location fall into this category. In these cases, the default value is 30, and requesting 29 returns an error.

Where both 29 and 30 are allowed, 29 is preferred, because it gives Google Cloud Support more debugging visibility. *)
    type_ : Interconnect_attachment_type.t option;
        (** The type of interconnect attachment this is, which can take one of the following values:

{ul
{- DEDICATED: an attachment to a Dedicated Interconnect.}
{- PARTNER: an attachment to a Partner Interconnect, created by the customer.}
{- PARTNER_PROVIDER: an attachment to a Partner Interconnect, created by the partner.}
{- L2_DEDICATED: a L2 attachment to a Dedicated Interconnect.}} *)
    vlan_tag8021q : int option;
        (** The IEEE 802.1Q VLAN tag for this attachment, in the range 2-4093. Only specified at creation time. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?admin_enabled:bool ->
    ?attachment_group:string ->
    ?bandwidth:Interconnect_attachment_bandwidth.t ->
    ?candidate_cloud_router_ip_address:string ->
    ?candidate_cloud_router_ipv6_address:string ->
    ?candidate_customer_router_ip_address:string ->
    ?candidate_customer_router_ipv6_address:string ->
    ?candidate_ipv6_subnets:string list ->
    ?candidate_subnets:string list ->
    ?cloud_router_ip_address:string ->
    ?cloud_router_ipv6_address:string ->
    ?cloud_router_ipv6_interface_id:string ->
    ?configuration_constraints:
      Interconnect_attachment_configuration_constraints.t ->
    ?creation_timestamp:string ->
    ?customer_router_ip_address:string ->
    ?customer_router_ipv6_address:string ->
    ?customer_router_ipv6_interface_id:string ->
    ?dataplane_version:int ->
    ?description:string ->
    ?edge_availability_domain:Interconnect_attachment_edge_availability_domain.t ->
    ?encryption:Interconnect_attachment_encryption.t ->
    ?google_reference_id:string ->
    ?id:int64 ->
    ?interconnect:string ->
    ?ipsec_internal_addresses:string list ->
    ?kind:string ->
    ?l2_forwarding:Interconnect_attachment_l2_forwarding.t ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?mtu:int ->
    ?name:string ->
    ?operational_status:Interconnect_attachment_operational_status.t ->
    ?pairing_key:string ->
    ?params:Interconnect_attachment_params.t ->
    ?partner_asn:int64 ->
    ?partner_metadata:Interconnect_attachment_partner_metadata.t ->
    ?private_interconnect_info:Interconnect_attachment_private_info.t ->
    ?region:string ->
    ?remote_service:string ->
    ?router:string ->
    ?satisfies_pzs:bool ->
    ?self_link:string ->
    ?stack_type:Interconnect_attachment_stack_type.t ->
    ?state:Interconnect_attachment_state.t ->
    ?subnet_length:int ->
    ?type_:Interconnect_attachment_type.t ->
    ?vlan_tag8021q:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Interconnect_attachments_scoped_list_warning_code *)
module Interconnect_attachments_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Interconnect_attachments_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Interconnect_attachments_scoped_list_warning_data_item *)
module Interconnect_attachments_scoped_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Interconnect_attachments_scoped_list_warning *)
module Interconnect_attachments_scoped_list_warning : sig
  type t = {
    code : Interconnect_attachments_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Interconnect_attachments_scoped_list_warning_data_item.t list option;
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
    ?code:Interconnect_attachments_scoped_list_warning_code.t ->
    ?data:Interconnect_attachments_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Interconnect_attachment_aggregated_list.t}.

@canonical Gcloud_compute_v1.Interconnect_attachments_scoped_list *)
module Interconnect_attachments_scoped_list : sig
  type t = {
    interconnect_attachments : Interconnect_attachment.t list option;
        (** A list of interconnect attachments contained in this scope. *)
    warning : Interconnect_attachments_scoped_list_warning.t option;
        (** Informational warning which replaces the list of addresses when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?interconnect_attachments:Interconnect_attachment.t list ->
    ?warning:Interconnect_attachments_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Interconnect_attachment_aggregated_list_warning_code *)
module Interconnect_attachment_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Interconnect_attachment_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Interconnect_attachment_aggregated_list_warning_data_item *)
module Interconnect_attachment_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Interconnect_attachment_aggregated_list_warning *)
module Interconnect_attachment_aggregated_list_warning : sig
  type t = {
    code : Interconnect_attachment_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data :
      Interconnect_attachment_aggregated_list_warning_data_item.t list option;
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
    ?code:Interconnect_attachment_aggregated_list_warning_code.t ->
    ?data:Interconnect_attachment_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Interconnect_attachment_aggregated_list *)
module Interconnect_attachment_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items :
      Interconnect_attachments_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of InterconnectAttachmentsScopedList resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#interconnectAttachmentAggregatedList for aggregated lists of interconnect attachments. Default: [compute#interconnectAttachmentAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Interconnect_attachment_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Interconnect_attachments_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Interconnect_attachment_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Interconnect_attachment_list_warning_code *)
module Interconnect_attachment_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Interconnect_attachment_list_warning.t}.

@canonical Gcloud_compute_v1.Interconnect_attachment_list_warning_data_item *)
module Interconnect_attachment_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Interconnect_attachment_list_warning *)
module Interconnect_attachment_list_warning : sig
  type t = {
    code : Interconnect_attachment_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Interconnect_attachment_list_warning_data_item.t list option;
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
    ?code:Interconnect_attachment_list_warning_code.t ->
    ?data:Interconnect_attachment_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response to the list request, and contains a list of interconnect attachments.

@canonical Gcloud_compute_v1.Interconnect_attachment_list *)
module Interconnect_attachment_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Interconnect_attachment.t list option;
        (** A list of InterconnectAttachment resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#interconnectAttachmentList for lists of interconnect attachments. Default: [compute#interconnectAttachmentList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Interconnect_attachment_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Interconnect_attachment.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Interconnect_attachment_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

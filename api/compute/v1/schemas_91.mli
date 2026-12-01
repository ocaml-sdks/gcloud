(** Schemas (part 91): see {!Gcloud_compute_v1}. *)

(**/**)

module Accelerator_config = Schemas_61.Accelerator_config
module Attached_disk = Schemas_83.Attached_disk
module Duration = Schemas_123.Duration
module Metadata = Schemas_90.Metadata

(**/**)

(** This signifies the networking tier used for configuring this access configuration and can only take the following values: PREMIUM,STANDARD.

If an AccessConfig is specified without a valid external IP address, an ephemeral IP will be created with this networkTier.

If an AccessConfig with a valid external IP address is specified, it must match that of the networkTier associated with the Address resource owning that IP.

@canonical Gcloud_compute_v1.Access_config_network_tier *)
module Access_config_network_tier : sig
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

(** The type of configuration. In accessConfigs (IPv4), the default and only option is ONE_TO_ONE_NAT. Inipv6AccessConfigs, the default and only option isDIRECT_IPV6.

@canonical Gcloud_compute_v1.Access_config_type *)
module Access_config_type : sig
  type t =
    | DIRECT_IPV6
    | ONE_TO_ONE_NAT
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** An access configuration attached to an instance's network interface. Only one access config per instance is supported.

@canonical Gcloud_compute_v1.Access_config *)
module Access_config : sig
  type t = {
    external_ipv6 : string option;
        (** Applies to ipv6AccessConfigs only. The first IPv6 address of the external IPv6 range associated with this instance, prefix length is stored inexternalIpv6PrefixLength in ipv6AccessConfig. To use a static external IP address, it must be unused and in the same region as the instance's zone. If not specified, Google Cloud will automatically assign an external IPv6 address from the instance's subnetwork. *)
    external_ipv6_prefix_length : int option;
        (** Applies to ipv6AccessConfigs only. The prefix length of the external IPv6 range. *)
    ip_collection : string option;
        (** Reference to the source of external IPv4 addresses, like a PublicDelegatedPrefix (PDP) for BYOIP. The PDP must support enhanced IPv4 allocations.

Use one of the following formats to specify a PDP when allocating an external IPv4 address using BYOIP.

{ul
{- Full resource URL, as inhttps://www.googleapis.com/compute/v1/projects/projectId/regions/region/publicDelegatedPrefixes/pdp-name}
{- Partial URL, as in

{[
 - projects/projectId/regions/region/publicDelegatedPrefixes/pdp-name
 - regions/region/publicDelegatedPrefixes/pdp-name
]}}} *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#accessConfig for access configs. Default: [compute#accessConfig]. *)
    name : string option;
        (** The name of this access configuration. In accessConfigs (IPv4), the default and recommended name is External NAT, but you can use any arbitrary string, such as My external IP orNetwork Access. In ipv6AccessConfigs, the recommend name is External IPv6. *)
    nat_ip : string option;
        (** Applies to accessConfigs (IPv4) only. Anexternal IP address associated with this instance. Specify an unused static external IP address available to the project or leave this field undefined to use an IP from a shared ephemeral IP address pool. If you specify a static external IP address, it must live in the same region as the zone of the instance. *)
    network_tier : Access_config_network_tier.t option;
        (** This signifies the networking tier used for configuring this access configuration and can only take the following values: PREMIUM,STANDARD.

If an AccessConfig is specified without a valid external IP address, an ephemeral IP will be created with this networkTier.

If an AccessConfig with a valid external IP address is specified, it must match that of the networkTier associated with the Address resource owning that IP. *)
    public_ptr_domain_name : string option;
        (** The DNS domain name for the public PTR record.

You can set this field only if the [setPublicPtr] field is enabled inaccessConfig. If this field is unspecified inipv6AccessConfig, a default PTR record will be created for first IP in associated external IPv6 range. *)
    security_policy : string option;
        (** The resource URL for the security policy associated with this access config. *)
    set_public_ptr : bool option;
        (** Specifies whether a public DNS 'PTR' record should be created to map the external IP address of the instance to a DNS domain name.

This field is not used in ipv6AccessConfig. A default PTR record will be created if the VM has external IPv6 range associated. *)
    type_ : Access_config_type.t option;
        (** The type of configuration. In accessConfigs (IPv4), the default and only option is ONE_TO_ONE_NAT. Inipv6AccessConfigs, the default and only option isDIRECT_IPV6. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?external_ipv6:string ->
    ?external_ipv6_prefix_length:int ->
    ?ip_collection:string ->
    ?kind:string ->
    ?name:string ->
    ?nat_ip:string ->
    ?network_tier:Access_config_network_tier.t ->
    ?public_ptr_domain_name:string ->
    ?security_policy:string ->
    ?set_public_ptr:bool ->
    ?type_:Access_config_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of Performance Monitoring Unit requested on instance.

@canonical Gcloud_compute_v1.Advanced_machine_features_performance_monitoring_unit *)
module Advanced_machine_features_performance_monitoring_unit : sig
  type t =
    | ARCHITECTURAL  (** Architecturally defined non-LLC events. *)
    | ENHANCED  (** Most documented core/L2 and LLC events. *)
    | PERFORMANCE_MONITORING_UNIT_UNSPECIFIED
    | STANDARD  (** Most documented core/L2 events. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies options for controlling advanced machine features. Options that would traditionally be configured in a BIOS belong here. Features that require operating system support may have corresponding entries in the GuestOsFeatures of anImage (e.g., whether or not the OS in theImage supports nested virtualization being enabled or disabled).

@canonical Gcloud_compute_v1.Advanced_machine_features *)
module Advanced_machine_features : sig
  type t = {
    enable_nested_virtualization : bool option;
        (** Whether to enable nested virtualization or not (default is false). *)
    enable_uefi_networking : bool option;
        (** Whether to enable UEFI networking for instance creation. *)
    performance_monitoring_unit :
      Advanced_machine_features_performance_monitoring_unit.t option;
        (** Type of Performance Monitoring Unit requested on instance. *)
    threads_per_core : int option;
        (** The number of threads per physical core. To disable simultaneous multithreading (SMT) set this to 1. If unset, the maximum number of threads supported per core by the underlying processor is assumed. *)
    turbo_mode : string option;
        (** Turbo frequency mode to use for the instance. Supported modes include:

{ul
{- ALL_CORE_MAX}}

Using empty string or not setting this field will use the platform-specific default turbo mode. *)
    visible_core_count : int option;
        (** The number of physical cores to expose to an instance. Multiply by the number of threads per core to compute the total number of virtual CPUs to expose to the instance. If unset, the number of cores is inferred from the instance's nominal CPU count and the underlying platform's SMT width. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enable_nested_virtualization:bool ->
    ?enable_uefi_networking:bool ->
    ?performance_monitoring_unit:
      Advanced_machine_features_performance_monitoring_unit.t ->
    ?threads_per_core:int ->
    ?turbo_mode:string ->
    ?visible_core_count:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** An alias IP range attached to an instance's network interface.

@canonical Gcloud_compute_v1.Alias_ip_range *)
module Alias_ip_range : sig
  type t = {
    ip_cidr_range : string option;
        (** The IP alias ranges to allocate for this interface. This IP CIDR range must belong to the specified subnetwork and cannot contain IP addresses reserved by system or used by other network interfaces. This range may be a single IP address (such as 10.2.3.4), a netmask (such as/24) or a CIDR-formatted string (such as10.1.2.0/24). *)
    subnetwork_range_name : string option;
        (** The name of a subnetwork secondary IP range from which to allocate an IP alias range. If not specified, the primary range of the subnetwork is used. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ip_cidr_range:string -> ?subnetwork_range_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Defines the type of technology used by the confidential instance.

@canonical Gcloud_compute_v1.Confidential_instance_config_confidential_instance_type *)
module Confidential_instance_config_confidential_instance_type : sig
  type t =
    | BMSAI  (** Bare Metal Secure AI. *)
    | CCA  (** Arm Confidential Compute Architecture. *)
    | CONFIDENTIAL_INSTANCE_TYPE_UNSPECIFIED
        (** No type specified. Do not use this value. *)
    | SEV  (** AMD Secure Encrypted Virtualization. *)
    | SEV_SNP
        (** AMD Secure Encrypted Virtualization - Secure Nested Paging. *)
    | TDX  (** Intel Trust Domain eXtension. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines the type of TPM to use for the confidential instance.

@canonical Gcloud_compute_v1.Confidential_paravisor_config_confidential_tpm_type *)
module Confidential_paravisor_config_confidential_tpm_type : sig
  type t =
    | CONFIDENTIAL_TPM_TYPE_UNSPECIFIED
        (** No TPM type specified. Do not use this value. *)
    | EPHEMERAL  (** An ephemeral vTPM running in the paravisor (SVSM). *)
    | NO_CC_TPM
        (** No confidential computing vTPM is used in the paravisor (SVSM). *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines the IRQ mode to use for the confidential instance.

@canonical Gcloud_compute_v1.Confidential_paravisor_config_sev_snp_irq_mode *)
module Confidential_paravisor_config_sev_snp_irq_mode : sig
  type t =
    | RESTRICTED  (** Restricted interrupt injection. *)
    | SEV_SNP_IRQ_MODE_UNSPECIFIED
        (** No IRQ mode specified. Do not use this value. *)
    | UNRESTRICTED  (** Unrestricted interrupt injection. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A set of Confidential Paravisor (SVSM) options.

@canonical Gcloud_compute_v1.Confidential_paravisor_config *)
module Confidential_paravisor_config : sig
  type t = {
    confidential_tpm_type :
      Confidential_paravisor_config_confidential_tpm_type.t option;
        (** Defines the type of TPM to use for the confidential instance. *)
    sev_snp_irq_mode : Confidential_paravisor_config_sev_snp_irq_mode.t option;
        (** Defines the IRQ mode to use for the confidential instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?confidential_tpm_type:Confidential_paravisor_config_confidential_tpm_type.t ->
    ?sev_snp_irq_mode:Confidential_paravisor_config_sev_snp_irq_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A set of Confidential Instance options.

@canonical Gcloud_compute_v1.Confidential_instance_config *)
module Confidential_instance_config : sig
  type t = {
    confidential_instance_type :
      Confidential_instance_config_confidential_instance_type.t option;
        (** Defines the type of technology used by the confidential instance. *)
    confidential_paravisor_config : Confidential_paravisor_config.t option;
        (** Defines a set of Confidential Paravisor (SVSM) options. *)
    enable_confidential_compute : bool option;
        (** Defines whether the instance should have confidential compute enabled. When enabled, the technology used defaults to AMD SEV unless confidentialInstanceType is specified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?confidential_instance_type:
      Confidential_instance_config_confidential_instance_type.t ->
    ?confidential_paravisor_config:Confidential_paravisor_config.t ->
    ?enable_confidential_compute:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

module Instance_properties_key_revocation_action_type : sig
  type t =
    | KEY_REVOCATION_ACTION_TYPE_UNSPECIFIED
        (** Default value. This value is unused. *)
    | NONE  (** Indicates user chose no operation. *)
    | STOP
        (** Indicates user chose to opt for VM shutdown on key revocation. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "KeyRevocationActionType of the instance. Supported options are \"STOP\" and \
   \"NONE\". The default value is \"NONE\" if it is not specified.\n\n\
   @canonical Gcloud_compute_v1.Instance_properties_key_revocation_action_type"]

(** Specifies which method should be used for encrypting the Local SSDs attached to the VM.

@canonical Gcloud_compute_v1.Instance_properties_local_ssd_encryption_mode *)
module Instance_properties_local_ssd_encryption_mode : sig
  type t =
    | EPHEMERAL_KEY_ENCRYPTION
        (** The given VM will opt-in for using ephemeral key for encryption of Local SSDs. The Local SSDs will not be able to recover data in case of VM crash. *)
    | LOCAL_SSD_ENCRYPTION_MODE_UNSPECIFIED
        (** The given VM will be encrypted using keys managed by the cloud infrastructure and the keys will be deleted when the VM is deleted. *)
    | STANDARD_ENCRYPTION
        (** The given VM will be encrypted using keys managed by the cloud infrastructure and the keys will be deleted when the VM is deleted. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Indicate whether igmp query is enabled on the network interface or not. If enabled, also indicates the version of IGMP supported.

@canonical Gcloud_compute_v1.Network_interface_igmp_query *)
module Network_interface_igmp_query : sig
  type t =
    | IGMP_QUERY_DISABLED  (** The network interface has disabled IGMP query. *)
    | IGMP_QUERY_V2  (** The network interface has enabled IGMP query - v2. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] One of EXTERNAL, INTERNAL to indicate whether the IP can be accessed from the Internet. This field is always inherited from its subnetwork.

Valid only if stackType is IPV4_IPV6.

@canonical Gcloud_compute_v1.Network_interface_ipv6_access_type *)
module Network_interface_ipv6_access_type : sig
  type t =
    | EXTERNAL  (** This network interface can have external IPv6. *)
    | INTERNAL  (** This network interface can have internal IPv6. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The type of vNIC to be used on this interface. This may be gVNIC or VirtioNet.

@canonical Gcloud_compute_v1.Network_interface_nic_type *)
module Network_interface_nic_type : sig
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

(** The stack type for this network interface. To assign only IPv4 addresses, use IPV4_ONLY. To assign both IPv4 and IPv6 addresses, useIPV4_IPV6. If not specified, IPV4_ONLY is used.

This field can be both set at instance creation and update network interface operations.

@canonical Gcloud_compute_v1.Network_interface_stack_type *)
module Network_interface_stack_type : sig
  type t =
    | IPV4_IPV6
        (** The network interface can have both IPv4 and IPv6 addresses. *)
    | IPV4_ONLY
        (** The network interface will only be assigned IPv4 addresses. *)
    | IPV6_ONLY
        (** The network interface will only be assigned IPv6 addresses. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A network interface resource attached to an instance.

@canonical Gcloud_compute_v1.Network_interface *)
module Network_interface : sig
  type t = {
    access_configs : Access_config.t list option;
        (** An array of configurations for this interface. Currently, only one access config, ONE_TO_ONE_NAT, is supported. If there are noaccessConfigs specified, then this instance will have no external internet access. *)
    alias_ip_ranges : Alias_ip_range.t list option;
        (** An array of alias IP ranges for this network interface. You can only specify this field for network interfaces in VPC networks. *)
    alias_ipv6_ranges : Alias_ip_range.t list option;
        (** An array of alias IPv6 ranges for this network interface. You can only specify this field for network interfaces in VPC networks. *)
    enable_vpc_scoped_dns : bool option;
        (** Optional. If true, DNS resolution will be enabled over this interface. Only valid with network_attachment. *)
    fingerprint : string option;
        (** Fingerprint hash of contents stored in this network interface. This field will be ignored when inserting an Instance or adding a NetworkInterface. An up-to-date fingerprint must be provided in order to update theNetworkInterface. The request will fail with error400 Bad Request if the fingerprint is not provided, or412 Precondition Failed if the fingerprint is out of date. *)
    igmp_query : Network_interface_igmp_query.t option;
        (** Indicate whether igmp query is enabled on the network interface or not. If enabled, also indicates the version of IGMP supported. *)
    internal_ipv6_prefix_length : int option;
        (** The prefix length of the primary internal IPv6 range. *)
    ipv6_access_configs : Access_config.t list option;
        (** An array of IPv6 access configurations for this interface. Currently, only one IPv6 access config, DIRECT_IPV6, is supported. If there is no ipv6AccessConfig specified, then this instance will have no external IPv6 Internet access. *)
    ipv6_access_type : Network_interface_ipv6_access_type.t option;
        (** Output only. \[Output Only\] One of EXTERNAL, INTERNAL to indicate whether the IP can be accessed from the Internet. This field is always inherited from its subnetwork.

Valid only if stackType is IPV4_IPV6. *)
    ipv6_address : string option;
        (** An IPv6 internal network address for this network interface. To use a static internal IP address, it must be unused and in the same region as the instance's zone. If not specified, Google Cloud will automatically assign an internal IPv6 address from the instance's subnetwork. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#networkInterface for network interfaces. Default: [compute#networkInterface]. *)
    name : string option;
        (** \[Output Only\] The name of the network interface, which is generated by the server. For a VM, the network interface uses the nicN naming format. Where N is a value between 0 and7. The default interface value is nic0. *)
    network : string option;
        (** URL of the VPC network resource for this instance. When creating an instance, if neither the network nor the subnetwork is specified, the default network global/networks/default is used. If the selected project doesn't have the default network, you must specify a network or subnet. If the network is not specified but the subnetwork is specified, the network is inferred.

If you specify this property, you can specify the network as a full or partial URL. For example, the following are all valid URLs:

{[
  - https://www.googleapis.com/compute/v1/projects/project/global/networks/network
  - projects/project/global/networks/network
  - global/networks/default
]} *)
    network_attachment : string option;
        (** The URL of the network attachment that this interface should connect to in the following format: projects/\{project_number\}/regions/\{region_name\}/networkAttachments/\{network_attachment_name\}. *)
    network_ip : string option;
        (** An IPv4 internal IP address to assign to the instance for this network interface. If not specified by the user, an unused internal IP is assigned by the system. *)
    nic_type : Network_interface_nic_type.t option;
        (** The type of vNIC to be used on this interface. This may be gVNIC or VirtioNet. *)
    parent_nic_name : string option;
        (** Name of the parent network interface of a dynamic network interface. *)
    queue_count : int option;
        (** The networking queue count that's specified by users for the network interface. Both Rx and Tx queues will be set to this number. It'll be empty if not specified by the users. *)
    service_class_id : string option;
        (** Optional. Producer Service's Service class Id for the region of this network interface. Can only be used with network_attachment. It is not possible to use on its own however, network_attachment can be used without service_class_id. *)
    stack_type : Network_interface_stack_type.t option;
        (** The stack type for this network interface. To assign only IPv4 addresses, use IPV4_ONLY. To assign both IPv4 and IPv6 addresses, useIPV4_IPV6. If not specified, IPV4_ONLY is used.

This field can be both set at instance creation and update network interface operations. *)
    subnetwork : string option;
        (** The URL of the Subnetwork resource for this instance. If the network resource is inlegacy mode, do not specify this field. If the network is in auto subnet mode, specifying the subnetwork is optional. If the network is in custom subnet mode, specifying the subnetwork is required. If you specify this field, you can specify the subnetwork as a full or partial URL. For example, the following are all valid URLs:

{[
  - https://www.googleapis.com/compute/v1/projects/project/regions/region/subnetworks/subnetwork 
]}

{ul
{- regions/region/subnetworks/subnetwork}} *)
    vlan : int option;
        (** VLAN tag of a dynamic network interface, must be  an integer in the range from 2 to 255 inclusively. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access_configs:Access_config.t list ->
    ?alias_ip_ranges:Alias_ip_range.t list ->
    ?alias_ipv6_ranges:Alias_ip_range.t list ->
    ?enable_vpc_scoped_dns:bool ->
    ?fingerprint:string ->
    ?igmp_query:Network_interface_igmp_query.t ->
    ?internal_ipv6_prefix_length:int ->
    ?ipv6_access_configs:Access_config.t list ->
    ?ipv6_access_type:Network_interface_ipv6_access_type.t ->
    ?ipv6_address:string ->
    ?kind:string ->
    ?name:string ->
    ?network:string ->
    ?network_attachment:string ->
    ?network_ip:string ->
    ?nic_type:Network_interface_nic_type.t ->
    ?parent_nic_name:string ->
    ?queue_count:int ->
    ?service_class_id:string ->
    ?stack_type:Network_interface_stack_type.t ->
    ?subnetwork:string ->
    ?vlan:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [totalEgressBandwidthTier] member of {!Gcloud_compute_v1.Network_performance_config.t}.

@canonical Gcloud_compute_v1.Network_performance_config_total_egress_bandwidth_tier *)
module Network_performance_config_total_egress_bandwidth_tier : sig
  type t =
    | DEFAULT
    | TIER_1
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [networkPerformanceConfig] member of {!Gcloud_compute_v1.Instance_properties.t}.

@canonical Gcloud_compute_v1.Network_performance_config *)
module Network_performance_config : sig
  type t = {
    total_egress_bandwidth_tier :
      Network_performance_config_total_egress_bandwidth_tier.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?total_egress_bandwidth_tier:
      Network_performance_config_total_egress_bandwidth_tier.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The private IPv6 google access type for VMs. If not specified, use  INHERIT_FROM_SUBNETWORK as default. Note that for MachineImage, this is not supported yet.

@canonical Gcloud_compute_v1.Instance_properties_private_ipv6_google_access *)
module Instance_properties_private_ipv6_google_access : sig
  type t =
    | ENABLE_BIDIRECTIONAL_ACCESS_TO_GOOGLE
        (** Bidirectional private IPv6 access to/from Google services. If specified, the subnetwork who is attached to the instance's default network interface will be assigned an internal IPv6 prefix if it doesn't have before. *)
    | ENABLE_OUTBOUND_VM_ACCESS_TO_GOOGLE
        (** Outbound private IPv6 access from VMs in this subnet to Google services. If specified, the subnetwork who is attached to the instance's default network interface will be assigned an internal IPv6 prefix if it doesn't have before. *)
    | INHERIT_FROM_SUBNETWORK
        (** Each network interface inherits PrivateIpv6GoogleAccess from its subnetwork. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the type of reservation from which this instance can consume resources: ANY_RESERVATION (default),SPECIFIC_RESERVATION, or NO_RESERVATION. See Consuming reserved instances for examples.

@canonical Gcloud_compute_v1.Reservation_affinity_consume_reservation_type *)
module Reservation_affinity_consume_reservation_type : sig
  type t =
    | ANY_RESERVATION  (** Consume any allocation available. *)
    | NO_RESERVATION  (** Do not consume from any allocated capacity. *)
    | SPECIFIC_RESERVATION
        (** Must consume from a specific reservation. Must specify key value fields for specifying the reservations. *)
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the reservations that this instance can consume from.

@canonical Gcloud_compute_v1.Reservation_affinity *)
module Reservation_affinity : sig
  type t = {
    consume_reservation_type :
      Reservation_affinity_consume_reservation_type.t option;
        (** Specifies the type of reservation from which this instance can consume resources: ANY_RESERVATION (default),SPECIFIC_RESERVATION, or NO_RESERVATION. See Consuming reserved instances for examples. *)
    key : string option;
        (** Corresponds to the label key of a reservation resource. To target aSPECIFIC_RESERVATION by name, specifygoogleapis.com/reservation-name as the key and specify the name of your reservation as its value. *)
    values : string list option;
        [@ocaml.doc
          "Corresponds to the label values of a reservation resource. This can \
           be either a name to a reservation in the same project or \
           \"projects/different-project/reservations/some-reservation-name\" \
           to target a shared reservation in the same zone but in a different \
           project."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?consume_reservation_type:Reservation_affinity_consume_reservation_type.t ->
    ?key:string ->
    ?values:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The configuration for gracefully shutting down the instance.

@canonical Gcloud_compute_v1.Scheduling_graceful_shutdown *)
module Scheduling_graceful_shutdown : sig
  type t = {
    enabled : bool option;  (** Opts-in for graceful shutdown. *)
    max_duration : Duration.t option;
        (** The time allotted for the instance to gracefully shut down. If the graceful shutdown isn't complete after this time, then the instance transitions to the STOPPING state. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?enabled:bool -> ?max_duration:Duration.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the termination action for the instance.

@canonical Gcloud_compute_v1.Scheduling_instance_termination_action *)
module Scheduling_instance_termination_action : sig
  type t =
    | DELETE  (** Delete the VM. *)
    | INSTANCE_TERMINATION_ACTION_UNSPECIFIED
        (** Default value. This value is unused. *)
    | STOP
        (** Stop the VM without storing in-memory content. default action. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines the operation of node selection. Valid operators areIN for affinity and NOT_IN for anti-affinity.

@canonical Gcloud_compute_v1.Scheduling_node_affinity_operator *)
module Scheduling_node_affinity_operator : sig
  type t =
    | IN  (** Requires Compute Engine to seek for matched nodes. *)
    | NOT_IN  (** Requires Compute Engine to avoid certain nodes. *)
    | OPERATOR_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Node Affinity: the configuration of desired nodes onto which this Instance could be scheduled.

@canonical Gcloud_compute_v1.Scheduling_node_affinity *)
module Scheduling_node_affinity : sig
  type t = {
    key : string option;  (** Corresponds to the label key of Node resource. *)
    operator : Scheduling_node_affinity_operator.t option;
        (** Defines the operation of node selection. Valid operators areIN for affinity and NOT_IN for anti-affinity. *)
    values : string list option;
        (** Corresponds to the label values of Node resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?key:string ->
    ?operator:Scheduling_node_affinity_operator.t ->
    ?values:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Defines the maintenance behavior for this instance. For standard instances, the default behavior is MIGRATE. Forpreemptible instances, the default and only possible behavior is TERMINATE. For more information, see Set VM host maintenance policy.

@canonical Gcloud_compute_v1.Scheduling_on_host_maintenance *)
module Scheduling_on_host_maintenance : sig
  type t =
    | MIGRATE
        (** {e \[Default\]} Allows Compute Engine to automatically migrate instances out of the way of maintenance events. *)
    | TERMINATE
        (** Tells Compute Engine to terminate and (optionally) restart the instance away from the maintenance activity. If you would like your instance to be restarted, set the automaticRestart flag to true. Your instance may be restarted more than once, and it may be restarted outside the window of maintenance events. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines the behaviour for instances with the instance_termination_actionSTOP.

@canonical Gcloud_compute_v1.Scheduling_on_instance_stop_action *)
module Scheduling_on_instance_stop_action : sig
  type t = {
    discard_local_ssd : bool option;
        (** If true, the contents of any attached Local SSD disks will be discarded else, the Local SSD data will be preserved when the instance is stopped at the end of the run duration/termination time. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?discard_local_ssd:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Protection tier for the workload which specifies the workload expectations in the event of infrastructure failures at data center (e.g. power and/or cooling failures).

@canonical Gcloud_compute_v1.Scheduling_protection_tier *)
module Scheduling_protection_tier : sig
  type t =
    | PROTECTION_TIER_CAPACITY_OPTIMIZED
        (** CAPACITY_OPTIMIZED capacity leverages redundancies (e.g. power, cooling) at the data center during normal operating conditions. In the event of infrastructure failures at data center (e.g. power and/or cooling failures), this workload may be disrupted. As a consequence, it has a weaker availability SLO than STANDARD. *)
    | PROTECTION_TIER_STANDARD
        (** STANDARD protection for workload that should be protected by redundancies (e.g. power, cooling) at the data center level. In the event of infrastructure failures at data center (e.g. power and/or cooling failures), this workload is expected to continue as normal using the redundancies. *)
    | PROTECTION_TIER_UNSPECIFIED  (** Unspecified protection tier. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the provisioning model of the instance.

@canonical Gcloud_compute_v1.Scheduling_provisioning_model *)
module Scheduling_provisioning_model : sig
  type t =
    | FLEX_START
        (** Instance is provisioned using the Flex Start provisioning model and has a limited runtime. *)
    | RESERVATION_BOUND
        (** Bound to the lifecycle of the reservation in which it is provisioned. *)
    | SPOT  (** Heavily discounted, no guaranteed runtime. *)
    | STANDARD
        (** Standard provisioning with user controlled runtime, no discounts. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Sets the scheduling options for an Instance.

@canonical Gcloud_compute_v1.Scheduling *)
module Scheduling : sig
  type t = {
    automatic_restart : bool option;
        (** Specifies whether the instance should be automatically restarted if it is terminated by Compute Engine (not terminated by a user). You can only set the automatic restart option for standard instances.Preemptible instances cannot be automatically restarted.

By default, this is set to true so an instance is automatically restarted if it is terminated by Compute Engine. *)
    availability_domain : int option;
        (** Specifies the availability domain to place the instance in. The value must be a number between 1 and the number of availability domains specified in the spread placement policy attached to the instance. *)
    expose_host_topology : bool option;
        (** This optional flag exposes the hashed physical host ID in the ResourceStatus resource of the VM. *)
    graceful_shutdown : Scheduling_graceful_shutdown.t option;
        (** The configuration for gracefully shutting down the instance. *)
    host_error_timeout_seconds : int option;
        (** Specify the time in seconds for host error detection, the value must be within the range of \[90, 330\] with the increment of 30, if unset, the default behavior of host error recovery will be used. *)
    instance_termination_action :
      Scheduling_instance_termination_action.t option;
        (** Specifies the termination action for the instance. *)
    local_ssd_recovery_timeout : Duration.t option;
        (** Specifies the maximum amount of time a Local Ssd Vm should wait while recovery of the Local Ssd state is attempted. Its value should be in between 0 and 168 hours with hour granularity and the default value being 1 hour. *)
    location_hint : string option;
        (** An opaque location hint used to place the instance close to other resources. This field is for use by internal tools that use the public API. *)
    max_run_duration : Duration.t option;
        (** Specifies the max run duration for the given instance. If specified, the instance termination action will be performed at the end of the run duration. *)
    min_node_cpus : int option;
        (** The minimum number of virtual CPUs this instance will consume when running on a sole-tenant node. *)
    node_affinities : Scheduling_node_affinity.t list option;
        (** A set of node affinity and anti-affinity configurations. Refer toConfiguring node affinity for more information. Overrides reservationAffinity. *)
    on_host_maintenance : Scheduling_on_host_maintenance.t option;
        (** Defines the maintenance behavior for this instance. For standard instances, the default behavior is MIGRATE. Forpreemptible instances, the default and only possible behavior is TERMINATE. For more information, see Set VM host maintenance policy. *)
    on_instance_stop_action : Scheduling_on_instance_stop_action.t option;
        (** Defines the behaviour for instances with the instance_termination_actionSTOP. *)
    preemptible : bool option;
        (** Defines whether the instance is preemptible. This can only be set during instance creation or while the instance isstopped and therefore, in a [TERMINATED] state. SeeInstance Life Cycle for more information on the possible instance states. *)
    preemption_notice_duration : Duration.t option;
        (** Specifies the Metadata Service preemption notice duration before the GCE ACPI G2 Soft Off signal is triggered for Spot VMs only. If not specified, there will be no wait before the G2 Soft Off signal is triggered. *)
    protection_tier : Scheduling_protection_tier.t option;
        (** Protection tier for the workload which specifies the workload expectations in the event of infrastructure failures at data center (e.g. power and/or cooling failures). *)
    provisioning_model : Scheduling_provisioning_model.t option;
        (** Specifies the provisioning model of the instance. *)
    skip_guest_os_shutdown : bool option;
        (** Defines whether GCE ACPI G2 Soft Off signal should be skipped during shutdown operation of VM.

Default is false, meaning there will be 120 seconds between GCE ACPI G2 Soft Off and ACPI G3 Mechanical Off for Standard VMs and 30 seconds for Spot VMs. *)
    termination_time : string option;
        (** Specifies the timestamp, when the instance will be terminated, inRFC3339 text format. If specified, the instance termination action will be performed at the termination time. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?automatic_restart:bool ->
    ?availability_domain:int ->
    ?expose_host_topology:bool ->
    ?graceful_shutdown:Scheduling_graceful_shutdown.t ->
    ?host_error_timeout_seconds:int ->
    ?instance_termination_action:Scheduling_instance_termination_action.t ->
    ?local_ssd_recovery_timeout:Duration.t ->
    ?location_hint:string ->
    ?max_run_duration:Duration.t ->
    ?min_node_cpus:int ->
    ?node_affinities:Scheduling_node_affinity.t list ->
    ?on_host_maintenance:Scheduling_on_host_maintenance.t ->
    ?on_instance_stop_action:Scheduling_on_instance_stop_action.t ->
    ?preemptible:bool ->
    ?preemption_notice_duration:Duration.t ->
    ?protection_tier:Scheduling_protection_tier.t ->
    ?provisioning_model:Scheduling_provisioning_model.t ->
    ?skip_guest_os_shutdown:bool ->
    ?termination_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A service account.

@canonical Gcloud_compute_v1.Service_account *)
module Service_account : sig
  type t = {
    email : string option;  (** Email address of the service account. *)
    scopes : string list option;
        (** The list of scopes to be made available for this service account. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?email:string -> ?scopes:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A set of Shielded Instance options.

@canonical Gcloud_compute_v1.Shielded_instance_config *)
module Shielded_instance_config : sig
  type t = {
    enable_integrity_monitoring : bool option;
        (** Defines whether the instance has integrity monitoring enabled.Enabled by default. *)
    enable_secure_boot : bool option;
        (** Defines whether the instance has Secure Boot enabled.Disabled by default. *)
    enable_vtpm : bool option;
        (** Defines whether the instance has the vTPM enabled.Enabled by default. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enable_integrity_monitoring:bool ->
    ?enable_secure_boot:bool ->
    ?enable_vtpm:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A set of instance tags.

@canonical Gcloud_compute_v1.Tags *)
module Tags : sig
  type t = {
    fingerprint : string option;
        (** Specifies a fingerprint for this request, which is essentially a hash of the tags' contents and used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update tags. You must always provide an up-to-date fingerprint hash in order to update or change tags.

To see the latest fingerprint, make get() request to the instance. *)
    items : string list option;
        (** An array of tags. Each tag must be 1-63 characters long, and comply with RFC1035. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?fingerprint:string -> ?items:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [identityType] member of {!Gcloud_compute_v1.Workload_identity_config.t}.

@canonical Gcloud_compute_v1.Workload_identity_config_identity_type *)
module Workload_identity_config_identity_type : sig
  type t =
    | AGENT_IDENTITY
    | IDENTITY_TYPE_UNSPECIFIED
    | SERVICE_ACCOUNT
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [workloadIdentityConfig] member of {!Gcloud_compute_v1.Instance_properties.t}.

@canonical Gcloud_compute_v1.Workload_identity_config *)
module Workload_identity_config : sig
  type t = {
    identity : string option;
    identity_certificate_enabled : bool option;
    identity_type : Workload_identity_config_identity_type.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?identity:string ->
    ?identity_certificate_enabled:bool ->
    ?identity_type:Workload_identity_config_identity_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [instanceProperties] member of {!Gcloud_compute_v1.Bulk_insert_instance_resource.t}.

@canonical Gcloud_compute_v1.Instance_properties *)
module Instance_properties : sig
  type t = {
    advanced_machine_features : Advanced_machine_features.t option;
        (** Controls for advanced machine-related behavior features. Note that for MachineImage, this is not supported yet. *)
    can_ip_forward : bool option;
        (** Enables instances created based on these properties to send packets with source IP addresses other than their own and receive packets with destination IP addresses other than their own. If these instances will be used as an IP gateway or it will be set as the next-hop in a Route resource, specify true. If unsure, leave this set tofalse. See theEnable IP forwarding documentation for more information. *)
    confidential_instance_config : Confidential_instance_config.t option;
        (** Specifies the Confidential Instance options. Note that for MachineImage, this is not supported yet. *)
    description : string option;
        (** An optional text description for the instances that are created from these properties. *)
    disks : Attached_disk.t list option;
        (** An array of disks that are associated with the instances that are created from these properties. *)
    guest_accelerators : Accelerator_config.t list option;
        (** A list of guest accelerator cards' type and count to use for instances created from these properties. *)
    key_revocation_action_type :
      Instance_properties_key_revocation_action_type.t option;
        [@ocaml.doc
          "KeyRevocationActionType of the instance. Supported options are \
           \"STOP\" and \"NONE\". The default value is \"NONE\" if it is not \
           specified."]
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels to apply to instances that are created from these properties. *)
    local_ssd_encryption_mode :
      Instance_properties_local_ssd_encryption_mode.t option;
        (** Specifies which method should be used for encrypting the Local SSDs attached to the VM. *)
    machine_type : string option;
        (** The machine type to use for instances that are created from these properties. This field only accepts a machine type name, for example [n2-standard-4]. If you use the machine type full or partial URL, for example [projects/my-l7ilb-project/zones/us-central1-a/machineTypes/n2-standard-4], the request will result in an [INTERNAL_ERROR]. *)
    metadata : Metadata.t option;
        (** The metadata key/value pairs to assign to instances that are created from these properties. These pairs can consist of custom metadata or predefined keys. SeeProject and instance metadata for more information. *)
    min_cpu_platform : string option;
        [@ocaml.doc
          "Minimum cpu/platform to be used by instances. The instance may be \
           scheduled on the specified or newer cpu/platform. Applicable values \
           are the friendly names of CPU platforms, such asminCpuPlatform: \
           \"Intel Haswell\" orminCpuPlatform: \"Intel Sandy Bridge\". For \
           more information, read Specifying a Minimum CPU Platform."]
    network_interfaces : Network_interface.t list option;
        (** An array of network access configurations for this interface. *)
    network_performance_config : Network_performance_config.t option;
        (** Note that for MachineImage, this is not supported yet. *)
    private_ipv6_google_access :
      Instance_properties_private_ipv6_google_access.t option;
        (** The private IPv6 google access type for VMs. If not specified, use  INHERIT_FROM_SUBNETWORK as default. Note that for MachineImage, this is not supported yet. *)
    reservation_affinity : Reservation_affinity.t option;
        (** Specifies the reservations that instances can consume from. Note that for MachineImage, this is not supported yet. *)
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the instance. Tag \
           keys and values have the same definition as resource manager tags. \
           Keys and values can be either in numeric format, such as \
           [tagKeys/{tag_key_id}] and [tagValues/{tag_value_id}] or in \
           namespaced format such as \
           [{org_id|project_id}/{tag_key_short_name}] and \
           [{tag_value_short_name}]. The field is ignored (both PUT & PATCH) \
           when empty."]
    resource_policies : string list option;
        (** Resource policies (names, not URLs) applied to instances created from these properties. Note that for MachineImage, this is not supported yet. *)
    scheduling : Scheduling.t option;
        (** Specifies the scheduling options for the instances that are created from these properties. *)
    service_accounts : Service_account.t list option;
        (** A list of service accounts with specified scopes. Access tokens for these service accounts are available to the instances that are created from these properties. Use metadata queries to obtain the access tokens for these instances. *)
    shielded_instance_config : Shielded_instance_config.t option;
        (** Note that for MachineImage, this is not supported yet. *)
    tags : Tags.t option;
        (** A list of tags to apply to the instances that are created from these properties. The tags identify valid sources or targets for network firewalls. The setTags method can modify this list of tags. Each tag within the list must comply with RFC1035. *)
    workload_identity_config : Workload_identity_config.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?advanced_machine_features:Advanced_machine_features.t ->
    ?can_ip_forward:bool ->
    ?confidential_instance_config:Confidential_instance_config.t ->
    ?description:string ->
    ?disks:Attached_disk.t list ->
    ?guest_accelerators:Accelerator_config.t list ->
    ?key_revocation_action_type:Instance_properties_key_revocation_action_type.t ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?local_ssd_encryption_mode:Instance_properties_local_ssd_encryption_mode.t ->
    ?machine_type:string ->
    ?metadata:Metadata.t ->
    ?min_cpu_platform:string ->
    ?network_interfaces:Network_interface.t list ->
    ?network_performance_config:Network_performance_config.t ->
    ?private_ipv6_google_access:Instance_properties_private_ipv6_google_access.t ->
    ?reservation_affinity:Reservation_affinity.t ->
    ?resource_manager_tags:string Gcloud_runtime.String_map.t ->
    ?resource_policies:string list ->
    ?scheduling:Scheduling.t ->
    ?service_accounts:Service_account.t list ->
    ?shielded_instance_config:Shielded_instance_config.t ->
    ?tags:Tags.t ->
    ?workload_identity_config:Workload_identity_config.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

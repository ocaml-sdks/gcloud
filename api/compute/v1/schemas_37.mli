(** Schemas (part 37): see {!Gcloud_compute_v1}. *)

(**/**)

module Metadata_filter = Schemas_39.Metadata_filter

(**/**)

(** The IP protocol to which this rule applies.

For protocol forwarding, valid options are TCP, UDP, ESP,AH, SCTP, ICMP andL3_DEFAULT.

The valid IP protocols are different for different load balancing products as described in {{:https://cloud.google.com/load-balancing/docs/features#protocols_from_the_load_balancer_to_the_backends} Load balancing features}.

@canonical Gcloud_compute_v1.Forwarding_rule_ip_protocol *)
module Forwarding_rule_ip_protocol : sig
  type t =
    | AH
    | ESP
    | ICMP
    | L3_DEFAULT
    | SCTP
    | TCP
    | UDP
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Reference to an extension resource that is attached to this ForwardingRule.

@canonical Gcloud_compute_v1.Forwarding_rule_attached_extension *)
module Forwarding_rule_attached_extension : sig
  type t = { reference : string option  (** Output only. The resource name. *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?reference:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] Specifies the load balancing availability group, one of the two that collectively provide high availability.

Specifies the availability group of the forwarding rule. This field is for use by global external passthrough load balancers (load balancing scheme EXTERNAL_PASSTHROUGH) and is set for the child forwarding rules only. The possible values are:

{ul
{- AVAILABILITY_GROUP0: Set for the child forwarding rule that is programmed on the AVAILABILITY_GROUP0 load balancing stack. The child forwarding rule has the same IP protocol, port, and backend service settings as the parent forwarding rule, but has only one of the two IP addresses of the parent forwarding rule, the one with the purpose PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP0.}
{- AVAILABILITY_GROUP1: Set for the child forwarding rule that is programmed on the AVAILABILITY_GROUP1 load balancing stack. The child forwarding rule has the same IP protocol, port and backend service settings as the parent forwarding rule, but has only one of the two IP addresses of the parent forwarding rule, the one with the purposePASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP1.}}

For each global external Passthrough Network Load Balancer forwarding rule (a parent forwarding rule) that you create, Google Cloud generates two output-only child forwarding rules, one forAVAILABILITY_GROUP0 and one forAVAILABILITY_GROUP1.

@canonical Gcloud_compute_v1.Forwarding_rule_availability_group *)
module Forwarding_rule_availability_group : sig
  type t =
    | AVAILABILITY_GROUP0
    | AVAILABILITY_GROUP1
    | AVAILABILITY_GROUP_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the canary migration state for the backend buckets attached to this forwarding rule. Possible values are PREPARE, TEST_BY_PERCENTAGE, and TEST_ALL_TRAFFIC.

To begin the migration from EXTERNAL to EXTERNAL_MANAGED, the state must be changed to PREPARE. The state must be changed to TEST_ALL_TRAFFIC before the loadBalancingScheme can be changed to EXTERNAL_MANAGED. Optionally, the TEST_BY_PERCENTAGE state can be used to migrate traffic to backend buckets attached to this forwarding rule by percentage using externalManagedBackendBucketMigrationTestingPercentage.

Rolling back a migration requires the states to be set in reverse order. So changing the scheme from EXTERNAL_MANAGED to EXTERNAL requires the state to be set to TEST_ALL_TRAFFIC at the same time. Optionally, the TEST_BY_PERCENTAGE state can be used to migrate some traffic back to EXTERNAL or PREPARE can be used to migrate all traffic back to EXTERNAL.

@canonical Gcloud_compute_v1.Forwarding_rule_external_managed_backend_bucket_migration_state *)
module Forwarding_rule_external_managed_backend_bucket_migration_state : sig
  type t =
    | PREPARE
    | TEST_ALL_TRAFFIC
    | TEST_BY_PERCENTAGE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The IP Version that will be used by this forwarding rule.  Valid options are IPV4 or IPV6.

@canonical Gcloud_compute_v1.Forwarding_rule_ip_version *)
module Forwarding_rule_ip_version : sig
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

(** Specifies the forwarding rule type.

For more information, refer to Forwarding rule product and scheme table.

@canonical Gcloud_compute_v1.Forwarding_rule_load_balancing_scheme *)
module Forwarding_rule_load_balancing_scheme : sig
  type t =
    | EXTERNAL
    | EXTERNAL_MANAGED
    | EXTERNAL_PASSTHROUGH
    | INTERNAL
    | INTERNAL_MANAGED
    | INTERNAL_SELF_MANAGED
    | INVALID
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** This signifies the networking tier used for configuring this load balancer and can only take the following values:PREMIUM, STANDARD.

For regional ForwardingRule, the valid values are PREMIUM andSTANDARD. For GlobalForwardingRule, the valid value isPREMIUM.

If this field is not specified, it is assumed to be PREMIUM. If IPAddress is specified, this value must be equal to the networkTier of the Address.

@canonical Gcloud_compute_v1.Forwarding_rule_network_tier *)
module Forwarding_rule_network_tier : sig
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

(** Type of the [pscConnectionStatus] member of {!Gcloud_compute_v1.Forwarding_rule.t}.

@canonical Gcloud_compute_v1.Forwarding_rule_psc_connection_status *)
module Forwarding_rule_psc_connection_status : sig
  type t =
    | ACCEPTED  (** The connection has been accepted by the producer. *)
    | CLOSED
        (** The connection has been closed by the producer and will not serve traffic going forward. *)
    | NEEDS_ATTENTION
        (** The connection has been accepted by the producer, but the producer needs to take further action before the forwarding rule can serve traffic. *)
    | PENDING  (** The connection is pending acceptance by the producer. *)
    | REJECTED  (** The connection has been rejected by the producer. *)
    | STATUS_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Describes the auto-registration of the forwarding rule to Service Directory. The region and project of the Service Directory resource generated from this registration will be the same as this forwarding rule.

@canonical Gcloud_compute_v1.Forwarding_rule_service_directory_registration *)
module Forwarding_rule_service_directory_registration : sig
  type t = {
    namespace : string option;
        (** Service Directory namespace to register the forwarding rule under. *)
    service : string option;
        (** Service Directory service to register the forwarding rule under. *)
    service_directory_region : string option;
        [@ocaml.doc
          "\\[Optional\\] Service Directory region to register this global \
           forwarding rule under. Default to \"us-central1\". Only used for \
           PSC for Google APIs. All PSC for Google APIs forwarding rules on \
           the same network should use the same Service Directory region."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?namespace:string ->
    ?service:string ->
    ?service_directory_region:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a Forwarding Rule resource.

Forwarding rule resources in Google Cloud can be either regional or global in scope:

{ul
{- {{:https://cloud.google.com/compute/docs/reference/rest/v1/globalForwardingRules} Global}}
{- {{:https://cloud.google.com/compute/docs/reference/rest/v1/forwardingRules} Regional}}}

A forwarding rule and its corresponding IP address represent the frontend configuration of a Google Cloud load balancer. Forwarding rules can also reference target instances and Cloud VPN Classic gateways (targetVpnGateway).

For more information, read Forwarding rule concepts and Using protocol forwarding.

@canonical Gcloud_compute_v1.Forwarding_rule *)
module Forwarding_rule : sig
  type t = {
    ip_address : string option;
        (** IP address for which this forwarding rule accepts traffic. When a client sends traffic to this IP address, the forwarding rule directs the traffic to the referenced target or backendService. While creating a forwarding rule, specifying an IPAddress is required under the following circumstances:

{ul
{- When the target is set to targetGrpcProxy andvalidateForProxyless is set to true, theIPAddress should be set to 0.0.0.0.}
{- When the target is a Private Service Connect Google APIs bundle, you must specify an IPAddress.}}

Otherwise, you can optionally specify an IP address that references an existing static (reserved) IP address resource. When omitted, Google Cloud assigns an ephemeral IP address.

Use one of the following formats to specify an IP address while creating a forwarding rule:

{ul
{- IP address number, as in [100.1.2.3]}
{- IPv6 address range, as in [2600:1234::/96]}
{- Full resource URL, as inhttps://www.googleapis.com/compute/v1/projects/project_id/regions/region/addresses/address-name}
{- Partial URL or by name, as in:

{ul
{- projects/project_id/regions/region/addresses/address-name}
{- regions/region/addresses/address-name}
{- global/addresses/address-name}
{- address-name}}}}

The IP address can only be set at creation. Once set, it cannot be updated.

The forwarding rule's target or backendService, and in most cases, also the loadBalancingScheme, determine the type of IP address that you can use. For detailed information, see {{:https://cloud.google.com/load-balancing/docs/forwarding-rule-concepts#ip_address_specifications} IP address specifications}.

When reading an IPAddress, the API always returns the IP address number.

When creating a global external Passthrough Network Load Balancer forwarding rule (a parent forwarding rule), you must use theIPAddresses field, but the Google Cloud generated child forwarding rules set the IPAddress field instead. Refer to theavailabilityGroup field for further details. *)
    ip_addresses : string list option;
        (** IP addresses for which this forwarding rule accepts traffic. All IP addresses must have the same IP version, IPv4 or IPv6. When a client sends traffic that matches one of the specified IP addresses, protocol and ports, the forwarding rule directs the traffic to the referencedbackendService. All IP addresses are served by the same set of backends, and they share the target capacities specified in the backend service fairly.

Global external Passthrough Network Load Balancer requires two IP addresses for each forwarding rule to provide high availability when both IP addresses are used to serve client requests. The two IP addresses must come from global IP pools that belong to two distinct Availability Groups, represented by the purposePASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP0 andPASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP1. TheIPAddresses field specifies zero, one, or two IP addresses:

{ul
{- If omitted, Google Cloud assigns two ephemeral IP addresses, one from each Availability Group.}
{- If you specify one IP address that references an existing static IP address resource from one Availability Group, Google Cloud assigns an ephemeral IP address from the other Availability Group.}
{- If you specify two IP addresses that reference existing static IP address resources, they are required to be from different Availability Groups.}}

For global external Passthrough Network Load Balancer, each IP address can be one of the following:

{ul
{- A static or ephemeral IPv4 address from a Google-owned IP pool.}
{- A static IPv4 address from a global public delegated prefix.}
{- A static or ephemeral IPv6 /96 prefix from a Google-owned IP pool.}}

For global external Passthrough Network Load Balancer, the two IP addresses can be of different types. One IP address can be from a BYOIP prefix while the other is from a Google-owned IP pool. One IP address can be static while the other is ephemeral. However, both IP addresses must have the same IP version, IPv4 or IPv6.

The IP addresses can only be set at creation and cannot be updated.

When creating a global external Passthrough Network Load Balancer forwarding rule (a parent forwarding rule), you must use theIPAddresses field, but the Google Cloud-generated child forwarding rules set the IPAddress field instead. Refer to theavailabilityGroup field for further details.

Refer to the IPAddress field for the formats that can be used to specify IP addresses while creating a forwarding rule.

Because Passthrough Network Load Balancers do not terminate or translate traffic, the backend stack types must be compatible with the forwarding rule IP version:

{ul
{- If the forwarding rule IP version is IPv4, backends should be configured as dual-stack or IPv4-only.}
{- If the forwarding rule IP version is IPv6, backends should be configured as dual-stack or IPv6-only.}} *)
    ip_protocol : Forwarding_rule_ip_protocol.t option;
        (** The IP protocol to which this rule applies.

For protocol forwarding, valid options are TCP, UDP, ESP,AH, SCTP, ICMP andL3_DEFAULT.

The valid IP protocols are different for different load balancing products as described in {{:https://cloud.google.com/load-balancing/docs/features#protocols_from_the_load_balancer_to_the_backends} Load balancing features}. *)
    all_ports : bool option;
        (** The ports, portRange, and allPorts fields are mutually exclusive. Only packets addressed to ports in the specified range will be forwarded to the backends configured with this forwarding rule.

The allPorts field has the following limitations:

{ul
{- It requires that the forwarding rule IPProtocol be TCP, UDP, SCTP, or L3_DEFAULT.}
{- It's applicable only to the following products: internal passthrough Network Load Balancers, backend service-based external passthrough Network Load Balancers, and internal and external protocol forwarding.}
{- Set this field to true to allow packets addressed to any port or packets lacking destination port information (for example, UDP fragments after the first fragment) to be forwarded to the backends configured with this forwarding rule. The L3_DEFAULT protocol requiresallPorts be set to true.}} *)
    allow_global_access : bool option;
        (** If set to true, clients can access the internal passthrough Network Load Balancers, the regional internal Application Load Balancer, and the regional internal proxy Network Load Balancer from all regions. If false, only allows access from the local region the load balancer is located at. Note that for INTERNAL_MANAGED forwarding rules, this field cannot be changed after the forwarding rule is created. *)
    allow_psc_global_access : bool option;
        (** This is used in PSC consumer ForwardingRule to control whether the PSC endpoint can be accessed from another region. *)
    attached_extensions : Forwarding_rule_attached_extension.t list option;
        (** Output only. \[Output Only\]. The extensions that are attached to this ForwardingRule. *)
    availability_group : Forwarding_rule_availability_group.t option;
        (** Output only. \[Output Only\] Specifies the load balancing availability group, one of the two that collectively provide high availability.

Specifies the availability group of the forwarding rule. This field is for use by global external passthrough load balancers (load balancing scheme EXTERNAL_PASSTHROUGH) and is set for the child forwarding rules only. The possible values are:

{ul
{- AVAILABILITY_GROUP0: Set for the child forwarding rule that is programmed on the AVAILABILITY_GROUP0 load balancing stack. The child forwarding rule has the same IP protocol, port, and backend service settings as the parent forwarding rule, but has only one of the two IP addresses of the parent forwarding rule, the one with the purpose PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP0.}
{- AVAILABILITY_GROUP1: Set for the child forwarding rule that is programmed on the AVAILABILITY_GROUP1 load balancing stack. The child forwarding rule has the same IP protocol, port and backend service settings as the parent forwarding rule, but has only one of the two IP addresses of the parent forwarding rule, the one with the purposePASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP1.}}

For each global external Passthrough Network Load Balancer forwarding rule (a parent forwarding rule) that you create, Google Cloud generates two output-only child forwarding rules, one forAVAILABILITY_GROUP0 and one forAVAILABILITY_GROUP1. *)
    backend_service : string option;
        (** Identifies the backend service to which the forwarding rule sends traffic.

It is a required field for the following load balancers:

{ul
{- Internal passthrough Network Load Balancers}
{- Backend service-based regional external passthrough Network Load Balancers}
{- Global external passthrough Network Load Balancers}}

It cannot be set by other load balancer types and protocol forwarding rules. *)
    base_forwarding_rule : string option;
        (** Output only. \[Output Only\] The URL for the corresponding base forwarding rule. By base forwarding rule, we mean the forwarding rule that has the same IP address, protocol, and port settings with the current forwarding rule, but without sourceIPRanges specified. Always empty if the current forwarding rule does not have sourceIPRanges specified. *)
    child_forwarding_rules : string list option;
        (** Output only. \[Output Only\] The resource URLs for the child forwarding rules.

Applicable only to the parent forwarding rule of global external passthrough load balancers. This field contains the list of child forwarding rule URLs associated with the parent forwarding rule: one for each availability group. AVAILABILITY_GROUP0 will be the first element, and AVAILABILITY_GROUP1 will be the second element. Refer to theavailabilityGroup field for further details. It cannot be set by any other forwarding rules. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    external_managed_backend_bucket_migration_state :
      Forwarding_rule_external_managed_backend_bucket_migration_state.t option;
        (** Specifies the canary migration state for the backend buckets attached to this forwarding rule. Possible values are PREPARE, TEST_BY_PERCENTAGE, and TEST_ALL_TRAFFIC.

To begin the migration from EXTERNAL to EXTERNAL_MANAGED, the state must be changed to PREPARE. The state must be changed to TEST_ALL_TRAFFIC before the loadBalancingScheme can be changed to EXTERNAL_MANAGED. Optionally, the TEST_BY_PERCENTAGE state can be used to migrate traffic to backend buckets attached to this forwarding rule by percentage using externalManagedBackendBucketMigrationTestingPercentage.

Rolling back a migration requires the states to be set in reverse order. So changing the scheme from EXTERNAL_MANAGED to EXTERNAL requires the state to be set to TEST_ALL_TRAFFIC at the same time. Optionally, the TEST_BY_PERCENTAGE state can be used to migrate some traffic back to EXTERNAL or PREPARE can be used to migrate all traffic back to EXTERNAL. *)
    external_managed_backend_bucket_migration_testing_percentage : float option;
        (** Determines the fraction of requests to backend buckets that should be processed by the global external Application Load Balancer.

The value of this field must be in the range \[0, 100\].

This value can only be set if the loadBalancingScheme in the BackendService is set to EXTERNAL (when using the classic Application Load Balancer) and the migration state is TEST_BY_PERCENTAGE. *)
    fingerprint : string option;
        (** Fingerprint of this resource. A hash of the contents stored in this object. This field is used in optimistic locking. This field will be ignored when inserting a ForwardingRule. Include the fingerprint in patch request to ensure that you do not overwrite changes that were applied from another concurrent request.

To see the latest fingerprint, make a get() request to retrieve a ForwardingRule. *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    ip_collection : string option;
        (** Resource reference of a PublicDelegatedPrefix. The PDP must be a sub-PDP in EXTERNAL_IPV6_FORWARDING_RULE_CREATION mode.

Use one of the following formats to specify a sub-PDP when creating an IPv6 NetLB forwarding rule using BYOIP: Full resource URL, as inhttps://www.googleapis.com/compute/v1/projects/project_id/regions/region/publicDelegatedPrefixes/sub-pdp-name Partial URL, as in:

{ul
{- projects/project_id/regions/region/publicDelegatedPrefixes/sub-pdp-name}
{- regions/region/publicDelegatedPrefixes/sub-pdp-name}} *)
    ip_version : Forwarding_rule_ip_version.t option;
        (** The IP Version that will be used by this forwarding rule.  Valid options are IPV4 or IPV6. *)
    is_mirroring_collector : bool option;
        (** Indicates whether or not this load balancer can be used as a collector for packet mirroring. To prevent mirroring loops, instances behind this load balancer will not have their traffic mirrored even if aPacketMirroring rule applies to them. This can only be set to true for load balancers that have theirloadBalancingScheme set to INTERNAL. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#forwardingRule for forwarding rule resources. Default: [compute#forwardingRule]. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this resource, which is essentially a hash of the labels set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve a ForwardingRule. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels for this resource. These can only be added or modified by thesetLabels method. Each label key/value pair must comply withRFC1035. Label values may be empty. *)
    load_balancing_scheme : Forwarding_rule_load_balancing_scheme.t option;
        (** Specifies the forwarding rule type.

For more information, refer to Forwarding rule product and scheme table. *)
    metadata_filters : Metadata_filter.t list option;
        (** Opaque filter criteria used by load balancer to restrict routing configuration to a limited set of xDS compliant clients. In their xDS requests to load balancer, xDS clients present node metadata. When there is a match, the relevant configuration is made available to those proxies. Otherwise, all the resources (e.g.TargetHttpProxy, UrlMap) referenced by the ForwardingRule are not visible to those proxies.

For each metadataFilter in this list, if itsfilterMatchCriteria is set to MATCH_ANY, at least one of thefilterLabels must match the corresponding label provided in the metadata. If its filterMatchCriteria is set to MATCH_ALL, then all of its filterLabels must match with corresponding labels provided in the metadata. If multiplemetadataFilters are specified, all of them need to be satisfied in order to be considered a match.

metadataFilters specified here will be applifed before those specified in the UrlMap that thisForwardingRule references.

metadataFilters only applies to Loadbalancers that have their loadBalancingScheme set toINTERNAL_SELF_MANAGED. *)
    name : string option;
        (** Name of the resource; provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash.

For Private Service Connect forwarding rules that forward traffic to Google APIs, the forwarding rule name must be a 1-20 characters string with lowercase letters and numbers and must start with a letter.

For global external Passthrough Network Load Balancer forwarding rules, the forwarding rule name must be 1-43 characters long. For each global external Passthrough Network Load Balancer forwarding rule (a parent forwarding rule) that you create, Google Cloud generates two output-only child forwarding rules that are named by concatenating the parent forwarding rule name with the [-ag0] and [-ag1] suffixes, respectively. Refer to theavailabilityGroup field for further details. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    network : string option;
        (** This field is not used for global external load balancing.

For internal passthrough Network Load Balancers, this field identifies the network that the load balanced IP should belong to for this forwarding rule. If the subnetwork is specified, the network of the subnetwork will be used. If neither subnetwork nor this field is specified, the default network will be used.

For Private Service Connect forwarding rules that forward traffic to Google APIs, a network must be provided. *)
    network_tier : Forwarding_rule_network_tier.t option;
        (** This signifies the networking tier used for configuring this load balancer and can only take the following values:PREMIUM, STANDARD.

For regional ForwardingRule, the valid values are PREMIUM andSTANDARD. For GlobalForwardingRule, the valid value isPREMIUM.

If this field is not specified, it is assumed to be PREMIUM. If IPAddress is specified, this value must be equal to the networkTier of the Address. *)
    no_automate_dns_zone : bool option;
        (** This is used in PSC consumer ForwardingRule to control whether it should try to auto-generate a DNS zone or not. Non-PSC forwarding rules do not use this field. Once set, this field is not mutable. *)
    parent_forwarding_rule : string option;
        (** Output only. \[Output Only\] The resource URL for the parent forwarding rule.

Applicable only to the child forwarding rules of global external passthrough load balancers. This field contains the URL of the parent forwarding rule. *)
    port_range : string option;
        (** The ports, portRange, and allPorts fields are mutually exclusive. Only packets addressed to ports in the specified range will be forwarded to the backends configured with this forwarding rule.

The portRange field has the following limitations:

{ul
{- It requires that the forwarding rule IPProtocol be TCP, UDP, or SCTP, and}
{- It's applicable only to the following products: external passthrough Network Load Balancers, internal and external proxy Network Load Balancers, internal and external Application Load Balancers, external protocol forwarding, and Classic VPN.}
{- Some products have restrictions on what ports can be used. See port specifications for details.}}

For external forwarding rules, two or more forwarding rules cannot use the same \[IPAddress, IPProtocol\] pair (specified inIPAddress, IPAddresses, IPProtocol fields) if they have overlapping portRanges.

For internal forwarding rules within the same VPC network, two or more forwarding rules cannot use the same \[IPAddress, IPProtocol\] pair, and cannot have overlapping portRanges.

\@pattern: \\d+(?:-\\d+)? *)
    ports : string list option;
        (** The ports, portRange, and allPorts fields are mutually exclusive. Only packets addressed to ports in the specified range will be forwarded to the backends configured with this forwarding rule.

The ports field has the following limitations:

{ul
{- It requires that the forwarding rule IPProtocol be TCP, UDP, or SCTP, and}
{- It's applicable only to the following products: internal passthrough Network Load Balancers, backend service-based external passthrough Network Load Balancers, and internal protocol forwarding.}
{- You can specify a list of up to five ports by number, separated by commas. The ports can be contiguous or discontiguous.}}

For external forwarding rules, two or more forwarding rules cannot use the same \[IPAddress, IPProtocol\] pair (specified inIPAddress, IPAddresses, IPProtocol fields) if they share at least one port number.

For internal forwarding rules within the same VPC network, two or more forwarding rules cannot use the same \[IPAddress, IPProtocol\] pair if they share at least one port number.

\@pattern: \\d+(?:-\\d+)? *)
    psc_connection_id : int64 option;
        (** \[Output Only\] The PSC connection id of the PSC forwarding rule. *)
    psc_connection_status : Forwarding_rule_psc_connection_status.t option;
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the regional forwarding rule resides. This field is not applicable to global forwarding rules. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource with the resource id. *)
    service_directory_registrations :
      Forwarding_rule_service_directory_registration.t list option;
        (** Service Directory resources to register this forwarding rule with. Currently, only supports a single Service Directory resource. *)
    service_label : string option;
        (** An optional prefix to the service name for this forwarding rule. If specified, the prefix is the first label of the fully qualified service name.

The label must be 1-63 characters long, and comply withRFC1035. Specifically, the label must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash.

This field is only used for internal load balancing. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    service_name : string option;
        (** \[Output Only\] The internal fully qualified service name for this forwarding rule.

This field is only used for internal load balancing. *)
    source_ip_ranges : string list option;
        (** If not empty, this forwarding rule will only forward the traffic when the source IP address matches one of the IP addresses or CIDR ranges set here. Note that a forwarding rule can only have up to 64 source IP ranges, and this field can only be used with a regional forwarding rule whose scheme isEXTERNAL. Each source_ip_range entry should be either an IP address (for example, 1.2.3.4) or a CIDR range (for example, 1.2.3.0/24). *)
    subnetwork : string option;
        (** This field identifies the subnetwork that the load balanced IP should belong to for this forwarding rule, used with internal load balancers and external passthrough Network Load Balancers with IPv6.

If the network specified is in auto subnet mode, this field is optional. However, a subnetwork must be specified if the network is in custom subnet mode or when creating external forwarding rule with IPv6. *)
    target : string option;
        [@ocaml.doc
          "The URL of the target resource to receive the matched traffic.  For \
           regional forwarding rules, this target must be in the same region \
           as the forwarding rule. For global forwarding rules, this target \
           must be a global load balancing resource.\n\n\
           The forwarded traffic must be of a type appropriate to the target \
           object.\n\n\
           {[\n\
          \ -  For load balancers, see the \"Target\" column in [Port \
           specifications](https://cloud.google.com/load-balancing/docs/forwarding-rule-concepts#ip_address_specifications).\n\
          \ -  For Private Service Connect forwarding rules that forward \
           traffic to Google APIs, provide the name of a supported Google API \
           bundle:\n\
          \   \n\
          \  \n\
          \        -  vpc-sc -  APIs that support VPC Service Controls. \n\
          \        -  all-apis - All supported Google APIs. \n\
          \      \n\
          \ \n\
          \ -  For Private Service Connect forwarding rules that forward \
           traffic to managed services, the target must be a service \
           attachment. The target is not mutable once set as a service \
           attachment. \n\
           ]}\n\n\
           The following load balancers cannot set the target field (they \
           should set the backendService field instead):\n\n\
           {ul\n\
           {- Internal passthrough Network Load Balancers}\n\
           {- Backend service-based regional external passthrough Network Load \
           Balancers}\n\
           {- Global external passthrough Network Load Balancers}}"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ip_address:string ->
    ?ip_addresses:string list ->
    ?ip_protocol:Forwarding_rule_ip_protocol.t ->
    ?all_ports:bool ->
    ?allow_global_access:bool ->
    ?allow_psc_global_access:bool ->
    ?attached_extensions:Forwarding_rule_attached_extension.t list ->
    ?availability_group:Forwarding_rule_availability_group.t ->
    ?backend_service:string ->
    ?base_forwarding_rule:string ->
    ?child_forwarding_rules:string list ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?external_managed_backend_bucket_migration_state:
      Forwarding_rule_external_managed_backend_bucket_migration_state.t ->
    ?external_managed_backend_bucket_migration_testing_percentage:float ->
    ?fingerprint:string ->
    ?id:int64 ->
    ?ip_collection:string ->
    ?ip_version:Forwarding_rule_ip_version.t ->
    ?is_mirroring_collector:bool ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?load_balancing_scheme:Forwarding_rule_load_balancing_scheme.t ->
    ?metadata_filters:Metadata_filter.t list ->
    ?name:string ->
    ?network:string ->
    ?network_tier:Forwarding_rule_network_tier.t ->
    ?no_automate_dns_zone:bool ->
    ?parent_forwarding_rule:string ->
    ?port_range:string ->
    ?ports:string list ->
    ?psc_connection_id:int64 ->
    ?psc_connection_status:Forwarding_rule_psc_connection_status.t ->
    ?region:string ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?service_directory_registrations:
      Forwarding_rule_service_directory_registration.t list ->
    ?service_label:string ->
    ?service_name:string ->
    ?source_ip_ranges:string list ->
    ?subnetwork:string ->
    ?target:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Forwarding_rule_list_warning_code *)
module Forwarding_rule_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Forwarding_rule_list_warning.t}.

@canonical Gcloud_compute_v1.Forwarding_rule_list_warning_data_item *)
module Forwarding_rule_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Forwarding_rule_list_warning *)
module Forwarding_rule_list_warning : sig
  type t = {
    code : Forwarding_rule_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Forwarding_rule_list_warning_data_item.t list option;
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
    ?code:Forwarding_rule_list_warning_code.t ->
    ?data:Forwarding_rule_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of ForwardingRule resources.

@canonical Gcloud_compute_v1.Forwarding_rule_list *)
module Forwarding_rule_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Forwarding_rule.t list option;
        (** A list of ForwardingRule resources. *)
    kind : string option;
        (** Output only. Type of resource. Default: [compute#forwardingRuleList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Forwarding_rule_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Forwarding_rule.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Forwarding_rule_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

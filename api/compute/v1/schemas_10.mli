(** Schemas (part 10): see {!Gcloud_compute_v1}. *)

(** The direction in which this rule applies.

@canonical Gcloud_compute_v1.Firewall_policy_rule_direction *)
module Firewall_policy_rule_direction : sig
  type t =
    | EGRESS
    | INGRESS
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Network context of the traffic destination. Allowed values are:

{[
 - UNSPECIFIED
 - INTERNET
 - NON_INTERNET
]}

@canonical Gcloud_compute_v1.Firewall_policy_rule_matcher_dest_network_context *)
module Firewall_policy_rule_matcher_dest_network_context : sig
  type t =
    | INTERNET
    | INTRA_VPC
    | NON_INTERNET
    | UNSPECIFIED
    | VPC_NETWORKS
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Network type of the traffic destination. Allowed values are:

{[
 - UNSPECIFIED
 - INTERNET
 - NON_INTERNET
]}

@canonical Gcloud_compute_v1.Firewall_policy_rule_matcher_dest_network_type *)
module Firewall_policy_rule_matcher_dest_network_type : sig
  type t =
    | INTERNET
    | INTRA_VPC
    | NON_INTERNET
    | UNSPECIFIED
    | VPC_NETWORKS
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [layer4Configs] member of {!Gcloud_compute_v1.Firewall_policy_rule_matcher.t}.

@canonical Gcloud_compute_v1.Firewall_policy_rule_matcher_layer4_config *)
module Firewall_policy_rule_matcher_layer4_config : sig
  type t = {
    ip_protocol : string option;
        (** The IP protocol to which this rule applies. The protocol type is required when creating a firewall rule. This value can either be one of the following well known protocol strings (tcp,udp, icmp, esp,ah, ipip, sctp), or the IP protocol number. *)
    ports : string list option;
        [@ocaml.doc
          "An optional list of ports to which this rule applies. This field is \
           only applicable for UDP or TCP protocol. Each entry must be either \
           an integer or a range. If not specified, this rule applies to \
           connections through any port.\n\n\
           Example inputs include: \\[\"22\"\\],\\[\"80\",\"443\"\\], and \
           \\[\"12345-12349\"\\]."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ip_protocol:string -> ?ports:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Network context of the traffic source. Allowed values are:

{[
 - UNSPECIFIED
 - INTERNET
 - INTRA_VPC
 - NON_INTERNET
 - VPC_NETWORKS
]}

@canonical Gcloud_compute_v1.Firewall_policy_rule_matcher_src_network_context *)
module Firewall_policy_rule_matcher_src_network_context : sig
  type t =
    | INTERNET
    | INTRA_VPC
    | NON_INTERNET
    | UNSPECIFIED
    | VPC_NETWORKS
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Network type of the traffic source. Allowed values are:

{[
 - UNSPECIFIED
 - INTERNET
 - INTRA_VPC
 - NON_INTERNET
 - VPC_NETWORKS
]}

@canonical Gcloud_compute_v1.Firewall_policy_rule_matcher_src_network_type *)
module Firewall_policy_rule_matcher_src_network_type : sig
  type t =
    | INTERNET
    | INTRA_VPC
    | NON_INTERNET
    | UNSPECIFIED
    | VPC_NETWORKS
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] State of the secure tag, either [EFFECTIVE] or [INEFFECTIVE]. A secure tag is [INEFFECTIVE] when it is deleted or its network is deleted.

@canonical Gcloud_compute_v1.Firewall_policy_rule_secure_tag_state *)
module Firewall_policy_rule_secure_tag_state : sig
  type t =
    | EFFECTIVE
    | INEFFECTIVE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [srcSecureTags] member of {!Gcloud_compute_v1.Firewall_policy_rule_matcher.t}.

@canonical Gcloud_compute_v1.Firewall_policy_rule_secure_tag *)
module Firewall_policy_rule_secure_tag : sig
  type t = {
    name : string option;
        (** Name of the secure tag, created with TagManager's TagValue API. Pattern: [tagValues/[0-9]+]. *)
    state : Firewall_policy_rule_secure_tag_state.t option;
        (** Output only. \[Output Only\] State of the secure tag, either [EFFECTIVE] or [INEFFECTIVE]. A secure tag is [INEFFECTIVE] when it is deleted or its network is deleted. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string -> ?state:Firewall_policy_rule_secure_tag_state.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a match condition that incoming traffic is evaluated against. Exactly one field must be specified.

@canonical Gcloud_compute_v1.Firewall_policy_rule_matcher *)
module Firewall_policy_rule_matcher : sig
  type t = {
    dest_address_groups : string list option;
        (** Address groups which should be matched against the traffic destination. Maximum number of destination address groups is 10. *)
    dest_fqdns : string list option;
        (** Fully Qualified Domain Name (FQDN) which should be matched against traffic destination. Maximum number of destination fqdn allowed is 100. *)
    dest_ip_ranges : string list option;
        (** CIDR IP address range. Maximum number of destination CIDR IP ranges allowed is 5000. *)
    dest_network_context :
      Firewall_policy_rule_matcher_dest_network_context.t option;
        (** Network context of the traffic destination. Allowed values are:

{[
 - UNSPECIFIED
 - INTERNET
 - NON_INTERNET
]} *)
    dest_network_type : Firewall_policy_rule_matcher_dest_network_type.t option;
        (** Network type of the traffic destination. Allowed values are:

{[
 - UNSPECIFIED
 - INTERNET
 - NON_INTERNET
]} *)
    dest_region_codes : string list option;
        [@ocaml.doc
          "Region codes whose IP addresses will be used to match for \
           destination of traffic. Should be specified as 2 letter country \
           code defined as per ISO 3166 alpha-2 country codes. ex.\"US\" \
           Maximum number of dest region codes allowed is 5000."]
    dest_threat_intelligences : string list option;
        (** Names of Network Threat Intelligence lists. The IPs in these lists will be matched against traffic destination. *)
    layer4_configs : Firewall_policy_rule_matcher_layer4_config.t list option;
        (** Pairs of IP protocols and ports that the rule should match. *)
    src_address_groups : string list option;
        (** Address groups which should be matched against the traffic source. Maximum number of source address groups is 10. *)
    src_fqdns : string list option;
        (** Fully Qualified Domain Name (FQDN) which should be matched against traffic source. Maximum number of source fqdn allowed is 100. *)
    src_ip_ranges : string list option;
        (** CIDR IP address range. Maximum number of source CIDR IP ranges allowed is 5000. *)
    src_network_context :
      Firewall_policy_rule_matcher_src_network_context.t option;
        (** Network context of the traffic source. Allowed values are:

{[
 - UNSPECIFIED
 - INTERNET
 - INTRA_VPC
 - NON_INTERNET
 - VPC_NETWORKS
]} *)
    src_network_type : Firewall_policy_rule_matcher_src_network_type.t option;
        (** Network type of the traffic source. Allowed values are:

{[
 - UNSPECIFIED
 - INTERNET
 - INTRA_VPC
 - NON_INTERNET
 - VPC_NETWORKS
]} *)
    src_networks : string list option;
        (** Networks of the traffic source. It can be either a full or partial url. *)
    src_region_codes : string list option;
        [@ocaml.doc
          "Region codes whose IP addresses will be used to match for source of \
           traffic. Should be specified as 2 letter country code defined as \
           per ISO 3166 alpha-2 country codes. ex.\"US\" Maximum number of \
           source region codes allowed is 5000."]
    src_secure_tags : Firewall_policy_rule_secure_tag.t list option;
        (** List of secure tag values, which should be matched at the source of the traffic. For INGRESS rule, if all the srcSecureTag are INEFFECTIVE, and there is no srcIpRange, this rule will be ignored. Maximum number of source tag values allowed is 256. *)
    src_threat_intelligences : string list option;
        (** Names of Network Threat Intelligence lists. The IPs in these lists will be matched against traffic source. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dest_address_groups:string list ->
    ?dest_fqdns:string list ->
    ?dest_ip_ranges:string list ->
    ?dest_network_context:Firewall_policy_rule_matcher_dest_network_context.t ->
    ?dest_network_type:Firewall_policy_rule_matcher_dest_network_type.t ->
    ?dest_region_codes:string list ->
    ?dest_threat_intelligences:string list ->
    ?layer4_configs:Firewall_policy_rule_matcher_layer4_config.t list ->
    ?src_address_groups:string list ->
    ?src_fqdns:string list ->
    ?src_ip_ranges:string list ->
    ?src_network_context:Firewall_policy_rule_matcher_src_network_context.t ->
    ?src_network_type:Firewall_policy_rule_matcher_src_network_type.t ->
    ?src_networks:string list ->
    ?src_region_codes:string list ->
    ?src_secure_tags:Firewall_policy_rule_secure_tag.t list ->
    ?src_threat_intelligences:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Target types of the firewall policy rule. Default value is INSTANCES.

@canonical Gcloud_compute_v1.Firewall_policy_rule_target_type *)
module Firewall_policy_rule_target_type : sig
  type t =
    | INSTANCES
    | INTERNAL_MANAGED_LB
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a rule that describes one or more match conditions along with the action to be taken when traffic matches this condition (allow or deny).

@canonical Gcloud_compute_v1.Firewall_policy_rule *)
module Firewall_policy_rule : sig
  type t = {
    action : string option;
        [@ocaml.doc
          "The Action to perform when the client connection triggers the rule. \
           Valid actions for firewall rules are: \"allow\", \"deny\", \
           \"apply_security_profile_group\" and \"goto_next\" ( \
           \"apply_security_profile_group\" can be specified only for global \
           network firewall policies or hierarchical firewall policies). Valid \
           actions for packet mirroring rules are: \"mirror\", \
           \"do_not_mirror\" and \"goto_next\"."]
    description : string option;
        (** An optional description for this resource. *)
    direction : Firewall_policy_rule_direction.t option;
        (** The direction in which this rule applies. *)
    disabled : bool option;
        (** Denotes whether the firewall policy rule is disabled. When set to true, the firewall policy rule is not enforced and traffic behaves as if it did not exist. If this is unspecified, the firewall policy rule will be enabled. *)
    enable_logging : bool option;
        [@ocaml.doc
          "Denotes whether to enable logging for a particular rule. If logging \
           is enabled, logs will be exported to the configured export \
           destination in Stackdriver. Logs may be exported to BigQuery or \
           Pub/Sub. Note: you cannot enable logging on \"goto_next\" rules."]
    kind : string option;
        (** Output only. \[Output only\] Type of the resource. Returnscompute#firewallPolicyRule for firewall rules andcompute#packetMirroringRule for packet mirroring rules. Default: [compute#firewallPolicyRule]. *)
    match_ : Firewall_policy_rule_matcher.t option;
        (** A match condition that incoming traffic is evaluated against. If it evaluates to true, the corresponding 'action' is enforced. *)
    priority : int option;
        (** An integer indicating the priority of a rule in the list. The priority must be a positive value between 0 and 2147483647. Rules are evaluated from highest to lowest priority where 0 is the highest priority and 2147483647 is the lowest priority. *)
    rule_name : string option;
        (** An optional name for the rule. This field is not a unique identifier and can be updated. *)
    rule_tuple_count : int option;
        (** Output only. \[Output Only\] Calculation of the complexity of a single firewall policy rule. *)
    security_profile_group : string option;
        (** A fully-qualified URL of a SecurityProfileGroup resource instance. Example: https://networksecurity.googleapis.com/v1/projects/\{project\}/locations/\{location\}/securityProfileGroups/my-security-profile-group Must be specified if action is one of 'apply_security_profile_group' or 'mirror'. Cannot be specified for other actions. Can be specified only for global network firewall policies or hierarchical firewall policies. *)
    target_forwarding_rules : string list option;
        (** A list of forwarding rules to which this rule applies. This field allows you to control which load balancers get this rule. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/global/forwardingRules/forwardingRule
 - https://www.googleapis.com/compute/v1/projects/project/regions/region/forwardingRules/forwardingRule
 - projects/project/global/
 forwardingRules/forwardingRule
 - projects/project/regions/region/forwardingRules/
 forwardingRule
]} *)
    target_resources : string list option;
        (** A list of network resource URLs to which this rule applies.  This field allows you to control which network's VMs get this rule.  If this field is left blank, all VMs within the organization will receive the rule. *)
    target_secure_tags : Firewall_policy_rule_secure_tag.t list option;
        (** A list of secure tags that controls which instances the firewall rule applies to. If targetSecureTag are specified, then the firewall rule applies only to instances in the VPC network that have one of those EFFECTIVE secure tags, if all the target_secure_tag are in INEFFECTIVE state, then this rule will be ignored.targetSecureTag may not be set at the same time astargetServiceAccounts. If neither targetServiceAccounts nortargetSecureTag are specified, the firewall rule applies to all instances on the specified network. Maximum number of target label tags allowed is 256. *)
    target_service_accounts : string list option;
        (** A list of service accounts indicating the sets of instances that are applied with this rule. *)
    target_type : Firewall_policy_rule_target_type.t option;
        (** Target types of the firewall policy rule. Default value is INSTANCES. *)
    tls_inspect : bool option;
        (** Boolean flag indicating if the traffic should be TLS decrypted. Can be set only if action = 'apply_security_profile_group' and cannot be set for other actions. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?action:string ->
    ?description:string ->
    ?direction:Firewall_policy_rule_direction.t ->
    ?disabled:bool ->
    ?enable_logging:bool ->
    ?kind:string ->
    ?match_:Firewall_policy_rule_matcher.t ->
    ?priority:int ->
    ?rule_name:string ->
    ?rule_tuple_count:int ->
    ?security_profile_group:string ->
    ?target_forwarding_rules:string list ->
    ?target_resources:string list ->
    ?target_secure_tags:Firewall_policy_rule_secure_tag.t list ->
    ?target_service_accounts:string list ->
    ?target_type:Firewall_policy_rule_target_type.t ->
    ?tls_inspect:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

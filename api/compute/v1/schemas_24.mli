(** Schemas (part 24): see {!Gcloud_compute_v1}. *)

(** Type of the [allowed] member of {!Gcloud_compute_v1.Firewall.t}.

@canonical Gcloud_compute_v1.Firewall_allowed_item *)
module Firewall_allowed_item : sig
  type t = {
    ip_protocol : string option;
        (** The IP protocol to which this rule applies. The protocol type is required when creating a firewall rule. This value can either be one of the following well known protocol strings (tcp, udp,icmp, esp, ah, ipip,sctp) or the IP protocol number. *)
    ports : string list option;
        [@ocaml.doc
          "An optional list of ports to which this rule applies. This field is \
           only applicable for the UDP or TCP protocol. Each entry must be \
           either an integer or a range. If not specified, this rule applies \
           to connections through any port.\n\n\
           Example inputs include: \\[\"22\"\\], \\[\"80\",\"443\"\\], and \
           \\[\"12345-12349\"\\]."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ip_protocol:string -> ?ports:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [denied] member of {!Gcloud_compute_v1.Firewall.t}.

@canonical Gcloud_compute_v1.Firewall_denied_item *)
module Firewall_denied_item : sig
  type t = {
    ip_protocol : string option;
        (** The IP protocol to which this rule applies. The protocol type is required when creating a firewall rule. This value can either be one of the following well known protocol strings (tcp, udp,icmp, esp, ah, ipip,sctp) or the IP protocol number. *)
    ports : string list option;
        [@ocaml.doc
          "An optional list of ports to which this rule applies. This field is \
           only applicable for the UDP or TCP protocol. Each entry must be \
           either an integer or a range. If not specified, this rule applies \
           to connections through any port.\n\n\
           Example inputs include: \\[\"22\"\\], \\[\"80\",\"443\"\\], and \
           \\[\"12345-12349\"\\]."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ip_protocol:string -> ?ports:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Direction of traffic to which this firewall applies, either [INGRESS] or [EGRESS]. The default is [INGRESS]. For [EGRESS] traffic, you cannot specify the sourceTags fields.

@canonical Gcloud_compute_v1.Firewall_direction *)
module Firewall_direction : sig
  type t =
    | EGRESS  (** Indicates that firewall should apply to outgoing traffic. *)
    | INGRESS  (** Indicates that firewall should apply to incoming traffic. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** This field can only be specified for a particular firewall rule if logging is enabled for that rule. This field denotes whether to include or exclude metadata for firewall logs.

@canonical Gcloud_compute_v1.Firewall_log_config_metadata *)
module Firewall_log_config_metadata : sig
  type t =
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

(** The available logging options for a firewall rule.

@canonical Gcloud_compute_v1.Firewall_log_config *)
module Firewall_log_config : sig
  type t = {
    enable : bool option;
        (** This field denotes whether to enable logging for a particular firewall rule. *)
    metadata : Firewall_log_config_metadata.t option;
        (** This field can only be specified for a particular firewall rule if logging is enabled for that rule. This field denotes whether to include or exclude metadata for firewall logs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enable:bool -> ?metadata:Firewall_log_config_metadata.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Additional firewall parameters.

@canonical Gcloud_compute_v1.Firewall_params *)
module Firewall_params : sig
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

(** Represents a Firewall Rule resource.

Firewall rules allow or deny ingress traffic to, and egress traffic from your instances. For more information, readFirewall rules.

@canonical Gcloud_compute_v1.Firewall *)
module Firewall : sig
  type t = {
    allowed : Firewall_allowed_item.t list option;
        (** The list of ALLOW rules specified by this firewall. Each rule specifies a protocol and port-range tuple that describes a permitted connection. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    denied : Firewall_denied_item.t list option;
        (** The list of DENY rules specified by this firewall. Each rule specifies a protocol and port-range tuple that describes a denied connection. *)
    description : string option;
        (** An optional description of this resource. Provide this field when you create the resource. *)
    destination_ranges : string list option;
        (** If destination ranges are specified, the firewall rule applies only to traffic that has destination IP address in these ranges. These ranges must be expressed inCIDR format. Both IPv4 and IPv6 are supported. *)
    direction : Firewall_direction.t option;
        (** Direction of traffic to which this firewall applies, either [INGRESS] or [EGRESS]. The default is [INGRESS]. For [EGRESS] traffic, you cannot specify the sourceTags fields. *)
    disabled : bool option;
        (** Denotes whether the firewall rule is disabled. When set to true, the firewall rule is not enforced and the network behaves as if it did not exist. If this is unspecified, the firewall rule will be enabled. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#firewall for firewall rules. Default: [compute#firewall]. *)
    log_config : Firewall_log_config.t option;
        (** This field denotes the logging options for a particular firewall rule. If logging is enabled, logs will be exported to Cloud Logging. *)
    name : string option;
        (** Name of the resource; provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?]. The first character must be a lowercase letter, and all following characters (except for the last character) must be a dash, lowercase letter, or digit. The last character must be a lowercase letter or digit. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    network : string option;
        (** URL of the network resource for this firewall rule. If not specified when creating a firewall rule, the default network is used:

global/networks/default

If you choose to specify this field, you can specify the network as a full or partial URL. For example, the following are all valid URLs:

{ul
{- https://www.googleapis.com/compute/v1/projects/myproject/global/networks/my-network}
{- projects/myproject/global/networks/my-network}
{- global/networks/default}} *)
    params : Firewall_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    priority : int option;
        (** Priority for this rule. This is an integer between [0] and [65535], both inclusive. The default value is [1000]. Relative priorities determine which rule takes effect if multiple rules apply. Lower values indicate higher priority. For example, a rule with priority [0] has higher precedence than a rule with priority [1]. DENY rules take precedence over ALLOW rules if they have equal priority. Note that VPC networks have implied rules with a priority of [65535]. To avoid conflicts with the implied rules, use a priority number less than [65535]. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    source_ranges : string list option;
        (** If source ranges are specified, the firewall rule applies only to traffic that has a source IP address in these ranges. These ranges must be expressed inCIDR format. One or both of sourceRanges and sourceTags may be set. If both fields are set, the rule applies to traffic that has a source IP address within sourceRanges OR a source IP from a resource with a matching tag listed in thesourceTags field. The connection does not need to match both fields for the rule to apply. Both IPv4 and IPv6 are supported. *)
    source_service_accounts : string list option;
        (** If source service accounts are specified, the firewall rules apply only to traffic originating from an instance with a service account in this list. Source service accounts cannot be used to control traffic to an instance's external IP address because service accounts are associated with an instance, not an IP address.sourceRanges can be set at the same time assourceServiceAccounts. If both are set, the firewall applies to traffic that has a source IP address within the sourceRanges OR a source IP that belongs to an instance with service account listed insourceServiceAccount. The connection does not need to match both fields for the firewall to apply.sourceServiceAccounts cannot be used at the same time assourceTags or targetTags. *)
    source_tags : string list option;
        (** If source tags are specified, the firewall rule applies only to traffic with source IPs that match the primary network interfaces of VM instances that have the tag and are in the same VPC network. Source tags cannot be used to control traffic to an instance's external IP address, it only applies to traffic between instances in the same virtual network. Because tags are associated with instances, not IP addresses. One or both of sourceRanges and sourceTags may be set. If both fields are set, the firewall applies to traffic that has a source IP address within sourceRanges OR a source IP from a resource with a matching tag listed in the sourceTags field. The connection does not need to match both fields for the firewall to apply. *)
    target_service_accounts : string list option;
        (** A list of service accounts indicating sets of instances located in the network that may make network connections as specified inallowed\[\].targetServiceAccounts cannot be used at the same time astargetTags or sourceTags. If neither targetServiceAccounts nor targetTags are specified, the firewall rule applies to all instances on the specified network. *)
    target_tags : string list option;
        (** A list of tags that controls which instances the firewall rule applies to. If targetTags are specified, then the firewall rule applies only to instances in the VPC network that have one of those tags. If no targetTags are specified, the firewall rule applies to all instances on the specified network. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allowed:Firewall_allowed_item.t list ->
    ?creation_timestamp:string ->
    ?denied:Firewall_denied_item.t list ->
    ?description:string ->
    ?destination_ranges:string list ->
    ?direction:Firewall_direction.t ->
    ?disabled:bool ->
    ?id:int64 ->
    ?kind:string ->
    ?log_config:Firewall_log_config.t ->
    ?name:string ->
    ?network:string ->
    ?params:Firewall_params.t ->
    ?priority:int ->
    ?self_link:string ->
    ?source_ranges:string list ->
    ?source_service_accounts:string list ->
    ?source_tags:string list ->
    ?target_service_accounts:string list ->
    ?target_tags:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

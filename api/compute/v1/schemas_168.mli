(** Schemas (part 168): see {!Gcloud_compute_v1}. *)

(**/**)

module Firewall = Schemas_24.Firewall
module Firewall_policy_rule = Schemas_10.Firewall_policy_rule

(**/**)

(** Output only. \[Output Only\] The type of the firewall policy. Can be one of HIERARCHY, NETWORK, NETWORK_REGIONAL, SYSTEM_GLOBAL, SYSTEM_REGIONAL.

@canonical Gcloud_compute_v1.Region_network_firewall_policies_get_effective_firewalls_response_effective_firewall_policy_type *)
module
  Region_network_firewall_policies_get_effective_firewalls_response_effective_firewall_policy_type : sig
  type t =
    | HIERARCHY
    | NETWORK
    | NETWORK_REGIONAL
    | SYSTEM_GLOBAL
    | SYSTEM_REGIONAL
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [firewallPolicys] member of {!Gcloud_compute_v1.Region_network_firewall_policies_get_effective_firewalls_response.t}.

@canonical Gcloud_compute_v1.Region_network_firewall_policies_get_effective_firewalls_response_effective_firewall_policy *)
module
  Region_network_firewall_policies_get_effective_firewalls_response_effective_firewall_policy : sig
  type t = {
    display_name : string option;
        (** Output only. \[Output Only\] The display name of the firewall policy. *)
    name : string option;
        (** Output only. \[Output Only\] The name of the firewall policy. *)
    packet_mirroring_rules : Firewall_policy_rule.t list option;
        (** Output only. \[Output only\] The packet mirroring rules that apply to the network. *)
    priority : int option;
        (** Output only. \[Output only\] Priority of firewall policy association. Not applicable for type=HIERARCHY. *)
    rules : Firewall_policy_rule.t list option;
        (** Output only. \[Output only\] The rules that apply to the network. *)
    type_ :
      Region_network_firewall_policies_get_effective_firewalls_response_effective_firewall_policy_type
      .t
      option;
        (** Output only. \[Output Only\] The type of the firewall policy. Can be one of HIERARCHY, NETWORK, NETWORK_REGIONAL, SYSTEM_GLOBAL, SYSTEM_REGIONAL. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?display_name:string ->
    ?name:string ->
    ?packet_mirroring_rules:Firewall_policy_rule.t list ->
    ?priority:int ->
    ?rules:Firewall_policy_rule.t list ->
    ?type_:
      Region_network_firewall_policies_get_effective_firewalls_response_effective_firewall_policy_type
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Region_network_firewall_policies_get_effective_firewalls_response *)
module Region_network_firewall_policies_get_effective_firewalls_response : sig
  type t = {
    firewall_policys :
      Region_network_firewall_policies_get_effective_firewalls_response_effective_firewall_policy
      .t
      list
      option;
        (** Output only. \[Output only\] Effective firewalls from firewall policy. It applies to Regional Network Firewall Policies in the specified region, Global Network Firewall Policies and Hierachial Firewall Policies which are associated with the network. *)
    firewalls : Firewall.t list option;
        (** Effective firewalls on the network. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?firewall_policys:
      Region_network_firewall_policies_get_effective_firewalls_response_effective_firewall_policy
      .t
      list ->
    ?firewalls:Firewall.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

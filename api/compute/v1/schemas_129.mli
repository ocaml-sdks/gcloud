(** Schemas (part 129): see {!Gcloud_compute_v1}. *)

(**/**)

module Firewall = Schemas_24.Firewall
module Firewall_policy_rule = Schemas_10.Firewall_policy_rule

(**/**)

(** The type of the peering route.

@canonical Gcloud_compute_v1.Exchanged_peering_route_type *)
module Exchanged_peering_route_type : sig
  type t =
    | DYNAMIC_PEERING_ROUTE  (** For routes exported from local network. *)
    | STATIC_PEERING_ROUTE  (** The peering route. *)
    | SUBNET_PEERING_ROUTE
        (** The peering route corresponding to subnetwork range. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Exchanged_peering_routes_list.t}.

@canonical Gcloud_compute_v1.Exchanged_peering_route *)
module Exchanged_peering_route : sig
  type t = {
    dest_range : string option;  (** The destination range of the route. *)
    imported : bool option;
        (** True if the peering route has been imported from a peer. The actual import happens if the field networkPeering.importCustomRoutes is true for this network, and networkPeering.exportCustomRoutes is true for the peer network, and the import does not result in a route conflict. *)
    next_hop_region : string option;
        (** The region of peering route next hop, only applies to dynamic routes. *)
    priority : int option;  (** The priority of the peering route. *)
    type_ : Exchanged_peering_route_type.t option;
        (** The type of the peering route. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dest_range:string ->
    ?imported:bool ->
    ?next_hop_region:string ->
    ?priority:int ->
    ?type_:Exchanged_peering_route_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Exchanged_peering_routes_list_warning_code *)
module Exchanged_peering_routes_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Exchanged_peering_routes_list_warning.t}.

@canonical Gcloud_compute_v1.Exchanged_peering_routes_list_warning_data_item *)
module Exchanged_peering_routes_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Exchanged_peering_routes_list_warning *)
module Exchanged_peering_routes_list_warning : sig
  type t = {
    code : Exchanged_peering_routes_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Exchanged_peering_routes_list_warning_data_item.t list option;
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
    ?code:Exchanged_peering_routes_list_warning_code.t ->
    ?data:Exchanged_peering_routes_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Exchanged_peering_routes_list *)
module Exchanged_peering_routes_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Exchanged_peering_route.t list option;
        (** A list of ExchangedPeeringRoute resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#exchangedPeeringRoutesList for exchanged peering routes lists. Default: [compute#exchangedPeeringRoutesList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Exchanged_peering_routes_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Exchanged_peering_route.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Exchanged_peering_routes_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The network firewall policy enforcement order. Can be either AFTER_CLASSIC_FIREWALL or BEFORE_CLASSIC_FIREWALL. Defaults to AFTER_CLASSIC_FIREWALL if the field is not specified.

@canonical Gcloud_compute_v1.Network_network_firewall_policy_enforcement_order *)
module Network_network_firewall_policy_enforcement_order : sig
  type t =
    | AFTER_CLASSIC_FIREWALL
    | BEFORE_CLASSIC_FIREWALL
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Additional network parameters.

@canonical Gcloud_compute_v1.Network_params *)
module Network_params : sig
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

(** The status of the delete request.

@canonical Gcloud_compute_v1.Network_peering_connection_status_consensus_state_delete_status *)
module Network_peering_connection_status_consensus_state_delete_status : sig
  type t =
    | DELETE_ACKNOWLEDGED
        (** Both network admins have agreed this consensus peering connection can be deleted. *)
    | DELETE_STATUS_UNSPECIFIED
    | LOCAL_CANCEL_REQUESTED
        (** The local network admin requested to cancel their delete request after DELETE_ACKNOWLEDGED. *)
    | LOCAL_DELETE_REQUESTED
        (** Network admin has requested deletion of this peering connection. *)
    | PEER_CANCEL_REQUESTED
        (** The peer network admin requested to cancel their delete request after DELETE_ACKNOWLEDGED. *)
    | PEER_DELETE_REQUESTED
        (** The peer network admin has requested deletion of this peering connection. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The status of the update request.

@canonical Gcloud_compute_v1.Network_peering_connection_status_consensus_state_update_status *)
module Network_peering_connection_status_consensus_state_update_status : sig
  type t =
    | IN_SYNC
        (** No pending configuration update proposals to the  peering connection. *)
    | PENDING_LOCAL_ACKNOWLEDMENT
        (** The peer network admin has made an updatePeering call. The change is awaiting acknowledgment from this peering's network admin. *)
    | PENDING_PEER_ACKNOWLEDGEMENT
        (** The local network admin has made an updatePeering call. The change is awaiting acknowledgment from the peer network admin. *)
    | UPDATE_STATUS_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The status of update/delete for a consensus peering connection. Only set when connection_status.update_strategy isCONSENSUS or a network peering is proposing to update the strategy to CONSENSUS.

@canonical Gcloud_compute_v1.Network_peering_connection_status_consensus_state *)
module Network_peering_connection_status_consensus_state : sig
  type t = {
    delete_status :
      Network_peering_connection_status_consensus_state_delete_status.t option;
        (** The status of the delete request. *)
    update_status :
      Network_peering_connection_status_consensus_state_update_status.t option;
        (** The status of the update request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?delete_status:
      Network_peering_connection_status_consensus_state_delete_status.t ->
    ?update_status:
      Network_peering_connection_status_consensus_state_update_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Which IP version(s) of traffic and routes are being imported or exported between peer networks.

@canonical Gcloud_compute_v1.Network_peering_connection_status_traffic_configuration_stack_type *)
module Network_peering_connection_status_traffic_configuration_stack_type : sig
  type t =
    | IPV4_IPV6
        (** This Peering will allow IPv4 traffic and routes to be exchanged. Additionally if the matching peering is IPV4_IPV6, IPv6 traffic and routes will be exchanged as well. *)
    | IPV4_ONLY
        (** This Peering will only allow IPv4 traffic and routes to be exchanged, even if the matching peering is IPV4_IPV6. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [trafficConfiguration] member of {!Gcloud_compute_v1.Network_peering_connection_status.t}.

@canonical Gcloud_compute_v1.Network_peering_connection_status_traffic_configuration *)
module Network_peering_connection_status_traffic_configuration : sig
  type t = {
    export_custom_routes_to_peer : bool option;
        (** Whether custom routes are being exported to the peer network. *)
    export_subnet_routes_with_public_ip_to_peer : bool option;
        (** Whether subnet routes with public IP ranges are being exported to the peer network. *)
    import_custom_routes_from_peer : bool option;
        (** Whether custom routes are being imported from the peer network. *)
    import_subnet_routes_with_public_ip_from_peer : bool option;
        (** Whether subnet routes with public IP ranges are being imported from the peer network. *)
    stack_type :
      Network_peering_connection_status_traffic_configuration_stack_type.t
      option;
        (** Which IP version(s) of traffic and routes are being imported or exported between peer networks. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?export_custom_routes_to_peer:bool ->
    ?export_subnet_routes_with_public_ip_to_peer:bool ->
    ?import_custom_routes_from_peer:bool ->
    ?import_subnet_routes_with_public_ip_from_peer:bool ->
    ?stack_type:
      Network_peering_connection_status_traffic_configuration_stack_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The update strategy determines the update/delete semantics for this peering connection.

@canonical Gcloud_compute_v1.Network_peering_connection_status_update_strategy *)
module Network_peering_connection_status_update_strategy : sig
  type t =
    | CONSENSUS
        (** Updates are reflected in the local peering but aren't applied to the peering connection until a complementary change is made to the matching peering. To delete a peering with the consensus update strategy, both the peerings must request the deletion of the peering before the peering can be deleted. *)
    | INDEPENDENT
        (** In this mode, changes to the peering configuration can be unilaterally altered by changing either side of the peering. This is the default value if the field is unspecified. *)
    | UNSPECIFIED
        (** Peerings with update strategy UNSPECIFIED are created with update strategy INDEPENDENT. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] Describes the state of a peering connection, not just the local peering. This field provides information about the effective settings for the connection as a whole, including pending delete/update requests for CONSENSUS peerings.

@canonical Gcloud_compute_v1.Network_peering_connection_status *)
module Network_peering_connection_status : sig
  type t = {
    consensus_state :
      Network_peering_connection_status_consensus_state.t option;
        (** The consensus state contains information about the status of update and delete for a consensus peering connection. *)
    traffic_configuration :
      Network_peering_connection_status_traffic_configuration.t option;
        (** The active connectivity settings for the peering connection based on the settings of the network peerings. *)
    update_strategy : Network_peering_connection_status_update_strategy.t option;
        (** The update strategy determines the update/delete semantics for this peering connection. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?consensus_state:Network_peering_connection_status_consensus_state.t ->
    ?traffic_configuration:
      Network_peering_connection_status_traffic_configuration.t ->
    ?update_strategy:Network_peering_connection_status_update_strategy.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Which IP version(s) of traffic and routes are allowed to be imported or exported between peer networks. The default value is IPV4_ONLY.

@canonical Gcloud_compute_v1.Network_peering_stack_type *)
module Network_peering_stack_type : sig
  type t =
    | IPV4_IPV6
        (** This Peering will allow IPv4 traffic and routes to be exchanged. Additionally if the matching peering is IPV4_IPV6, IPv6 traffic and routes will be exchanged as well. *)
    | IPV4_ONLY
        (** This Peering will only allow IPv4 traffic and routes to be exchanged, even if the matching peering is IPV4_IPV6. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] State for the peering.

@canonical Gcloud_compute_v1.Network_peering_state *)
module Network_peering_state : sig
  type t =
    | ACTIVE  (** Matching configuration exists on the peer. *)
    | INACTIVE
        (** There is no matching configuration on the peer, including the case when peer does not exist. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The update strategy determines the semantics for updates and deletes to the peering connection configuration.

@canonical Gcloud_compute_v1.Network_peering_update_strategy *)
module Network_peering_update_strategy : sig
  type t =
    | CONSENSUS
        (** Updates are reflected in the local peering but aren't applied to the peering connection until a complementary change is made to the matching peering. To delete a peering with the consensus update strategy, both the peerings must request the deletion of the peering before the peering can be deleted. *)
    | INDEPENDENT
        (** In this mode, changes to the peering configuration can be unilaterally altered by changing either side of the peering. This is the default value if the field is unspecified. *)
    | UNSPECIFIED
        (** Peerings with update strategy UNSPECIFIED are created with update strategy INDEPENDENT. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A network peering attached to a network resource. The message includes the peering name, peer network, peering state, and a flag indicating whether Google Compute Engine should automatically create routes for the peering.

@canonical Gcloud_compute_v1.Network_peering *)
module Network_peering : sig
  type t = {
    auto_create_routes : bool option;
        (** This field will be deprecated soon. Use theexchange_subnet_routes field instead. Indicates whether full mesh connectivity is created and managed automatically between peered networks. Currently this field should always be true since Google Compute Engine will automatically create and manage subnetwork routes between two networks when peering state isACTIVE. *)
    connection_status : Network_peering_connection_status.t option;
        (** Output only. \[Output Only\] The effective state of the peering connection as a whole. *)
    exchange_subnet_routes : bool option;
        (** Indicates whether full mesh connectivity is created and managed automatically between peered networks. Currently this field should always be true since Google Compute Engine will automatically create and manage subnetwork routes between two networks when peering state isACTIVE. *)
    export_custom_routes : bool option;
        (** Whether to export the custom routes to peer network. The default value is false. *)
    export_subnet_routes_with_public_ip : bool option;
        (** Whether subnet routes with public IP range are exported. The default value is true, all subnet routes are exported.IPv4 special-use ranges are always exported to peers and are not controlled by this field. *)
    import_custom_routes : bool option;
        (** Whether to import the custom routes from peer network. The default value is false. *)
    import_subnet_routes_with_public_ip : bool option;
        (** Whether subnet routes with public IP range are imported. The default value is false.IPv4 special-use ranges are always imported from peers and are not controlled by this field. *)
    name : string option;
        (** Name of this peering. Provided by the client when the peering is created. The name must comply withRFC1035. Specifically, the name must be 1-63 characters long and match regular expression [[a-z]([-a-z0-9]*[a-z0-9])?]. The first character must be a lowercase letter, and all the following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. *)
    network : string option;
        (** The URL of the peer network. It can be either full URL or partial URL. The peer network may belong to a different project. If the partial URL does not contain project, it is assumed that the peer network is in the same project as the current network. *)
    peer_mtu : int option;
        (** Output only. \[Output Only\] Maximum Transmission Unit in bytes of the peer network. *)
    stack_type : Network_peering_stack_type.t option;
        (** Which IP version(s) of traffic and routes are allowed to be imported or exported between peer networks. The default value is IPV4_ONLY. *)
    state : Network_peering_state.t option;
        (** Output only. \[Output Only\] State for the peering. *)
    state_details : string option;
        (** Output only. \[Output Only\] Details about the current state of the peering. *)
    update_strategy : Network_peering_update_strategy.t option;
        (** The update strategy determines the semantics for updates and deletes to the peering connection configuration. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_create_routes:bool ->
    ?connection_status:Network_peering_connection_status.t ->
    ?exchange_subnet_routes:bool ->
    ?export_custom_routes:bool ->
    ?export_subnet_routes_with_public_ip:bool ->
    ?import_custom_routes:bool ->
    ?import_subnet_routes_with_public_ip:bool ->
    ?name:string ->
    ?network:string ->
    ?peer_mtu:int ->
    ?stack_type:Network_peering_stack_type.t ->
    ?state:Network_peering_state.t ->
    ?state_details:string ->
    ?update_strategy:Network_peering_update_strategy.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The BGP best path selection algorithm to be employed within this network for dynamic routes learned by Cloud Routers. Can be LEGACY (default) or STANDARD.

@canonical Gcloud_compute_v1.Network_routing_config_bgp_best_path_selection_mode *)
module Network_routing_config_bgp_best_path_selection_mode : sig
  type t =
    | LEGACY
    | STANDARD
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Allows to define a preferred approach for handling inter-region cost in the selection process when using the STANDARD BGP best path selection algorithm. Can be DEFAULT orADD_COST_TO_MED.

@canonical Gcloud_compute_v1.Network_routing_config_bgp_inter_region_cost *)
module Network_routing_config_bgp_inter_region_cost : sig
  type t =
    | ADD_COST_TO_MED
    | DEFAULT
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] Effective value of the bgp_inter_region_cost field.

@canonical Gcloud_compute_v1.Network_routing_config_effective_bgp_inter_region_cost *)
module Network_routing_config_effective_bgp_inter_region_cost : sig
  type t =
    | ADD_COST_TO_MED
    | DEFAULT
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The network-wide routing mode to use. If set to REGIONAL, this network's Cloud Routers will only advertise routes with subnets of this network in the same region as the router. If set toGLOBAL, this network's Cloud Routers will advertise routes with all subnets of this network, across regions.

@canonical Gcloud_compute_v1.Network_routing_config_routing_mode *)
module Network_routing_config_routing_mode : sig
  type t =
    | GLOBAL
    | REGIONAL
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A routing configuration attached to a network resource. The message includes the list of routers associated with the network, and a flag indicating the type of routing behavior to enforce network-wide.

@canonical Gcloud_compute_v1.Network_routing_config *)
module Network_routing_config : sig
  type t = {
    bgp_always_compare_med : bool option;
        (** Enable comparison of Multi-Exit Discriminators (MED) across routes with different neighbor ASNs when using the STANDARD BGP best path selection algorithm. *)
    bgp_best_path_selection_mode :
      Network_routing_config_bgp_best_path_selection_mode.t option;
        (** The BGP best path selection algorithm to be employed within this network for dynamic routes learned by Cloud Routers. Can be LEGACY (default) or STANDARD. *)
    bgp_inter_region_cost :
      Network_routing_config_bgp_inter_region_cost.t option;
        (** Allows to define a preferred approach for handling inter-region cost in the selection process when using the STANDARD BGP best path selection algorithm. Can be DEFAULT orADD_COST_TO_MED. *)
    effective_bgp_always_compare_med : bool option;
        (** Output only. \[Output Only\] Effective value of the bgp_always_compare_med field. *)
    effective_bgp_inter_region_cost :
      Network_routing_config_effective_bgp_inter_region_cost.t option;
        (** Output only. \[Output Only\] Effective value of the bgp_inter_region_cost field. *)
    routing_mode : Network_routing_config_routing_mode.t option;
        (** The network-wide routing mode to use. If set to REGIONAL, this network's Cloud Routers will only advertise routes with subnets of this network in the same region as the router. If set toGLOBAL, this network's Cloud Routers will advertise routes with all subnets of this network, across regions. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bgp_always_compare_med:bool ->
    ?bgp_best_path_selection_mode:
      Network_routing_config_bgp_best_path_selection_mode.t ->
    ?bgp_inter_region_cost:Network_routing_config_bgp_inter_region_cost.t ->
    ?effective_bgp_always_compare_med:bool ->
    ?effective_bgp_inter_region_cost:
      Network_routing_config_effective_bgp_inter_region_cost.t ->
    ?routing_mode:Network_routing_config_routing_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a VPC Network resource.

Networks connect resources to each other and to the internet. For more information, readVirtual Private Cloud (VPC) Network.

@canonical Gcloud_compute_v1.Network *)
module Network : sig
  type t = {
    i_pv4_range : string option;
        (** Deprecated in favor of subnet mode networks. The range of internal addresses that are legal on this network. This range is aCIDR specification, for example:192.168.0.0/16. Provided by the client when the network is created. Pattern: [[0-9]{1,3}(?:\\.[0-9]{1,3}){3}/[0-9]{1,2}].

{b Deprecated.} *)
    additional_tags : string list option;
        (** Output only. \[Output Only\] Additional tags for this resource. *)
    auto_create_subnetworks : bool option;
        (** Must be set to create a VPC network. If not set, a legacy network is created.

When set to true, the VPC network is created in auto mode. When set to false, the VPC network is created in custom mode.

An auto mode VPC network starts with one subnet per region. Each subnet has a predetermined range as described inAuto mode VPC network IP ranges.

For custom mode VPC networks, you can add subnets using the subnetworksinsert method. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this field when you create the resource. *)
    enable_ula_internal_ipv6 : bool option;
        (** Enable ULA internal ipv6 on this network. Enabling this feature will assign a /48 from google defined ULA prefix fd20::/20. . *)
    firewall_policy : string option;
        (** Output only. \[Output Only\] URL of the firewall policy the network is associated with. *)
    gateway_i_pv4 : string option;
        (** \[Output Only\] The gateway address for default routing out of the network, selected by Google Cloud. Pattern: [[0-9]{1,3}(?:\\.[0-9]{1,3}){3}]. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    internal_ipv6_range : string option;
        (** When enabling ula internal ipv6, caller optionally can specify the /48 range they want from the google defined ULA prefix fd20::/20. The input must be a valid /48 ULA IPv6 address and must be within the fd20::/20. Operation will fail if the speficied /48 is already in used by another resource. If the field is not speficied, then a /48 range will be randomly allocated from fd20::/20 and returned via this field. . *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#network for networks. Default: [compute#network]. *)
    mtu : int option;
        (** Maximum Transmission Unit in bytes. The minimum value for this field is 1300 and the maximum value is 8896. The suggested value is 1500, which is the default MTU used on the Internet, or 8896 if you want to use Jumbo frames. If unspecified, the value defaults to 1460. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?]. The first character must be a lowercase letter, and all following characters (except for the last character) must be a dash, lowercase letter, or digit. The last character must be a lowercase letter or digit. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    network_firewall_policy_enforcement_order :
      Network_network_firewall_policy_enforcement_order.t option;
        (** The network firewall policy enforcement order. Can be either AFTER_CLASSIC_FIREWALL or BEFORE_CLASSIC_FIREWALL. Defaults to AFTER_CLASSIC_FIREWALL if the field is not specified. *)
    network_profile : string option;
        (** A full or partial URL of the network profile to apply to this network. This field can be set only at resource creation time. For example, the following are valid URLs:

{ul
{- https://www.googleapis.com/compute/\{api_version\}/projects/\{project_id\}/global/networkProfiles/\{network_profile_name\}}
{- projects/\{project_id\}/global/networkProfiles/\{network_profile_name\}}} *)
    params : Network_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    peerings : Network_peering.t list option;
        (** Output only. \[Output Only\] A list of network peerings for the resource. *)
    routing_config : Network_routing_config.t option;
        (** The network-level routing configuration for this network.  Used by Cloud Router to determine what type of network-wide routing behavior to enforce. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource with the resource id. *)
    subnetworks : string list option;
        (** \[Output Only\] Server-defined fully-qualified URLs for all subnetworks in this VPC network. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?i_pv4_range:string ->
    ?additional_tags:string list ->
    ?auto_create_subnetworks:bool ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?enable_ula_internal_ipv6:bool ->
    ?firewall_policy:string ->
    ?gateway_i_pv4:string ->
    ?id:int64 ->
    ?internal_ipv6_range:string ->
    ?kind:string ->
    ?mtu:int ->
    ?name:string ->
    ?network_firewall_policy_enforcement_order:
      Network_network_firewall_policy_enforcement_order.t ->
    ?network_profile:string ->
    ?params:Network_params.t ->
    ?peerings:Network_peering.t list ->
    ?routing_config:Network_routing_config.t ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?subnetworks:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Network_list_warning_code *)
module Network_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Network_list_warning.t}.

@canonical Gcloud_compute_v1.Network_list_warning_data_item *)
module Network_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Network_list_warning *)
module Network_list_warning : sig
  type t = {
    code : Network_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Network_list_warning_data_item.t list option;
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
    ?code:Network_list_warning_code.t ->
    ?data:Network_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of networks.

@canonical Gcloud_compute_v1.Network_list *)
module Network_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Network.t list option;  (** A list of Network resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#networkList for lists of networks. Default: [compute#networkList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Network_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Network.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Network_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Networks_add_peering_request *)
module Networks_add_peering_request : sig
  type t = {
    auto_create_routes : bool option;
        (** This field will be deprecated soon. Useexchange_subnet_routes in network_peering instead. Indicates whether full mesh connectivity is created and managed automatically between peered networks. Currently this field should always be true since Google Compute Engine will automatically create and manage subnetwork routes between two networks when peering state isACTIVE. *)
    name : string option;
        (** Name of the peering, which should conform to RFC1035. *)
    network_peering : Network_peering.t option;
        (** Network peering parameters. In order to specify route policies for peering using import and export custom routes, you must specify all peering related parameters (name, peer network,exchange_subnet_routes) in the network_peering field. The corresponding fields in NetworksAddPeeringRequest will be deprecated soon. *)
    peer_network : string option;
        (** URL of the peer network.  It can be either full URL or partial URL. The peer network may belong to a different project. If the partial URL does not contain project, it is assumed that the peer network is in the same project as the current network. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_create_routes:bool ->
    ?name:string ->
    ?network_peering:Network_peering.t ->
    ?peer_network:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Networks_cancel_request_remove_peering_request *)
module Networks_cancel_request_remove_peering_request : sig
  type t = {
    name : string option;
        (** Name of the peering, which should conform to RFC1035. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The type of the firewall policy.

@canonical Gcloud_compute_v1.Networks_get_effective_firewalls_response_effective_firewall_policy_type *)
module Networks_get_effective_firewalls_response_effective_firewall_policy_type : sig
  type t =
    | HIERARCHY
    | NETWORK
    | SYSTEM
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [firewallPolicys] member of {!Gcloud_compute_v1.Networks_get_effective_firewalls_response.t}.

@canonical Gcloud_compute_v1.Networks_get_effective_firewalls_response_effective_firewall_policy *)
module Networks_get_effective_firewalls_response_effective_firewall_policy : sig
  type t = {
    display_name : string option;
        (** Output only. \[Output Only\] Deprecated, please use short name instead. The display name of the firewall policy.

{b Deprecated.} *)
    name : string option;
        (** Output only. \[Output Only\] The name of the firewall policy. *)
    packet_mirroring_rules : Firewall_policy_rule.t list option;
        (** Output only. \[Output Only\] The packet mirroring rules that apply to the network. *)
    priority : int option;
        (** Output only. \[Output only\] Priority of firewall policy association. Not applicable for type=HIERARCHY. *)
    rules : Firewall_policy_rule.t list option;
        (** \[Output Only\] The rules that apply to the network. *)
    short_name : string option;
        (** Output only. \[Output Only\] The short name of the firewall policy. *)
    type_ :
      Networks_get_effective_firewalls_response_effective_firewall_policy_type.t
      option;
        (** Output only. \[Output Only\] The type of the firewall policy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?display_name:string ->
    ?name:string ->
    ?packet_mirroring_rules:Firewall_policy_rule.t list ->
    ?priority:int ->
    ?rules:Firewall_policy_rule.t list ->
    ?short_name:string ->
    ?type_:
      Networks_get_effective_firewalls_response_effective_firewall_policy_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Networks_get_effective_firewalls_response *)
module Networks_get_effective_firewalls_response : sig
  type t = {
    firewall_policys :
      Networks_get_effective_firewalls_response_effective_firewall_policy.t list
      option;
        (** \[Output Only\] Effective firewalls from firewall policy. It returns Global Network Firewall Policies and Hierarchical Firewall Policies. UseregionNetworkFirewallPolicies.getEffectiveFirewalls to get Regional Network Firewall Policies as well. *)
    firewalls : Firewall.t list option;
        (** Effective firewalls on the network. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?firewall_policys:
      Networks_get_effective_firewalls_response_effective_firewall_policy.t list ->
    ?firewalls:Firewall.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Networks_remove_peering_request *)
module Networks_remove_peering_request : sig
  type t = {
    name : string option;
        (** Name of the peering, which should conform to RFC1035. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Networks_request_remove_peering_request *)
module Networks_request_remove_peering_request : sig
  type t = {
    name : string option;
        (** Name of the peering, which should conform to RFC1035. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Networks_update_peering_request *)
module Networks_update_peering_request : sig
  type t = {
    network_peering : Network_peering.t option;
        (** A network peering attached to a network resource. The message includes the peering name, peer network, peering state, and a flag indicating whether Google Compute Engine should automatically create routes for the peering. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?network_peering:Network_peering.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

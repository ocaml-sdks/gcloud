(** Schemas (part 17): see {!Gcloud_compute_v1}. *)

(**/**)

module Expr = Schemas_108.Expr
module Route = Schemas_18.Route

(**/**)

(** The diagnostic code specifies the local system's reason for the last change in session state. This allows remote systems to determine the reason that the previous session failed, for example. These diagnostic codes are specified in section 4.1 ofRFC5880

@canonical Gcloud_compute_v1.Bfd_packet_diagnostic *)
module Bfd_packet_diagnostic : sig
  type t =
    | ADMINISTRATIVELY_DOWN
    | CONCATENATED_PATH_DOWN
    | CONTROL_DETECTION_TIME_EXPIRED
    | DIAGNOSTIC_UNSPECIFIED
    | ECHO_FUNCTION_FAILED
    | FORWARDING_PLANE_RESET
    | NEIGHBOR_SIGNALED_SESSION_DOWN
    | NO_DIAGNOSTIC
    | PATH_DOWN
    | REVERSE_CONCATENATED_PATH_DOWN
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The current BFD session state as seen by the transmitting system. These states are specified in section 4.1 ofRFC5880

@canonical Gcloud_compute_v1.Bfd_packet_state *)
module Bfd_packet_state : sig
  type t =
    | ADMIN_DOWN
    | DOWN
    | INIT
    | STATE_UNSPECIFIED
    | UP
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [rxPacket] member of {!Gcloud_compute_v1.Bfd_status.t}.

@canonical Gcloud_compute_v1.Bfd_packet *)
module Bfd_packet : sig
  type t = {
    authentication_present : bool option;
        (** The Authentication Present bit of the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    control_plane_independent : bool option;
        (** The Control Plane Independent bit of the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    demand : bool option;
        (** The demand bit of the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    diagnostic : Bfd_packet_diagnostic.t option;
        (** The diagnostic code specifies the local system's reason for the last change in session state. This allows remote systems to determine the reason that the previous session failed, for example. These diagnostic codes are specified in section 4.1 ofRFC5880 *)
    final : bool option;
        (** The Final bit of the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    length : int option;
        (** The length of the BFD Control packet in bytes. This is specified in section 4.1 ofRFC5880 *)
    min_echo_rx_interval_ms : int option;
        (** The Required Min Echo RX Interval value in the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    min_rx_interval_ms : int option;
        (** The Required Min RX Interval value in the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    min_tx_interval_ms : int option;
        (** The Desired Min TX Interval value in the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    multiplier : int option;
        (** The detection time multiplier of the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    multipoint : bool option;
        (** The multipoint bit of the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    my_discriminator : int option;
        (** The My Discriminator value in the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    poll : bool option;
        (** The Poll bit of the BFD packet. This is specified in section 4.1 ofRFC5880 *)
    state : Bfd_packet_state.t option;
        (** The current BFD session state as seen by the transmitting system. These states are specified in section 4.1 ofRFC5880 *)
    version : int option;
        (** The version number of the BFD protocol, as specified in section 4.1 ofRFC5880. *)
    your_discriminator : int option;
        (** The Your Discriminator value in the BFD packet. This is specified in section 4.1 ofRFC5880 *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?authentication_present:bool ->
    ?control_plane_independent:bool ->
    ?demand:bool ->
    ?diagnostic:Bfd_packet_diagnostic.t ->
    ?final:bool ->
    ?length:int ->
    ?min_echo_rx_interval_ms:int ->
    ?min_rx_interval_ms:int ->
    ?min_tx_interval_ms:int ->
    ?multiplier:int ->
    ?multipoint:bool ->
    ?my_discriminator:int ->
    ?poll:bool ->
    ?state:Bfd_packet_state.t ->
    ?version:int ->
    ?your_discriminator:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The BFD session initialization mode for this BGP peer. If set to ACTIVE, the Cloud Router will initiate the BFD session for this BGP peer. If set to PASSIVE, the Cloud Router will wait for the peer router to initiate the BFD session for this BGP peer. If set to DISABLED, BFD is disabled for this BGP peer.

@canonical Gcloud_compute_v1.Bfd_status_bfd_session_initialization_mode *)
module Bfd_status_bfd_session_initialization_mode : sig
  type t =
    | ACTIVE
    | DISABLED
    | PASSIVE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [controlPacketCounts] member of {!Gcloud_compute_v1.Bfd_status.t}.

@canonical Gcloud_compute_v1.Bfd_status_packet_counts *)
module Bfd_status_packet_counts : sig
  type t = {
    num_rx : int option;
        (** Number of packets received since the beginning of the current BFD session. *)
    num_rx_rejected : int option;
        (** Number of packets received that were rejected because of errors since the beginning of the current BFD session. *)
    num_rx_successful : int option;
        (** Number of packets received that were successfully processed since the beginning of the current BFD session. *)
    num_tx : int option;
        (** Number of packets transmitted since the beginning of the current BFD session. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?num_rx:int ->
    ?num_rx_rejected:int ->
    ?num_rx_successful:int ->
    ?num_tx:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** From how long ago in the past these intervals were observed.

@canonical Gcloud_compute_v1.Packet_intervals_duration *)
module Packet_intervals_duration : sig
  type t =
    | DURATION_UNSPECIFIED
    | HOUR
    | MAX  (** From BfdSession object creation time. *)
    | MINUTE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The type of packets for which inter-packet intervals were computed.

@canonical Gcloud_compute_v1.Packet_intervals_type *)
module Packet_intervals_type : sig
  type t =
    | LOOPBACK
        (** Only applies to Echo packets. This shows the intervals between sending and receiving the same packet. *)
    | RECEIVE  (** Intervals between received packets. *)
    | TRANSMIT  (** Intervals between transmitted packets. *)
    | TYPE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Next free: 7

@canonical Gcloud_compute_v1.Packet_intervals *)
module Packet_intervals : sig
  type t = {
    avg_ms : int64 option;
        (** Average observed inter-packet interval in milliseconds. *)
    duration : Packet_intervals_duration.t option;
        (** From how long ago in the past these intervals were observed. *)
    max_ms : int64 option;
        (** Maximum observed inter-packet interval in milliseconds. *)
    min_ms : int64 option;
        (** Minimum observed inter-packet interval in milliseconds. *)
    num_intervals : int64 option;
        (** Number of inter-packet intervals from which these statistics were derived. *)
    type_ : Packet_intervals_type.t option;
        (** The type of packets for which inter-packet intervals were computed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?avg_ms:int64 ->
    ?duration:Packet_intervals_duration.t ->
    ?max_ms:int64 ->
    ?min_ms:int64 ->
    ?num_intervals:int64 ->
    ?type_:Packet_intervals_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The diagnostic code specifies the local system's reason for the last change in session state. This allows remote systems to determine the reason that the previous session failed, for example. These diagnostic codes are specified in section 4.1 ofRFC5880

@canonical Gcloud_compute_v1.Bfd_status_local_diagnostic *)
module Bfd_status_local_diagnostic : sig
  type t =
    | ADMINISTRATIVELY_DOWN
    | CONCATENATED_PATH_DOWN
    | CONTROL_DETECTION_TIME_EXPIRED
    | DIAGNOSTIC_UNSPECIFIED
    | ECHO_FUNCTION_FAILED
    | FORWARDING_PLANE_RESET
    | NEIGHBOR_SIGNALED_SESSION_DOWN
    | NO_DIAGNOSTIC
    | PATH_DOWN
    | REVERSE_CONCATENATED_PATH_DOWN
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The current BFD session state as seen by the transmitting system. These states are specified in section 4.1 ofRFC5880

@canonical Gcloud_compute_v1.Bfd_status_local_state *)
module Bfd_status_local_state : sig
  type t =
    | ADMIN_DOWN
    | DOWN
    | INIT
    | STATE_UNSPECIFIED
    | UP
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Next free: 15

@canonical Gcloud_compute_v1.Bfd_status *)
module Bfd_status : sig
  type t = {
    bfd_session_initialization_mode :
      Bfd_status_bfd_session_initialization_mode.t option;
        (** The BFD session initialization mode for this BGP peer. If set to ACTIVE, the Cloud Router will initiate the BFD session for this BGP peer. If set to PASSIVE, the Cloud Router will wait for the peer router to initiate the BFD session for this BGP peer. If set to DISABLED, BFD is disabled for this BGP peer. *)
    config_update_timestamp_micros : int64 option;
        (** Unix timestamp of the most recent config update. *)
    control_packet_counts : Bfd_status_packet_counts.t option;
        (** Control packet counts for the current BFD session. *)
    control_packet_intervals : Packet_intervals.t list option;
        (** Inter-packet time interval statistics for control packets. *)
    local_diagnostic : Bfd_status_local_diagnostic.t option;
        (** The diagnostic code specifies the local system's reason for the last change in session state. This allows remote systems to determine the reason that the previous session failed, for example. These diagnostic codes are specified in section 4.1 ofRFC5880 *)
    local_state : Bfd_status_local_state.t option;
        (** The current BFD session state as seen by the transmitting system. These states are specified in section 4.1 ofRFC5880 *)
    negotiated_local_control_tx_interval_ms : int option;
        (** Negotiated transmit interval for control packets. *)
    rx_packet : Bfd_packet.t option;
        (** The most recent Rx control packet for this BFD session. *)
    tx_packet : Bfd_packet.t option;
        (** The most recent Tx control packet for this BFD session. *)
    uptime_ms : int64 option;
        (** Session uptime in milliseconds. Value will be 0 if session is not up. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bfd_session_initialization_mode:
      Bfd_status_bfd_session_initialization_mode.t ->
    ?config_update_timestamp_micros:int64 ->
    ?control_packet_counts:Bfd_status_packet_counts.t ->
    ?control_packet_intervals:Packet_intervals.t list ->
    ?local_diagnostic:Bfd_status_local_diagnostic.t ->
    ?local_state:Bfd_status_local_state.t ->
    ?negotiated_local_control_tx_interval_ms:int ->
    ?rx_packet:Bfd_packet.t ->
    ?tx_packet:Bfd_packet.t ->
    ?uptime_ms:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output only\] Type of AS-PATH segment (SEQUENCE or SET)

@canonical Gcloud_compute_v1.Bgp_route_as_path_type *)
module Bgp_route_as_path_type : sig
  type t =
    | AS_PATH_TYPE_SEQUENCE
    | AS_PATH_TYPE_SET
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [asPaths] member of {!Gcloud_compute_v1.Bgp_route.t}.

@canonical Gcloud_compute_v1.Bgp_route_as_path *)
module Bgp_route_as_path : sig
  type t = {
    asns : int list option;
        (** Output only. \[Output only\] ASNs in the path segment. When type is SEQUENCE, these are ordered. *)
    asns32 : int list option;
        (** Output only. \[Output only\] ASNs in the path segment. This field is for better support of 32 bit ASNs as the other asns field suffers from overflow when the ASN is larger. When type is SEQUENCE, these are ordered. *)
    type_ : Bgp_route_as_path_type.t option;
        (** Output only. \[Output only\] Type of AS-PATH segment (SEQUENCE or SET) *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?asns:int list ->
    ?asns32:int list ->
    ?type_:Bgp_route_as_path_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Network Layer Reachability Information (NLRI) for a route.

@canonical Gcloud_compute_v1.Bgp_route_network_layer_reachability_information *)
module Bgp_route_network_layer_reachability_information : sig
  type t = {
    path_id : int option;
        (** If the BGP session supports multiple paths (RFC 7911), the path identifier for this route. *)
    prefix : string option;
        (** Human readable CIDR notation for a prefix. E.g. 10.42.0.0/16. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?path_id:int -> ?prefix:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output only\] BGP origin (EGP, IGP or INCOMPLETE)

@canonical Gcloud_compute_v1.Bgp_route_origin *)
module Bgp_route_origin : sig
  type t =
    | BGP_ORIGIN_EGP
    | BGP_ORIGIN_IGP
    | BGP_ORIGIN_INCOMPLETE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [result] member of {!Gcloud_compute_v1.Routers_list_bgp_routes.t}.

@canonical Gcloud_compute_v1.Bgp_route *)
module Bgp_route : sig
  type t = {
    as_paths : Bgp_route_as_path.t list option;
        (** Output only. \[Output only\] AS-PATH for the route *)
    communities : string list option;
        (** Output only. \[Output only\] BGP communities in human-readable A:B format. *)
    destination : Bgp_route_network_layer_reachability_information.t option;
        (** Output only. \[Output only\] Destination IP range for the route, in human-readable CIDR format *)
    med : int option;
        (** Output only. \[Output only\] BGP multi-exit discriminator *)
    origin : Bgp_route_origin.t option;
        (** Output only. \[Output only\] BGP origin (EGP, IGP or INCOMPLETE) *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?as_paths:Bgp_route_as_path.t list ->
    ?communities:string list ->
    ?destination:Bgp_route_network_layer_reachability_information.t ->
    ?med:int ->
    ?origin:Bgp_route_origin.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** This named set's type

@canonical Gcloud_compute_v1.Named_set_type *)
module Named_set_type : sig
  type t =
    | NAMED_SET_TYPE_COMMUNITY  (** The Named Set is a Community Named Set. *)
    | NAMED_SET_TYPE_PREFIX  (** The Named Set is a Prefix Named Set. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [resource] member of {!Gcloud_compute_v1.Routers_get_named_set_response.t}.

@canonical Gcloud_compute_v1.Named_set *)
module Named_set : sig
  type t = {
    description : string option;  (** An optional description of named set. *)
    elements : Expr.t list option;
        (** CEL expressions that are comparable to constructs of this set's type (see Policy Language). *)
    fingerprint : string option;
        (** A fingerprint for the Named Set being applied to this Router, which is essentially a hash of the Named Set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update the Named Set. You must always provide an up-to-date fingerprint hash in order to update or change labels.

To see the latest fingerprint, make a getNamedSet() request to retrieve a Named Set. *)
    name : string option;
        (** This set's name, which must be a resource ID segment and unique within all named sets owned by the Router. Name should conform to RFC1035. *)
    type_ : Named_set_type.t option;  (** This named set's type *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?elements:Expr.t list ->
    ?fingerprint:string ->
    ?name:string ->
    ?type_:Named_set_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Specifies whether NAT IP is auto or manual.

@canonical Gcloud_compute_v1.Nat_ip_info_nat_ip_info_mapping_mode *)
module Nat_ip_info_nat_ip_info_mapping_mode : sig
  type t =
    | AUTO
    | MANUAL
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. Specifies whether NAT IP is currently serving at least one endpoint or not.

@canonical Gcloud_compute_v1.Nat_ip_info_nat_ip_info_mapping_usage *)
module Nat_ip_info_nat_ip_info_mapping_usage : sig
  type t =
    | IN_USE
    | UNUSED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Contains information of a NAT IP.

@canonical Gcloud_compute_v1.Nat_ip_info_nat_ip_info_mapping *)
module Nat_ip_info_nat_ip_info_mapping : sig
  type t = {
    mode : Nat_ip_info_nat_ip_info_mapping_mode.t option;
        (** Output only. Specifies whether NAT IP is auto or manual. *)
    nat_ip : string option;
        (** Output only. NAT IP address. For example: 203.0.113.11. *)
    usage : Nat_ip_info_nat_ip_info_mapping_usage.t option;
        (** Output only. Specifies whether NAT IP is currently serving at least one endpoint or not. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?mode:Nat_ip_info_nat_ip_info_mapping_mode.t ->
    ?nat_ip:string ->
    ?usage:Nat_ip_info_nat_ip_info_mapping_usage.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains NAT IP information of a NAT config (i.e. usage status, mode).

@canonical Gcloud_compute_v1.Nat_ip_info *)
module Nat_ip_info : sig
  type t = {
    nat_ip_info_mappings : Nat_ip_info_nat_ip_info_mapping.t list option;
        (** Output only. A list of all NAT IPs assigned to this NAT config. *)
    nat_name : string option;
        (** Output only. Name of the NAT config which the NAT IP belongs to. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?nat_ip_info_mappings:Nat_ip_info_nat_ip_info_mapping.t list ->
    ?nat_name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Nat_ip_info_response *)
module Nat_ip_info_response : sig
  type t = {
    result : Nat_ip_info.t list option;
        (** \[Output Only\] A list of NAT IP information. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?result:Nat_ip_info.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [terms] member of {!Gcloud_compute_v1.Route_policy.t}.

@canonical Gcloud_compute_v1.Route_policy_policy_term *)
module Route_policy_policy_term : sig
  type t = {
    actions : Expr.t list option;
        (** CEL expressions to evaluate to modify a route when this term matches. *)
    match_ : Expr.t option;
        (** CEL expression evaluated against a route to determine if this term applies. When not set, the term applies to all routes. *)
    priority : int option;
        (** The evaluation priority for this term, which must be between 0 (inclusive) and 2^31 (exclusive), and unique within the list. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?actions:Expr.t list -> ?match_:Expr.t -> ?priority:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [type] member of {!Gcloud_compute_v1.Route_policy.t}.

@canonical Gcloud_compute_v1.Route_policy_type *)
module Route_policy_type : sig
  type t =
    | ROUTE_POLICY_TYPE_EXPORT  (** The Route Policy is an Export Policy. *)
    | ROUTE_POLICY_TYPE_IMPORT  (** The Route Policy is an Import Policy. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [resource] member of {!Gcloud_compute_v1.Routers_get_route_policy_response.t}.

@canonical Gcloud_compute_v1.Route_policy *)
module Route_policy : sig
  type t = {
    description : string option;
        (** An optional description of route policy. *)
    fingerprint : string option;
        (** A fingerprint for the Route Policy being applied to this Router, which is essentially a hash of the Route Policy used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update Route Policy. You must always provide an up-to-date fingerprint hash in order to update or change labels.

To see the latest fingerprint, make a getRoutePolicy() request to retrieve a Route Policy. *)
    name : string option;
        (** Route Policy name, which must be a resource ID segment and unique within all the router's Route Policies. Name should conform to RFC1035. *)
    terms : Route_policy_policy_term.t list option;
        (** List of terms (the order in the list is not important, they are evaluated in order of priority). Order of policies is not retained and might change when getting policy later. *)
    type_ : Route_policy_type.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?fingerprint:string ->
    ?name:string ->
    ?terms:Route_policy_policy_term.t list ->
    ?type_:Route_policy_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** User-specified flag to indicate which mode to use for advertisement. The options are DEFAULT or CUSTOM.

@canonical Gcloud_compute_v1.Router_bgp_advertise_mode *)
module Router_bgp_advertise_mode : sig
  type t =
    | CUSTOM
    | DEFAULT
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Description-tagged IP ranges for the router to advertise.

@canonical Gcloud_compute_v1.Router_advertised_ip_range *)
module Router_advertised_ip_range : sig
  type t = {
    description : string option;
        (** User-specified description for the IP range. *)
    range : string option;
        (** The IP range to advertise. The value must be a CIDR-formatted string. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?description:string -> ?range:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [bgp] member of {!Gcloud_compute_v1.Router.t}.

@canonical Gcloud_compute_v1.Router_bgp *)
module Router_bgp : sig
  type t = {
    advertise_mode : Router_bgp_advertise_mode.t option;
        (** User-specified flag to indicate which mode to use for advertisement. The options are DEFAULT or CUSTOM. *)
    advertised_groups : string list option;
        (** User-specified list of prefix groups to advertise in custom mode. This field can only be populated if advertise_mode is CUSTOM and is advertised to all peers of the router. These groups will be advertised in addition to any specified prefixes. Leave this field blank to advertise no custom groups. *)
    advertised_ip_ranges : Router_advertised_ip_range.t list option;
        (** User-specified list of individual IP ranges to advertise in custom mode. This field can only be populated if advertise_mode is CUSTOM and is advertised to all peers of the router. These IP ranges will be advertised in addition to any specified groups. Leave this field blank to advertise no custom IP ranges. *)
    asn : int option;
        (** Local BGP Autonomous System Number (ASN). Must be anRFC6996 private ASN, either 16-bit or 32-bit. The value will be fixed for this router resource. All VPN tunnels that link to this router will have the same local ASN. *)
    identifier_range : string option;
        [@ocaml.doc
          "Explicitly specifies a range of valid BGP Identifiers for this \
           Router. It is provided as a link-local IPv4 range (from \
           169.254.0.0/16), of size at least /30, even if the BGP sessions are \
           over IPv6. It must not overlap with any IPv4 BGP session ranges.\n\n\
           Other vendors commonly call this \"router ID\"."]
    keepalive_interval : int option;
        (** The interval in seconds between BGP keepalive messages that are sent to the peer.

Hold time is three times the interval at which keepalive messages are sent, and the hold time is the maximum number of seconds allowed to elapse between successive keepalive messages that BGP receives from a peer.

BGP will use the smaller of either the local hold time value or the peer's hold time value as the hold time for the BGP connection between the two peers.

If set, this value must be between 20 and 60. The default is 20. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?advertise_mode:Router_bgp_advertise_mode.t ->
    ?advertised_groups:string list ->
    ?advertised_ip_ranges:Router_advertised_ip_range.t list ->
    ?asn:int ->
    ?identifier_range:string ->
    ?keepalive_interval:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** User-specified flag to indicate which mode to use for advertisement.

@canonical Gcloud_compute_v1.Router_bgp_peer_advertise_mode *)
module Router_bgp_peer_advertise_mode : sig
  type t =
    | CUSTOM
    | DEFAULT
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The BFD session initialization mode for this BGP peer.

If set to ACTIVE, the Cloud Router will initiate the BFD session for this BGP peer. If set to PASSIVE, the Cloud Router will wait for the peer router to initiate the BFD session for this BGP peer. If set to DISABLED, BFD is disabled for this BGP peer. The default is DISABLED.

@canonical Gcloud_compute_v1.Router_bgp_peer_bfd_session_initialization_mode *)
module Router_bgp_peer_bfd_session_initialization_mode : sig
  type t =
    | ACTIVE
    | DISABLED
    | PASSIVE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [bfd] member of {!Gcloud_compute_v1.Router_bgp_peer.t}.

@canonical Gcloud_compute_v1.Router_bgp_peer_bfd *)
module Router_bgp_peer_bfd : sig
  type t = {
    min_receive_interval : int option;
        (** The minimum interval, in milliseconds, between BFD control packets received from the peer router. The actual value is negotiated between the two routers and is equal to the greater of this value and the transmit interval of the other router.

If set, this value must be between 1000 and 30000.

The default is 1000. *)
    min_transmit_interval : int option;
        (** The minimum interval, in milliseconds, between BFD control packets transmitted to the peer router. The actual value is negotiated between the two routers and is equal to the greater of this value and the corresponding receive interval of the other router.

If set, this value must be between 1000 and 30000.

The default is 1000. *)
    multiplier : int option;
        (** The number of consecutive BFD packets that must be missed before BFD declares that a peer is unavailable.

If set, the value must be a value between 5 and 16.

The default is 5. *)
    session_initialization_mode :
      Router_bgp_peer_bfd_session_initialization_mode.t option;
        (** The BFD session initialization mode for this BGP peer.

If set to ACTIVE, the Cloud Router will initiate the BFD session for this BGP peer. If set to PASSIVE, the Cloud Router will wait for the peer router to initiate the BFD session for this BGP peer. If set to DISABLED, BFD is disabled for this BGP peer. The default is DISABLED. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?min_receive_interval:int ->
    ?min_transmit_interval:int ->
    ?multiplier:int ->
    ?session_initialization_mode:
      Router_bgp_peer_bfd_session_initialization_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [customLearnedIpRanges] member of {!Gcloud_compute_v1.Router_bgp_peer.t}.

@canonical Gcloud_compute_v1.Router_bgp_peer_custom_learned_ip_range *)
module Router_bgp_peer_custom_learned_ip_range : sig
  type t = {
    range : string option;
        (** The custom learned route IP address range. Must be a valid CIDR-formatted prefix. If an IP address is provided without a subnet mask, it is interpreted as, for IPv4, a [/32] singular IP address range, and, for IPv6, [/128]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?range:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The status of the BGP peer connection.

If set to FALSE, any active session with the peer is terminated and all associated routing information is removed. If set to TRUE, the peer connection can be established with routing information. The default is TRUE.

@canonical Gcloud_compute_v1.Router_bgp_peer_enable *)
module Router_bgp_peer_enable : sig
  type t =
    | FALSE
    | TRUE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The resource that configures and manages this BGP peer.

{ul
{- MANAGED_BY_USER is the default value and can be managed by you or other users}
{- MANAGED_BY_ATTACHMENT is a BGP peer that is configured and managed by Cloud Interconnect, specifically by an InterconnectAttachment of type PARTNER. Google automatically creates, updates, and deletes this type of BGP peer when the PARTNER InterconnectAttachment is created, updated, or deleted.}}

@canonical Gcloud_compute_v1.Router_bgp_peer_management_type *)
module Router_bgp_peer_management_type : sig
  type t =
    | MANAGED_BY_ATTACHMENT
        (** The BGP peer is automatically created for PARTNER type InterconnectAttachment; Google will automatically create/delete this BGP peer when the PARTNER InterconnectAttachment is created/deleted, and Google will update the ipAddress and peerIpAddress when the PARTNER InterconnectAttachment is provisioned. This type of BGP peer cannot be created or deleted, but can be modified for all fields except for name, ipAddress and peerIpAddress. *)
    | MANAGED_BY_USER
        (** Default value, the BGP peer is manually created and managed by user. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [bgpPeers] member of {!Gcloud_compute_v1.Router.t}.

@canonical Gcloud_compute_v1.Router_bgp_peer *)
module Router_bgp_peer : sig
  type t = {
    advertise_mode : Router_bgp_peer_advertise_mode.t option;
        (** User-specified flag to indicate which mode to use for advertisement. *)
    advertised_groups : string list option;
        [@ocaml.doc
          "User-specified list of prefix groups to advertise in custom mode, \
           which currently supports the following option:\n\n\
           {ul\n\
           {- ALL_SUBNETS: Advertises all of the router's own VPC subnets. \
           This excludes any routes learned for subnets that use VPC Network \
           Peering.}}\n\n\
           Note that this field can only be populated if advertise_mode is \
           CUSTOM and overrides the list defined for the router (in the \
           \"bgp\" message). These groups are advertised in addition to any \
           specified prefixes. Leave this field blank to advertise no custom \
           groups."]
    advertised_ip_ranges : Router_advertised_ip_range.t list option;
        [@ocaml.doc
          "User-specified list of individual IP ranges to advertise in custom \
           mode. This field can only be populated if advertise_mode is CUSTOM \
           and overrides the list defined for the router (in the \"bgp\" \
           message). These IP ranges are advertised in addition to any \
           specified groups. Leave this field blank to advertise no custom IP \
           ranges."]
    advertised_route_priority : int option;
        (** The priority of routes advertised to this BGP peer. Where there is more than one matching route of maximum length, the routes with the lowest priority value win. *)
    bfd : Router_bgp_peer_bfd.t option;
        (** BFD configuration for the BGP peering. *)
    custom_learned_ip_ranges :
      Router_bgp_peer_custom_learned_ip_range.t list option;
        (** A list of user-defined custom learned route IP address ranges for a BGP session. *)
    custom_learned_route_priority : int option;
        (** The user-defined custom learned route priority for a BGP session. This value is applied to all custom learned route ranges for the session. You can choose a value from [0] to [65335]. If you don't provide a value, Google Cloud assigns a priority of [100] to the ranges. *)
    enable : Router_bgp_peer_enable.t option;
        (** The status of the BGP peer connection.

If set to FALSE, any active session with the peer is terminated and all associated routing information is removed. If set to TRUE, the peer connection can be established with routing information. The default is TRUE. *)
    enable_ipv4 : bool option;
        (** Enable IPv4 traffic over BGP Peer. It is enabled by default if the peerIpAddress is version 4. *)
    enable_ipv6 : bool option;
        (** Enable IPv6 traffic over BGP Peer. It is enabled by default if the peerIpAddress is version 6. *)
    export_policies : string list option;
        (** List of export policies applied to this peer, in the order they must be evaluated. The name must correspond to an existing policy that has ROUTE_POLICY_TYPE_EXPORT type. *)
    import_policies : string list option;
        (** List of import policies applied to this peer, in the order they must be evaluated. The name must correspond to an existing policy that has ROUTE_POLICY_TYPE_IMPORT type. *)
    interface_name : string option;
        (** Name of the interface the BGP peer is associated with. *)
    ip_address : string option;
        (** IP address of the interface inside Google Cloud Platform. *)
    ipv4_nexthop_address : string option;
        (** IPv4 address of the interface inside Google Cloud Platform. *)
    ipv6_nexthop_address : string option;
        (** IPv6 address of the interface inside Google Cloud Platform. *)
    management_type : Router_bgp_peer_management_type.t option;
        (** Output only. \[Output Only\] The resource that configures and manages this BGP peer.

{ul
{- MANAGED_BY_USER is the default value and can be managed by you or other users}
{- MANAGED_BY_ATTACHMENT is a BGP peer that is configured and managed by Cloud Interconnect, specifically by an InterconnectAttachment of type PARTNER. Google automatically creates, updates, and deletes this type of BGP peer when the PARTNER InterconnectAttachment is created, updated, or deleted.}} *)
    md5_authentication_key_name : string option;
        (** Present if MD5 authentication is enabled for the peering. Must be the name of one of the entries in the Router.md5_authentication_keys. The field must comply with RFC1035. *)
    name : string option;
        (** Name of this BGP peer. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    peer_asn : int option;
        (** Peer BGP Autonomous System Number (ASN). Each BGP interface may use a different value. *)
    peer_ip_address : string option;
        (** IP address of the BGP interface outside Google Cloud Platform. *)
    peer_ipv4_nexthop_address : string option;
        (** IPv4 address of the BGP interface outside Google Cloud Platform. *)
    peer_ipv6_nexthop_address : string option;
        (** IPv6 address of the BGP interface outside Google Cloud Platform. *)
    router_appliance_instance : string option;
        (** URI of the VM instance that is used as third-party router appliances such as Next Gen Firewalls, Virtual Routers, or Router Appliances. The VM instance must be located in zones contained in the same region as this Cloud Router. The VM instance is the peer side of the BGP session. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?advertise_mode:Router_bgp_peer_advertise_mode.t ->
    ?advertised_groups:string list ->
    ?advertised_ip_ranges:Router_advertised_ip_range.t list ->
    ?advertised_route_priority:int ->
    ?bfd:Router_bgp_peer_bfd.t ->
    ?custom_learned_ip_ranges:Router_bgp_peer_custom_learned_ip_range.t list ->
    ?custom_learned_route_priority:int ->
    ?enable:Router_bgp_peer_enable.t ->
    ?enable_ipv4:bool ->
    ?enable_ipv6:bool ->
    ?export_policies:string list ->
    ?import_policies:string list ->
    ?interface_name:string ->
    ?ip_address:string ->
    ?ipv4_nexthop_address:string ->
    ?ipv6_nexthop_address:string ->
    ?management_type:Router_bgp_peer_management_type.t ->
    ?md5_authentication_key_name:string ->
    ?name:string ->
    ?peer_asn:int ->
    ?peer_ip_address:string ->
    ?peer_ipv4_nexthop_address:string ->
    ?peer_ipv6_nexthop_address:string ->
    ?router_appliance_instance:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** IP version of this interface.

@canonical Gcloud_compute_v1.Router_interface_ip_version *)
module Router_interface_ip_version : sig
  type t =
    | IPV4
    | IPV6
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The resource that configures and manages this interface.

{ul
{- MANAGED_BY_USER is the default value and can be managed directly by users.}
{- MANAGED_BY_ATTACHMENT is an interface that is configured and managed by Cloud Interconnect, specifically, by an InterconnectAttachment of type PARTNER. Google automatically creates, updates, and deletes this type of interface when the PARTNER InterconnectAttachment is created, updated, or deleted.}}

@canonical Gcloud_compute_v1.Router_interface_management_type *)
module Router_interface_management_type : sig
  type t =
    | MANAGED_BY_ATTACHMENT
        (** The interface is automatically created for PARTNER type InterconnectAttachment, Google will automatically create/update/delete this interface when the PARTNER InterconnectAttachment is created/provisioned/deleted. This type of interface cannot be manually managed by user. *)
    | MANAGED_BY_USER
        (** Default value, the interface is manually created and managed by user. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [interfaces] member of {!Gcloud_compute_v1.Router.t}.

@canonical Gcloud_compute_v1.Router_interface *)
module Router_interface : sig
  type t = {
    ip_range : string option;
        (** IP address and range of the interface.

{ul
{- For Internet Protocol version 4 (IPv4), the IP range must be in theRFC3927 link-local IP address space. The value must be a CIDR-formatted string, for example, 169.254.0.1/30. Note: Do not truncate the IP address, as it represents the IP address of the interface.}
{- For Internet Protocol version 6 (IPv6), the value must be a unique local address (ULA) range from fdff:1::/64 with a mask length of 126 or less. This value should be a CIDR-formatted string, for example, fdff:1::1/112. Within the router's VPC, this IPv6 prefix will be reserved exclusively for this connection and cannot be used for any other purpose.}} *)
    ip_version : Router_interface_ip_version.t option;
        (** IP version of this interface. *)
    linked_interconnect_attachment : string option;
        (** URI of the linked Interconnect attachment. It must be in the same region as the router. Each interface can have one linked resource, which can be a VPN tunnel, an Interconnect attachment, or a subnetwork. *)
    linked_vpn_tunnel : string option;
        (** URI of the linked VPN tunnel, which must be in the same region as the router. Each interface can have one linked resource, which can be a VPN tunnel, an Interconnect attachment, or a subnetwork. *)
    management_type : Router_interface_management_type.t option;
        (** Output only. \[Output Only\] The resource that configures and manages this interface.

{ul
{- MANAGED_BY_USER is the default value and can be managed directly by users.}
{- MANAGED_BY_ATTACHMENT is an interface that is configured and managed by Cloud Interconnect, specifically, by an InterconnectAttachment of type PARTNER. Google automatically creates, updates, and deletes this type of interface when the PARTNER InterconnectAttachment is created, updated, or deleted.}} *)
    name : string option;
        (** Name of this interface entry. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    private_ip_address : string option;
        (** The regional private internal IP address that is used to establish BGP sessions to a VM instance acting as a third-party Router Appliance, such as a Next Gen Firewall, a Virtual Router, or an SD-WAN VM. *)
    redundant_interface : string option;
        (** Name of the interface that will be redundant with the current interface you are creating. The redundantInterface must belong to the same Cloud Router as the interface here. To establish the BGP session to a Router Appliance VM, you must create two BGP peers. The two BGP peers must be attached to two separate interfaces that are redundant with each other. The redundant_interface must be 1-63 characters long, and comply withRFC1035. Specifically, the redundant_interface must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    subnetwork : string option;
        (** The URI of the subnetwork resource that this interface belongs to, which must be in the same region as the Cloud Router. When you establish a BGP session to a VM instance using this interface, the VM instance must belong to the same subnetwork as the subnetwork specified here. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ip_range:string ->
    ?ip_version:Router_interface_ip_version.t ->
    ?linked_interconnect_attachment:string ->
    ?linked_vpn_tunnel:string ->
    ?management_type:Router_interface_management_type.t ->
    ?name:string ->
    ?private_ip_address:string ->
    ?redundant_interface:string ->
    ?subnetwork:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [md5AuthenticationKeys] member of {!Gcloud_compute_v1.Router.t}.

@canonical Gcloud_compute_v1.Router_md5_authentication_key *)
module Router_md5_authentication_key : sig
  type t = {
    key : string option;
        (** \[Input only\] Value of the key.

For patch and update calls, it can be skipped to copy the value from the previous configuration. This is allowed if the key with the same name existed before the operation. Maximum length is 80 characters. Can only contain printable ASCII characters. *)
    name : string option;
        (** Name used to identify the key.

Must be unique within a router. Must be referenced by exactly one bgpPeer. Must comply withRFC1035. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key:string -> ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The network tier to use when automatically reserving NAT IP addresses. Must be one of: PREMIUM, STANDARD. If not specified, then the current project-level default tier is used.

@canonical Gcloud_compute_v1.Router_nat_auto_network_tier *)
module Router_nat_auto_network_tier : sig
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

(** Type of the [endpointTypes] member of {!Gcloud_compute_v1.Router_nat.t}.

@canonical Gcloud_compute_v1.Router_nat_endpoint_types_item *)
module Router_nat_endpoint_types_item : sig
  type t =
    | ENDPOINT_TYPE_MANAGED_PROXY_LB
        (** This is used for regional Application Load Balancers (internal and external) and regional proxy Network Load Balancers (internal and external) endpoints. *)
    | ENDPOINT_TYPE_SWG  (** This is used for Secure Web Gateway endpoints. *)
    | ENDPOINT_TYPE_VM  (** This is the default. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specify the desired filtering of logs on this NAT. If unspecified, logs are exported for all connections handled by this NAT. This option can take one of the following values:

{ul
{- ERRORS_ONLY: Export logs only for connection failures.}
{- TRANSLATIONS_ONLY: Export logs only for successful connections.}
{- ALL: Export logs for all connections, successful and unsuccessful.}}

@canonical Gcloud_compute_v1.Router_nat_log_config_filter *)
module Router_nat_log_config_filter : sig
  type t =
    | ALL  (** Export logs for all (successful and unsuccessful) connections. *)
    | ERRORS_ONLY  (** Export logs for connection failures only. *)
    | TRANSLATIONS_ONLY  (** Export logs for successful connections only. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration of logging on a NAT.

@canonical Gcloud_compute_v1.Router_nat_log_config *)
module Router_nat_log_config : sig
  type t = {
    enable : bool option;
        (** Indicates whether or not to export logs. This is false by default. *)
    filter : Router_nat_log_config_filter.t option;
        (** Specify the desired filtering of logs on this NAT. If unspecified, logs are exported for all connections handled by this NAT. This option can take one of the following values:

{ul
{- ERRORS_ONLY: Export logs only for connection failures.}
{- TRANSLATIONS_ONLY: Export logs only for successful connections.}
{- ALL: Export logs for all connections, successful and unsuccessful.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?enable:bool -> ?filter:Router_nat_log_config_filter.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies a subnetwork to enable NAT64.

@canonical Gcloud_compute_v1.Router_nat_subnetwork_to_nat64 *)
module Router_nat_subnetwork_to_nat64 : sig
  type t = {
    name : string option;
        (** URL for the subnetwork resource that will use NAT64. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specify the NatIpAllocateOption, which can take one of the following values:

{ul
{- MANUAL_ONLY: Uses only Nat IP addresses provided by customers. When there are not enough specified Nat IPs, the Nat service fails for new VMs.}
{- AUTO_ONLY: Nat IPs are allocated by Google Cloud Platform; customers can't specify any Nat IPs. When choosing AUTO_ONLY, then nat_ip should be empty.}}

@canonical Gcloud_compute_v1.Router_nat_nat_ip_allocate_option *)
module Router_nat_nat_ip_allocate_option : sig
  type t =
    | AUTO_ONLY
        (** Nat IPs are allocated by GCP; customers can not specify any Nat IPs. *)
    | MANUAL_ONLY
        (** Only use Nat IPs provided by customers. When specified Nat IPs are not enough then the Nat service fails for new VMs. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [action] member of {!Gcloud_compute_v1.Router_nat_rule.t}.

@canonical Gcloud_compute_v1.Router_nat_rule_action *)
module Router_nat_rule_action : sig
  type t = {
    source_nat_active_ips : string list option;
        (** A list of URLs of the IP resources used for this NAT rule. These IP addresses must be valid static external IP addresses assigned to the project. This field is used for public NAT. *)
    source_nat_active_ranges : string list option;
        (** A list of URLs of the subnetworks used as source ranges for this NAT Rule. These subnetworks must have purpose set to PRIVATE_NAT. This field is used for private NAT. *)
    source_nat_drain_ips : string list option;
        (** A list of URLs of the IP resources to be drained. These IPs must be valid static external IPs that have been assigned to the NAT. These IPs should be used for updating/patching a NAT rule only. This field is used for public NAT. *)
    source_nat_drain_ranges : string list option;
        (** A list of URLs of subnetworks representing source ranges to be drained. This is only supported on patch/update, and these subnetworks must have previously been used as active ranges in this NAT Rule. This field is used for private NAT. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?source_nat_active_ips:string list ->
    ?source_nat_active_ranges:string list ->
    ?source_nat_drain_ips:string list ->
    ?source_nat_drain_ranges:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [rules] member of {!Gcloud_compute_v1.Router_nat.t}.

@canonical Gcloud_compute_v1.Router_nat_rule *)
module Router_nat_rule : sig
  type t = {
    action : Router_nat_rule_action.t option;
        (** The action to be enforced for traffic that matches this rule. *)
    description : string option;  (** An optional description of this rule. *)
    match_ : string option;
        (** CEL expression that specifies the match condition that egress traffic from a VM is evaluated against. If it evaluates to true, the corresponding [action] is enforced.

The following examples are valid match expressions for public NAT:

[inIpRange(destination.ip, '1.1.0.0/16') || inIpRange(destination.ip, '2.2.0.0/16')]

[destination.ip == '1.1.0.1' || destination.ip == '8.8.8.8']

The following examples are valid match expressions for private NAT:

(NAT 44) [nexthop.hub == '//networkconnectivity.googleapis.com/projects/my-project/locations/global/hubs/hub-1']

[nexthop.is_hybrid]

(NAT 64) [isIPv6(source.ip)] *)
    rule_number : int option;
        (** An integer uniquely identifying a rule in the list. The rule number must be a positive value between 0 and 65000, and must be unique among rules within a NAT. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?action:Router_nat_rule_action.t ->
    ?description:string ->
    ?match_:string ->
    ?rule_number:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specify the Nat option, which can take one of the following values:

{ul
{- ALL_SUBNETWORKS_ALL_IP_RANGES: All of the IP ranges in every Subnetwork are allowed to Nat.}
{- ALL_SUBNETWORKS_ALL_PRIMARY_IP_RANGES: All of the primary IP ranges in every Subnetwork are allowed to Nat.}
{- LIST_OF_SUBNETWORKS: A list of Subnetworks are allowed to Nat (specified in the field subnetwork below)}}

The default is SUBNETWORK_IP_RANGE_TO_NAT_OPTION_UNSPECIFIED. Note that if this field contains ALL_SUBNETWORKS_ALL_IP_RANGES then there should not be any other Router.Nat section in any Router for this network in this region.

@canonical Gcloud_compute_v1.Router_nat_source_subnetwork_ip_ranges_to_nat *)
module Router_nat_source_subnetwork_ip_ranges_to_nat : sig
  type t =
    | ALL_SUBNETWORKS_ALL_IP_RANGES
        (** All the IP ranges in every Subnetwork are allowed to Nat. *)
    | ALL_SUBNETWORKS_ALL_PRIMARY_IP_RANGES
        (** All the primary IP ranges in every Subnetwork are allowed to Nat. *)
    | LIST_OF_SUBNETWORKS
        (** A list of Subnetworks are allowed to Nat (specified in the field subnetwork below) *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specify the Nat option for NAT64, which can take one of the following values:

{ul
{- ALL_IPV6_SUBNETWORKS: All of the IP ranges in every Subnetwork are allowed to Nat.}
{- LIST_OF_IPV6_SUBNETWORKS: A list of Subnetworks are allowed to Nat (specified in the field nat64_subnetwork below)}}

The default is NAT64_OPTION_UNSPECIFIED. Note that if this field contains NAT64_ALL_V6_SUBNETWORKS no other Router.Nat section in this region can also enable NAT64 for any Subnetworks in this network. Other Router.Nat sections can still be present to enable NAT44 only.

@canonical Gcloud_compute_v1.Router_nat_source_subnetwork_ip_ranges_to_nat64 *)
module Router_nat_source_subnetwork_ip_ranges_to_nat64 : sig
  type t =
    | ALL_IPV6_SUBNETWORKS
        (** NAT64 is enabled for all the IPv6 subnet ranges. In dual stack subnets, NAT64 will only be enabled for IPv6-only VMs. *)
    | LIST_OF_IPV6_SUBNETWORKS
        (** NAT64 is enabled for a list of IPv6 subnet ranges. In dual stack subnets, NAT64 will only be enabled for IPv6-only VMs. If this option is used, the nat64_subnetworks field must be specified. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [sourceIpRangesToNat] member of {!Gcloud_compute_v1.Router_nat_subnetwork_to_nat.t}.

@canonical Gcloud_compute_v1.Router_nat_subnetwork_to_nat_source_ip_ranges_to_nat_item *)
module Router_nat_subnetwork_to_nat_source_ip_ranges_to_nat_item : sig
  type t =
    | ALL_IP_RANGES
        (** The primary and all the secondary ranges are allowed to Nat. *)
    | LIST_OF_SECONDARY_IP_RANGES
        (** A list of secondary ranges are allowed to Nat. *)
    | PRIMARY_IP_RANGE  (** The primary range is allowed to Nat. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines the IP ranges that want to use NAT for a subnetwork.

@canonical Gcloud_compute_v1.Router_nat_subnetwork_to_nat *)
module Router_nat_subnetwork_to_nat : sig
  type t = {
    name : string option;
        (** URL for the subnetwork resource that will use NAT. *)
    secondary_ip_range_names : string list option;
        [@ocaml.doc
          "A list of the secondary ranges of the Subnetwork that are allowed \
           to use NAT. This can be populated only if \
           \"LIST_OF_SECONDARY_IP_RANGES\" is one of the values in \
           source_ip_ranges_to_nat."]
    source_ip_ranges_to_nat :
      Router_nat_subnetwork_to_nat_source_ip_ranges_to_nat_item.t list option;
        [@ocaml.doc
          "Specify the options for NAT ranges in the Subnetwork. All options \
           of a single value are valid except NAT_IP_RANGE_OPTION_UNSPECIFIED. \
           The only valid option with multiple values is: \
           \\[\"PRIMARY_IP_RANGE\", \"LIST_OF_SECONDARY_IP_RANGES\"\\] \
           Default: \\[ALL_IP_RANGES\\]"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string ->
    ?secondary_ip_range_names:string list ->
    ?source_ip_ranges_to_nat:
      Router_nat_subnetwork_to_nat_source_ip_ranges_to_nat_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Indicates whether this NAT is used for public or private IP translation. If unspecified, it defaults to PUBLIC.

@canonical Gcloud_compute_v1.Router_nat_type *)
module Router_nat_type : sig
  type t =
    | PRIVATE  (** NAT used for private IP translation. *)
    | PUBLIC  (** NAT used for public IP translation. This is the default. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a Nat resource. It enables the VMs within the specified subnetworks to access Internet without external IP addresses. It specifies a list of subnetworks (and the ranges within) that want to use NAT. Customers can also provide the external IPs that would be used for NAT. GCP would auto-allocate ephemeral IPs if no external IPs are provided.

@canonical Gcloud_compute_v1.Router_nat *)
module Router_nat : sig
  type t = {
    auto_network_tier : Router_nat_auto_network_tier.t option;
        (** The network tier to use when automatically reserving NAT IP addresses. Must be one of: PREMIUM, STANDARD. If not specified, then the current project-level default tier is used. *)
    drain_nat_ips : string list option;
        (** A list of URLs of the IP resources to be drained. These IPs must be valid static external IPs that have been assigned to the NAT. These IPs should be used for updating/patching a NAT only. *)
    effective_tcp_time_wait_timeout_sec : int option;
        (** Output only. Effective timeout (in seconds) for TCP connections that are in TIME_WAIT state. This value is equal to tcp_time_wait_timeout_sec. If tcp_time_wait_timeout_sec isn't set, the effective timeout is 30s or 120s. The field is output only. *)
    enable_dynamic_port_allocation : bool option;
        (** Enable Dynamic Port Allocation.

If not specified, it is disabled by default.

If set to true,

{ul
{- Dynamic Port Allocation will be enabled on this NAT config.}
{- enableEndpointIndependentMapping cannot be set to true.}
{- If minPorts is set, minPortsPerVm must be set to a power of two greater than or equal to 32. If minPortsPerVm is not set, a minimum of 32 ports will be allocated to a VM from this NAT config.}} *)
    enable_endpoint_independent_mapping : bool option;
    endpoint_types : Router_nat_endpoint_types_item.t list option;
        (** List of NAT-ted endpoint types supported by the Nat Gateway. If the list is empty, then it will be equivalent to include ENDPOINT_TYPE_VM *)
    icmp_idle_timeout_sec : int option;
        (** Timeout (in seconds) for ICMP connections. Defaults to 30s if not set. *)
    log_config : Router_nat_log_config.t option;
        (** Configure logging on this NAT. *)
    max_ports_per_vm : int option;
        (** Maximum number of ports allocated to a VM from this NAT config when Dynamic Port Allocation is enabled.

If Dynamic Port Allocation is not enabled, this field has no effect.

If Dynamic Port Allocation is enabled, and this field is set, it must be set to a power of two greater than minPortsPerVm, or 64 if minPortsPerVm is not set.

If Dynamic Port Allocation is enabled and this field is not set, a maximum of 65536 ports will be allocated to a VM from this NAT config. *)
    min_ports_per_vm : int option;
        (** Minimum number of ports allocated to a VM from this NAT config. If not set, a default number of ports is allocated to a VM. This is rounded up to the nearest power of 2. For example, if the value of this field is 50, at least 64 ports are allocated to a VM. *)
    name : string option;
        (** Unique name of this Nat service. The name must be 1-63 characters long and comply withRFC1035. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    nat64_subnetworks : Router_nat_subnetwork_to_nat64.t list option;
        (** List of Subnetwork resources whose traffic should be translated by NAT64 Gateway. It is used only when LIST_OF_IPV6_SUBNETWORKS is selected for the SubnetworkIpRangeToNat64Option above. *)
    nat_ip_allocate_option : Router_nat_nat_ip_allocate_option.t option;
        (** Specify the NatIpAllocateOption, which can take one of the following values:

{ul
{- MANUAL_ONLY: Uses only Nat IP addresses provided by customers. When there are not enough specified Nat IPs, the Nat service fails for new VMs.}
{- AUTO_ONLY: Nat IPs are allocated by Google Cloud Platform; customers can't specify any Nat IPs. When choosing AUTO_ONLY, then nat_ip should be empty.}} *)
    nat_ips : string list option;
        (** A list of URLs of the IP resources used for this Nat service. These IP addresses must be valid static external IP addresses assigned to the project. *)
    rules : Router_nat_rule.t list option;
        (** A list of rules associated with this NAT. *)
    source_subnetwork_ip_ranges_to_nat :
      Router_nat_source_subnetwork_ip_ranges_to_nat.t option;
        (** Specify the Nat option, which can take one of the following values:

{ul
{- ALL_SUBNETWORKS_ALL_IP_RANGES: All of the IP ranges in every Subnetwork are allowed to Nat.}
{- ALL_SUBNETWORKS_ALL_PRIMARY_IP_RANGES: All of the primary IP ranges in every Subnetwork are allowed to Nat.}
{- LIST_OF_SUBNETWORKS: A list of Subnetworks are allowed to Nat (specified in the field subnetwork below)}}

The default is SUBNETWORK_IP_RANGE_TO_NAT_OPTION_UNSPECIFIED. Note that if this field contains ALL_SUBNETWORKS_ALL_IP_RANGES then there should not be any other Router.Nat section in any Router for this network in this region. *)
    source_subnetwork_ip_ranges_to_nat64 :
      Router_nat_source_subnetwork_ip_ranges_to_nat64.t option;
        (** Specify the Nat option for NAT64, which can take one of the following values:

{ul
{- ALL_IPV6_SUBNETWORKS: All of the IP ranges in every Subnetwork are allowed to Nat.}
{- LIST_OF_IPV6_SUBNETWORKS: A list of Subnetworks are allowed to Nat (specified in the field nat64_subnetwork below)}}

The default is NAT64_OPTION_UNSPECIFIED. Note that if this field contains NAT64_ALL_V6_SUBNETWORKS no other Router.Nat section in this region can also enable NAT64 for any Subnetworks in this network. Other Router.Nat sections can still be present to enable NAT44 only. *)
    subnetworks : Router_nat_subnetwork_to_nat.t list option;
        (** A list of Subnetwork resources whose traffic should be translated by NAT Gateway. It is used only when LIST_OF_SUBNETWORKS is selected for the SubnetworkIpRangeToNatOption above. *)
    tcp_established_idle_timeout_sec : int option;
        (** Timeout (in seconds) for TCP established connections. Defaults to 1200s if not set. *)
    tcp_time_wait_timeout_sec : int option;
        (** Timeout (in seconds) for TCP connections that are in TIME_WAIT state. Defaults to 120s if not set. *)
    tcp_transitory_idle_timeout_sec : int option;
        (** Timeout (in seconds) for TCP transitory connections. Defaults to 30s if not set. *)
    type_ : Router_nat_type.t option;
        (** Indicates whether this NAT is used for public or private IP translation. If unspecified, it defaults to PUBLIC. *)
    udp_idle_timeout_sec : int option;
        (** Timeout (in seconds) for UDP connections. Defaults to 30s if not set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_network_tier:Router_nat_auto_network_tier.t ->
    ?drain_nat_ips:string list ->
    ?effective_tcp_time_wait_timeout_sec:int ->
    ?enable_dynamic_port_allocation:bool ->
    ?enable_endpoint_independent_mapping:bool ->
    ?endpoint_types:Router_nat_endpoint_types_item.t list ->
    ?icmp_idle_timeout_sec:int ->
    ?log_config:Router_nat_log_config.t ->
    ?max_ports_per_vm:int ->
    ?min_ports_per_vm:int ->
    ?name:string ->
    ?nat64_subnetworks:Router_nat_subnetwork_to_nat64.t list ->
    ?nat_ip_allocate_option:Router_nat_nat_ip_allocate_option.t ->
    ?nat_ips:string list ->
    ?rules:Router_nat_rule.t list ->
    ?source_subnetwork_ip_ranges_to_nat:
      Router_nat_source_subnetwork_ip_ranges_to_nat.t ->
    ?source_subnetwork_ip_ranges_to_nat64:
      Router_nat_source_subnetwork_ip_ranges_to_nat64.t ->
    ?subnetworks:Router_nat_subnetwork_to_nat.t list ->
    ?tcp_established_idle_timeout_sec:int ->
    ?tcp_time_wait_timeout_sec:int ->
    ?tcp_transitory_idle_timeout_sec:int ->
    ?type_:Router_nat_type.t ->
    ?udp_idle_timeout_sec:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Additional router parameters.

@canonical Gcloud_compute_v1.Router_params *)
module Router_params : sig
  type t = {
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Tag keys/values directly bound to this resource. The field is \
           allowed for INSERT only. The keys/values to set on the resource \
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

(** Represents a Cloud Router resource.

For more information about Cloud Router, read theCloud Router overview.

@canonical Gcloud_compute_v1.Router *)
module Router : sig
  type t = {
    bgp : Router_bgp.t option;  (** BGP information specific to this router. *)
    bgp_peers : Router_bgp_peer.t list option;
        (** BGP information that must be configured into the routing stack to establish BGP peering. This information must specify the peer ASN and either the interface name, IP address, or peer IP address. Please refer toRFC4273. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    encrypted_interconnect_router : bool option;
        (** Indicates if a router is dedicated for use with encrypted VLAN attachments (interconnectAttachments). *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    interfaces : Router_interface.t list option;
        (** Router interfaces. To create a BGP peer that uses a router interface, the interface must have one of the following fields specified:

{ul
{- linkedVpnTunnel}
{- linkedInterconnectAttachment}
{- subnetwork}}

You can create a router interface without any of these fields specified. However, you cannot create a BGP peer that uses that interface. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#router for routers. Default: [compute#router]. *)
    md5_authentication_keys : Router_md5_authentication_key.t list option;
        (** Keys used for MD5 authentication. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    nats : Router_nat.t list option;
        (** A list of NAT services created in this router. *)
    ncc_gateway : string option;
        (** URI of the ncc_gateway to which this router associated. *)
    network : string option;
        (** URI of the network to which this router belongs. *)
    params : Router_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    region : string option;
        (** \[Output Only\] URI of the region where the router resides. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bgp:Router_bgp.t ->
    ?bgp_peers:Router_bgp_peer.t list ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?encrypted_interconnect_router:bool ->
    ?id:int64 ->
    ?interfaces:Router_interface.t list ->
    ?kind:string ->
    ?md5_authentication_keys:Router_md5_authentication_key.t list ->
    ?name:string ->
    ?nats:Router_nat.t list ->
    ?ncc_gateway:string ->
    ?network:string ->
    ?params:Router_params.t ->
    ?region:string ->
    ?self_link:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Routers_scoped_list_warning_code *)
module Routers_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Routers_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Routers_scoped_list_warning_data_item *)
module Routers_scoped_list_warning_data_item : sig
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

(** Informational warning which replaces the list of routers when the list is empty.

@canonical Gcloud_compute_v1.Routers_scoped_list_warning *)
module Routers_scoped_list_warning : sig
  type t = {
    code : Routers_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Routers_scoped_list_warning_data_item.t list option;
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
    ?code:Routers_scoped_list_warning_code.t ->
    ?data:Routers_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Router_aggregated_list.t}.

@canonical Gcloud_compute_v1.Routers_scoped_list *)
module Routers_scoped_list : sig
  type t = {
    routers : Router.t list option;
        (** A list of routers contained in this scope. *)
    warning : Routers_scoped_list_warning.t option;
        (** Informational warning which replaces the list of routers when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?routers:Router.t list ->
    ?warning:Routers_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Router_aggregated_list_warning_code *)
module Router_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Router_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Router_aggregated_list_warning_data_item *)
module Router_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Router_aggregated_list_warning *)
module Router_aggregated_list_warning : sig
  type t = {
    code : Router_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Router_aggregated_list_warning_data_item.t list option;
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
    ?code:Router_aggregated_list_warning_code.t ->
    ?data:Router_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of routers.

@canonical Gcloud_compute_v1.Router_aggregated_list *)
module Router_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Routers_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of Router resources. *)
    kind : string option;
        (** Output only. Type of resource. Default: [compute#routerAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Router_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Routers_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Router_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Router_list_warning_code *)
module Router_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Router_list_warning.t}.

@canonical Gcloud_compute_v1.Router_list_warning_data_item *)
module Router_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Router_list_warning *)
module Router_list_warning : sig
  type t = {
    code : Router_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Router_list_warning_data_item.t list option;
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
    ?code:Router_list_warning_code.t ->
    ?data:Router_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of Router resources.

@canonical Gcloud_compute_v1.Router_list *)
module Router_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Router.t list option;  (** A list of Router resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#router for routers. Default: [compute#routerList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Router_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Router.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Router_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Status of the BGP peer: \{UP, DOWN\}

@canonical Gcloud_compute_v1.Router_status_bgp_peer_status_status *)
module Router_status_bgp_peer_status_status : sig
  type t =
    | DOWN
    | UNKNOWN
    | UP
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Indicates why particular status was returned.

@canonical Gcloud_compute_v1.Router_status_bgp_peer_status_status_reason *)
module Router_status_bgp_peer_status_status_reason : sig
  type t =
    | IPV4_PEER_ON_IPV6_ONLY_CONNECTION
        (** BGP peer disabled because it requires IPv4 but the underlying connection is IPv6-only. *)
    | IPV6_PEER_ON_IPV4_ONLY_CONNECTION
        (** BGP peer disabled because it requires IPv6 but the underlying connection is IPv4-only. *)
    | MD5_AUTH_INTERNAL_PROBLEM
        (** Indicates internal problems with configuration of MD5 authentication. This particular reason can only be returned when md5AuthEnabled is true and status is DOWN. *)
    | STATUS_REASON_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [bgpPeerStatus] member of {!Gcloud_compute_v1.Router_status.t}.

@canonical Gcloud_compute_v1.Router_status_bgp_peer_status *)
module Router_status_bgp_peer_status : sig
  type t = {
    advertised_routes : Route.t list option;
        (** Routes that were advertised to the remote BGP peer *)
    bfd_status : Bfd_status.t option;  (** Next free: 15 *)
    depreferenced : bool option;
        (** Output only. \[Output Only\] Indicates whether the BGP peer is in a depreferenced state. *)
    enable_ipv4 : bool option;
        (** Output only. Enable IPv4 traffic over BGP Peer. It is enabled by default if the peerIpAddress is version 4. *)
    enable_ipv6 : bool option;
        (** Output only. Enable IPv6 traffic over BGP Peer. It is enabled by default if the peerIpAddress is version 6. *)
    ip_address : string option;
        (** Output only. IP address of the local BGP interface. *)
    ipv4_nexthop_address : string option;
        (** Output only. IPv4 address of the local BGP interface. *)
    ipv6_nexthop_address : string option;
        (** Output only. IPv6 address of the local BGP interface. *)
    linked_vpn_tunnel : string option;
        (** Output only. URL of the VPN tunnel that this BGP peer controls. *)
    md5_auth_enabled : bool option;
        (** Informs whether MD5 authentication is enabled on this BGP peer. *)
    name : string option;
        (** Output only. Name of this BGP peer. Unique within the Routers resource. *)
    num_learned_routes : int option;
        (** Output only. Number of routes learned from the remote BGP Peer. *)
    peer_ip_address : string option;
        (** Output only. IP address of the remote BGP interface. *)
    peer_ipv4_nexthop_address : string option;
        (** Output only. IPv4 address of the remote BGP interface. *)
    peer_ipv6_nexthop_address : string option;
        (** Output only. IPv6 address of the remote BGP interface. *)
    router_appliance_instance : string option;
        (** Output only. \[Output only\] URI of the VM instance that is used as third-party router appliances such as Next Gen Firewalls, Virtual Routers, or Router Appliances. The VM instance is the peer side of the BGP session. *)
    state : string option;
        (** Output only. The state of the BGP session. For a list of possible values for this field, seeBGP session states. *)
    status : Router_status_bgp_peer_status_status.t option;
        (** Output only. Status of the BGP peer: \{UP, DOWN\} *)
    status_reason : Router_status_bgp_peer_status_status_reason.t option;
        (** Indicates why particular status was returned. *)
    uptime : string option;
        (** Output only. Time this session has been up. Format: 14 years, 51 weeks, 6 days, 23 hours, 59 minutes, 59 seconds *)
    uptime_seconds : string option;
        (** Output only. Time this session has been up, in seconds. Format: 145 *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?advertised_routes:Route.t list ->
    ?bfd_status:Bfd_status.t ->
    ?depreferenced:bool ->
    ?enable_ipv4:bool ->
    ?enable_ipv6:bool ->
    ?ip_address:string ->
    ?ipv4_nexthop_address:string ->
    ?ipv6_nexthop_address:string ->
    ?linked_vpn_tunnel:string ->
    ?md5_auth_enabled:bool ->
    ?name:string ->
    ?num_learned_routes:int ->
    ?peer_ip_address:string ->
    ?peer_ipv4_nexthop_address:string ->
    ?peer_ipv6_nexthop_address:string ->
    ?router_appliance_instance:string ->
    ?state:string ->
    ?status:Router_status_bgp_peer_status_status.t ->
    ?status_reason:Router_status_bgp_peer_status_status_reason.t ->
    ?uptime:string ->
    ?uptime_seconds:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Status of a NAT Rule contained in this NAT.

@canonical Gcloud_compute_v1.Router_status_nat_status_nat_rule_status *)
module Router_status_nat_status_nat_rule_status : sig
  type t = {
    active_nat_ips : string list option;
        [@ocaml.doc
          "Output only. A list of active IPs for NAT. Example: \\[\"1.1.1.1\", \
           \"179.12.26.133\"\\]."]
    drain_nat_ips : string list option;
        [@ocaml.doc
          "Output only. A list of IPs for NAT that are in drain mode. Example: \
           \\[\"1.1.1.1\", \"179.12.26.133\"\\]."]
    min_extra_ips_needed : int option;
        (** Output only. The number of extra IPs to allocate. This will be greater than 0 only if the existing IPs in this NAT Rule are NOT enough to allow all configured VMs to use NAT. *)
    num_vm_endpoints_with_nat_mappings : int option;
        (** Output only. Number of VM endpoints (i.e., NICs) that have NAT Mappings from this NAT Rule. *)
    rule_number : int option;  (** Output only. Rule number of the rule. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?active_nat_ips:string list ->
    ?drain_nat_ips:string list ->
    ?min_extra_ips_needed:int ->
    ?num_vm_endpoints_with_nat_mappings:int ->
    ?rule_number:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Status of a NAT contained in this router.

@canonical Gcloud_compute_v1.Router_status_nat_status *)
module Router_status_nat_status : sig
  type t = {
    auto_allocated_nat_ips : string list option;
        [@ocaml.doc
          "Output only. A list of IPs auto-allocated for NAT. Example: \
           \\[\"1.1.1.1\", \"129.2.16.89\"\\]"]
    drain_auto_allocated_nat_ips : string list option;
        [@ocaml.doc
          "Output only. A list of IPs auto-allocated for NAT that are in drain \
           mode. Example: \\[\"1.1.1.1\", \"179.12.26.133\"\\]."]
    drain_user_allocated_nat_ips : string list option;
        [@ocaml.doc
          "Output only. A list of IPs user-allocated for NAT that are in drain \
           mode. Example: \\[\"1.1.1.1\", \"179.12.26.133\"\\]."]
    min_extra_nat_ips_needed : int option;
        (** Output only. The number of extra IPs to allocate. This will be greater than 0 only if user-specified IPs are NOT enough to allow all configured VMs to use NAT. This value is meaningful only when auto-allocation of NAT IPs is {e not} used. *)
    name : string option;  (** Output only. Unique name of this NAT. *)
    num_vm_endpoints_with_nat_mappings : int option;
        (** Output only. Number of VM endpoints (i.e., Nics) that can use NAT. *)
    rule_status : Router_status_nat_status_nat_rule_status.t list option;
        (** Status of rules in this NAT. *)
    user_allocated_nat_ip_resources : string list option;
        (** Output only. A list of fully qualified URLs of reserved IP address resources. *)
    user_allocated_nat_ips : string list option;
        [@ocaml.doc
          "Output only. A list of IPs user-allocated for NAT. They will be raw \
           IP strings like \"179.12.26.133\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_allocated_nat_ips:string list ->
    ?drain_auto_allocated_nat_ips:string list ->
    ?drain_user_allocated_nat_ips:string list ->
    ?min_extra_nat_ips_needed:int ->
    ?name:string ->
    ?num_vm_endpoints_with_nat_mappings:int ->
    ?rule_status:Router_status_nat_status_nat_rule_status.t list ->
    ?user_allocated_nat_ip_resources:string list ->
    ?user_allocated_nat_ips:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [result] member of {!Gcloud_compute_v1.Router_status_response.t}.

@canonical Gcloud_compute_v1.Router_status *)
module Router_status : sig
  type t = {
    best_routes : Route.t list option;
        (** A list of the best dynamic routes for this Cloud Router's Virtual Private Cloud (VPC) network in the same region as this Cloud Router.

Lists all of the best routes per prefix that are programmed into this region's VPC data plane.

When global dynamic routing mode is turned on in the VPC network, this list can include cross-region dynamic routes from Cloud Routers in other regions. *)
    best_routes_for_router : Route.t list option;
        (** A list of the best BGP routes learned by this Cloud Router.

It is possible that routes listed might not be programmed into the data plane, if the Google Cloud control plane finds a more optimal route for a prefix than a route learned by this Cloud Router. *)
    bgp_peer_status : Router_status_bgp_peer_status.t list option;
    nat_status : Router_status_nat_status.t list option;
    ncc_gateway : string option;
        (** URI of the ncc_gateway to which this router associated. *)
    network : string option;
        (** URI of the network to which this router belongs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?best_routes:Route.t list ->
    ?best_routes_for_router:Route.t list ->
    ?bgp_peer_status:Router_status_bgp_peer_status.t list ->
    ?nat_status:Router_status_nat_status.t list ->
    ?ncc_gateway:string ->
    ?network:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Router_status_response *)
module Router_status_response : sig
  type t = {
    kind : string option;
        (** Output only. Type of resource. Default: [compute#routerStatusResponse]. *)
    result : Router_status.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?kind:string -> ?result:Router_status.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Routers_get_named_set_response *)
module Routers_get_named_set_response : sig
  type t = {
    etag : string option;  (** end_interface: MixerGetResponseWithEtagBuilder *)
    resource : Named_set.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?etag:string -> ?resource:Named_set.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Routers_get_route_policy_response *)
module Routers_get_route_policy_response : sig
  type t = { resource : Route_policy.t option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource:Route_policy.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Routers_list_bgp_routes_warning_code *)
module Routers_list_bgp_routes_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Routers_list_bgp_routes_warning.t}.

@canonical Gcloud_compute_v1.Routers_list_bgp_routes_warning_data_item *)
module Routers_list_bgp_routes_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Routers_list_bgp_routes_warning *)
module Routers_list_bgp_routes_warning : sig
  type t = {
    code : Routers_list_bgp_routes_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Routers_list_bgp_routes_warning_data_item.t list option;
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
    ?code:Routers_list_bgp_routes_warning_code.t ->
    ?data:Routers_list_bgp_routes_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Routers_list_bgp_routes *)
module Routers_list_bgp_routes : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#routersListBgpRoutes for lists of bgp routes. Default: [compute#routersListBgpRoutes]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    result : Bgp_route.t list option;
        (** \[Output Only\] A list of bgp routes. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Routers_list_bgp_routes_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?kind:string ->
    ?next_page_token:string ->
    ?result:Bgp_route.t list ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Routers_list_bgp_routes_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Routers_list_named_sets_warning_code *)
module Routers_list_named_sets_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Routers_list_named_sets_warning.t}.

@canonical Gcloud_compute_v1.Routers_list_named_sets_warning_data_item *)
module Routers_list_named_sets_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Routers_list_named_sets_warning *)
module Routers_list_named_sets_warning : sig
  type t = {
    code : Routers_list_named_sets_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Routers_list_named_sets_warning_data_item.t list option;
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
    ?code:Routers_list_named_sets_warning_code.t ->
    ?data:Routers_list_named_sets_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Routers_list_named_sets *)
module Routers_list_named_sets : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#routersListNamedSets for lists of named sets. Default: [compute#routersListNamedSets]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    result : Named_set.t list option;
        (** \[Output Only\] A list of named sets. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Routers_list_named_sets_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?kind:string ->
    ?next_page_token:string ->
    ?result:Named_set.t list ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Routers_list_named_sets_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Routers_list_route_policies_warning_code *)
module Routers_list_route_policies_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Routers_list_route_policies_warning.t}.

@canonical Gcloud_compute_v1.Routers_list_route_policies_warning_data_item *)
module Routers_list_route_policies_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Routers_list_route_policies_warning *)
module Routers_list_route_policies_warning : sig
  type t = {
    code : Routers_list_route_policies_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Routers_list_route_policies_warning_data_item.t list option;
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
    ?code:Routers_list_route_policies_warning_code.t ->
    ?data:Routers_list_route_policies_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Routers_list_route_policies *)
module Routers_list_route_policies : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#routersListRoutePolicies for lists of route policies. Default: [compute#routersListRoutePolicies]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    result : Route_policy.t list option;
        (** \[Output Only\] A list of route policies. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Routers_list_route_policies_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?kind:string ->
    ?next_page_token:string ->
    ?result:Route_policy.t list ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Routers_list_route_policies_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Routers_preview_response *)
module Routers_preview_response : sig
  type t = { resource : Router.t option  (** Preview of given router. *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource:Router.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Contains information of NAT Mappings provided by a NAT Rule.

@canonical Gcloud_compute_v1.Vm_endpoint_nat_mappings_interface_nat_mappings_nat_rule_mappings *)
module Vm_endpoint_nat_mappings_interface_nat_mappings_nat_rule_mappings : sig
  type t = {
    drain_nat_ip_port_ranges : string list option;
        [@ocaml.doc
          "Output only. List of all drain IP:port-range mappings assigned to \
           this interface by this rule. These ranges are inclusive, that is, \
           both the first and the last ports can be used for NAT. Example: \
           \\[\"2.2.2.2:12345-12355\", \"1.1.1.1:2234-2234\"\\]."]
    nat_ip_port_ranges : string list option;
        [@ocaml.doc
          "Output only. A list of all IP:port-range mappings assigned to this \
           interface by this rule. These ranges are inclusive, that is, both \
           the first and the last ports can be used for NAT. Example: \
           \\[\"2.2.2.2:12345-12355\", \"1.1.1.1:2234-2234\"\\]."]
    num_total_drain_nat_ports : int option;
        (** Output only. Total number of drain ports across all NAT IPs allocated to this interface by this rule. It equals the aggregated port number in the field drain_nat_ip_port_ranges. *)
    num_total_nat_ports : int option;
        (** Output only. Total number of ports across all NAT IPs allocated to this interface by this rule. It equals the aggregated port number in the field nat_ip_port_ranges. *)
    rule_number : int option;  (** Output only. Rule number of the NAT Rule. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?drain_nat_ip_port_ranges:string list ->
    ?nat_ip_port_ranges:string list ->
    ?num_total_drain_nat_ports:int ->
    ?num_total_nat_ports:int ->
    ?rule_number:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contain information of Nat mapping for an interface of this endpoint.

@canonical Gcloud_compute_v1.Vm_endpoint_nat_mappings_interface_nat_mappings *)
module Vm_endpoint_nat_mappings_interface_nat_mappings : sig
  type t = {
    drain_nat_ip_port_ranges : string list option;
        [@ocaml.doc
          "Output only. List of all drain IP:port-range mappings assigned to \
           this interface. These ranges are inclusive, that is, both the first \
           and the last ports can be used for NAT. Example: \
           \\[\"2.2.2.2:12345-12355\", \"1.1.1.1:2234-2234\"\\]."]
    nat_ip_port_ranges : string list option;
        [@ocaml.doc
          "Output only. A list of all IP:port-range mappings assigned to this \
           interface. These ranges are inclusive, that is, both the first and \
           the last ports can be used for NAT. Example: \
           \\[\"2.2.2.2:12345-12355\", \"1.1.1.1:2234-2234\"\\]."]
    num_total_drain_nat_ports : int option;
        (** Output only. Total number of drain ports across all NAT IPs allocated to this interface. It equals to the aggregated port number in the field drain_nat_ip_port_ranges. *)
    num_total_nat_ports : int option;
        (** Output only. Total number of ports across all NAT IPs allocated to this interface. It equals to the aggregated port number in the field nat_ip_port_ranges. *)
    rule_mappings :
      Vm_endpoint_nat_mappings_interface_nat_mappings_nat_rule_mappings.t list
      option;
        (** Output only. Information about mappings provided by rules in this NAT. *)
    source_alias_ip_range : string option;
        [@ocaml.doc
          "Output only. Alias IP range for this interface endpoint. It will be \
           a private (RFC 1918) IP range. Examples: \"10.33.4.55/32\", or \
           \"192.168.5.0/24\"."]
    source_virtual_ip : string option;
        (** Output only. Primary IP of the VM for this NIC. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?drain_nat_ip_port_ranges:string list ->
    ?nat_ip_port_ranges:string list ->
    ?num_total_drain_nat_ports:int ->
    ?num_total_nat_ports:int ->
    ?rule_mappings:
      Vm_endpoint_nat_mappings_interface_nat_mappings_nat_rule_mappings.t list ->
    ?source_alias_ip_range:string ->
    ?source_virtual_ip:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contain information of Nat mapping for a VM endpoint (i.e., NIC).

@canonical Gcloud_compute_v1.Vm_endpoint_nat_mappings *)
module Vm_endpoint_nat_mappings : sig
  type t = {
    instance_name : string option;
        (** Output only. Name of the VM instance which the endpoint belongs to *)
    interface_nat_mappings :
      Vm_endpoint_nat_mappings_interface_nat_mappings.t list option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_name:string ->
    ?interface_nat_mappings:
      Vm_endpoint_nat_mappings_interface_nat_mappings.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Vm_endpoint_nat_mappings_list_warning_code *)
module Vm_endpoint_nat_mappings_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Vm_endpoint_nat_mappings_list_warning.t}.

@canonical Gcloud_compute_v1.Vm_endpoint_nat_mappings_list_warning_data_item *)
module Vm_endpoint_nat_mappings_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Vm_endpoint_nat_mappings_list_warning *)
module Vm_endpoint_nat_mappings_list_warning : sig
  type t = {
    code : Vm_endpoint_nat_mappings_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Vm_endpoint_nat_mappings_list_warning_data_item.t list option;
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
    ?code:Vm_endpoint_nat_mappings_list_warning_code.t ->
    ?data:Vm_endpoint_nat_mappings_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of VmEndpointNatMappings.

@canonical Gcloud_compute_v1.Vm_endpoint_nat_mappings_list *)
module Vm_endpoint_nat_mappings_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#vmEndpointNatMappingsList for lists of Nat mappings of VM endpoints. Default: [compute#vmEndpointNatMappingsList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    result : Vm_endpoint_nat_mappings.t list option;
        (** \[Output Only\] A list of Nat mapping information of VM endpoints. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Vm_endpoint_nat_mappings_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?kind:string ->
    ?next_page_token:string ->
    ?result:Vm_endpoint_nat_mappings.t list ->
    ?self_link:string ->
    ?warning:Vm_endpoint_nat_mappings_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

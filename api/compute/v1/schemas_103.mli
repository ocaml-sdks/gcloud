(** Schemas (part 103): see {!Gcloud_compute_v1}. *)

(** Describing the ARP neighbor entries seen on this link

@canonical Gcloud_compute_v1.Interconnect_diagnostics_arp_entry *)
module Interconnect_diagnostics_arp_entry : sig
  type t = {
    ip_address : string option;  (** The IP address of this ARP neighbor. *)
    mac_address : string option;  (** The MAC address of this ARP neighbor. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ip_address:string -> ?mac_address:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The aggregation type of the bundle interface.

@canonical Gcloud_compute_v1.Interconnect_diagnostics_bundle_aggregation_type *)
module Interconnect_diagnostics_bundle_aggregation_type : sig
  type t =
    | BUNDLE_AGGREGATION_TYPE_LACP  (** LACP is enabled. *)
    | BUNDLE_AGGREGATION_TYPE_STATIC  (** LACP is disabled. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The operational status of the bundle interface.

@canonical Gcloud_compute_v1.Interconnect_diagnostics_bundle_operational_status *)
module Interconnect_diagnostics_bundle_operational_status : sig
  type t =
    | BUNDLE_OPERATIONAL_STATUS_DOWN
        (** If bundleAggregationType is LACP: LACP is not established and/or all links in the bundle have DOWN operational status. If bundleAggregationType is STATIC: one or more links in the bundle has DOWN operational status. *)
    | BUNDLE_OPERATIONAL_STATUS_UP
        (** If bundleAggregationType is LACP: LACP is established and at least one link in the bundle has UP operational status. If bundleAggregationType is STATIC: all links in the bundle (typically just one) have UP operational status. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The state of a LACP link, which can take one of the following values:

{ul
{- ACTIVE: The link is configured and active within the bundle.}
{- DETACHED: The link is not configured within the bundle. This means that the rest of the object should be empty.}}

@canonical Gcloud_compute_v1.Interconnect_diagnostics_link_lacp_status_state *)
module Interconnect_diagnostics_link_lacp_status_state : sig
  type t =
    | ACTIVE  (** The link is configured and active within the bundle. *)
    | DETACHED
        (** The link is not configured within the bundle, this means the rest of the object should be empty. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [lacpStatus] member of {!Gcloud_compute_v1.Interconnect_diagnostics_link_status.t}.

@canonical Gcloud_compute_v1.Interconnect_diagnostics_link_lacp_status *)
module Interconnect_diagnostics_link_lacp_status : sig
  type t = {
    google_system_id : string option;
        (** System ID of the port on Google's side of the LACP exchange. *)
    neighbor_system_id : string option;
        (** System ID of the port on the neighbor's side of the LACP exchange. *)
    state : Interconnect_diagnostics_link_lacp_status_state.t option;
        (** The state of a LACP link, which can take one of the following values:

{ul
{- ACTIVE: The link is configured and active within the bundle.}
{- DETACHED: The link is not configured within the bundle. This means that the rest of the object should be empty.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?google_system_id:string ->
    ?neighbor_system_id:string ->
    ?state:Interconnect_diagnostics_link_lacp_status_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Describes the status of MACsec encryption on the link.

@canonical Gcloud_compute_v1.Interconnect_diagnostics_macsec_status *)
module Interconnect_diagnostics_macsec_status : sig
  type t = {
    ckn : string option;
        (** Indicates the Connectivity Association Key Name (CKN) currently being used if MACsec is operational. *)
    operational : bool option;
        (** Indicates whether or not MACsec is operational on this link. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ckn:string -> ?operational:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The operational status of the link.

@canonical Gcloud_compute_v1.Interconnect_diagnostics_link_status_operational_status *)
module Interconnect_diagnostics_link_status_operational_status : sig
  type t =
    | LINK_OPERATIONAL_STATUS_DOWN
        (** The interface is unable to communicate with the remote end. *)
    | LINK_OPERATIONAL_STATUS_UP
        (** The interface has low level communication with the remote end. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The status of the current value when compared to the warning and alarm levels for the receiving or transmitting transceiver. Possible states include:

{[
- OK: The value has not crossed a warning threshold.
- LOW_WARNING: The value has crossed below the low
warning threshold. 
]}

{ul
{- HIGH_WARNING: The value has crossed above the high warning threshold. - LOW_ALARM: The value has crossed below the low alarm threshold. - HIGH_ALARM: The value has crossed above the high alarm threshold.}}

@canonical Gcloud_compute_v1.Interconnect_diagnostics_link_optical_power_state *)
module Interconnect_diagnostics_link_optical_power_state : sig
  type t =
    | HIGH_ALARM  (** The value has crossed above the high alarm threshold. *)
    | HIGH_WARNING
        (** The value of the current optical power has crossed above the high warning threshold. *)
    | LOW_ALARM
        (** The value of the current optical power has crossed below the low alarm threshold. *)
    | LOW_WARNING
        (** The value of the current optical power has crossed below the low warning threshold. *)
    | OK
        (** The value of the current optical power has not crossed a warning threshold. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [receivingOpticalPower] member of {!Gcloud_compute_v1.Interconnect_diagnostics_link_status.t}.

@canonical Gcloud_compute_v1.Interconnect_diagnostics_link_optical_power *)
module Interconnect_diagnostics_link_optical_power : sig
  type t = {
    state : Interconnect_diagnostics_link_optical_power_state.t option;
        (** The status of the current value when compared to the warning and alarm levels for the receiving or transmitting transceiver. Possible states include:

{[
- OK: The value has not crossed a warning threshold.
- LOW_WARNING: The value has crossed below the low
warning threshold. 
]}

{ul
{- HIGH_WARNING: The value has crossed above the high warning threshold. - LOW_ALARM: The value has crossed below the low alarm threshold. - HIGH_ALARM: The value has crossed above the high alarm threshold.}} *)
    value : float option;
        (** Value of the current receiving or transmitting optical power, read in dBm. Take a known good optical value, give it a 10% margin and trigger warnings relative to that value. In general, a -7dBm warning and a -11dBm alarm are good optical value estimates for most links. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?state:Interconnect_diagnostics_link_optical_power_state.t ->
    ?value:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [links] member of {!Gcloud_compute_v1.Interconnect_diagnostics.t}.

@canonical Gcloud_compute_v1.Interconnect_diagnostics_link_status *)
module Interconnect_diagnostics_link_status : sig
  type t = {
    arp_caches : Interconnect_diagnostics_arp_entry.t list option;
        (** A list of InterconnectDiagnostics.ARPEntry objects, describing the ARP neighbor entries seen on this link. This will be empty if the link is bundled *)
    circuit_id : string option;
        (** The unique ID for this link assigned during turn up by Google. *)
    google_demarc : string option;
        (** The Demarc address assigned by Google and provided in the LoA. *)
    lacp_status : Interconnect_diagnostics_link_lacp_status.t option;
    macsec : Interconnect_diagnostics_macsec_status.t option;
        (** Describes the status of MACsec encryption on this link. *)
    operational_status :
      Interconnect_diagnostics_link_status_operational_status.t option;
        (** The operational status of the link. *)
    receiving_optical_power :
      Interconnect_diagnostics_link_optical_power.t option;
        (** An InterconnectDiagnostics.LinkOpticalPower object, describing the current value and status of the received light level. *)
    transmitting_optical_power :
      Interconnect_diagnostics_link_optical_power.t option;
        (** An InterconnectDiagnostics.LinkOpticalPower object, describing the current value and status of the transmitted light level. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arp_caches:Interconnect_diagnostics_arp_entry.t list ->
    ?circuit_id:string ->
    ?google_demarc:string ->
    ?lacp_status:Interconnect_diagnostics_link_lacp_status.t ->
    ?macsec:Interconnect_diagnostics_macsec_status.t ->
    ?operational_status:
      Interconnect_diagnostics_link_status_operational_status.t ->
    ?receiving_optical_power:Interconnect_diagnostics_link_optical_power.t ->
    ?transmitting_optical_power:Interconnect_diagnostics_link_optical_power.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Diagnostics information about the Interconnect connection, which contains detailed and current technical information about Google's side of the connection.

@canonical Gcloud_compute_v1.Interconnect_diagnostics *)
module Interconnect_diagnostics : sig
  type t = {
    arp_caches : Interconnect_diagnostics_arp_entry.t list option;
        (** A list of InterconnectDiagnostics.ARPEntry objects, describing individual neighbors currently seen by the Google router in the ARP cache for the Interconnect. This will be empty when the Interconnect is not bundled. *)
    bundle_aggregation_type :
      Interconnect_diagnostics_bundle_aggregation_type.t option;
        (** The aggregation type of the bundle interface. *)
    bundle_operational_status :
      Interconnect_diagnostics_bundle_operational_status.t option;
        (** The operational status of the bundle interface. *)
    links : Interconnect_diagnostics_link_status.t list option;
        (** A list of InterconnectDiagnostics.LinkStatus objects, describing the status for each link on the Interconnect. *)
    mac_address : string option;
        (** The MAC address of the Interconnect's bundle interface. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arp_caches:Interconnect_diagnostics_arp_entry.t list ->
    ?bundle_aggregation_type:Interconnect_diagnostics_bundle_aggregation_type.t ->
    ?bundle_operational_status:
      Interconnect_diagnostics_bundle_operational_status.t ->
    ?links:Interconnect_diagnostics_link_status.t list ->
    ?mac_address:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

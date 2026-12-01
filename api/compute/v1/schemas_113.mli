(** Schemas (part 113): see {!Gcloud_compute_v1}. *)

(**/**)

module Interconnect_diagnostics = Schemas_103.Interconnect_diagnostics

(**/**)

(** TrafficClass whose bandwidth percentage is being specified.

@canonical Gcloud_compute_v1.Interconnect_application_aware_interconnect_bandwidth_percentage_traffic_class *)
module
  Interconnect_application_aware_interconnect_bandwidth_percentage_traffic_class : sig
  type t =
    | TC1  (** Traffic Class 1, corresponding to DSCP ranges (0-7) 000xxx. *)
    | TC2  (** Traffic Class 2, corresponding to DSCP ranges (8-15) 001xxx. *)
    | TC3  (** Traffic Class 3, corresponding to DSCP ranges (16-23) 010xxx. *)
    | TC4  (** Traffic Class 4, corresponding to DSCP ranges (24-31) 011xxx. *)
    | TC5  (** Traffic Class 5, corresponding to DSCP ranges (32-47) 10xxxx. *)
    | TC6  (** Traffic Class 6, corresponding to DSCP ranges (48-63) 11xxxx. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specify bandwidth percentages \[1-100\] for various traffic classes in BandwidthPercentagePolicy. The sum of all percentages must equal 100. All traffic classes must have a percentage value specified.

@canonical Gcloud_compute_v1.Interconnect_application_aware_interconnect_bandwidth_percentage *)
module Interconnect_application_aware_interconnect_bandwidth_percentage : sig
  type t = {
    percentage : int option;
        (** Bandwidth percentage for a specific traffic class. *)
    traffic_class :
      Interconnect_application_aware_interconnect_bandwidth_percentage_traffic_class
      .t
      option;
        (** TrafficClass whose bandwidth percentage is being specified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?percentage:int ->
    ?traffic_class:
      Interconnect_application_aware_interconnect_bandwidth_percentage_traffic_class
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [bandwidthPercentagePolicy] member of {!Gcloud_compute_v1.Interconnect_application_aware_interconnect.t}.

@canonical Gcloud_compute_v1.Interconnect_application_aware_interconnect_bandwidth_percentage_policy *)
module Interconnect_application_aware_interconnect_bandwidth_percentage_policy : sig
  type t = {
    bandwidth_percentages :
      Interconnect_application_aware_interconnect_bandwidth_percentage.t list
      option;
        (** Specify bandwidth percentages for various traffic classes for queuing type Bandwidth Percent. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bandwidth_percentages:
      Interconnect_application_aware_interconnect_bandwidth_percentage.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specify configuration for StrictPriorityPolicy.

@canonical Gcloud_compute_v1.Interconnect_application_aware_interconnect_strict_priority_policy *)
module Interconnect_application_aware_interconnect_strict_priority_policy : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration information for application awareness on this Cloud Interconnect.

@canonical Gcloud_compute_v1.Interconnect_application_aware_interconnect *)
module Interconnect_application_aware_interconnect : sig
  type t = {
    bandwidth_percentage_policy :
      Interconnect_application_aware_interconnect_bandwidth_percentage_policy.t
      option;
    profile_description : string option;
        (** Description for the application awareness profile on this Cloud Interconnect. *)
    shape_average_percentages :
      Interconnect_application_aware_interconnect_bandwidth_percentage.t list
      option;
        (** Optional field to specify a list of shape average percentages to be applied in conjunction with StrictPriorityPolicy or BandwidthPercentagePolicy. *)
    strict_priority_policy :
      Interconnect_application_aware_interconnect_strict_priority_policy.t
      option;
        (** Specify configuration for StrictPriorityPolicy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bandwidth_percentage_policy:
      Interconnect_application_aware_interconnect_bandwidth_percentage_policy.t ->
    ?profile_description:string ->
    ?shape_average_percentages:
      Interconnect_application_aware_interconnect_bandwidth_percentage.t list ->
    ?strict_priority_policy:
      Interconnect_application_aware_interconnect_strict_priority_policy.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [availableFeatures] member of {!Gcloud_compute_v1.Interconnect.t}.

@canonical Gcloud_compute_v1.Interconnect_available_features_item *)
module Interconnect_available_features_item : sig
  type t =
    | IF_CROSS_SITE_NETWORK  (** Cross-Site Networking *)
    | IF_L2_FORWARDING  (** L2 Interconnect Attachment Forwarding *)
    | IF_MACSEC  (** Media Access Control security (MACsec) *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Describes a single physical circuit between the Customer and Google. CircuitInfo objects are created by Google, so all fields are output only.

@canonical Gcloud_compute_v1.Interconnect_circuit_info *)
module Interconnect_circuit_info : sig
  type t = {
    customer_demarc_id : string option;
        (** Customer-side demarc ID for this circuit. *)
    google_circuit_id : string option;
        (** Google-assigned unique ID for this circuit. Assigned at circuit turn-up. *)
    google_demarc_id : string option;
        (** Google-side demarc ID for this circuit. Assigned at circuit turn-up and provided by Google to the customer in the LOA. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?customer_demarc_id:string ->
    ?google_circuit_id:string ->
    ?google_demarc_id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

module Interconnect_outage_notification_issue_type : sig
  type t =
    | IT_OUTAGE
        (** \[Deprecated\] The Interconnect may be completely out of service for some or all of the specified window. *)
    | IT_PARTIAL_OUTAGE
        (** \[Deprecated\] Some circuits comprising the Interconnect will be out of service during the expected window. The interconnect as a whole should remain up, albeit with reduced bandwidth. *)
    | OUTAGE
        (** The Interconnect may be completely out of service for some or all of the specified window. *)
    | PARTIAL_OUTAGE
        (** Some circuits comprising the Interconnect will be out of service during the expected window. The interconnect as a whole should remain up, albeit with reduced bandwidth. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "Form this outage is expected to take, which can take one of the following \
   values:\n\n\
   {ul\n\
   {- OUTAGE: The Interconnect may be completely out of service for some or \
   all of the specified window.}\n\
   {- PARTIAL_OUTAGE: Some circuits comprising the Interconnect as a whole \
   should remain up, but with reduced bandwidth.}}\n\n\
   Note that the versions of this enum prefixed with \"IT_\" have been \
   deprecated in favor of the unprefixed values.\n\n\
   @canonical Gcloud_compute_v1.Interconnect_outage_notification_issue_type"]

(** The party that generated this notification, which can take the following value:

{ul
{- GOOGLE: this notification as generated by Google.}}

Note that the value of NSRC_GOOGLE has been deprecated in favor of GOOGLE.

@canonical Gcloud_compute_v1.Interconnect_outage_notification_source *)
module Interconnect_outage_notification_source : sig
  type t =
    | GOOGLE  (** This notification was generated by Google. *)
    | NSRC_GOOGLE
        (** \[Deprecated\] This notification was generated by Google. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

module Interconnect_outage_notification_state : sig
  type t =
    | ACTIVE
        (** This outage notification is active. The event could be in the future, present, or past. See start_time and end_time for scheduling. *)
    | CANCELLED
        (** The outage associated with this notification was cancelled before the outage was due to start. *)
    | COMPLETED
        (** The outage associated with this notification is complete. *)
    | NS_ACTIVE
        (** \[Deprecated\] This outage notification is active. The event could be in the future, present, or past. See start_time and end_time for scheduling. *)
    | NS_CANCELED
        (** \[Deprecated\] The outage associated with this notification was canceled before the outage was due to start. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "State of this notification, which can take one of the following values:\n\n\
   {ul\n\
   {- ACTIVE: This outage notification is active. The event could be in the \
   past, present, or future. See start_time and end_time for scheduling.}\n\
   {- CANCELLED: The outage associated with this notification was cancelled \
   before the outage was due to start.}\n\
   {- COMPLETED: The outage associated with this notification is complete.}}\n\n\
   Note that the versions of this enum prefixed with \"NS_\" have been \
   deprecated in favor of the unprefixed values.\n\n\
   @canonical Gcloud_compute_v1.Interconnect_outage_notification_state"]

(** Description of a planned outage on this Interconnect.

@canonical Gcloud_compute_v1.Interconnect_outage_notification *)
module Interconnect_outage_notification : sig
  type t = {
    affected_circuits : string list option;
        (** If issue_type is IT_PARTIAL_OUTAGE, a list of the Google-side circuit IDs that will be affected. *)
    description : string option;
        (** A description about the purpose of the outage. *)
    end_time : int64 option;
        (** Scheduled end time for the outage (milliseconds since Unix epoch). *)
    issue_type : Interconnect_outage_notification_issue_type.t option;
        [@ocaml.doc
          "Form this outage is expected to take, which can take one of the \
           following values:\n\n\
           {ul\n\
           {- OUTAGE: The Interconnect may be completely out of service for \
           some or all of the specified window.}\n\
           {- PARTIAL_OUTAGE: Some circuits comprising the Interconnect as a \
           whole should remain up, but with reduced bandwidth.}}\n\n\
           Note that the versions of this enum prefixed with \"IT_\" have been \
           deprecated in favor of the unprefixed values."]
    name : string option;
        (** Unique identifier for this outage notification. *)
    source : Interconnect_outage_notification_source.t option;
        (** The party that generated this notification, which can take the following value:

{ul
{- GOOGLE: this notification as generated by Google.}}

Note that the value of NSRC_GOOGLE has been deprecated in favor of GOOGLE. *)
    start_time : int64 option;
        (** Scheduled start time for the outage (milliseconds since Unix epoch). *)
    state : Interconnect_outage_notification_state.t option;
        [@ocaml.doc
          "State of this notification, which can take one of the following \
           values:\n\n\
           {ul\n\
           {- ACTIVE: This outage notification is active. The event could be \
           in the past, present, or future. See start_time and end_time for \
           scheduling.}\n\
           {- CANCELLED: The outage associated with this notification was \
           cancelled before the outage was due to start.}\n\
           {- COMPLETED: The outage associated with this notification is \
           complete.}}\n\n\
           Note that the versions of this enum prefixed with \"NS_\" have been \
           deprecated in favor of the unprefixed values."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?affected_circuits:string list ->
    ?description:string ->
    ?end_time:int64 ->
    ?issue_type:Interconnect_outage_notification_issue_type.t ->
    ?name:string ->
    ?source:Interconnect_outage_notification_source.t ->
    ?start_time:int64 ->
    ?state:Interconnect_outage_notification_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of interconnect, which can take one of the following values:

{ul
{- PARTNER: A partner-managed interconnection shared between customers though a partner.}
{- DEDICATED: A dedicated physical interconnection with the customer.}}

Note that a value IT_PRIVATE has been deprecated in favor of DEDICATED.

@canonical Gcloud_compute_v1.Interconnect_interconnect_type *)
module Interconnect_interconnect_type : sig
  type t =
    | DEDICATED  (** A dedicated physical interconnection with the customer. *)
    | IT_PRIVATE
        (** \[Deprecated\] A private, physical interconnection with the customer. *)
    | PARTNER
        (** A partner-managed interconnection shared between customers via partner. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of link requested, which can take one of the following values:

{ul
{- LINK_TYPE_ETHERNET_10G_LR: A 10G Ethernet with LR optics}
{- LINK_TYPE_ETHERNET_100G_LR: A 100G Ethernet with LR optics.}
{- LINK_TYPE_ETHERNET_400G_LR4: A 400G Ethernet with LR4 optics.}}

Note that this field indicates the speed of each of the links in the bundle, not the speed of the entire bundle.

@canonical Gcloud_compute_v1.Interconnect_link_type *)
module Interconnect_link_type : sig
  type t =
    | LINK_TYPE_ETHERNET_100G_LR  (** 100G Ethernet, LR Optics. *)
    | LINK_TYPE_ETHERNET_10G_LR
        (** 10G Ethernet, LR Optics. \[(rate_bps) =  10000000000\]; *)
    | LINK_TYPE_ETHERNET_400G_LR4  (** 400G Ethernet, LR4 Optics. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Describes a pre-shared key used to setup MACsec in static connectivity association key (CAK) mode.

@canonical Gcloud_compute_v1.Interconnect_macsec_pre_shared_key *)
module Interconnect_macsec_pre_shared_key : sig
  type t = {
    name : string option;
        (** Required. A name for this pre-shared key. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. *)
    start_time : string option;
        (** A RFC3339 timestamp on or after which the key is valid. startTime can be in the future. If the keychain has a single key, startTime can be omitted. If the keychain has multiple keys, startTime is mandatory for each key. The start times of keys must be in increasing order. The start times of two consecutive keys must be at least 6 hours apart. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?start_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Configuration information for enabling Media Access Control security (MACsec) on this Cloud Interconnect connection between Google and your on-premises router.

@canonical Gcloud_compute_v1.Interconnect_macsec *)
module Interconnect_macsec : sig
  type t = {
    fail_open : bool option;
        (** If set to true, the Interconnect connection is configured with ashould-secure MACsec security policy, that allows the Google router to fallback to cleartext traffic if the MKA session cannot be established. By default, the Interconnect connection is configured with amust-secure security policy that drops all traffic if the MKA session cannot be established with your router. *)
    pre_shared_keys : Interconnect_macsec_pre_shared_key.t list option;
        (** Required. A keychain placeholder describing a set of named key objects along with their start times. A MACsec CKN/CAK is generated for each key in the key chain. Google router automatically picks the key with the most recent startTime when establishing or re-establishing a MACsec secure link. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?fail_open:bool ->
    ?pre_shared_keys:Interconnect_macsec_pre_shared_key.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The current status of this Interconnect's functionality, which can take one of the following values:

{ul
{- OS_ACTIVE: A valid Interconnect, which is turned up and is ready to use. Attachments may be provisioned on this Interconnect.}
{- OS_UNPROVISIONED: An Interconnect that has not completed turnup. No attachments may be provisioned on this Interconnect.}
{- OS_UNDER_MAINTENANCE: An Interconnect that is undergoing internal maintenance. No attachments may be provisioned or updated on this Interconnect.}}

@canonical Gcloud_compute_v1.Interconnect_operational_status *)
module Interconnect_operational_status : sig
  type t =
    | OS_ACTIVE
        (** The interconnect is valid, turned up, and ready to use. Attachments may be provisioned on this interconnect. *)
    | OS_UNPROVISIONED
        (** The interconnect has not completed turnup. No attachments may be provisioned on this interconnect. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Additional interconnect parameters.

@canonical Gcloud_compute_v1.Interconnect_params *)
module Interconnect_params : sig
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

(** Type of the [requestedFeatures] member of {!Gcloud_compute_v1.Interconnect.t}.

@canonical Gcloud_compute_v1.Interconnect_requested_features_item *)
module Interconnect_requested_features_item : sig
  type t =
    | IF_CROSS_SITE_NETWORK  (** Cross-Site Networking *)
    | IF_L2_FORWARDING  (** L2 Interconnect Attachment Forwarding *)
    | IF_MACSEC  (** Media Access Control security (MACsec) *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The current state of Interconnect functionality, which can take one of the following values:

{ul
{- ACTIVE: The Interconnect is valid, turned up and ready to use. Attachments may be provisioned on this Interconnect.}
{- UNPROVISIONED: The Interconnect has not completed turnup. No attachments may be provisioned on this Interconnect.}
{- UNDER_MAINTENANCE: The Interconnect is undergoing internal maintenance. No attachments may be provisioned or updated on this Interconnect.}}

@canonical Gcloud_compute_v1.Interconnect_state *)
module Interconnect_state : sig
  type t =
    | ACTIVE
        (** The interconnect is valid, turned up, and ready to use. Attachments may be provisioned on this interconnect. *)
    | UNPROVISIONED
        (** The interconnect has not completed turnup. No attachments may be provisioned on this interconnect. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** To be deprecated.

@canonical Gcloud_compute_v1.Interconnect_subzone *)
module Interconnect_subzone : sig
  type t =
    | SUBZONE_A  (** Subzone A. *)
    | SUBZONE_B  (** Subzone B. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents an Interconnect resource.

An Interconnect resource is a dedicated connection between the Google Cloud network and your on-premises network. For more information, read the Dedicated Interconnect Overview.

@canonical Gcloud_compute_v1.Interconnect *)
module Interconnect : sig
  type t = {
    aai_enabled : bool option;
        (** Enable or disable the application awareness feature on this Cloud Interconnect. *)
    admin_enabled : bool option;
        (** Administrative status of the interconnect. When this is set to true, the Interconnect is functional and can carry traffic. When set to false, no packets can be carried over the interconnect and no BGP routes are exchanged over it. By default, the status is set to true. *)
    application_aware_interconnect :
      Interconnect_application_aware_interconnect.t option;
        (** Configuration information for application awareness on this Cloud Interconnect. *)
    available_features : Interconnect_available_features_item.t list option;
        (** \[Output only\] List of features available for this Interconnect connection, which can take one of the following values:

{ul
{- IF_MACSEC: If present, then the Interconnect connection is provisioned on MACsec capable hardware ports. If not present, then the Interconnect connection is provisioned on non-MACsec capable ports. Any attempt to enable MACsec will fail.}
{- IF_CROSS_SITE_NETWORK: If present, then the Interconnect connection is provisioned exclusively for Cross-Site Networking. Any attempt to configure VLAN attachments will fail. If not present, then the Interconnect connection is not provisioned for Cross-Site Networking. Any attempt to use it for Cross-Site Networking will fail.}} *)
    circuit_infos : Interconnect_circuit_info.t list option;
        (** Output only. \[Output Only\] A list of CircuitInfo objects, that describe the individual circuits in this LAG. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    customer_name : string option;
        (** Customer name, to put in the Letter of Authorization as the party authorized to request a crossconnect. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    effective_location : string option;
        (** Output only. URL of the InterconnectLocation object that represents where this connection is to be provisioned. By default it will be the same as the location field. *)
    expected_outages : Interconnect_outage_notification.t list option;
        (** Output only. \[Output Only\] A list of outages expected for this Interconnect. *)
    google_ip_address : string option;
        (** Output only. \[Output Only\] IP address configured on the Google side of the Interconnect link. This can be used only for ping tests. *)
    google_reference_id : string option;
        (** Output only. \[Output Only\] Google reference ID to be used when raising support tickets with Google or otherwise to debug backend connectivity issues. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    interconnect_attachments : string list option;
        (** Output only. \[Output Only\] A list of the URLs of all InterconnectAttachments configured to use  this Interconnect. *)
    interconnect_groups : string list option;
        (** Output only. \[Output Only\] URLs of InterconnectGroups that include this Interconnect. Order is arbitrary and items are unique. *)
    interconnect_type : Interconnect_interconnect_type.t option;
        (** Type of interconnect, which can take one of the following values:

{ul
{- PARTNER: A partner-managed interconnection shared between customers though a partner.}
{- DEDICATED: A dedicated physical interconnection with the customer.}}

Note that a value IT_PRIVATE has been deprecated in favor of DEDICATED. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#interconnect for interconnects. Default: [compute#interconnect]. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this Interconnect, which is essentially a hash of the labels set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve an Interconnect. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels for this resource. These can only be added or modified by thesetLabels method. Each label key/value pair must comply withRFC1035. Label values may be empty. *)
    link_type : Interconnect_link_type.t option;
        (** Type of link requested, which can take one of the following values:

{ul
{- LINK_TYPE_ETHERNET_10G_LR: A 10G Ethernet with LR optics}
{- LINK_TYPE_ETHERNET_100G_LR: A 100G Ethernet with LR optics.}
{- LINK_TYPE_ETHERNET_400G_LR4: A 400G Ethernet with LR4 optics.}}

Note that this field indicates the speed of each of the links in the bundle, not the speed of the entire bundle. *)
    location : string option;
        (** URL of the InterconnectLocation object that represents where this connection is to be provisioned. *)
    macsec : Interconnect_macsec.t option;
        (** Configuration that enables Media Access Control security (MACsec) on the Cloud Interconnect connection between Google and your on-premises router. *)
    macsec_enabled : bool option;
        (** Enable or disable MACsec on this Interconnect connection. MACsec enablement fails if the MACsec object is not specified. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    noc_contact_email : string option;
        (** Email address to contact the customer NOC for operations and maintenance notifications regarding this Interconnect. If specified, this will be used for notifications in addition to all other forms described, such as Cloud Monitoring logs alerting and Cloud Notifications. This field is required for users who sign up for Cloud Interconnect using workforce identity federation. *)
    operational_status : Interconnect_operational_status.t option;
        (** Output only. \[Output Only\] The current status of this Interconnect's functionality, which can take one of the following values:

{ul
{- OS_ACTIVE: A valid Interconnect, which is turned up and is ready to use. Attachments may be provisioned on this Interconnect.}
{- OS_UNPROVISIONED: An Interconnect that has not completed turnup. No attachments may be provisioned on this Interconnect.}
{- OS_UNDER_MAINTENANCE: An Interconnect that is undergoing internal maintenance. No attachments may be provisioned or updated on this Interconnect.}} *)
    params : Interconnect_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    peer_ip_address : string option;
        (** Output only. \[Output Only\] IP address configured on the customer side of the Interconnect link. The customer should configure this IP address during turnup when prompted by Google NOC. This can be used only for ping tests. *)
    provisioned_link_count : int option;
        (** Output only. \[Output Only\] Number of links actually provisioned in this interconnect. *)
    remote_location : string option;
        (** Indicates that this is a Cross-Cloud Interconnect. This field specifies the location outside of Google's network that the interconnect is connected to. *)
    requested_features : Interconnect_requested_features_item.t list option;
        (** Optional. This parameter can be provided only with Interconnect INSERT. It isn't valid for Interconnect PATCH. List of features requested for this Interconnect connection, which can take one of the following values:

{ul
{- IF_MACSEC: If specified, then the connection is created on MACsec capable hardware ports. If not specified, non-MACsec capable ports will also be considered.}
{- IF_CROSS_SITE_NETWORK: If specified, then the connection is created exclusively for Cross-Site Networking. The connection can not be used for Cross-Site Networking unless this feature is specified.}} *)
    requested_link_count : int option;
        (** Target number of physical links in the link bundle, as requested by the customer. *)
    satisfies_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    self_link_with_id : string option;
        (** Output only. Server-defined URL for this resource with the resource id. *)
    state : Interconnect_state.t option;
        (** Output only. \[Output Only\] The current state of Interconnect functionality, which can take one of the following values:

{ul
{- ACTIVE: The Interconnect is valid, turned up and ready to use. Attachments may be provisioned on this Interconnect.}
{- UNPROVISIONED: The Interconnect has not completed turnup. No attachments may be provisioned on this Interconnect.}
{- UNDER_MAINTENANCE: The Interconnect is undergoing internal maintenance. No attachments may be provisioned or updated on this Interconnect.}} *)
    subzone : Interconnect_subzone.t option;  (** To be deprecated. *)
    wire_groups : string list option;
        (** Output only. \[Output Only\] A list of the URLs of all CrossSiteNetwork WireGroups configured to use this Interconnect. The Interconnect cannot be deleted if this list is non-empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aai_enabled:bool ->
    ?admin_enabled:bool ->
    ?application_aware_interconnect:
      Interconnect_application_aware_interconnect.t ->
    ?available_features:Interconnect_available_features_item.t list ->
    ?circuit_infos:Interconnect_circuit_info.t list ->
    ?creation_timestamp:string ->
    ?customer_name:string ->
    ?description:string ->
    ?effective_location:string ->
    ?expected_outages:Interconnect_outage_notification.t list ->
    ?google_ip_address:string ->
    ?google_reference_id:string ->
    ?id:int64 ->
    ?interconnect_attachments:string list ->
    ?interconnect_groups:string list ->
    ?interconnect_type:Interconnect_interconnect_type.t ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?link_type:Interconnect_link_type.t ->
    ?location:string ->
    ?macsec:Interconnect_macsec.t ->
    ?macsec_enabled:bool ->
    ?name:string ->
    ?noc_contact_email:string ->
    ?operational_status:Interconnect_operational_status.t ->
    ?params:Interconnect_params.t ->
    ?peer_ip_address:string ->
    ?provisioned_link_count:int ->
    ?remote_location:string ->
    ?requested_features:Interconnect_requested_features_item.t list ->
    ?requested_link_count:int ->
    ?satisfies_pzs:bool ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?state:Interconnect_state.t ->
    ?subzone:Interconnect_subzone.t ->
    ?wire_groups:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Interconnect_list_warning_code *)
module Interconnect_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Interconnect_list_warning.t}.

@canonical Gcloud_compute_v1.Interconnect_list_warning_data_item *)
module Interconnect_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Interconnect_list_warning *)
module Interconnect_list_warning : sig
  type t = {
    code : Interconnect_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Interconnect_list_warning_data_item.t list option;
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
    ?code:Interconnect_list_warning_code.t ->
    ?data:Interconnect_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response to the list request, and contains a list of interconnects.

@canonical Gcloud_compute_v1.Interconnect_list *)
module Interconnect_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Interconnect.t list option;
        (** A list of Interconnect resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#interconnectList for lists of interconnects. Default: [compute#interconnectList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Interconnect_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Interconnect.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Interconnect_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Describes a pre-shared key used to setup MACsec in static connectivity association key (CAK) mode.

@canonical Gcloud_compute_v1.Interconnect_macsec_config_pre_shared_key *)
module Interconnect_macsec_config_pre_shared_key : sig
  type t = {
    cak : string option;
        (** An auto-generated Connectivity Association Key (CAK) for this key. *)
    ckn : string option;
        (** An auto-generated Connectivity Association Key Name (CKN) for this key. *)
    name : string option;  (** User provided name for this pre-shared key. *)
    start_time : string option;
        (** User provided timestamp on or after which this key is valid. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cak:string ->
    ?ckn:string ->
    ?name:string ->
    ?start_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** MACsec configuration information for the Interconnect connection. Contains the generated Connectivity Association Key Name (CKN) and the key (CAK) for this Interconnect connection.

@canonical Gcloud_compute_v1.Interconnect_macsec_config *)
module Interconnect_macsec_config : sig
  type t = {
    pre_shared_keys : Interconnect_macsec_config_pre_shared_key.t list option;
        (** A keychain placeholder describing a set of named key objects along with their start times. A MACsec CKN/CAK is generated for each key in the key chain. Google router automatically picks the key with the most recent startTime when establishing or re-establishing a MACsec secure link. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?pre_shared_keys:Interconnect_macsec_config_pre_shared_key.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response for the InterconnectsGetDiagnosticsRequest.

@canonical Gcloud_compute_v1.Interconnects_get_diagnostics_response *)
module Interconnects_get_diagnostics_response : sig
  type t = {
    result : Interconnect_diagnostics.t option;
        (** Diagnostics information about the Interconnect connection, which contains detailed and current technical information about Google's side of the connection. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?result:Interconnect_diagnostics.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response for the InterconnectsGetMacsecConfigRequest.

@canonical Gcloud_compute_v1.Interconnects_get_macsec_config_response *)
module Interconnects_get_macsec_config_response : sig
  type t = {
    etag : string option;  (** end_interface: MixerGetResponseWithEtagBuilder *)
    result : Interconnect_macsec_config.t option;
        (** MACsec configuration information for the Interconnect connection. Contains the generated Connectivity Association Key Name (CKN) and the key (CAK) for this Interconnect connection. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?etag:string -> ?result:Interconnect_macsec_config.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request to rename an interconnect.

@canonical Gcloud_compute_v1.Interconnects_set_name_request *)
module Interconnects_set_name_request : sig
  type t = {
    current_name : string option;
        (** The current name of the interconnect. The name must be 1-63 characters long, and comply with RFC1035. *)
    name : string option;
        (** The new name of the interconnect. The name must be 1-63 characters long, and comply with RFC1035. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?current_name:string -> ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

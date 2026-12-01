(** Schemas (part 101): see {!Gcloud_compute_v1}. *)

(** Output only. \[Output Only\] Whether the attachment's BGP session requires/allows/disallows BGP MD5 authentication. This can take one of the following values: MD5_OPTIONAL, MD5_REQUIRED, MD5_UNSUPPORTED.

For example, a Cross-Cloud Interconnect connection to a remote cloud provider that requires BGP MD5 authentication has the interconnectRemoteLocation attachment_configuration_constraints.bgp_md5 field set to MD5_REQUIRED, and that property is propagated to the attachment. Similarly, if BGP MD5 is MD5_UNSUPPORTED, an error is returned if MD5 is requested.

@canonical Gcloud_compute_v1.Interconnect_attachment_configuration_constraints_bgp_md5 *)
module Interconnect_attachment_configuration_constraints_bgp_md5 : sig
  type t =
    | MD5_OPTIONAL
        (** MD5_OPTIONAL: BGP MD5 authentication is supported and can optionally be configured. *)
    | MD5_REQUIRED
        (** MD5_REQUIRED: BGP MD5 authentication must be configured. *)
    | MD5_UNSUPPORTED
        (** MD5_UNSUPPORTED: BGP MD5 authentication must not be configured *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [bgpPeerAsnRanges] member of {!Gcloud_compute_v1.Interconnect_attachment_configuration_constraints.t}.

@canonical Gcloud_compute_v1.Interconnect_attachment_configuration_constraints_bgp_peer_asn_range *)
module Interconnect_attachment_configuration_constraints_bgp_peer_asn_range : sig
  type t = { max : int option; min : int option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?max:int -> ?min:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [configurationConstraints] member of {!Gcloud_compute_v1.Interconnect_attachment.t}.

@canonical Gcloud_compute_v1.Interconnect_attachment_configuration_constraints *)
module Interconnect_attachment_configuration_constraints : sig
  type t = {
    bgp_md5 :
      Interconnect_attachment_configuration_constraints_bgp_md5.t option;
        (** Output only. \[Output Only\] Whether the attachment's BGP session requires/allows/disallows BGP MD5 authentication. This can take one of the following values: MD5_OPTIONAL, MD5_REQUIRED, MD5_UNSUPPORTED.

For example, a Cross-Cloud Interconnect connection to a remote cloud provider that requires BGP MD5 authentication has the interconnectRemoteLocation attachment_configuration_constraints.bgp_md5 field set to MD5_REQUIRED, and that property is propagated to the attachment. Similarly, if BGP MD5 is MD5_UNSUPPORTED, an error is returned if MD5 is requested. *)
    bgp_peer_asn_ranges :
      Interconnect_attachment_configuration_constraints_bgp_peer_asn_range.t
      list
      option;
        (** Output only. \[Output Only\] List of ASN ranges that the remote location is known to support. Formatted as an array of inclusive ranges \{min: min-value, max: max-value\}. For example, \[\{min: 123, max: 123\}, \{min: 64512, max: 65534\}\] allows the peer ASN to be 123 or anything in the range 64512-65534.

This field is only advisory. Although the API accepts other ranges, these are the ranges that we recommend. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bgp_md5:Interconnect_attachment_configuration_constraints_bgp_md5.t ->
    ?bgp_peer_asn_ranges:
      Interconnect_attachment_configuration_constraints_bgp_peer_asn_range.t
      list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

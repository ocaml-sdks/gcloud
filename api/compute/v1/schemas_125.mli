(** Schemas (part 125): see {!Gcloud_compute_v1}. *)

(** Health state of the IPv4 address of the instance.

@canonical Gcloud_compute_v1.Health_status_health_state *)
module Health_status_health_state : sig
  type t =
    | HEALTHY
    | UNHEALTHY
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Health state of the IPv6 address of the instance.

@canonical Gcloud_compute_v1.Health_status_ipv6_health_state *)
module Health_status_ipv6_health_state : sig
  type t =
    | HEALTHY
    | UNHEALTHY
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [weightError] member of {!Gcloud_compute_v1.Health_status.t}.

@canonical Gcloud_compute_v1.Health_status_weight_error *)
module Health_status_weight_error : sig
  type t =
    | INVALID_WEIGHT
        (** The response to a Health Check probe had the HTTP response header field X-Load-Balancing-Endpoint-Weight, but its content was invalid (i.e., not a non-negative single-precision floating-point number in decimal string representation). *)
    | MISSING_WEIGHT
        (** The response to a Health Check probe did not have the HTTP response header field X-Load-Balancing-Endpoint-Weight. *)
    | UNAVAILABLE_WEIGHT
        (** This is the value when the accompanied health status is either TIMEOUT (i.e.,the Health Check probe was not able to get a response in time) or UNKNOWN. For the latter, it should be typically because there has not been sufficient time to parse and report the weight for a new backend (which is with 0.0.0.0 ip address). However, it can be also due to an outage case for which the health status is explicitly reset to UNKNOWN. *)
    | WEIGHT_NONE
        (** This is the default value when WeightReportMode is DISABLE, and is also the initial value when WeightReportMode has just updated to ENABLE or DRY_RUN and there has not been sufficient time to parse and report the backend weight. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [healthStatus] member of {!Gcloud_compute_v1.Backend_service_group_health.t}.

@canonical Gcloud_compute_v1.Health_status *)
module Health_status : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Metadata defined as annotations for network endpoint. *)
    forwarding_rule : string option;
        (** URL of the forwarding rule associated with the health status of the instance. *)
    forwarding_rule_ip : string option;
        (** A forwarding rule IP address assigned to this instance. *)
    health_state : Health_status_health_state.t option;
        (** Health state of the IPv4 address of the instance. *)
    instance : string option;  (** URL of the instance resource. *)
    ip_address : string option;
        (** For target pool based Network Load Balancing, it indicates the forwarding rule's IP address assigned to this instance. For other types of load balancing, the field indicates VM internal ip. *)
    ipv6_address : string option;
    ipv6_health_state : Health_status_ipv6_health_state.t option;
        (** Health state of the IPv6 address of the instance. *)
    port : int option;
        (** The named port of the instance group, not necessarily the port that is health-checked. *)
    weight : string option;
    weight_error : Health_status_weight_error.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?forwarding_rule:string ->
    ?forwarding_rule_ip:string ->
    ?health_state:Health_status_health_state.t ->
    ?instance:string ->
    ?ip_address:string ->
    ?ipv6_address:string ->
    ?ipv6_health_state:Health_status_ipv6_health_state.t ->
    ?port:int ->
    ?weight:string ->
    ?weight_error:Health_status_weight_error.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

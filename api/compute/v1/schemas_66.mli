(** Schemas (part 66): see {!Gcloud_compute_v1}. *)

(** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports.

@canonical Gcloud_compute_v1.Grpc_health_check_port_specification *)
module Grpc_health_check_port_specification : sig
  type t =
    | USE_FIXED_PORT
        (** The port number in the health check's port is used for health checking. Applies to network endpoint group and instance group backends. *)
    | USE_NAMED_PORT  (** Not supported. *)
    | USE_SERVING_PORT
        (** For network endpoint group backends, the health check uses the port number specified on each endpoint in the network endpoint group. For instance group backends, the health check uses the port number specified for the backend service's named port defined in the instance group's named ports. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [grpcHealthCheck] member of {!Gcloud_compute_v1.Health_check.t}.

@canonical Gcloud_compute_v1.Grpc_health_check *)
module Grpc_health_check : sig
  type t = {
    grpc_service_name : string option;
        (** The gRPC service name for the health check. This field is optional. The value of grpc_service_name has the following meanings by convention:

{ul
{- Empty service_name means the overall status of all services at the backend.}
{- Non-empty service_name means the health of that gRPC service, as defined by the owner of the service.}}

The grpc_service_name can only be ASCII. *)
    port : int option;
        (** The TCP port number to which the health check prober sends packets. Valid values are 1 through 65535. *)
    port_name : string option;  (** Not supported. *)
    port_specification : Grpc_health_check_port_specification.t option;
        (** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?grpc_service_name:string ->
    ?port:int ->
    ?port_name:string ->
    ?port_specification:Grpc_health_check_port_specification.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports.

@canonical Gcloud_compute_v1.Grpctls_health_check_port_specification *)
module Grpctls_health_check_port_specification : sig
  type t =
    | USE_FIXED_PORT
        (** The port number in the health check's port is used for health checking. Applies to network endpoint group and instance group backends. *)
    | USE_NAMED_PORT  (** Not supported. *)
    | USE_SERVING_PORT
        (** For network endpoint group backends, the health check uses the port number specified on each endpoint in the network endpoint group. For instance group backends, the health check uses the port number specified for the backend service's named port defined in the instance group's named ports. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [grpcTlsHealthCheck] member of {!Gcloud_compute_v1.Health_check.t}.

@canonical Gcloud_compute_v1.Grpctls_health_check *)
module Grpctls_health_check : sig
  type t = {
    grpc_service_name : string option;
        (** The gRPC service name for the health check. This field is optional. The value of grpc_service_name has the following meanings by convention:

{ul
{- Empty service_name means the overall status of all services at the backend.}
{- Non-empty service_name means the health of that gRPC service, as defined by the owner of the service.}}

The grpc_service_name can only be ASCII. *)
    port : int option;
        (** The TCP port number to which the health check prober sends packets. Valid values are 1 through 65535. *)
    port_specification : Grpctls_health_check_port_specification.t option;
        (** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?grpc_service_name:string ->
    ?port:int ->
    ?port_specification:Grpctls_health_check_port_specification.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports.

@canonical Gcloud_compute_v1.Http2_health_check_port_specification *)
module Http2_health_check_port_specification : sig
  type t =
    | USE_FIXED_PORT
        (** The port number in the health check's port is used for health checking. Applies to network endpoint group and instance group backends. *)
    | USE_NAMED_PORT  (** Not supported. *)
    | USE_SERVING_PORT
        (** For network endpoint group backends, the health check uses the port number specified on each endpoint in the network endpoint group. For instance group backends, the health check uses the port number specified for the backend service's named port defined in the instance group's named ports. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the type of proxy header to append before sending data to the backend, either NONE or PROXY_V1. The default is NONE.

@canonical Gcloud_compute_v1.Http2_health_check_proxy_header *)
module Http2_health_check_proxy_header : sig
  type t =
    | NONE
    | PROXY_V1
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [http2HealthCheck] member of {!Gcloud_compute_v1.Health_check.t}.

@canonical Gcloud_compute_v1.Http2_health_check *)
module Http2_health_check : sig
  type t = {
    host : string option;
        (** The value of the host header in the HTTP/2 health check request. If left empty (default value), the host header is set to the destination IP address to which health check packets are sent. The destination IP address depends on the type of load balancer. For details, see: https://cloud.google.com/load-balancing/docs/health-check-concepts#hc-packet-dest *)
    port : int option;
        (** The TCP port number to which the health check prober sends packets. The default value is 443. Valid values are 1 through65535. *)
    port_name : string option;  (** Not supported. *)
    port_specification : Http2_health_check_port_specification.t option;
        (** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports. *)
    proxy_header : Http2_health_check_proxy_header.t option;
        (** Specifies the type of proxy header to append before sending data to the backend, either NONE or PROXY_V1. The default is NONE. *)
    request_path : string option;
        (** The request path of the HTTP/2 health check request. The default value is/. Must comply withRFC3986. *)
    response : string option;
        (** Creates a content-based HTTP/2 health check. In addition to the required HTTP 200 (OK) status code, you can configure the health check to pass only when the backend sends this specific ASCII response string within the first 1024 bytes of the HTTP response body. For details, see: https://cloud.google.com/load-balancing/docs/health-check-concepts#criteria-protocol-http *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?host:string ->
    ?port:int ->
    ?port_name:string ->
    ?port_specification:Http2_health_check_port_specification.t ->
    ?proxy_header:Http2_health_check_proxy_header.t ->
    ?request_path:string ->
    ?response:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Also supported in legacy HTTP health checks for target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example,GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for pass-through load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports.

@canonical Gcloud_compute_v1.Http_health_check_port_specification *)
module Http_health_check_port_specification : sig
  type t =
    | USE_FIXED_PORT
        (** The port number in the health check's port is used for health checking. Applies to network endpoint group and instance group backends. *)
    | USE_NAMED_PORT  (** Not supported. *)
    | USE_SERVING_PORT
        (** For network endpoint group backends, the health check uses the port number specified on each endpoint in the network endpoint group. For instance group backends, the health check uses the port number specified for the backend service's named port defined in the instance group's named ports. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the type of proxy header to append before sending data to the backend, either NONE or PROXY_V1. The default is NONE.

@canonical Gcloud_compute_v1.Http_health_check_proxy_header *)
module Http_health_check_proxy_header : sig
  type t =
    | NONE
    | PROXY_V1
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [httpHealthCheck] member of {!Gcloud_compute_v1.Health_check.t}.

@canonical Gcloud_compute_v1.Http_health_check *)
module Http_health_check : sig
  type t = {
    host : string option;
        (** The value of the host header in the HTTP health check request. If left empty (default value), the host header is set to the destination IP address to which health check packets are sent. The destination IP address depends on the type of load balancer. For details, see: https://cloud.google.com/load-balancing/docs/health-check-concepts#hc-packet-dest *)
    port : int option;
        (** The TCP port number to which the health check prober sends packets. The default value is 80. Valid values are 1 through65535. *)
    port_name : string option;  (** Not supported. *)
    port_specification : Http_health_check_port_specification.t option;
        (** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Also supported in legacy HTTP health checks for target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example,GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for pass-through load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports. *)
    proxy_header : Http_health_check_proxy_header.t option;
        (** Specifies the type of proxy header to append before sending data to the backend, either NONE or PROXY_V1. The default is NONE. *)
    request_path : string option;
        (** The request path of the HTTP health check request. The default value is/. Must comply withRFC3986. *)
    response : string option;
        (** Creates a content-based HTTP health check. In addition to the required HTTP 200 (OK) status code, you can configure the health check to pass only when the backend sends this specific ASCII response string within the first 1024 bytes of the HTTP response body. For details, see: https://cloud.google.com/load-balancing/docs/health-check-concepts#criteria-protocol-http *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?host:string ->
    ?port:int ->
    ?port_name:string ->
    ?port_specification:Http_health_check_port_specification.t ->
    ?proxy_header:Http_health_check_proxy_header.t ->
    ?request_path:string ->
    ?response:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports.

@canonical Gcloud_compute_v1.Https_health_check_port_specification *)
module Https_health_check_port_specification : sig
  type t =
    | USE_FIXED_PORT
        (** The port number in the health check's port is used for health checking. Applies to network endpoint group and instance group backends. *)
    | USE_NAMED_PORT  (** Not supported. *)
    | USE_SERVING_PORT
        (** For network endpoint group backends, the health check uses the port number specified on each endpoint in the network endpoint group. For instance group backends, the health check uses the port number specified for the backend service's named port defined in the instance group's named ports. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the type of proxy header to append before sending data to the backend, either NONE or PROXY_V1. The default is NONE.

@canonical Gcloud_compute_v1.Https_health_check_proxy_header *)
module Https_health_check_proxy_header : sig
  type t =
    | NONE
    | PROXY_V1
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [httpsHealthCheck] member of {!Gcloud_compute_v1.Health_check.t}.

@canonical Gcloud_compute_v1.Https_health_check *)
module Https_health_check : sig
  type t = {
    host : string option;
        (** The value of the host header in the HTTPS health check request. If left empty (default value), the host header is set to the destination IP address to which health check packets are sent. The destination IP address depends on the type of load balancer. For details, see: https://cloud.google.com/load-balancing/docs/health-check-concepts#hc-packet-dest *)
    port : int option;
        (** The TCP port number to which the health check prober sends packets. The default value is 443. Valid values are 1 through65535. *)
    port_name : string option;  (** Not supported. *)
    port_specification : Https_health_check_port_specification.t option;
        (** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports. *)
    proxy_header : Https_health_check_proxy_header.t option;
        (** Specifies the type of proxy header to append before sending data to the backend, either NONE or PROXY_V1. The default is NONE. *)
    request_path : string option;
        (** The request path of the HTTPS health check request. The default value is/. Must comply withRFC3986. *)
    response : string option;
        (** Creates a content-based HTTPS health check. In addition to the required HTTP 200 (OK) status code, you can configure the health check to pass only when the backend sends this specific ASCII response string within the first 1024 bytes of the HTTP response body. For details, see: https://cloud.google.com/load-balancing/docs/health-check-concepts#criteria-protocol-http *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?host:string ->
    ?port:int ->
    ?port_name:string ->
    ?port_specification:Https_health_check_port_specification.t ->
    ?proxy_header:Https_health_check_proxy_header.t ->
    ?request_path:string ->
    ?response:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration of logging on a health check. If logging is enabled, logs will be exported to Stackdriver.

@canonical Gcloud_compute_v1.Health_check_log_config *)
module Health_check_log_config : sig
  type t = {
    enable : bool option;
        (** Indicates whether or not to export logs. This is false by default, which means no health check logging will be done. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?enable:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports.

@canonical Gcloud_compute_v1.Ssl_health_check_port_specification *)
module Ssl_health_check_port_specification : sig
  type t =
    | USE_FIXED_PORT
        (** The port number in the health check's port is used for health checking. Applies to network endpoint group and instance group backends. *)
    | USE_NAMED_PORT  (** Not supported. *)
    | USE_SERVING_PORT
        (** For network endpoint group backends, the health check uses the port number specified on each endpoint in the network endpoint group. For instance group backends, the health check uses the port number specified for the backend service's named port defined in the instance group's named ports. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the type of proxy header to append before sending data to the backend, either NONE or PROXY_V1. The default is NONE.

@canonical Gcloud_compute_v1.Ssl_health_check_proxy_header *)
module Ssl_health_check_proxy_header : sig
  type t =
    | NONE
    | PROXY_V1
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [sslHealthCheck] member of {!Gcloud_compute_v1.Health_check.t}.

@canonical Gcloud_compute_v1.Ssl_health_check *)
module Ssl_health_check : sig
  type t = {
    port : int option;
        (** The TCP port number to which the health check prober sends packets. The default value is 443. Valid values are 1 through65535. *)
    port_name : string option;  (** Not supported. *)
    port_specification : Ssl_health_check_port_specification.t option;
        (** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports. *)
    proxy_header : Ssl_health_check_proxy_header.t option;
        (** Specifies the type of proxy header to append before sending data to the backend, either NONE or PROXY_V1. The default is NONE. *)
    request : string option;
        (** Instructs the health check prober to send this exact ASCII string, up to 1024 bytes in length, after establishing the TCP connection and SSL handshake. *)
    response : string option;
        (** Creates a content-based SSL health check. In addition to establishing a TCP connection and the TLS handshake, you can configure the health check to pass only when the backend sends this exact response ASCII string, up to 1024 bytes in length. For details, see: https://cloud.google.com/load-balancing/docs/health-check-concepts#criteria-protocol-ssl-tcp *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?port:int ->
    ?port_name:string ->
    ?port_specification:Ssl_health_check_port_specification.t ->
    ?proxy_header:Ssl_health_check_proxy_header.t ->
    ?request:string ->
    ?response:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports.

@canonical Gcloud_compute_v1.Tcp_health_check_port_specification *)
module Tcp_health_check_port_specification : sig
  type t =
    | USE_FIXED_PORT
        (** The port number in the health check's port is used for health checking. Applies to network endpoint group and instance group backends. *)
    | USE_NAMED_PORT  (** Not supported. *)
    | USE_SERVING_PORT
        (** For network endpoint group backends, the health check uses the port number specified on each endpoint in the network endpoint group. For instance group backends, the health check uses the port number specified for the backend service's named port defined in the instance group's named ports. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the type of proxy header to append before sending data to the backend, either NONE or PROXY_V1. The default is NONE.

@canonical Gcloud_compute_v1.Tcp_health_check_proxy_header *)
module Tcp_health_check_proxy_header : sig
  type t =
    | NONE
    | PROXY_V1
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [tcpHealthCheck] member of {!Gcloud_compute_v1.Health_check.t}.

@canonical Gcloud_compute_v1.Tcp_health_check *)
module Tcp_health_check : sig
  type t = {
    port : int option;
        (** The TCP port number to which the health check prober sends packets. The default value is 80. Valid values are 1 through65535. *)
    port_name : string option;  (** Not supported. *)
    port_specification : Tcp_health_check_port_specification.t option;
        (** Specifies how a port is selected for health checking. Can be one of the following values: USE_FIXED_PORT: Specifies a port number explicitly using theport field  in the health check. Supported by backend services for passthrough load balancers and backend services for proxy load balancers. Not supported by target pools. The health check supports all backends supported by the backend service provided the backend can be health checked. For example, GCE_VM_IP network endpoint groups, GCE_VM_IP_PORT network endpoint groups, and instance group backends. USE_NAMED_PORT: Not supported. USE_SERVING_PORT: Provides an indirect method of specifying the health check port by referring to the backend service. Only supported by backend services for proxy load balancers. Not supported by target pools.  Not supported by backend services for passthrough load balancers. Supports all backends that can be health checked; for example,GCE_VM_IP_PORT network endpoint groups and instance group backends.

For GCE_VM_IP_PORT network endpoint group backends, the health check uses the port number specified for each endpoint in the network endpoint group.  For instance group backends, the health check uses the port number determined by looking up the backend service's named port in the instance group's list of named ports. *)
    proxy_header : Tcp_health_check_proxy_header.t option;
        (** Specifies the type of proxy header to append before sending data to the backend, either NONE or PROXY_V1. The default is NONE. *)
    request : string option;
        (** Instructs the health check prober to send this exact ASCII string, up to 1024 bytes in length, after establishing the TCP connection. *)
    response : string option;
        (** Creates a content-based TCP health check. In addition to establishing a TCP connection, you can configure the health check to pass only when the backend sends this exact response ASCII string, up to 1024 bytes in length. For details, see: https://cloud.google.com/load-balancing/docs/health-check-concepts#criteria-protocol-ssl-tcp *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?port:int ->
    ?port_name:string ->
    ?port_specification:Tcp_health_check_port_specification.t ->
    ?proxy_header:Tcp_health_check_proxy_header.t ->
    ?request:string ->
    ?response:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the type of the healthCheck, either TCP,SSL, HTTP, HTTPS,HTTP2, GRPC or GRPC_WITH_TLS. Exactly one of the protocol-specific health check fields must be specified, which must match type field.

@canonical Gcloud_compute_v1.Health_check_type *)
module Health_check_type : sig
  type t =
    | GRPC
    | GRPC_WITH_TLS
    | HTTP
    | HTTP2
    | HTTPS
    | INVALID
    | SSL
    | TCP
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a health check resource.

Google Compute Engine has two health check resources:

{ul
{- {{:/compute/docs/reference/rest/v1/regionHealthChecks} Regional}}
{- {{:/compute/docs/reference/rest/v1/healthChecks} Global}}}

These health check resources can be used for load balancing and for autohealing VMs in a managed instance group (MIG).

{b Load balancing}

Health check requirements vary depending on the type of load balancer. For details about the type of health check supported for each load balancer and corresponding backend type, see Health checks overview: Load balancer guide.

{b Autohealing in MIGs}

The health checks that you use for autohealing VMs in a MIG can be either regional or global. For more information, see  Set up an application health check and autohealing.

For more information, seeHealth checks overview.

@canonical Gcloud_compute_v1.Health_check *)
module Health_check : sig
  type t = {
    check_interval_sec : int option;
        (** How often (in seconds) to send a health check. The default value is 5 seconds. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp in3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    grpc_health_check : Grpc_health_check.t option;
    grpc_tls_health_check : Grpctls_health_check.t option;
    healthy_threshold : int option;
        (** A so-far unhealthy instance will be marked healthy after this many consecutive successes. The default value is 2. *)
    http2_health_check : Http2_health_check.t option;
    http_health_check : Http_health_check.t option;
    https_health_check : Https_health_check.t option;
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. Type of the resource. Default: [compute#healthCheck]. *)
    log_config : Health_check_log_config.t option;
        (** Configure logging on this health check. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. For example, a name that is 1-63 characters long, matches the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?], and otherwise complies with RFC1035. This regular expression describes a name where the first character is a lowercase letter, and all following characters are a dash, lowercase letter, or digit, except the last character, which isn't a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    region : string option;
        (** Output only. \[Output Only\] Region where the health check resides.  Not applicable to global health checks. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    source_regions : string list option;
        (** The list of cloud regions from which health checks are performed. If any regions are specified, then exactly 3 regions should be specified. The region names must be valid names of Google Cloud regions. This can only be set for global health check. If this list is non-empty, then there are restrictions on what other health check fields are supported and what other resources can use this health check:

{ul
{- SSL, HTTP2, GRPC, and GRPC_WITH_TLS protocols are not supported.}
{- The TCP request field is not supported.}
{- The proxyHeader field for HTTP, HTTPS, and TCP is not supported.}
{- The checkIntervalSec field must be at least 30.}
{- The health check cannot be used with BackendService nor with managed instance group auto-healing.}} *)
    ssl_health_check : Ssl_health_check.t option;
    tcp_health_check : Tcp_health_check.t option;
    timeout_sec : int option;
        (** How long (in seconds) to wait before claiming failure. The default value is 5 seconds. It is invalid for timeoutSec to have greater value than checkIntervalSec. *)
    type_ : Health_check_type.t option;
        (** Specifies the type of the healthCheck, either TCP,SSL, HTTP, HTTPS,HTTP2, GRPC or GRPC_WITH_TLS. Exactly one of the protocol-specific health check fields must be specified, which must match type field. *)
    unhealthy_threshold : int option;
        (** A so-far healthy instance will be marked unhealthy after this many consecutive failures. The default value is 2. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?check_interval_sec:int ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?grpc_health_check:Grpc_health_check.t ->
    ?grpc_tls_health_check:Grpctls_health_check.t ->
    ?healthy_threshold:int ->
    ?http2_health_check:Http2_health_check.t ->
    ?http_health_check:Http_health_check.t ->
    ?https_health_check:Https_health_check.t ->
    ?id:int64 ->
    ?kind:string ->
    ?log_config:Health_check_log_config.t ->
    ?name:string ->
    ?region:string ->
    ?self_link:string ->
    ?source_regions:string list ->
    ?ssl_health_check:Ssl_health_check.t ->
    ?tcp_health_check:Tcp_health_check.t ->
    ?timeout_sec:int ->
    ?type_:Health_check_type.t ->
    ?unhealthy_threshold:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Health_check_list_warning_code *)
module Health_check_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Health_check_list_warning.t}.

@canonical Gcloud_compute_v1.Health_check_list_warning_data_item *)
module Health_check_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Health_check_list_warning *)
module Health_check_list_warning : sig
  type t = {
    code : Health_check_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Health_check_list_warning_data_item.t list option;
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
    ?code:Health_check_list_warning_code.t ->
    ?data:Health_check_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of HealthCheck resources.

@canonical Gcloud_compute_v1.Health_check_list *)
module Health_check_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Health_check.t list option;  (** A list of HealthCheck resources. *)
    kind : string option;
        (** Output only. Type of resource. Default: [compute#healthCheckList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Health_check_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Health_check.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Health_check_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

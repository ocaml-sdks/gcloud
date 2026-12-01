(** Schemas (part 124): see {!Gcloud_compute_v1}. *)

(**/**)

module Duration = Schemas_123.Duration
module Health_status = Schemas_125.Health_status

(**/**)

(** Contains the configurations necessary to generate a signature for access to private storage buckets that support Signature Version 4 for authentication. The service name for generating the authentication header will always default to 's3'.

@canonical Gcloud_compute_v1.Awsv4_signature *)
module Awsv4_signature : sig
  type t = {
    access_key : string option;
        (** The access key used for s3 bucket authentication. Required for updating or creating a backend that uses AWS v4 signature authentication, but will not be returned as part of the configuration when queried with a REST API GET request.

\@InputOnly *)
    access_key_id : string option;
        (** The identifier of an access key used for s3 bucket authentication. *)
    access_key_version : string option;
        (** The optional version identifier for the access key. You can use this to keep track of different iterations of your access key. *)
    origin_region : string option;
        [@ocaml.doc
          "The name of the cloud region of your origin. This is a free-form \
           field with the name of the region your cloud uses to host your \
           origin.  For example, \"us-east-1\" for AWS or \"us-ashburn-1\" for \
           OCI."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access_key:string ->
    ?access_key_id:string ->
    ?access_key_version:string ->
    ?origin_region:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies how to determine whether the backend of a load balancer can handle additional traffic or is fully loaded. For usage guidelines, see Connection balancing mode.

Backends must use compatible balancing modes. Backends of a backend service may use different balancing modes. For more information, see Supported balancing modes and target capacity settings and Restrictions and guidance for instance groups.

Note: Currently, if you use the API to configure incompatible balancing modes, the configuration might be accepted even though it has no impact and is ignored. Specifically, Backend.maxUtilization is ignored when Backend.balancingMode is RATE. In the future, this incompatible combination will be rejected.

@canonical Gcloud_compute_v1.Backend_balancing_mode *)
module Backend_balancing_mode : sig
  type t =
    | CONNECTION
        (** Balance based on the number of simultaneous connections. *)
    | CUSTOM_METRICS  (** Based on custom defined and reported metrics. *)
    | IN_FLIGHT  (** Balance based on the number of in-flight requests. *)
    | RATE  (** Balance based on requests per second (RPS). *)
    | UTILIZATION  (** Balance based on the backend utilization. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Custom Metrics are used for CUSTOM_METRICS balancing_mode.

@canonical Gcloud_compute_v1.Backend_custom_metric *)
module Backend_custom_metric : sig
  type t = {
    dry_run : bool option;
        (** If true, the metric data is collected and reported to Cloud Monitoring, but is not used for load balancing. *)
    max_utilization : float option;
        (** Optional parameter to define a target utilization for the Custom Metrics balancing mode. The valid range is \[0.0, 1.0\]. *)
    name : string option;
        (** Name of a custom utilization signal. The name must be 1-64 characters long and match the regular expression [[a-z]([-_.a-z0-9]*[a-z0-9])?] which means that the first character must be a lowercase letter, and all following characters must be a dash, period, underscore, lowercase letter, or digit, except the last character, which cannot be a dash, period, or underscore. For usage guidelines, see Custom Metrics balancing mode. This field can only be used for a global or regional backend service with the loadBalancingScheme set to EXTERNAL_MANAGED,INTERNAL_MANAGED INTERNAL_SELF_MANAGED. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dry_run:bool -> ?max_utilization:float -> ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A message containing information about the resource or system that manages the backend.

@canonical Gcloud_compute_v1.Backend_backend_orchestration_info *)
module Backend_backend_orchestration_info : sig
  type t = {
    resource_uri : string option;
        (** The URI of the resource or system that manages the backend. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource_uri:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** This field indicates whether this backend should be fully utilized before sending traffic to backends with default preference. The possible values are:

{ul
{- PREFERRED: Backends with this preference level will be filled up to their capacity limits first, based on RTT.}
{- DEFAULT:  If preferred backends don't have enough capacity, backends in this layer would be used and traffic would be assigned based on the load balancing algorithm you use. This is the default}}

For global external Passthrough Network Load Balancers, the following restrictions apply:

{ul
{- At most one backend can be marked as PREFERRED.}
{- PREFERRED and DEFAULT backends cannot reside in the same Cloud region.}}

@canonical Gcloud_compute_v1.Backend_preference *)
module Backend_preference : sig
  type t =
    | DEFAULT  (** No preference. *)
    | PREFERENCE_UNSPECIFIED
        (** If preference is unspecified, we set it to the DEFAULT value *)
    | PREFERRED  (** Traffic will be sent to this backend first. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [trafficDuration] member of {!Gcloud_compute_v1.Backend.t}.

@canonical Gcloud_compute_v1.Backend_traffic_duration *)
module Backend_traffic_duration : sig
  type t =
    | LONG
        (** Most of the requests are expected to take more than multiple seconds to finish. *)
    | SHORT
        (** Most requests are expected to finish with a sub-second latency. *)
    | TRAFFIC_DURATION_UNSPECIFIED  (** Traffic duration is unspecified. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Message containing information of one individual backend.

@canonical Gcloud_compute_v1.Backend *)
module Backend : sig
  type t = {
    balancing_mode : Backend_balancing_mode.t option;
        (** Specifies how to determine whether the backend of a load balancer can handle additional traffic or is fully loaded. For usage guidelines, see Connection balancing mode.

Backends must use compatible balancing modes. Backends of a backend service may use different balancing modes. For more information, see Supported balancing modes and target capacity settings and Restrictions and guidance for instance groups.

Note: Currently, if you use the API to configure incompatible balancing modes, the configuration might be accepted even though it has no impact and is ignored. Specifically, Backend.maxUtilization is ignored when Backend.balancingMode is RATE. In the future, this incompatible combination will be rejected. *)
    capacity_scaler : float option;
        (** A multiplier applied to the backend's target capacity of its balancing mode. The default value is 1, which means the group serves up to 100% of its configured capacity (depending onbalancingMode). A setting of 0 means the group is completely drained, offering 0% of its available capacity. The valid ranges are 0.0 and \[0.1,1.0\]. You cannot configure a setting larger than 0 and smaller than0.1. You cannot configure a setting of 0 when there is only one backend attached to the backend service.

Not available with backends that don't support using abalancingMode. This includes backends such as global internet NEGs, regional serverless NEGs, and PSC NEGs. *)
    custom_metrics : Backend_custom_metric.t list option;
        (** List of custom metrics that are used for CUSTOM_METRICS BalancingMode. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    failover : bool option;
        (** This field designates whether this is a failover backend. More than one failover backend can be configured for a given BackendService.

This field can only be used for a regional external Passthrough Network Load Balancer or a regional internal Passthrough Network Load Balancer. *)
    group : string option;
        (** The fully-qualified URL of aninstance group or network endpoint group (NEG) resource. To determine what types of backends a load balancer supports, see the {{:https://cloud.google.com/load-balancing/docs/backend-service#backends} Backend services overview}.

You must use the {e fully-qualified} URL (starting withhttps://www.googleapis.com/) to specify the instance group or NEG. Partial URLs are not supported.

If haPolicy is specified, backends must refer to NEG resources of type GCE_VM_IP. *)
    max_connections : int option;
        (** Defines a target maximum number of simultaneous connections. For usage guidelines, seeConnection balancing mode and Utilization balancing mode. Not available if the backend'sbalancingMode is RATE. *)
    max_connections_per_endpoint : int option;
        (** Defines a target maximum number of simultaneous connections.  For usage guidelines, seeConnection balancing mode and Utilization balancing mode.

Not available if the backend's balancingMode isRATE. *)
    max_connections_per_instance : int option;
        (** Defines a target maximum number of simultaneous connections. For usage guidelines, seeConnection balancing mode and Utilization balancing mode.

Not available if the backend's balancingMode isRATE. *)
    max_in_flight_requests : int option;
        (** Defines a maximum number of in-flight requests for the whole NEG or instance group. Not available if backend's balancingMode isRATE or CONNECTION. *)
    max_in_flight_requests_per_endpoint : int option;
        (** Defines a maximum number of in-flight requests for a single endpoint. Not available if backend's balancingMode is RATE or CONNECTION. *)
    max_in_flight_requests_per_instance : int option;
        (** Defines a maximum number of in-flight requests for a single VM. Not available if backend's balancingMode is RATE or CONNECTION. *)
    max_rate : int option;
        (** Defines a maximum number of HTTP requests per second (RPS). For usage guidelines, seeRate balancing mode and Utilization balancing mode.

Not available if the backend's balancingMode isCONNECTION. *)
    max_rate_per_endpoint : float option;
        (** Defines a maximum target for requests per second (RPS). For usage guidelines, seeRate balancing mode and Utilization balancing mode.

Not available if the backend's balancingMode isCONNECTION. *)
    max_rate_per_instance : float option;
        (** Defines a maximum target for requests per second (RPS). For usage guidelines, seeRate balancing mode and Utilization balancing mode.

Not available if the backend's balancingMode isCONNECTION. *)
    max_utilization : float option;
        (** Optional parameter to define a target capacity for theUTILIZATION balancing mode. The valid range is\[0.0, 1.0\].

For usage guidelines, seeUtilization balancing mode. *)
    orchestration_info : Backend_backend_orchestration_info.t option;
        (** Information about the resource or system that manages the backend. *)
    preference : Backend_preference.t option;
        (** This field indicates whether this backend should be fully utilized before sending traffic to backends with default preference. The possible values are:

{ul
{- PREFERRED: Backends with this preference level will be filled up to their capacity limits first, based on RTT.}
{- DEFAULT:  If preferred backends don't have enough capacity, backends in this layer would be used and traffic would be assigned based on the load balancing algorithm you use. This is the default}}

For global external Passthrough Network Load Balancers, the following restrictions apply:

{ul
{- At most one backend can be marked as PREFERRED.}
{- PREFERRED and DEFAULT backends cannot reside in the same Cloud region.}} *)
    traffic_duration : Backend_traffic_duration.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?balancing_mode:Backend_balancing_mode.t ->
    ?capacity_scaler:float ->
    ?custom_metrics:Backend_custom_metric.t list ->
    ?description:string ->
    ?failover:bool ->
    ?group:string ->
    ?max_connections:int ->
    ?max_connections_per_endpoint:int ->
    ?max_connections_per_instance:int ->
    ?max_in_flight_requests:int ->
    ?max_in_flight_requests_per_endpoint:int ->
    ?max_in_flight_requests_per_instance:int ->
    ?max_rate:int ->
    ?max_rate_per_endpoint:float ->
    ?max_rate_per_instance:float ->
    ?max_utilization:float ->
    ?orchestration_info:Backend_backend_orchestration_info.t ->
    ?preference:Backend_preference.t ->
    ?traffic_duration:Backend_traffic_duration.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Bypass the cache when the specified request headers are present, e.g. Pragma or Authorization headers. Values are case insensitive. The presence of such a header overrides the cache_mode setting.

@canonical Gcloud_compute_v1.Backend_service_cdn_policy_bypass_cache_on_request_header *)
module Backend_service_cdn_policy_bypass_cache_on_request_header : sig
  type t = {
    header_name : string option;
        (** The header field name to match on when bypassing cache. Values are case-insensitive. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?header_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Message containing what to include in the cache key for a request for Cloud CDN.

@canonical Gcloud_compute_v1.Cache_key_policy *)
module Cache_key_policy : sig
  type t = {
    include_host : bool option;
        (** If true, requests to different hosts will be cached separately. *)
    include_http_headers : string list option;
        (** Allows HTTP request headers (by name) to be used in the cache key. *)
    include_named_cookies : string list option;
        (** Allows HTTP cookies (by name) to be used in the cache key. The name=value pair will be used in the cache key Cloud CDN generates. *)
    include_protocol : bool option;
        (** If true, http and https requests will be cached separately. *)
    include_query_string : bool option;
        (** If true, include query string parameters in the cache key according to query_string_whitelist and query_string_blacklist. If neither is set, the entire query string will be included. If false, the query string will be excluded from the cache key entirely. *)
    query_string_blacklist : string list option;
        (** Names of query string parameters to exclude in cache keys. All other parameters will be included. Either specify query_string_whitelist or query_string_blacklist, not both. '&' and '=' will be percent encoded and not treated as delimiters. *)
    query_string_whitelist : string list option;
        (** Names of query string parameters to include in cache keys. All other parameters will be excluded. Either specify query_string_whitelist or query_string_blacklist, not both. '&' and '=' will be percent encoded and not treated as delimiters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?include_host:bool ->
    ?include_http_headers:string list ->
    ?include_named_cookies:string list ->
    ?include_protocol:bool ->
    ?include_query_string:bool ->
    ?query_string_blacklist:string list ->
    ?query_string_whitelist:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

module Backend_service_cdn_policy_cache_mode : sig
  type t =
    | CACHE_ALL_STATIC
        (** Automatically cache static content, including common image formats, media (video and audio), and web assets (JavaScript and CSS). Requests and responses that are marked as uncacheable, as well as dynamic content (including HTML), will not be cached. *)
    | FORCE_CACHE_ALL
        [@ocaml.doc
          "Cache all content, ignoring any \"private\", \"no-store\" or \
           \"no-cache\" directives in Cache-Control response headers. Warning: \
           this may result in Cloud CDN caching private, per-user (user \
           identifiable) content."]
    | INVALID_CACHE_MODE
    | USE_ORIGIN_HEADERS
        (** Requires the origin to set valid caching headers to cache content. Responses without these headers will not be cached at Google's edge, and will require a full trip to the origin on every request, potentially impacting performance and increasing load on the origin server. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "Specifies the cache setting for all responses from this backend. The \
   possible values are: USE_ORIGIN_HEADERS Requires the origin to set valid \
   caching headers to cache content. Responses without these headers will not \
   be cached at Google's edge, and will require a full trip to the origin on \
   every request, potentially impacting performance and increasing load on the \
   origin server. FORCE_CACHE_ALL Cache all content, ignoring any \"private\", \
   \"no-store\" or \"no-cache\" directives in Cache-Control response headers. \
   Warning: this may result in Cloud CDN caching private, per-user (user \
   identifiable) content. CACHE_ALL_STATIC Automatically cache static content, \
   including common image formats, media (video and audio), and web assets \
   (JavaScript and CSS). Requests and responses that are marked as \
   uncacheable, as well as dynamic content (including HTML), will not be \
   cached.\n\n\
   If no value is provided for cdnPolicy.cacheMode, it defaults to \
   CACHE_ALL_STATIC.\n\n\
   @canonical Gcloud_compute_v1.Backend_service_cdn_policy_cache_mode"]

(** Specify CDN TTLs for response error codes.

@canonical Gcloud_compute_v1.Backend_service_cdn_policy_negative_caching_policy *)
module Backend_service_cdn_policy_negative_caching_policy : sig
  type t = {
    code : int option;
        (** The HTTP status code to define a TTL against. Only HTTP status codes 300, 301, 302, 307, 308, 404, 405, 410, 421, 451 and 501 can be specified as values, and you cannot specify a status code more than once. *)
    ttl : int option;
        (** The TTL (in seconds) for which to cache responses with the corresponding status code. The maximum allowed value is 1800s (30 minutes), noting that infrequently accessed objects may be evicted from the cache before the defined TTL. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?code:int -> ?ttl:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Message containing Cloud CDN configuration for a backend service.

@canonical Gcloud_compute_v1.Backend_service_cdn_policy *)
module Backend_service_cdn_policy : sig
  type t = {
    bypass_cache_on_request_headers :
      Backend_service_cdn_policy_bypass_cache_on_request_header.t list option;
        (** Bypass the cache when the specified request headers are matched - e.g. Pragma or Authorization headers. Up to 5 headers can be specified. The cache is bypassed for all cdnPolicy.cacheMode settings. *)
    cache_key_policy : Cache_key_policy.t option;
        (** The CacheKeyPolicy for this CdnPolicy. *)
    cache_mode : Backend_service_cdn_policy_cache_mode.t option;
        [@ocaml.doc
          "Specifies the cache setting for all responses from this backend. \
           The possible values are: USE_ORIGIN_HEADERS Requires the origin to \
           set valid caching headers to cache content. Responses without these \
           headers will not be cached at Google's edge, and will require a \
           full trip to the origin on every request, potentially impacting \
           performance and increasing load on the origin server. \
           FORCE_CACHE_ALL Cache all content, ignoring any \"private\", \
           \"no-store\" or \"no-cache\" directives in Cache-Control response \
           headers. Warning: this may result in Cloud CDN caching private, \
           per-user (user identifiable) content. CACHE_ALL_STATIC \
           Automatically cache static content, including common image formats, \
           media (video and audio), and web assets (JavaScript and CSS). \
           Requests and responses that are marked as uncacheable, as well as \
           dynamic content (including HTML), will not be cached.\n\n\
           If no value is provided for cdnPolicy.cacheMode, it defaults to \
           CACHE_ALL_STATIC."]
    client_ttl : int option;
        [@ocaml.doc
          "Specifies a separate client (e.g. browser client) maximum TTL. This \
           is used to clamp the max-age (or Expires) value sent to the \
           client.  With FORCE_CACHE_ALL, the lesser of client_ttl and \
           default_ttl is used for the response max-age directive, along with \
           a \"public\" directive.  For cacheable content in CACHE_ALL_STATIC \
           mode, client_ttl clamps the max-age from the origin (if specified), \
           or else sets the response max-age directive to the lesser of the \
           client_ttl and default_ttl, and also ensures a \"public\" \
           cache-control directive is present. If a client TTL is not \
           specified, a default value (1 hour) will be used. The maximum \
           allowed value is 31,622,400s (1 year)."]
    default_ttl : int option;
        [@ocaml.doc
          "Specifies the default TTL for cached content served by this origin \
           for responses that do not have an existing valid TTL (max-age or \
           s-maxage). Setting a TTL of \"0\" means \"always revalidate\". The \
           value of defaultTTL cannot be set to a value greater than that of \
           maxTTL, but can be equal. When the cacheMode is set to \
           FORCE_CACHE_ALL, the defaultTTL will overwrite the TTL set in all \
           responses. The maximum allowed value is 31,622,400s (1 year), \
           noting that infrequently accessed objects may be evicted from the \
           cache before the defined TTL."]
    max_ttl : int option;
        [@ocaml.doc
          "Specifies the maximum allowed TTL for cached content served by this \
           origin. Cache directives that attempt to set a max-age or s-maxage \
           higher than this, or an Expires header more than maxTTL seconds in \
           the future will be capped at the value of maxTTL, as if it were the \
           value of an s-maxage Cache-Control directive. Headers sent to the \
           client will not be modified. Setting a TTL of \"0\" means \"always \
           revalidate\". The maximum allowed value is 31,622,400s (1 year), \
           noting that infrequently accessed objects may be evicted from the \
           cache before the defined TTL."]
    negative_caching : bool option;
        (** Negative caching allows per-status code TTLs to be set, in order to apply fine-grained caching for common errors or redirects. This can reduce the load on your origin and improve end-user experience by reducing response latency. When the cache mode is set to CACHE_ALL_STATIC or USE_ORIGIN_HEADERS, negative caching applies to responses with the specified response code that lack any Cache-Control, Expires, or Pragma: no-cache directives. When the cache mode is set to FORCE_CACHE_ALL, negative caching applies to all responses with the specified response code, and override any caching headers. By default, Cloud CDN will apply the following default TTLs to these status codes: HTTP 300 (Multiple Choice), 301, 308 (Permanent Redirects): 10m HTTP 404 (Not Found), 410 (Gone), 451 (Unavailable For Legal Reasons): 120s HTTP 405 (Method Not Found), 501 (Not Implemented): 60s. These defaults can be overridden in negative_caching_policy. *)
    negative_caching_policy :
      Backend_service_cdn_policy_negative_caching_policy.t list option;
        (** Sets a cache TTL for the specified HTTP status code. negative_caching must be enabled to configure negative_caching_policy. Omitting the policy and leaving negative_caching enabled will use Cloud CDN's default cache TTLs. Note that when specifying an explicit negative_caching_policy, you should take care to specify a cache TTL for all response codes that you wish to cache. Cloud CDN will not apply any default negative caching when a policy exists. *)
    request_coalescing : bool option;
        (** If true then Cloud CDN will combine multiple concurrent cache fill requests into a small number of requests to the origin. *)
    serve_while_stale : int option;
        [@ocaml.doc
          "Serve existing content from the cache (if available) when \
           revalidating content with the origin, or when an error is \
           encountered when refreshing the cache. This setting defines the \
           default \"max-stale\" duration for any cached responses that do not \
           specify a max-stale directive. Stale responses that exceed the TTL \
           configured here will not be served. The default limit (max-stale) \
           is 86400s (1 day), which will allow stale content to be served up \
           to this limit beyond the max-age (or s-maxage) of a cached \
           response. The maximum allowed value is 604800 (1 week). Set this to \
           zero (0) to disable serve-while-stale."]
    signed_url_cache_max_age_sec : int64 option;
        [@ocaml.doc
          "Maximum number of seconds the response to a signed URL request will \
           be considered fresh. After this time period, the response will be \
           revalidated before being served. Defaults to 1hr (3600s).  When \
           serving responses to signed URL requests, Cloud CDN will internally \
           behave as though all responses from this backend had a \
           \"Cache-Control: public, max-age=\\[TTL\\]\" header, regardless of \
           any existing Cache-Control header. The actual headers served in \
           responses will not be altered."]
    signed_url_key_names : string list option;
        (** \[Output Only\] Names of the keys for signing request URLs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bypass_cache_on_request_headers:
      Backend_service_cdn_policy_bypass_cache_on_request_header.t list ->
    ?cache_key_policy:Cache_key_policy.t ->
    ?cache_mode:Backend_service_cdn_policy_cache_mode.t ->
    ?client_ttl:int ->
    ?default_ttl:int ->
    ?max_ttl:int ->
    ?negative_caching:bool ->
    ?negative_caching_policy:
      Backend_service_cdn_policy_negative_caching_policy.t list ->
    ?request_coalescing:bool ->
    ?serve_while_stale:int ->
    ?signed_url_cache_max_age_sec:int64 ->
    ?signed_url_key_names:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Settings controlling the volume of requests, connections and retries to this backend service.

@canonical Gcloud_compute_v1.Circuit_breakers *)
module Circuit_breakers : sig
  type t = {
    max_connections : int option;
        (** The maximum number of connections to the backend service. If not specified, there is no limit.

Not supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true. *)
    max_pending_requests : int option;
        (** The maximum number of pending requests allowed to the backend service. If not specified, there is no limit.

Not supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true. *)
    max_requests : int option;
        (** The maximum number of parallel requests that allowed to the backend service. If not specified, there is no limit. *)
    max_requests_per_connection : int option;
        (** Maximum requests for a single connection to the backend service. This parameter is respected by both the HTTP/1.1 and HTTP/2 implementations. If not specified, there is no limit. Setting this parameter to 1 will effectively disable keep alive.

Not supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true. *)
    max_retries : int option;
        (** The maximum number of parallel retries allowed to the backend cluster. If not specified, the default is 1.

Not supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?max_connections:int ->
    ?max_pending_requests:int ->
    ?max_requests:int ->
    ?max_requests_per_connection:int ->
    ?max_retries:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Compress text responses using Brotli or gzip compression, based on the client's Accept-Encoding header.

@canonical Gcloud_compute_v1.Backend_service_compression_mode *)
module Backend_service_compression_mode : sig
  type t =
    | AUTOMATIC
        (** Automatically uses the best compression based on the Accept-Encoding header sent by the client. *)
    | DISABLED
        (** Disables compression. Existing compressed responses cached by Cloud CDN will not be served to clients. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Message containing connection draining configuration.

@canonical Gcloud_compute_v1.Connection_draining *)
module Connection_draining : sig
  type t = {
    draining_timeout_sec : int option;
        (** Configures a duration timeout for existing requests on a removed backend instance. For supported load balancers and protocols, as described inEnabling connection draining. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?draining_timeout_sec:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies connection persistence when backends are unhealthy. The default value is DEFAULT_FOR_PROTOCOL.

If set to DEFAULT_FOR_PROTOCOL, the existing connections persist on unhealthy backends only for connection-oriented protocols (TCP and SCTP) and only if the Tracking Mode isPER_CONNECTION (default tracking mode) or the Session Affinity is configured for 5-tuple. They do not persist forUDP.

If set to NEVER_PERSIST, after a backend becomes unhealthy, the existing connections on the unhealthy backend are never persisted on the unhealthy backend. They are always diverted to newly selected healthy backends (unless all backends are unhealthy).

If set to ALWAYS_PERSIST, existing connections always persist on unhealthy backends regardless of protocol and session affinity. It is generally not recommended to use this mode overriding the default.

For more details, see {{:https://cloud.google.com/load-balancing/docs/network/networklb-backend-service#connection-persistence} Connection Persistence for Network Load Balancing} and {{:https://cloud.google.com/load-balancing/docs/internal#connection-persistence} Connection Persistence for Internal TCP/UDP Load Balancing}.

@canonical Gcloud_compute_v1.Backend_service_connection_tracking_policy_connection_persistence_on_unhealthy_backends *)
module
  Backend_service_connection_tracking_policy_connection_persistence_on_unhealthy_backends : sig
  type t =
    | ALWAYS_PERSIST
    | DEFAULT_FOR_PROTOCOL
    | NEVER_PERSIST
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the key used for connection tracking. There are two options:

{ul
{- PER_CONNECTION: This is the default mode. The Connection Tracking is performed as per the Connection Key (default Hash Method) for the specific protocol.}
{- PER_SESSION: The Connection Tracking is performed as per the configured Session Affinity. It matches the configured Session Affinity.}}

For more details, see {{:https://cloud.google.com/load-balancing/docs/network/networklb-backend-service#tracking-mode} Tracking Mode for Network Load Balancing} and {{:https://cloud.google.com/load-balancing/docs/internal#tracking-mode} Tracking Mode for Internal TCP/UDP Load Balancing}.

@canonical Gcloud_compute_v1.Backend_service_connection_tracking_policy_tracking_mode *)
module Backend_service_connection_tracking_policy_tracking_mode : sig
  type t =
    | INVALID_TRACKING_MODE
    | PER_CONNECTION
    | PER_SESSION
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Connection Tracking configuration for this BackendService.

@canonical Gcloud_compute_v1.Backend_service_connection_tracking_policy *)
module Backend_service_connection_tracking_policy : sig
  type t = {
    connection_persistence_on_unhealthy_backends :
      Backend_service_connection_tracking_policy_connection_persistence_on_unhealthy_backends
      .t
      option;
        (** Specifies connection persistence when backends are unhealthy. The default value is DEFAULT_FOR_PROTOCOL.

If set to DEFAULT_FOR_PROTOCOL, the existing connections persist on unhealthy backends only for connection-oriented protocols (TCP and SCTP) and only if the Tracking Mode isPER_CONNECTION (default tracking mode) or the Session Affinity is configured for 5-tuple. They do not persist forUDP.

If set to NEVER_PERSIST, after a backend becomes unhealthy, the existing connections on the unhealthy backend are never persisted on the unhealthy backend. They are always diverted to newly selected healthy backends (unless all backends are unhealthy).

If set to ALWAYS_PERSIST, existing connections always persist on unhealthy backends regardless of protocol and session affinity. It is generally not recommended to use this mode overriding the default.

For more details, see {{:https://cloud.google.com/load-balancing/docs/network/networklb-backend-service#connection-persistence} Connection Persistence for Network Load Balancing} and {{:https://cloud.google.com/load-balancing/docs/internal#connection-persistence} Connection Persistence for Internal TCP/UDP Load Balancing}. *)
    enable_strong_affinity : bool option;
        (** Enable Strong Session Affinity for external passthrough Network Load Balancers. This option is not available publicly. *)
    idle_timeout_sec : int option;
        (** Specifies how long to keep a Connection Tracking entry while there is no matching traffic (in seconds).

For internal passthrough Network Load Balancers:

{ul
{- The minimum (default) is 10 minutes and the maximum is 16 hours.}
{- It can be set only if Connection Tracking is less than 5-tuple (i.e. Session Affinity is CLIENT_IP_NO_DESTINATION,CLIENT_IP or CLIENT_IP_PROTO, and Tracking Mode is PER_SESSION).}}

For external passthrough Network Load Balancers the default is 60 seconds. This option is not available publicly. *)
    tracking_mode :
      Backend_service_connection_tracking_policy_tracking_mode.t option;
        (** Specifies the key used for connection tracking. There are two options:

{ul
{- PER_CONNECTION: This is the default mode. The Connection Tracking is performed as per the Connection Key (default Hash Method) for the specific protocol.}
{- PER_SESSION: The Connection Tracking is performed as per the configured Session Affinity. It matches the configured Session Affinity.}}

For more details, see {{:https://cloud.google.com/load-balancing/docs/network/networklb-backend-service#tracking-mode} Tracking Mode for Network Load Balancing} and {{:https://cloud.google.com/load-balancing/docs/internal#tracking-mode} Tracking Mode for Internal TCP/UDP Load Balancing}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?connection_persistence_on_unhealthy_backends:
      Backend_service_connection_tracking_policy_connection_persistence_on_unhealthy_backends
      .t ->
    ?enable_strong_affinity:bool ->
    ?idle_timeout_sec:int ->
    ?tracking_mode:Backend_service_connection_tracking_policy_tracking_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The information about the HTTP Cookie on which the hash function is based for load balancing policies that use a consistent hash.

@canonical Gcloud_compute_v1.Consistent_hash_load_balancer_settings_http_cookie *)
module Consistent_hash_load_balancer_settings_http_cookie : sig
  type t = {
    name : string option;  (** Name of the cookie. *)
    path : string option;  (** Path to set for the cookie. *)
    ttl : Duration.t option;  (** Lifetime of the cookie. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?path:string -> ?ttl:Duration.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** This message defines settings for a consistent hash style load balancer.

@canonical Gcloud_compute_v1.Consistent_hash_load_balancer_settings *)
module Consistent_hash_load_balancer_settings : sig
  type t = {
    http_cookie : Consistent_hash_load_balancer_settings_http_cookie.t option;
        (** Hash is based on HTTP Cookie. This field describes a HTTP cookie that will be used as the hash key for the consistent hash load balancer. If the cookie is not present, it will be generated. This field is applicable if the sessionAffinity is set to HTTP_COOKIE.

Not supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true. *)
    http_header_name : string option;
        (** The hash based on the value of the specified header field. This field is applicable if the sessionAffinity is set toHEADER_FIELD. *)
    minimum_ring_size : int64 option;
        (** The minimum number of virtual nodes to use for the hash ring. Defaults to 1024. Larger ring sizes result in more granular load distributions. If the number of hosts in the load balancing pool is larger than the ring size, each host will be assigned a single virtual node. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?http_cookie:Consistent_hash_load_balancer_settings_http_cookie.t ->
    ?http_header_name:string ->
    ?minimum_ring_size:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Custom Metrics are used for WEIGHTED_ROUND_ROBIN locality_lb_policy.

@canonical Gcloud_compute_v1.Backend_service_custom_metric *)
module Backend_service_custom_metric : sig
  type t = {
    dry_run : bool option;
        (** If true, the metric data is not used for load balancing. *)
    name : string option;
        (** Name of a custom utilization signal. The name must be 1-64 characters long and match the regular expression [[a-z]([-_.a-z0-9]*[a-z0-9])?] which means that the first character must be a lowercase letter, and all following characters must be a dash, period, underscore, lowercase letter, or digit, except the last character, which cannot be a dash, period, or underscore. For usage guidelines, see Custom Metrics balancing mode. This field can only be used for a global or regional backend service with the loadBalancingScheme set to EXTERNAL_MANAGED,INTERNAL_MANAGED INTERNAL_SELF_MANAGED. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?dry_run:bool -> ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Determines the dynamic forwarding proxy mode.

@canonical Gcloud_compute_v1.Backend_service_dynamic_forwarding_forward_proxy_proxy_mode *)
module Backend_service_dynamic_forwarding_forward_proxy_proxy_mode : sig
  type t =
    | CLOUD_RUN  (** Dynamic forwarding directly to Cloud Run services. *)
    | DIRECT_FORWARDING
        (** Dynamic forwarding based on the Http Host header. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines Dynamic Forwarding Proxy configuration.

@canonical Gcloud_compute_v1.Backend_service_dynamic_forwarding_forward_proxy *)
module Backend_service_dynamic_forwarding_forward_proxy : sig
  type t = {
    enabled : bool option;
        (** A boolean flag enabling dynamic forwarding proxy. *)
    proxy_mode :
      Backend_service_dynamic_forwarding_forward_proxy_proxy_mode.t option;
        (** Determines the dynamic forwarding proxy mode. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enabled:bool ->
    ?proxy_mode:Backend_service_dynamic_forwarding_forward_proxy_proxy_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Defines a IP:PORT based dynamic forwarding configuration for the backend service. Some ranges are restricted: Restricted ranges.

@canonical Gcloud_compute_v1.Backend_service_dynamic_forwarding_ip_port_selection *)
module Backend_service_dynamic_forwarding_ip_port_selection : sig
  type t = {
    enabled : bool option;
        (** A boolean flag enabling IP:PORT based dynamic forwarding. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?enabled:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Defines a dynamic forwarding configuration for the backend service.

@canonical Gcloud_compute_v1.Backend_service_dynamic_forwarding *)
module Backend_service_dynamic_forwarding : sig
  type t = {
    forward_proxy : Backend_service_dynamic_forwarding_forward_proxy.t option;
        (** Dynamic Forwarding Proxy configuration. *)
    ip_port_selection :
      Backend_service_dynamic_forwarding_ip_port_selection.t option;
        (** IP:PORT based dynamic forwarding configuration. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?forward_proxy:Backend_service_dynamic_forwarding_forward_proxy.t ->
    ?ip_port_selection:Backend_service_dynamic_forwarding_ip_port_selection.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the canary migration state. Possible values are PREPARE, TEST_BY_PERCENTAGE, and TEST_ALL_TRAFFIC.

To begin the migration from EXTERNAL to EXTERNAL_MANAGED, the state must be changed to PREPARE. The state must be changed to TEST_ALL_TRAFFIC before the loadBalancingScheme can be changed to EXTERNAL_MANAGED. Optionally, the TEST_BY_PERCENTAGE state can be used to migrate traffic by percentage using externalManagedMigrationTestingPercentage.

Rolling back a migration requires the states to be set in reverse order. So changing the scheme from EXTERNAL_MANAGED to EXTERNAL requires the state to be set to TEST_ALL_TRAFFIC at the same time. Optionally, the TEST_BY_PERCENTAGE state can be used to migrate some traffic back to EXTERNAL or PREPARE can be used to migrate all traffic back to EXTERNAL.

@canonical Gcloud_compute_v1.Backend_service_external_managed_migration_state *)
module Backend_service_external_managed_migration_state : sig
  type t =
    | PREPARE
    | TEST_ALL_TRAFFIC
    | TEST_BY_PERCENTAGE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** For load balancers that have configurable failover: {{:https://cloud.google.com/load-balancing/docs/internal/failover-overview} Internal passthrough Network Load Balancers} and {{:https://cloud.google.com/load-balancing/docs/network/networklb-failover-overview} external passthrough Network Load Balancers}. On failover or failback, this field indicates whether connection draining will be honored. Google Cloud has a fixed connection draining timeout of 10 minutes. A setting of true terminates existing TCP connections to the active pool during failover and failback, immediately draining traffic. A setting of false allows existing TCP connections to persist, even on VMs no longer in the active pool, for up to the duration of the connection draining timeout (10 minutes).

@canonical Gcloud_compute_v1.Backend_service_failover_policy *)
module Backend_service_failover_policy : sig
  type t = {
    disable_connection_drain_on_failover : bool option;
        (** This can be set to true if the protocol isTCP, UDP, or UNSPECIFIED.

The default is false. *)
    drop_traffic_if_unhealthy : bool option;
        (** If set to true, connections to the load balancer are dropped when all primary and all backup backend VMs are unhealthy.If set to false, connections are distributed among all primary VMs when all primary and all backup backend VMs are unhealthy. For load balancers that have configurable failover: {{:https://cloud.google.com/load-balancing/docs/internal/failover-overview} Internal passthrough Network Load Balancers} and {{:https://cloud.google.com/load-balancing/docs/network/networklb-failover-overview} external passthrough Network Load Balancers}. The default is false. *)
    failover_ratio : float option;
        (** The value of the field must be in the range\[0, 1\]. If the value is 0, the load balancer performs a failover when the number of healthy primary VMs equals zero. For all other values, the load balancer performs a failover when the total number of healthy primary VMs is less than this ratio. For load balancers that have configurable failover: {{:https://cloud.google.com/load-balancing/docs/internal/failover-overview} Internal TCP/UDP Load Balancing} and {{:https://cloud.google.com/load-balancing/docs/network/networklb-failover-overview} external TCP/UDP Load Balancing}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disable_connection_drain_on_failover:bool ->
    ?drop_traffic_if_unhealthy:bool ->
    ?failover_ratio:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies whether fast IP move is enabled, and if so, the mechanism to achieve it.

Supported values are:

{ul
{- DISABLED: Fast IP Move is disabled. You can only use the haPolicy.leader API to update the leader.}
{- GARP_RA: Provides a method to very quickly define a new network endpoint as the leader. This method is faster than updating the leader using the haPolicy.leader API. Fast IP move works as follows: The VM hosting the network endpoint that should become the new leader sends either a Gratuitous ARP (GARP) packet (IPv4) or an ICMPv6 Router Advertisement(RA) packet (IPv6).  Google Cloud immediately but temporarily associates the forwarding rule IP address with that VM, and both new and in-flight packets are quickly delivered to that VM.}}

Note the important properties of the Fast IP Move functionality:

{ul
{- The GARP/RA-initiated re-routing stays active for approximately 20 minutes. After triggering fast failover, you must also appropriately set the haPolicy.leader.}
{- The new leader instance should continue to send GARP/RA packets periodically every 10 seconds until at least 10 minutes after updating the haPolicy.leader (but stop immediately if it is no longer the leader).}
{- After triggering a fast failover, we recommend that you wait at least 3 seconds before sending another GARP/RA packet from a different VM instance to avoid race conditions.}
{- Don't send GARP/RA packets from different VM instances at the same time. If multiple instances continue to send GARP/RA packets, traffic might be routed to different destinations in an alternating order. This condition ceases when a single instance issues a GARP/RA packet.}
{- The GARP/RA request always takes priority over the leader API. Using the haPolicy.leader API to change the leader to a different instance will have no effect until the GARP/RA request becomes inactive.}
{- The GARP/RA packets should follow the GARP/RA Packet Specifications..}
{- When multiple forwarding rules refer to a regional backend service, you need only send a GARP or RA packet for a single forwarding rule virtual IP. The virtual IPs for all forwarding rules targeting the same backend service will also be moved to the sender of the GARP or RA packet.}}

The following are the Fast IP Move limitations (that is, when fastIPMove is not DISABLED):

{ul
{- Multiple forwarding rules cannot use the same IP address if one of them refers to a regional backend service with fastIPMove.}
{- The regional backend service must set the network field, and all NEGs must belong to that network. However, individual NEGs can belong to different subnetworks of that network.}
{- The maximum number of network endpoints across all backends of a backend service with fastIPMove is 32.}
{- The maximum number of backend services with fastIPMove that can have the same network endpoint attached to one of its backends is 64.}
{- The maximum number of backend services with fastIPMove in a VPC in a region is 64.}
{- The network endpoints that are attached to a backend of a backend service with fastIPMove cannot resolve to Gen3+ machines for IPv6.}
{- Traffic directed to the leader by a static route next hop will not be redirected to a new leader by fast failover. Such traffic will only be redirected once an haPolicy.leader update has taken effect. Only traffic to the forwarding rule's virtual IP will be redirected to a new leader by fast failover.}}

haPolicy.fastIPMove can be set only at backend service creation time. Once set, it cannot be updated.

By default, fastIpMove is set to DISABLED.

@canonical Gcloud_compute_v1.Backend_service_ha_policy_fast_ip_move *)
module Backend_service_ha_policy_fast_ip_move : sig
  type t =
    | DISABLED
    | GARP_RA
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [networkEndpoint] member of {!Gcloud_compute_v1.Backend_service_ha_policy_leader.t}.

@canonical Gcloud_compute_v1.Backend_service_ha_policy_leader_network_endpoint *)
module Backend_service_ha_policy_leader_network_endpoint : sig
  type t = {
    instance : string option;
        (** The name of the VM instance of the leader network endpoint. The instance must already be attached to the NEG specified in the haPolicy.leader.backendGroup.

The value must be a valid RFC1035 name (1-63 characters) or a valid instance URL. Authorization requires the following IAM permission on the specified resource instance: compute.instances.use *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instance:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [leader] member of {!Gcloud_compute_v1.Backend_service_ha_policy.t}.

@canonical Gcloud_compute_v1.Backend_service_ha_policy_leader *)
module Backend_service_ha_policy_leader : sig
  type t = {
    backend_group : string option;
        (** A fully-qualified URL (starting with https://www.googleapis.com/) of the zonal Network Endpoint Group (NEG) with [GCE_VM_IP] endpoints that the leader is attached to.

The leader's backendGroup must already be specified as a backend of this backend service. Removing a backend that is designated as the leader's backendGroup is not permitted. *)
    network_endpoint :
      Backend_service_ha_policy_leader_network_endpoint.t option;
        (** The network endpoint within the leader.backendGroup that is designated as the leader.

This network endpoint cannot be detached from the NEG specified in the haPolicy.leader.backendGroup until the leader is updated with another network endpoint, or the leader is removed from the haPolicy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?backend_group:string ->
    ?network_endpoint:Backend_service_ha_policy_leader_network_endpoint.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [haPolicy] member of {!Gcloud_compute_v1.Backend_service.t}.

@canonical Gcloud_compute_v1.Backend_service_ha_policy *)
module Backend_service_ha_policy : sig
  type t = {
    fast_ip_move : Backend_service_ha_policy_fast_ip_move.t option;
        (** Specifies whether fast IP move is enabled, and if so, the mechanism to achieve it.

Supported values are:

{ul
{- DISABLED: Fast IP Move is disabled. You can only use the haPolicy.leader API to update the leader.}
{- GARP_RA: Provides a method to very quickly define a new network endpoint as the leader. This method is faster than updating the leader using the haPolicy.leader API. Fast IP move works as follows: The VM hosting the network endpoint that should become the new leader sends either a Gratuitous ARP (GARP) packet (IPv4) or an ICMPv6 Router Advertisement(RA) packet (IPv6).  Google Cloud immediately but temporarily associates the forwarding rule IP address with that VM, and both new and in-flight packets are quickly delivered to that VM.}}

Note the important properties of the Fast IP Move functionality:

{ul
{- The GARP/RA-initiated re-routing stays active for approximately 20 minutes. After triggering fast failover, you must also appropriately set the haPolicy.leader.}
{- The new leader instance should continue to send GARP/RA packets periodically every 10 seconds until at least 10 minutes after updating the haPolicy.leader (but stop immediately if it is no longer the leader).}
{- After triggering a fast failover, we recommend that you wait at least 3 seconds before sending another GARP/RA packet from a different VM instance to avoid race conditions.}
{- Don't send GARP/RA packets from different VM instances at the same time. If multiple instances continue to send GARP/RA packets, traffic might be routed to different destinations in an alternating order. This condition ceases when a single instance issues a GARP/RA packet.}
{- The GARP/RA request always takes priority over the leader API. Using the haPolicy.leader API to change the leader to a different instance will have no effect until the GARP/RA request becomes inactive.}
{- The GARP/RA packets should follow the GARP/RA Packet Specifications..}
{- When multiple forwarding rules refer to a regional backend service, you need only send a GARP or RA packet for a single forwarding rule virtual IP. The virtual IPs for all forwarding rules targeting the same backend service will also be moved to the sender of the GARP or RA packet.}}

The following are the Fast IP Move limitations (that is, when fastIPMove is not DISABLED):

{ul
{- Multiple forwarding rules cannot use the same IP address if one of them refers to a regional backend service with fastIPMove.}
{- The regional backend service must set the network field, and all NEGs must belong to that network. However, individual NEGs can belong to different subnetworks of that network.}
{- The maximum number of network endpoints across all backends of a backend service with fastIPMove is 32.}
{- The maximum number of backend services with fastIPMove that can have the same network endpoint attached to one of its backends is 64.}
{- The maximum number of backend services with fastIPMove in a VPC in a region is 64.}
{- The network endpoints that are attached to a backend of a backend service with fastIPMove cannot resolve to Gen3+ machines for IPv6.}
{- Traffic directed to the leader by a static route next hop will not be redirected to a new leader by fast failover. Such traffic will only be redirected once an haPolicy.leader update has taken effect. Only traffic to the forwarding rule's virtual IP will be redirected to a new leader by fast failover.}}

haPolicy.fastIPMove can be set only at backend service creation time. Once set, it cannot be updated.

By default, fastIpMove is set to DISABLED. *)
    leader : Backend_service_ha_policy_leader.t option;
        (** Selects one of the network endpoints attached to the backend NEGs of this service as the active endpoint (the leader) that receives all traffic.

When the leader changes, there is no connection draining to persist existing connections on the old leader.

You are responsible for selecting a suitable endpoint as the leader. For example, preferring a healthy endpoint over unhealthy ones. Note that this service does not track backend endpoint health, and selects the configured leader unconditionally. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?fast_ip_move:Backend_service_ha_policy_fast_ip_move.t ->
    ?leader:Backend_service_ha_policy_leader.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Identity-Aware Proxy

@canonical Gcloud_compute_v1.Backend_service_iap *)
module Backend_service_iap : sig
  type t = {
    enabled : bool option;
        (** Whether the serving infrastructure will authenticate and authorize all incoming requests. *)
    oauth2_client_id : string option;
        (** OAuth2 client ID to use for the authentication flow. *)
    oauth2_client_secret : string option;
        (** OAuth2 client secret to use for the authentication flow. For security reasons, this value cannot be retrieved via the API. Instead, the SHA-256 hash of the value is returned in the oauth2ClientSecretSha256 field.

\@InputOnly *)
    oauth2_client_secret_sha256 : string option;
        (** Output only. \[Output Only\] SHA256 hash value for the field oauth2_client_secret above. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enabled:bool ->
    ?oauth2_client_id:string ->
    ?oauth2_client_secret:string ->
    ?oauth2_client_secret_sha256:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies a preference for traffic sent from the proxy to the backend (or from the client to the backend for proxyless gRPC). The possible values are:

{ul
{- IPV4_ONLY: Only send IPv4 traffic to the backends of the backend service (Instance Group, Managed Instance Group, Network Endpoint Group), regardless of traffic from the client to the proxy. Only IPv4 health checks are used to check the health of the backends. This is the default setting.}
{- PREFER_IPV6: Prioritize the connection to the endpoint's IPv6 address over its IPv4 address (provided there is a healthy IPv6 address).}
{- IPV6_ONLY: Only send IPv6 traffic to the backends of the backend service (Instance Group, Managed Instance Group, Network Endpoint Group), regardless of traffic from the client to the proxy. Only IPv6 health checks are used to check the health of the backends.}}

This field is applicable to either:

{ul
{- Advanced global external Application Load Balancer (load balancing scheme EXTERNAL_MANAGED),}
{- Regional external Application Load Balancer,}
{- Internal proxy Network Load Balancer (load balancing scheme INTERNAL_MANAGED),}
{- Regional internal Application Load Balancer (load balancing scheme INTERNAL_MANAGED),}
{- Traffic Director with Envoy proxies and proxyless gRPC (load balancing scheme INTERNAL_SELF_MANAGED).}}

@canonical Gcloud_compute_v1.Backend_service_ip_address_selection_policy *)
module Backend_service_ip_address_selection_policy : sig
  type t =
    | IPV4_ONLY
        (** Only send IPv4 traffic to the backends of the Backend Service (Instance Group, Managed Instance Group, Network Endpoint Group) regardless of traffic from the client to the proxy. Only IPv4 health-checks are used to check the health of the backends. This is the default setting. *)
    | IPV6_ONLY
        (** Only send IPv6 traffic to the backends of the Backend Service (Instance Group, Managed Instance Group, Network Endpoint Group) regardless of traffic from the client to the proxy. Only IPv6 health-checks are used to check the health of the backends. *)
    | IP_ADDRESS_SELECTION_POLICY_UNSPECIFIED
        (** Unspecified IP address selection policy. *)
    | PREFER_IPV6
        (** Prioritize the connection to the endpoints IPv6 address over its IPv4 address (provided there is a healthy IPv6 address). *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the load balancer type. A backend service created for one type of load balancer cannot be used with another. For more information, refer to Backend services product and scheme table.

@canonical Gcloud_compute_v1.Backend_service_load_balancing_scheme *)
module Backend_service_load_balancing_scheme : sig
  type t =
    | EXTERNAL
        (** Signifies that this will be used for classic Application Load Balancers, global external proxy Network Load Balancers, or external passthrough Network Load Balancers. *)
    | EXTERNAL_MANAGED
        (** Signifies that this will be used for global external Application Load Balancers, regional external Application Load Balancers, or regional external proxy Network Load Balancers. *)
    | EXTERNAL_PASSTHROUGH
        (** Signifies that this will be used for global external passthrough Network Load Balancers. *)
    | INTERNAL
        (** Signifies that this will be used for internal passthrough Network Load Balancers. *)
    | INTERNAL_MANAGED
        (** Signifies that this will be used for internal Application Load Balancers. *)
    | INTERNAL_SELF_MANAGED
        (** Signifies that this will be used by Traffic Director. *)
    | INVALID_LOAD_BALANCING_SCHEME
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The configuration for a custom policy implemented by the user and deployed with the client.

@canonical Gcloud_compute_v1.Backend_service_locality_load_balancing_policy_config_custom_policy *)
module Backend_service_locality_load_balancing_policy_config_custom_policy : sig
  type t = {
    data : string option;
        (** An optional, arbitrary JSON object with configuration data, understood by a locally installed custom policy implementation. *)
    name : string option;
        (** Identifies the custom policy.

The value should match the name of a custom implementation registered on the gRPC clients. It should follow protocol buffer message naming conventions and include the full path (for example, myorg.CustomLbPolicy). The maximum length is 256 characters.

Do not specify the same custom policy more than once for a backend. If you do, the configuration is rejected.

For an example of how to use this field, seeUse a custom policy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?data:string -> ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The name of a locality load-balancing policy. Valid values include ROUND_ROBIN and, for Java clients, LEAST_REQUEST. For information about these values, see the description of localityLbPolicy.

Do not specify the same policy more than once for a backend. If you do, the configuration is rejected.

@canonical Gcloud_compute_v1.Backend_service_locality_load_balancing_policy_config_policy_name *)
module Backend_service_locality_load_balancing_policy_config_policy_name : sig
  type t =
    | INVALID_LB_POLICY
    | LEAST_REQUEST
        (** An O(1) algorithm which selects two random healthy hosts and picks the host which has fewer active requests. *)
    | MAGLEV
        (** This algorithm implements consistent hashing to backends. Maglev can be used as a drop in replacement for the ring hash load balancer. Maglev is not as stable as ring hash but has faster table lookup build times and host selection times. For more information about Maglev, seeMaglev: A Fast and Reliable Software Network Load Balancer. *)
    | ORIGINAL_DESTINATION
        (** Backend host is selected based on the client connection metadata, i.e., connections are opened to the same address as the destination address of the incoming connection before the connection was redirected to the load balancer. *)
    | RANDOM  (** The load balancer selects a random healthy host. *)
    | RING_HASH
        (** The ring/modulo hash load balancer implements consistent hashing to backends. The algorithm has the property that the addition/removal of a host from a set of N hosts only affects 1/N of the requests. *)
    | ROUND_ROBIN
        (** This is a simple policy in which each healthy backend is selected in round robin order. This is the default. *)
    | WEIGHTED_GCP_RENDEZVOUS
        (** Per-instance weighted Load Balancing via health check reported weights. In internal passthrough network load balancing, it is weighted rendezvous hashing. This option is only supported in internal passthrough network load balancing. *)
    | WEIGHTED_MAGLEV
        (** Per-instance weighted Load Balancing via health check reported weights. If set, the Backend Service must configure a non legacy HTTP-based Health Check, and health check replies are expected to contain non-standard HTTP response header field X-Load-Balancing-Endpoint-Weight to specify the per-instance weights. If set, Load Balancing is weighted based on the per-instance weights reported in the last processed health check replies, as long as every instance either reported a valid weight or had UNAVAILABLE_WEIGHT. Otherwise, Load Balancing remains equal-weight. This option is only supported in Network Load Balancing. *)
    | WEIGHTED_ROUND_ROBIN
        (** Per-endpoint weighted round-robin Load Balancing using weights computed from Backend reported Custom Metrics. If set, the Backend Service responses are expected to contain non-standard HTTP response header field Endpoint-Load-Metrics. The reported metrics to use for computing the weights are specified via the customMetrics fields. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The configuration for a built-in load balancing policy.

@canonical Gcloud_compute_v1.Backend_service_locality_load_balancing_policy_config_policy *)
module Backend_service_locality_load_balancing_policy_config_policy : sig
  type t = {
    name :
      Backend_service_locality_load_balancing_policy_config_policy_name.t option;
        (** The name of a locality load-balancing policy. Valid values include ROUND_ROBIN and, for Java clients, LEAST_REQUEST. For information about these values, see the description of localityLbPolicy.

Do not specify the same policy more than once for a backend. If you do, the configuration is rejected. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:Backend_service_locality_load_balancing_policy_config_policy_name.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Container for either a built-in LB policy supported by gRPC or Envoy or a custom one implemented by the end user.

@canonical Gcloud_compute_v1.Backend_service_locality_load_balancing_policy_config *)
module Backend_service_locality_load_balancing_policy_config : sig
  type t = {
    custom_policy :
      Backend_service_locality_load_balancing_policy_config_custom_policy.t
      option;
        (** The configuration for a custom policy implemented by the user and deployed with the client. *)
    policy :
      Backend_service_locality_load_balancing_policy_config_policy.t option;
        (** The configuration for a built-in load balancing policy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?custom_policy:
      Backend_service_locality_load_balancing_policy_config_custom_policy.t ->
    ?policy:Backend_service_locality_load_balancing_policy_config_policy.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The load balancing algorithm used within the scope of the locality. The possible values are:

{ul
{- ROUND_ROBIN: This is a simple policy in which each healthy backend is selected in round robin order. This is the default.}
{- LEAST_REQUEST: An O(1) algorithm which selects two random healthy hosts and picks the host which has fewer active requests.}
{- RING_HASH: The ring/modulo hash load balancer implements consistent hashing to backends. The algorithm has the property that the addition/removal of a host from a set of N hosts only affects 1/N of the requests.}
{- RANDOM: The load balancer selects a random healthy host.}
{- ORIGINAL_DESTINATION: Backend host is selected based on the client connection metadata, i.e., connections are opened to the same address as the destination address of the incoming connection before the connection was redirected to the load balancer.}
{- MAGLEV: used as a drop in replacement for the ring hash load balancer. Maglev is not as stable as ring hash but has faster table lookup build times and host selection times. For more information about Maglev, see Maglev: A Fast and Reliable Software Network Load Balancer.}
{- WEIGHTED_ROUND_ROBIN: Per-endpoint Weighted Round Robin Load Balancing using weights computed from Backend reported Custom Metrics. If set, the Backend Service responses are expected to contain non-standard HTTP response header field Endpoint-Load-Metrics. The reported metrics to use for computing the weights are specified via thecustomMetrics field.}
{- WEIGHTED_MAGLEV: Per-endpoint weighted load balancing via health check reported weights. If set, the backend service must configure an HTTP-based Health Check, and health check replies are expected to contain the non-standard HTTP response header fieldX-Load-Balancing-Endpoint-Weight to specify the per-endpoint weights. If set, load balancing is weighted based on the per-endpoint weights reported in the last processed health check replies, as long as every instance either reported a valid weight or had UNAVAILABLE_WEIGHT. Otherwise, load balancing remains equal-weight.}}

This field is applicable to either:

{ul
{- A regional backend service with the service protocol set to HTTP, HTTPS, HTTP2 or H2C, and load_balancing_scheme set to INTERNAL_MANAGED.}
{- A global backend service with the load_balancing_scheme set to INTERNAL_SELF_MANAGED, INTERNAL_MANAGED, or EXTERNAL_MANAGED.}}

If sessionAffinity is not configured—that is, if session affinity remains at the default value of NONE—then the default value for localityLbPolicy is ROUND_ROBIN. If session affinity is set to a value other than NONE, then the default value for localityLbPolicy isMAGLEV.

Only ROUND_ROBIN and RING_HASH are supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true.

localityLbPolicy cannot be specified with haPolicy.

@canonical Gcloud_compute_v1.Backend_service_locality_lb_policy *)
module Backend_service_locality_lb_policy : sig
  type t =
    | INVALID_LB_POLICY
    | LEAST_REQUEST
        (** An O(1) algorithm which selects two random healthy hosts and picks the host which has fewer active requests. *)
    | MAGLEV
        (** This algorithm implements consistent hashing to backends. Maglev can be used as a drop in replacement for the ring hash load balancer. Maglev is not as stable as ring hash but has faster table lookup build times and host selection times. For more information about Maglev, seeMaglev: A Fast and Reliable Software Network Load Balancer. *)
    | ORIGINAL_DESTINATION
        (** Backend host is selected based on the client connection metadata, i.e., connections are opened to the same address as the destination address of the incoming connection before the connection was redirected to the load balancer. *)
    | RANDOM  (** The load balancer selects a random healthy host. *)
    | RING_HASH
        (** The ring/modulo hash load balancer implements consistent hashing to backends. The algorithm has the property that the addition/removal of a host from a set of N hosts only affects 1/N of the requests. *)
    | ROUND_ROBIN
        (** This is a simple policy in which each healthy backend is selected in round robin order. This is the default. *)
    | WEIGHTED_GCP_RENDEZVOUS
        (** Per-instance weighted Load Balancing via health check reported weights. In internal passthrough network load balancing, it is weighted rendezvous hashing. This option is only supported in internal passthrough network load balancing. *)
    | WEIGHTED_MAGLEV
        (** Per-instance weighted Load Balancing via health check reported weights. If set, the Backend Service must configure a non legacy HTTP-based Health Check, and health check replies are expected to contain non-standard HTTP response header field X-Load-Balancing-Endpoint-Weight to specify the per-instance weights. If set, Load Balancing is weighted based on the per-instance weights reported in the last processed health check replies, as long as every instance either reported a valid weight or had UNAVAILABLE_WEIGHT. Otherwise, Load Balancing remains equal-weight. This option is only supported in Network Load Balancing. *)
    | WEIGHTED_ROUND_ROBIN
        (** Per-endpoint weighted round-robin Load Balancing using weights computed from Backend reported Custom Metrics. If set, the Backend Service responses are expected to contain non-standard HTTP response header field Endpoint-Load-Metrics. The reported metrics to use for computing the weights are specified via the customMetrics fields. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Determines which HTTP headers will be logged to Stackdriver.

@canonical Gcloud_compute_v1.Backend_service_log_config_logging_http_header *)
module Backend_service_log_config_logging_http_header : sig
  type t = {
    header_name : string option;  (** The name of the header to be logged. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?header_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** This field can only be specified if logging is enabled for this backend service. Configures whether all, none or a subset of optional fields should be added to the reported logs. One of \[INCLUDE_ALL_OPTIONAL, EXCLUDE_ALL_OPTIONAL, CUSTOM\]. Default is EXCLUDE_ALL_OPTIONAL.

@canonical Gcloud_compute_v1.Backend_service_log_config_optional_mode *)
module Backend_service_log_config_optional_mode : sig
  type t =
    | CUSTOM  (** A subset of optional fields. *)
    | EXCLUDE_ALL_OPTIONAL  (** None optional fields. *)
    | INCLUDE_ALL_OPTIONAL  (** All optional fields. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The available logging options for the load balancer traffic served by this backend service.

@canonical Gcloud_compute_v1.Backend_service_log_config *)
module Backend_service_log_config : sig
  type t = {
    enable : bool option;
        (** Denotes whether to enable logging for the load balancer traffic served by this backend service. The default value is false. *)
    logging_http_request_headers :
      Backend_service_log_config_logging_http_header.t list option;
        (** The list of request headers that will be logged to Stackdriver. *)
    logging_http_response_headers :
      Backend_service_log_config_logging_http_header.t list option;
        (** The list of response headers that will be logged to Stackdriver. *)
    optional_fields : string list option;
        [@ocaml.doc
          "This field can only be specified if logging is enabled for this \
           backend service and \"logConfig.optionalMode\" was set to CUSTOM. \
           Contains a list of optional fields you want to include in the logs. \
           For example: serverInstance, serverGkeDetails.cluster, \
           serverGkeDetails.pod.podNamespace"]
    optional_mode : Backend_service_log_config_optional_mode.t option;
        (** This field can only be specified if logging is enabled for this backend service. Configures whether all, none or a subset of optional fields should be added to the reported logs. One of \[INCLUDE_ALL_OPTIONAL, EXCLUDE_ALL_OPTIONAL, CUSTOM\]. Default is EXCLUDE_ALL_OPTIONAL. *)
    sample_rate : float option;
        (** This field can only be specified if logging is enabled for this backend service. The value of the field must be in \[0, 1\]. This configures the sampling rate of requests to the load balancer where 1.0 means all logged requests are reported and 0.0 means no logged requests are reported. The default value is 1.0. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enable:bool ->
    ?logging_http_request_headers:
      Backend_service_log_config_logging_http_header.t list ->
    ?logging_http_response_headers:
      Backend_service_log_config_logging_http_header.t list ->
    ?optional_fields:string list ->
    ?optional_mode:Backend_service_log_config_optional_mode.t ->
    ?sample_rate:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** This field indicates whether zonal affinity is enabled or not. The possible values are:

{ul
{- ZONAL_AFFINITY_DISABLED: Default Value. Zonal Affinity is disabled. The load balancer distributes new connections to all healthy backend endpoints across all zones.}
{- ZONAL_AFFINITY_STAY_WITHIN_ZONE: Zonal Affinity is enabled. The load balancer distributes new connections to all healthy backend endpoints in the local zone only. If there are no healthy backend endpoints in the local zone, the load balancer distributes new connections to all backend endpoints in the local zone.}
{- ZONAL_AFFINITY_SPILL_CROSS_ZONE: Zonal Affinity is enabled. The load balancer distributes new connections to all healthy backend endpoints in the local zone only. If there aren't enough healthy backend endpoints in the local zone, the load balancer distributes new connections to all healthy backend endpoints across all zones.}}

@canonical Gcloud_compute_v1.Backend_service_network_pass_through_lb_traffic_policy_zonal_affinity_spillover *)
module
  Backend_service_network_pass_through_lb_traffic_policy_zonal_affinity_spillover : sig
  type t =
    | ZONAL_AFFINITY_DISABLED
    | ZONAL_AFFINITY_SPILL_CROSS_ZONE
    | ZONAL_AFFINITY_STAY_WITHIN_ZONE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [zonalAffinity] member of {!Gcloud_compute_v1.Backend_service_network_pass_through_lb_traffic_policy.t}.

@canonical Gcloud_compute_v1.Backend_service_network_pass_through_lb_traffic_policy_zonal_affinity *)
module Backend_service_network_pass_through_lb_traffic_policy_zonal_affinity : sig
  type t = {
    spillover :
      Backend_service_network_pass_through_lb_traffic_policy_zonal_affinity_spillover
      .t
      option;
        (** This field indicates whether zonal affinity is enabled or not. The possible values are:

{ul
{- ZONAL_AFFINITY_DISABLED: Default Value. Zonal Affinity is disabled. The load balancer distributes new connections to all healthy backend endpoints across all zones.}
{- ZONAL_AFFINITY_STAY_WITHIN_ZONE: Zonal Affinity is enabled. The load balancer distributes new connections to all healthy backend endpoints in the local zone only. If there are no healthy backend endpoints in the local zone, the load balancer distributes new connections to all backend endpoints in the local zone.}
{- ZONAL_AFFINITY_SPILL_CROSS_ZONE: Zonal Affinity is enabled. The load balancer distributes new connections to all healthy backend endpoints in the local zone only. If there aren't enough healthy backend endpoints in the local zone, the load balancer distributes new connections to all healthy backend endpoints across all zones.}} *)
    spillover_ratio : float option;
        (** The value of the field must be in \[0, 1\]. When the ratio of the count of healthy backend endpoints in a zone to the count of backend endpoints in that same zone is equal to or above this threshold, the load balancer distributes new connections to all healthy endpoints in the local zone only. When the ratio of the count of healthy backend endpoints in a zone to the count of backend endpoints in that same zone is below this threshold, the load balancer distributes all new connections to all healthy endpoints across all zones. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?spillover:
      Backend_service_network_pass_through_lb_traffic_policy_zonal_affinity_spillover
      .t ->
    ?spillover_ratio:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [networkPassThroughLbTrafficPolicy] member of {!Gcloud_compute_v1.Backend_service.t}.

@canonical Gcloud_compute_v1.Backend_service_network_pass_through_lb_traffic_policy *)
module Backend_service_network_pass_through_lb_traffic_policy : sig
  type t = {
    zonal_affinity :
      Backend_service_network_pass_through_lb_traffic_policy_zonal_affinity.t
      option;
        (** When configured, new connections are load balanced across healthy backend endpoints in the local zone. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?zonal_affinity:
      Backend_service_network_pass_through_lb_traffic_policy_zonal_affinity.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A message containing information about the resource or system that manages the backend service.

@canonical Gcloud_compute_v1.Backend_service_orchestration_info *)
module Backend_service_orchestration_info : sig
  type t = {
    resource_uri : string option;
        (** The resource URI of the resource or system that manages the backend service. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource_uri:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Settings controlling the eviction of unhealthy hosts from the load balancing pool for the backend service.

@canonical Gcloud_compute_v1.Outlier_detection *)
module Outlier_detection : sig
  type t = {
    base_ejection_time : Duration.t option;
        (** The base time that a backend endpoint is ejected for. Defaults to 30000ms or 30s.

After a backend endpoint is returned back to the load balancing pool, it can be ejected again in another ejection analysis. Thus, the total ejection time is equal to the base ejection time multiplied by the number of times the backend endpoint has been ejected. Defaults to 30000ms or 30s. *)
    consecutive_errors : int option;
        (** Number of consecutive errors before a backend endpoint is ejected from the load balancing pool. When the backend endpoint is accessed over HTTP, a 5xx return code qualifies as an error. Defaults to 5. *)
    consecutive_gateway_failure : int option;
        (** The number of consecutive gateway failures (502, 503, 504 status or connection errors that are mapped to one of those status codes) before a consecutive gateway failure ejection occurs. Defaults to 3. *)
    enforcing_consecutive_errors : int option;
        (** The percentage chance that a backend endpoint will be ejected when an outlier status is detected through consecutive 5xx. This setting can be used to disable ejection or to ramp it up slowly. Defaults to 0. *)
    enforcing_consecutive_gateway_failure : int option;
        (** The percentage chance that a backend endpoint will be ejected when an outlier status is detected through consecutive gateway failures. This setting can be used to disable ejection or to ramp it up slowly. Defaults to 100. *)
    enforcing_success_rate : int option;
        (** The percentage chance that a backend endpoint will be ejected when an outlier status is detected through success rate statistics. This setting can be used to disable ejection or to ramp it up slowly. Defaults to 100.

Not supported when the backend service uses Serverless NEG. *)
    interval : Duration.t option;
        (** Time interval between ejection analysis sweeps. This can result in both new ejections and backend endpoints being returned to service. The interval is equal to the number of seconds as defined in outlierDetection.interval.seconds plus the number of nanoseconds as defined in outlierDetection.interval.nanos. Defaults to 1 second. *)
    max_ejection_percent : int option;
        (** Maximum percentage of backend endpoints in the load balancing pool for the backend service that can be ejected if the ejection conditions are met. Defaults to 50%. *)
    success_rate_minimum_hosts : int option;
        (** The number of backend endpoints in the load balancing pool that must have enough request volume to detect success rate outliers. If the number of backend endpoints is fewer than this setting, outlier detection via success rate statistics is not performed for any backend endpoint in the load balancing pool. Defaults to 5.

Not supported when the backend service uses Serverless NEG. *)
    success_rate_request_volume : int option;
        (** The minimum number of total requests that must be collected in one interval (as defined by the interval duration above) to include this backend endpoint in success rate based outlier detection. If the volume is lower than this setting, outlier detection via success rate statistics is not performed for that backend endpoint. Defaults to 100.

Not supported when the backend service uses Serverless NEG. *)
    success_rate_stdev_factor : int option;
        (** This factor is used to determine the ejection threshold for success rate outlier ejection. The ejection threshold is the difference between the mean success rate, and the product of this factor and the standard deviation of the mean success rate: mean - (stdev * successRateStdevFactor). This factor is divided by a thousand to get a double. That is, if the desired factor is 1.9, the runtime value should be 1900. Defaults to 1900.

Not supported when the backend service uses Serverless NEG. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base_ejection_time:Duration.t ->
    ?consecutive_errors:int ->
    ?consecutive_gateway_failure:int ->
    ?enforcing_consecutive_errors:int ->
    ?enforcing_consecutive_gateway_failure:int ->
    ?enforcing_success_rate:int ->
    ?interval:Duration.t ->
    ?max_ejection_percent:int ->
    ?success_rate_minimum_hosts:int ->
    ?success_rate_request_volume:int ->
    ?success_rate_stdev_factor:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Additional Backend Service parameters.

@canonical Gcloud_compute_v1.Backend_service_params *)
module Backend_service_params : sig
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

(** The protocol this BackendService uses to communicate with backends.

Possible values are HTTP, HTTPS, HTTP2, H2C, TCP, SSL, UDP, GRPC, or UNSPECIFIED, depending on the chosen load balancer or Traffic Director configuration. Refer to Load balancing features for more information.

Must be set to GRPC when the backend service is referenced by a URL map that is bound to target gRPC proxy.

@canonical Gcloud_compute_v1.Backend_service_protocol *)
module Backend_service_protocol : sig
  type t =
    | GRPC  (** gRPC (available for Traffic Director). *)
    | H2C  (** HTTP2 over cleartext *)
    | HTTP
    | HTTP2  (** HTTP/2 with SSL. *)
    | HTTPS
    | SSL  (** TCP proxying with SSL. *)
    | TCP  (** TCP proxying or TCP pass-through. *)
    | UDP  (** UDP. *)
    | UNSPECIFIED
        (** If a Backend Service has UNSPECIFIED as its protocol, it can be used with any L3/L4 Forwarding Rules. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The authentication and authorization settings for a BackendService.

@canonical Gcloud_compute_v1.Security_settings *)
module Security_settings : sig
  type t = {
    aws_v4_authentication : Awsv4_signature.t option;
        (** The configuration needed to generate a signature for access to private storage buckets that support AWS's Signature Version 4 for authentication. Allowed only for INTERNET_IP_PORT and INTERNET_FQDN_PORT NEG backends. *)
    client_tls_policy : string option;
        (** Optional. A URL referring to a networksecurity.ClientTlsPolicy resource that describes how clients should authenticate with this service's backends.

clientTlsPolicy only applies to a globalBackendService with the loadBalancingScheme set to INTERNAL_SELF_MANAGED.

If left blank, communications are not encrypted. *)
    subject_alt_names : string list option;
        (** Optional. A list of Subject Alternative Names (SANs) that the client verifies during a mutual TLS handshake with an server/endpoint for thisBackendService. When the server presents its X.509 certificate to the client, the client inspects the certificate'ssubjectAltName field. If the field contains one of the specified values, the communication continues. Otherwise, it fails. This additional check enables the client to verify that the server is authorized to run the requested service.

Note that the contents of the server certificate's subjectAltName field are configured by the Public Key Infrastructure which provisions server identities.

Only applies to a global BackendService withloadBalancingScheme set to INTERNAL_SELF_MANAGED. Only applies when BackendService has an attachedclientTlsPolicy with clientCertificate (mTLS mode). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aws_v4_authentication:Awsv4_signature.t ->
    ?client_tls_policy:string ->
    ?subject_alt_names:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of session affinity to use. The default is NONE.

Only NONE and HEADER_FIELD are supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true.

For more details, see: {{:https://cloud.google.com/load-balancing/docs/backend-service#session_affinity} Session Affinity}.

sessionAffinity cannot be specified with haPolicy.

@canonical Gcloud_compute_v1.Backend_service_session_affinity *)
module Backend_service_session_affinity : sig
  type t =
    | CLIENT_IP
        (** 2-tuple hash on packet's source and destination IP addresses. Connections from the same source IP address to the same destination IP address will be served by the same backend VM while that VM remains healthy. *)
    | CLIENT_IP_NO_DESTINATION
        (** 1-tuple hash only on packet's source IP address. Connections from the same source IP address will be served by the same backend VM while that VM remains healthy. This option can only be used for Internal TCP/UDP Load Balancing. *)
    | CLIENT_IP_PORT_PROTO
        (** 5-tuple hash on packet's source and destination IP addresses, IP protocol, and source and destination ports. Connections for the same IP protocol from the same source IP address and port to the same destination IP address and port will be served by the same backend VM while that VM remains healthy. This option cannot be used for HTTP(S) load balancing. *)
    | CLIENT_IP_PROTO
        (** 3-tuple hash on packet's source and destination IP addresses, and IP protocol. Connections for the same IP protocol from the same source IP address to the same destination IP address will be served by the same backend VM while that VM remains healthy. This option cannot be used for HTTP(S) load balancing. *)
    | GENERATED_COOKIE
        (** Hash based on a cookie generated by the L7 loadbalancer. Only valid for HTTP(S) load balancing. *)
    | HEADER_FIELD  (** The hash is based on a user specified header field. *)
    | HTTP_COOKIE  (** The hash is based on a user provided cookie. *)
    | NONE
        (** No session affinity. Connections from the same client IP may go to any instance in the pool. *)
    | STRONG_COOKIE_AFFINITY
        (** Strong cookie-based affinity. Connections bearing the same cookie will be served by the same backend VM while that VM remains healthy, as long as the cookie has not expired. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The HTTP cookie used for stateful session affinity.

@canonical Gcloud_compute_v1.Backend_service_http_cookie *)
module Backend_service_http_cookie : sig
  type t = {
    name : string option;  (** Name of the cookie. *)
    path : string option;  (** Path to set for the cookie. *)
    ttl : Duration.t option;  (** Lifetime of the cookie. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?path:string -> ?ttl:Duration.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [policy] member of {!Gcloud_compute_v1.Subsetting.t}.

@canonical Gcloud_compute_v1.Subsetting_policy *)
module Subsetting_policy : sig
  type t =
    | CONSISTENT_HASH_SUBSETTING
        (** Subsetting based on consistent hashing.

For Traffic Director, the number of backends per backend group (the subset size) is based on the [subset_size] parameter.

For Internal HTTP(S) load balancing, the number of backends per backend group (the subset size) is dynamically adjusted in two cases:

{ul
{- As the number of proxy instances participating in Internal HTTP(S) load balancing increases, the subset size decreases.}
{- When the total number of backends in a network exceeds the capacity of a single proxy instance, subset sizes are reduced automatically for each service that has backend subsetting enabled.}} *)
    | NONE
        (** No Subsetting.

Clients may open connections and send traffic to all backends of this backend service. This can lead to performance issues if there is substantial imbalance in the count of clients and backends. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Subsetting configuration for this BackendService. Currently this is applicable only for Internal TCP/UDP load balancing, Internal HTTP(S) load balancing and Traffic Director.

@canonical Gcloud_compute_v1.Subsetting *)
module Subsetting : sig
  type t = { policy : Subsetting_policy.t option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?policy:Subsetting_policy.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A Subject Alternative Name that the load balancer matches against the SAN field in the TLS certificate provided by the backend, specified as either a DNS name or a URI, in accordance with RFC 5280 4.2.1.6

@canonical Gcloud_compute_v1.Backend_service_tls_settings_subject_alt_name *)
module Backend_service_tls_settings_subject_alt_name : sig
  type t = {
    dns_name : string option;  (** The SAN specified as a DNS Name. *)
    uniform_resource_identifier : string option;
        (** The SAN specified as a URI. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dns_name:string -> ?uniform_resource_identifier:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [tlsSettings] member of {!Gcloud_compute_v1.Backend_service.t}.

@canonical Gcloud_compute_v1.Backend_service_tls_settings *)
module Backend_service_tls_settings : sig
  type t = {
    authentication_config : string option;
        (** Reference to the BackendAuthenticationConfig resource from the networksecurity.googleapis.com namespace. Can be used in authenticating TLS connections to the backend, as specified by the authenticationMode field. Can only be specified if authenticationMode is not NONE. *)
    identity : string option;
        (** Assigns the Managed Identity for the BackendService Workload.

Use this property to configure the load balancer back-end to use certificates and roots of trust provisioned by the Managed Workload Identity system.

The [identity] property is the fully-specified SPIFFE ID to use in the SVID presented by the Load Balancer Workload.

The SPIFFE ID must be a resource starting with the [trustDomain] property value, followed by the path to the Managed Workload Identity.

Supported SPIFFE ID format:

{ul
{- //<trust_domain>/ns/<namespace>/sa/<subject>}}

The Trust Domain within the Managed Identity must refer to a valid Workload Identity Pool. The TrustConfig and CertificateIssuanceConfig will be inherited from the Workload Identity Pool.

Restrictions:

{ul
{- If you set the [identity] property, you cannot manually set the following fields:

{ul
{- tlsSettings.sni}
{- tlsSettings.subjectAltNames}
{- tlsSettings.authenticationConfig}}}}

When defining a [identity] for a RegionBackendServices, the corresponding Workload Identity Pool must have a ca_pool configured in the same region.

The system will set up a read-onlytlsSettings.authenticationConfig for the Managed Identity. *)
    sni : string option;
        (** Server Name Indication - see RFC3546 section 3.1. If set, the load balancer sends this string as the SNI hostname in the TLS connection to the backend, and requires that this string match a Subject Alternative Name (SAN) in the backend's server certificate. With a Regional Internet NEG backend, if the SNI is specified here, the load balancer uses it regardless of whether the Regional Internet NEG is specified with FQDN or IP address and port. When both sni and subjectAltNames\[\] are specified, the load balancer matches the backend certificate's SAN only to subjectAltNames\[\]. *)
    subject_alt_names :
      Backend_service_tls_settings_subject_alt_name.t list option;
        (** A list of Subject Alternative Names (SANs) that the Load Balancer verifies during a TLS handshake with the backend. When the server presents its X.509 certificate to the Load Balancer, the Load Balancer inspects the certificate's SAN field, and requires that at least one SAN match one of the subjectAltNames in the list. This field is limited to 5 entries. When both sni and subjectAltNames\[\] are specified, the load balancer matches the backend certificate's SAN only to subjectAltNames\[\]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?authentication_config:string ->
    ?identity:string ->
    ?sni:string ->
    ?subject_alt_names:Backend_service_tls_settings_subject_alt_name.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [usedBy] member of {!Gcloud_compute_v1.Backend_service.t}.

@canonical Gcloud_compute_v1.Backend_service_used_by *)
module Backend_service_used_by : sig
  type t = {
    reference : string option;
        (** Output only. \[Output Only\] Server-defined URL for resources referencing given BackendService like UrlMaps, TargetTcpProxies, TargetSslProxies and ForwardingRule. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?reference:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a Backend Service resource.

A backend service defines how Google Cloud load balancers distribute traffic. The backend service configuration contains a set of values, such as the protocol used to connect to backends, various distribution and session settings, health checks, and timeouts. These settings provide fine-grained control over how your load balancer behaves. Most of the settings have default values that allow for easy configuration if you need to get started quickly.

Backend services in Google Compute Engine can be either regionally or globally scoped.

{ul
{- {{:https://cloud.google.com/compute/docs/reference/rest/v1/backendServices} Global}}
{- {{:https://cloud.google.com/compute/docs/reference/rest/v1/regionBackendServices} Regional}}}

For more information, seeBackend Services.

@canonical Gcloud_compute_v1.Backend_service *)
module Backend_service : sig
  type t = {
    affinity_cookie_ttl_sec : int option;
        (** Lifetime of cookies in seconds. This setting is applicable to Application Load Balancers and Traffic Director and requires GENERATED_COOKIE or HTTP_COOKIE session affinity.

If set to 0, the cookie is non-persistent and lasts only until the end of the browser session (or equivalent). The maximum allowed value is two weeks (1,209,600).

Not supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true. *)
    backends : Backend.t list option;
        (** The list of backends that serve this BackendService. *)
    cdn_policy : Backend_service_cdn_policy.t option;
        (** Cloud CDN configuration for this BackendService. Only available for specified load balancer types. *)
    circuit_breakers : Circuit_breakers.t option;
        (** Settings controlling the volume of requests, connections and retries to this backend service. *)
    compression_mode : Backend_service_compression_mode.t option;
        (** Compress text responses using Brotli or gzip compression, based on the client's Accept-Encoding header. *)
    connection_draining : Connection_draining.t option;
        (** connectionDraining cannot be specified with haPolicy. *)
    connection_tracking_policy :
      Backend_service_connection_tracking_policy.t option;
        (** Connection Tracking configuration for this BackendService. Connection tracking policy settings are only available for external passthrough Network Load Balancers and internal passthrough Network Load Balancers.

connectionTrackingPolicy cannot be specified with haPolicy. *)
    consistent_hash : Consistent_hash_load_balancer_settings.t option;
        (** Consistent Hash-based load balancing can be used to provide soft session affinity based on HTTP headers, cookies or other properties. This load balancing policy is applicable only for HTTP connections. The affinity to a particular destination host will be lost when one or more hosts are added/removed from the destination service. This field specifies parameters that control consistent hashing. This field is only applicable whenlocalityLbPolicy is set to MAGLEV orRING_HASH.

This field is applicable to either:

{ul
{- A regional backend service with the service protocol set to HTTP, HTTPS, HTTP2 or H2C, and load_balancing_scheme set to INTERNAL_MANAGED.}
{- A global backend service with the load_balancing_scheme set to INTERNAL_SELF_MANAGED.}} *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    custom_metrics : Backend_service_custom_metric.t list option;
        (** List of custom metrics that are used for theWEIGHTED_ROUND_ROBIN locality_lb_policy. *)
    custom_request_headers : string list option;
        (** Headers that the load balancer adds to proxied requests. See {{:https://cloud.google.com/load-balancing/docs/custom-headers} Creating custom headers}. *)
    custom_response_headers : string list option;
        (** Headers that the load balancer adds to proxied responses. See {{:https://cloud.google.com/load-balancing/docs/custom-headers} Creating custom headers}. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    dynamic_forwarding : Backend_service_dynamic_forwarding.t option;
        (** Dynamic forwarding configuration. This field is used to configure the backend service with dynamic forwarding feature which together with Service Extension allows customized and complex routing logic. *)
    edge_security_policy : string option;
        (** \[Output Only\] The resource URL for the edge security policy associated with this backend service. *)
    enable_cdn : bool option;
        (** If true, enables Cloud CDN for the backend service of a global external Application Load Balancer. *)
    external_managed_migration_state :
      Backend_service_external_managed_migration_state.t option;
        (** Specifies the canary migration state. Possible values are PREPARE, TEST_BY_PERCENTAGE, and TEST_ALL_TRAFFIC.

To begin the migration from EXTERNAL to EXTERNAL_MANAGED, the state must be changed to PREPARE. The state must be changed to TEST_ALL_TRAFFIC before the loadBalancingScheme can be changed to EXTERNAL_MANAGED. Optionally, the TEST_BY_PERCENTAGE state can be used to migrate traffic by percentage using externalManagedMigrationTestingPercentage.

Rolling back a migration requires the states to be set in reverse order. So changing the scheme from EXTERNAL_MANAGED to EXTERNAL requires the state to be set to TEST_ALL_TRAFFIC at the same time. Optionally, the TEST_BY_PERCENTAGE state can be used to migrate some traffic back to EXTERNAL or PREPARE can be used to migrate all traffic back to EXTERNAL. *)
    external_managed_migration_testing_percentage : float option;
        (** Determines the fraction of requests that should be processed by the Global external Application Load Balancer.

The value of this field must be in the range \[0, 100\].

Session affinity options will slightly affect this routing behavior, for more details, see:Session Affinity.

This value can only be set if the loadBalancingScheme in the BackendService is set to EXTERNAL (when using the classic Application Load Balancer) and the migration state is TEST_BY_PERCENTAGE. *)
    failover_policy : Backend_service_failover_policy.t option;
        (** Requires at least one backend instance group to be defined as a backup (failover) backend. For load balancers that have configurable failover: {{:https://cloud.google.com/load-balancing/docs/internal/failover-overview} Internal passthrough Network Load Balancers} and {{:https://cloud.google.com/load-balancing/docs/network/networklb-failover-overview} external passthrough Network Load Balancers}. failoverPolicy cannot be specified with haPolicy.failoverPolicy cannot be used by global external Passthrough Network Load Balancers. *)
    fingerprint : string option;
        (** Fingerprint of this resource. A hash of the contents stored in this object. This field is used in optimistic locking. This field will be ignored when inserting a BackendService. An up-to-date fingerprint must be provided in order to update the BackendService, otherwise the request will fail with error 412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve a BackendService. *)
    ha_policy : Backend_service_ha_policy.t option;
        (** Configures self-managed High Availability (HA) for External and Internal Protocol Forwarding.

The backends of this regional backend service must only specify zonal network endpoint groups (NEGs) of type GCE_VM_IP.

When haPolicy is set for an Internal Passthrough Network Load Balancer, the regional backend service must set the network field. All zonal NEGs must belong to the same network. However, individual NEGs can belong to different subnetworks of that network.

When haPolicy is specified, the set of attached network endpoints across all backends comprise an High Availability domain from which one endpoint is selected as the active endpoint (the leader) that receives all traffic.

haPolicy can be added only at backend service creation time. Once set up, it cannot be deleted.

Note that haPolicy is not for load balancing, and therefore cannot be specified with sessionAffinity, connectionTrackingPolicy, and failoverPolicy.

haPolicy requires customers to be responsible for tracking backend endpoint health and electing a leader among the healthy endpoints. Therefore, haPolicy cannot be specified with healthChecks. haPolicy can only be specified for External Passthrough Network Load Balancers and Internal Passthrough Network Load Balancers.haPolicy cannot be used by global external Passthrough Network Load Balancers. *)
    health_checks : string list option;
        (** The list of URLs to the healthChecks, httpHealthChecks (legacy), or httpsHealthChecks (legacy) resource for health checking this backend service. Not all backend services support legacy health checks. See Load balancer guide. Currently, at most one health check can be specified for each backend service. Backend services with instance group or zonal NEG backends must have a health check unless haPolicy is specified. Backend services with internet or serverless NEG backends must not have a health check.

healthChecks\[\] cannot be specified with haPolicy. *)
    iap : Backend_service_iap.t option;
        (** The configurations for Identity-Aware Proxy on this resource. Not available for internal passthrough Network Load Balancers and external passthrough Network Load Balancers. *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    ip_address_selection_policy :
      Backend_service_ip_address_selection_policy.t option;
        (** Specifies a preference for traffic sent from the proxy to the backend (or from the client to the backend for proxyless gRPC). The possible values are:

{ul
{- IPV4_ONLY: Only send IPv4 traffic to the backends of the backend service (Instance Group, Managed Instance Group, Network Endpoint Group), regardless of traffic from the client to the proxy. Only IPv4 health checks are used to check the health of the backends. This is the default setting.}
{- PREFER_IPV6: Prioritize the connection to the endpoint's IPv6 address over its IPv4 address (provided there is a healthy IPv6 address).}
{- IPV6_ONLY: Only send IPv6 traffic to the backends of the backend service (Instance Group, Managed Instance Group, Network Endpoint Group), regardless of traffic from the client to the proxy. Only IPv6 health checks are used to check the health of the backends.}}

This field is applicable to either:

{ul
{- Advanced global external Application Load Balancer (load balancing scheme EXTERNAL_MANAGED),}
{- Regional external Application Load Balancer,}
{- Internal proxy Network Load Balancer (load balancing scheme INTERNAL_MANAGED),}
{- Regional internal Application Load Balancer (load balancing scheme INTERNAL_MANAGED),}
{- Traffic Director with Envoy proxies and proxyless gRPC (load balancing scheme INTERNAL_SELF_MANAGED).}} *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#backendService for backend services. Default: [compute#backendService]. *)
    load_balancing_scheme : Backend_service_load_balancing_scheme.t option;
        (** Specifies the load balancer type. A backend service created for one type of load balancer cannot be used with another. For more information, refer to Backend services product and scheme table. *)
    locality_lb_policies :
      Backend_service_locality_load_balancing_policy_config.t list option;
        (** A list of locality load-balancing policies to be used in order of preference. When you use localityLbPolicies, you must set at least one value for either the localityLbPolicies\[\].policy or the localityLbPolicies\[\].customPolicy field. localityLbPolicies overrides any value set in the localityLbPolicy field.

For an example of how to use this field, seeDefine a list of preferred policies.

Caution: This field and its children are intended for use in a service mesh that includes gRPC clients only. Envoy proxies can't use backend services that have this configuration. *)
    locality_lb_policy : Backend_service_locality_lb_policy.t option;
        (** The load balancing algorithm used within the scope of the locality. The possible values are:

{ul
{- ROUND_ROBIN: This is a simple policy in which each healthy backend is selected in round robin order. This is the default.}
{- LEAST_REQUEST: An O(1) algorithm which selects two random healthy hosts and picks the host which has fewer active requests.}
{- RING_HASH: The ring/modulo hash load balancer implements consistent hashing to backends. The algorithm has the property that the addition/removal of a host from a set of N hosts only affects 1/N of the requests.}
{- RANDOM: The load balancer selects a random healthy host.}
{- ORIGINAL_DESTINATION: Backend host is selected based on the client connection metadata, i.e., connections are opened to the same address as the destination address of the incoming connection before the connection was redirected to the load balancer.}
{- MAGLEV: used as a drop in replacement for the ring hash load balancer. Maglev is not as stable as ring hash but has faster table lookup build times and host selection times. For more information about Maglev, see Maglev: A Fast and Reliable Software Network Load Balancer.}
{- WEIGHTED_ROUND_ROBIN: Per-endpoint Weighted Round Robin Load Balancing using weights computed from Backend reported Custom Metrics. If set, the Backend Service responses are expected to contain non-standard HTTP response header field Endpoint-Load-Metrics. The reported metrics to use for computing the weights are specified via thecustomMetrics field.}
{- WEIGHTED_MAGLEV: Per-endpoint weighted load balancing via health check reported weights. If set, the backend service must configure an HTTP-based Health Check, and health check replies are expected to contain the non-standard HTTP response header fieldX-Load-Balancing-Endpoint-Weight to specify the per-endpoint weights. If set, load balancing is weighted based on the per-endpoint weights reported in the last processed health check replies, as long as every instance either reported a valid weight or had UNAVAILABLE_WEIGHT. Otherwise, load balancing remains equal-weight.}}

This field is applicable to either:

{ul
{- A regional backend service with the service protocol set to HTTP, HTTPS, HTTP2 or H2C, and load_balancing_scheme set to INTERNAL_MANAGED.}
{- A global backend service with the load_balancing_scheme set to INTERNAL_SELF_MANAGED, INTERNAL_MANAGED, or EXTERNAL_MANAGED.}}

If sessionAffinity is not configured—that is, if session affinity remains at the default value of NONE—then the default value for localityLbPolicy is ROUND_ROBIN. If session affinity is set to a value other than NONE, then the default value for localityLbPolicy isMAGLEV.

Only ROUND_ROBIN and RING_HASH are supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true.

localityLbPolicy cannot be specified with haPolicy. *)
    log_config : Backend_service_log_config.t option;
        (** This field denotes the logging options for the load balancer traffic served by this backend service. If logging is enabled, logs will be exported to Stackdriver. *)
    max_stream_duration : Duration.t option;
        (** Specifies the default maximum duration (timeout) for streams to this service. Duration is computed from the beginning of the stream until the response has been completely processed, including all retries. A stream that does not complete in this duration is closed.

If not specified, there will be no timeout limit, i.e. the maximum duration is infinite.

This value can be overridden in the PathMatcher configuration of the UrlMap that references this backend service.

This field is only allowed when the loadBalancingScheme of the backend service is INTERNAL_SELF_MANAGED. *)
    metadatas : string Gcloud_runtime.String_map.t option;
        (** Deployment metadata associated with the resource to be set by a GKE hub controller and read by the backend RCTH *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    network : string option;
        (** The URL of the network to which this backend service belongs.

This field must be set for Internal Passthrough Network Load Balancers when the haPolicy is enabled, and for External Passthrough Network Load Balancers when the haPolicy fastIpMove is enabled.

This field can only be specified when the load balancing scheme is set toINTERNAL, or when the load balancing scheme is set toEXTERNAL and haPolicy fastIpMove is enabled. *)
    network_pass_through_lb_traffic_policy :
      Backend_service_network_pass_through_lb_traffic_policy.t option;
        (** Configures traffic steering properties of internal passthrough Network Load Balancers.

networkPassThroughLbTrafficPolicy cannot be specified with haPolicy. *)
    orchestration_info : Backend_service_orchestration_info.t option;
        (** Information about the resource or system that manages the backend service. *)
    outlier_detection : Outlier_detection.t option;
        (** Settings controlling the ejection of unhealthy backend endpoints from the load balancing pool of each individual proxy instance that processes the traffic for the given backend service. If not set, this feature is considered disabled.

Results of the outlier detection algorithm (ejection of endpoints from the load balancing pool and returning them back to the pool) are executed independently by each proxy instance of the load balancer. In most cases, more than one proxy instance handles the traffic received by a backend service. Thus, it is possible that an unhealthy endpoint is detected and ejected by only some of the proxies, and while this happens, other proxies may continue to send requests to the same unhealthy endpoint until they detect and eject the unhealthy endpoint.

Applicable backend endpoints can be:

{ul
{- VM instances in an Instance Group}
{- Endpoints in a Zonal NEG (GCE_VM_IP, GCE_VM_IP_PORT)}
{- Endpoints in a Hybrid Connectivity NEG (NON_GCP_PRIVATE_IP_PORT)}
{- Serverless NEGs, that resolve to Cloud Run, App Engine, or Cloud Functions Services}
{- Private Service Connect NEGs, that resolve to Google-managed regional API endpoints or managed services published using Private Service Connect}}

Applicable backend service types can be:

{ul
{- A global backend service with the loadBalancingScheme set to INTERNAL_SELF_MANAGED or EXTERNAL_MANAGED.}
{- A regional backend service with the service protocol set to HTTP, HTTPS, HTTP2 or H2C, and loadBalancingScheme set to INTERNAL_MANAGED or EXTERNAL_MANAGED. Not supported for Serverless NEGs.}}

Not supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true. *)
    params : Backend_service_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    port : int option;
        (** Deprecated in favor of portName. The TCP port to connect on the backend. The default value is 80. For internal passthrough Network Load Balancers and external passthrough Network Load Balancers, omit port.

{b Deprecated.} *)
    port_name : string option;
        (** A named port on a backend instance group representing the port for communication to the backend VMs in that group. The named port must be {{:https://cloud.google.com/load-balancing/docs/backend-service#named_ports} defined on each backend instance group}. This parameter has no meaning if the backends are NEGs. For internal passthrough Network Load Balancers and external passthrough Network Load Balancers, omit port_name. *)
    protocol : Backend_service_protocol.t option;
        (** The protocol this BackendService uses to communicate with backends.

Possible values are HTTP, HTTPS, HTTP2, H2C, TCP, SSL, UDP, GRPC, or UNSPECIFIED, depending on the chosen load balancer or Traffic Director configuration. Refer to Load balancing features for more information.

Must be set to GRPC when the backend service is referenced by a URL map that is bound to target gRPC proxy. *)
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the regional backend service resides. This field is not applicable to global backend services. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    security_policy : string option;
        (** \[Output Only\] The resource URL for the security policy associated with this backend service. *)
    security_settings : Security_settings.t option;
        (** This field specifies the security settings that apply to this backend service. This field is applicable to a global backend service with the load_balancing_scheme set to INTERNAL_SELF_MANAGED. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    service_bindings : string list option;
        (** URLs of networkservices.ServiceBinding resources.

Can only be set if load balancing scheme is INTERNAL_SELF_MANAGED. If set, lists of backends and health checks must be both empty. *)
    service_lb_policy : string option;
        (** URL to networkservices.ServiceLbPolicy resource.

Can only be set if load balancing scheme is EXTERNAL_MANAGED, INTERNAL_MANAGED or INTERNAL_SELF_MANAGED for a global backend service, and EXTERNAL_MANAGED or INTERNAL_MANAGED for a regional backend service. For a global backend service, the service lb policy must be global. For a regional backend service, the service lb policy must be regional and in the same region. *)
    session_affinity : Backend_service_session_affinity.t option;
        (** Type of session affinity to use. The default is NONE.

Only NONE and HEADER_FIELD are supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true.

For more details, see: {{:https://cloud.google.com/load-balancing/docs/backend-service#session_affinity} Session Affinity}.

sessionAffinity cannot be specified with haPolicy. *)
    strong_session_affinity_cookie : Backend_service_http_cookie.t option;
        (** Describes the HTTP cookie used for stateful session affinity. This field is applicable and required if the sessionAffinity is set toSTRONG_COOKIE_AFFINITY. *)
    subsetting : Subsetting.t option;
        (** subsetting cannot be specified with haPolicy. *)
    timeout_sec : int option;
        (** The backend service timeout has a different meaning depending on the type of load balancer. For more information see, Backend service settings. The default is 30 seconds. The full range of timeout values allowed goes from 1 through 2,147,483,647 seconds.

This value can be overridden in the PathMatcher configuration of the UrlMap that references this backend service.

Not supported when the backend service is referenced by a URL map that is bound to target gRPC proxy that has validateForProxyless field set to true. Instead, use maxStreamDuration. *)
    tls_settings : Backend_service_tls_settings.t option;
        (** Configuration for Backend Authenticated TLS and mTLS. May only be specified when the backend protocol is SSL, HTTPS or HTTP2. *)
    used_by : Backend_service_used_by.t list option;
        (** Output only. \[Output Only\] List of resources referencing given backend service. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?affinity_cookie_ttl_sec:int ->
    ?backends:Backend.t list ->
    ?cdn_policy:Backend_service_cdn_policy.t ->
    ?circuit_breakers:Circuit_breakers.t ->
    ?compression_mode:Backend_service_compression_mode.t ->
    ?connection_draining:Connection_draining.t ->
    ?connection_tracking_policy:Backend_service_connection_tracking_policy.t ->
    ?consistent_hash:Consistent_hash_load_balancer_settings.t ->
    ?creation_timestamp:string ->
    ?custom_metrics:Backend_service_custom_metric.t list ->
    ?custom_request_headers:string list ->
    ?custom_response_headers:string list ->
    ?description:string ->
    ?dynamic_forwarding:Backend_service_dynamic_forwarding.t ->
    ?edge_security_policy:string ->
    ?enable_cdn:bool ->
    ?external_managed_migration_state:
      Backend_service_external_managed_migration_state.t ->
    ?external_managed_migration_testing_percentage:float ->
    ?failover_policy:Backend_service_failover_policy.t ->
    ?fingerprint:string ->
    ?ha_policy:Backend_service_ha_policy.t ->
    ?health_checks:string list ->
    ?iap:Backend_service_iap.t ->
    ?id:int64 ->
    ?ip_address_selection_policy:Backend_service_ip_address_selection_policy.t ->
    ?kind:string ->
    ?load_balancing_scheme:Backend_service_load_balancing_scheme.t ->
    ?locality_lb_policies:
      Backend_service_locality_load_balancing_policy_config.t list ->
    ?locality_lb_policy:Backend_service_locality_lb_policy.t ->
    ?log_config:Backend_service_log_config.t ->
    ?max_stream_duration:Duration.t ->
    ?metadatas:string Gcloud_runtime.String_map.t ->
    ?name:string ->
    ?network:string ->
    ?network_pass_through_lb_traffic_policy:
      Backend_service_network_pass_through_lb_traffic_policy.t ->
    ?orchestration_info:Backend_service_orchestration_info.t ->
    ?outlier_detection:Outlier_detection.t ->
    ?params:Backend_service_params.t ->
    ?port:int ->
    ?port_name:string ->
    ?protocol:Backend_service_protocol.t ->
    ?region:string ->
    ?security_policy:string ->
    ?security_settings:Security_settings.t ->
    ?self_link:string ->
    ?service_bindings:string list ->
    ?service_lb_policy:string ->
    ?session_affinity:Backend_service_session_affinity.t ->
    ?strong_session_affinity_cookie:Backend_service_http_cookie.t ->
    ?subsetting:Subsetting.t ->
    ?timeout_sec:int ->
    ?tls_settings:Backend_service_tls_settings.t ->
    ?used_by:Backend_service_used_by.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Backend_service_group_health *)
module Backend_service_group_health : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Metadata defined as annotations on the network endpoint group. *)
    health_status : Health_status.t list option;
        (** Health state of the backend instances or endpoints in requested instance or network endpoint group, determined based on configured health checks. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#backendServiceGroupHealth for the health of backend services. Default: [compute#backendServiceGroupHealth]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?health_status:Health_status.t list ->
    ?kind:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Backend_service_list_warning_code *)
module Backend_service_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Backend_service_list_warning.t}.

@canonical Gcloud_compute_v1.Backend_service_list_warning_data_item *)
module Backend_service_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Backend_service_list_warning *)
module Backend_service_list_warning : sig
  type t = {
    code : Backend_service_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Backend_service_list_warning_data_item.t list option;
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
    ?code:Backend_service_list_warning_code.t ->
    ?data:Backend_service_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of BackendService resources.

@canonical Gcloud_compute_v1.Backend_service_list *)
module Backend_service_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Backend_service.t list option;
        (** A list of BackendService resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#backendServiceList for lists of backend services. Default: [compute#backendServiceList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Backend_service_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Backend_service.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Backend_service_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Backend_service_list_usable_warning_code *)
module Backend_service_list_usable_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Backend_service_list_usable_warning.t}.

@canonical Gcloud_compute_v1.Backend_service_list_usable_warning_data_item *)
module Backend_service_list_usable_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Backend_service_list_usable_warning *)
module Backend_service_list_usable_warning : sig
  type t = {
    code : Backend_service_list_usable_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Backend_service_list_usable_warning_data_item.t list option;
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
    ?code:Backend_service_list_usable_warning_code.t ->
    ?data:Backend_service_list_usable_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of usable BackendService resources.

@canonical Gcloud_compute_v1.Backend_service_list_usable *)
module Backend_service_list_usable : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Backend_service.t list option;
        (** A list of BackendService resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#usableBackendServiceList for lists of usable backend services. Default: [compute#usableBackendServiceList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Backend_service_list_usable_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Backend_service.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Backend_service_list_usable_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Resource_group_reference *)
module Resource_group_reference : sig
  type t = {
    group : string option;
        (** A URI referencing one of the instance groups or network endpoint groups listed in the backend service. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?group:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

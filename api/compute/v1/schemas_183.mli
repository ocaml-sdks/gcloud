(** Schemas (part 183): see {!Gcloud_compute_v1}. *)

(**/**)

module Duration = Schemas_123.Duration
module Metadata_filter = Schemas_39.Metadata_filter

(**/**)

(** Message containing what to include in the cache key for a request for Cache Policy defined on Route Action.

@canonical Gcloud_compute_v1.Cache_policy_cache_key_policy *)
module Cache_policy_cache_key_policy : sig
  type t = {
    excluded_query_parameters : string list option;
        (** Names of query string parameters to exclude in cache keys. All other parameters will be included. Either specify [excludedQueryParameters] or [includedQueryParameters], not both. '&' and '=' will be percent encoded and not treated as delimiters.

Note: This field applies to routes that use backend services. Attempting to set it on a route that points exclusively to Backend Buckets will result in a configuration error. For routes that point to a Backend Bucket, use [includedQueryParameters] to define which parameters should be part of the cache key. *)
    include_host : bool option;
        (** If true, requests to different hosts will be cached separately.

Note: This setting is only applicable to routes that use a Backend Service. It does not affect requests served by a Backend Bucket, as the host is never included in a Backend Bucket's cache key. Attempting to set it on a route that points exclusively to Backend Buckets will result in a configuration error. *)
    include_protocol : bool option;
        (** If true, http and https requests will be cached separately.

Note: This setting is only applicable to routes that use a Backend Service. It does not affect requests served by a Backend Bucket, as the protocol is never included in a Backend Bucket's cache key. Attempting to set on a route that points exclusively to Backend Buckets will result in a configuration error. *)
    include_query_string : bool option;
        (** If true, include query string parameters in the cache key according to [includedQueryParameters] and [excludedQueryParameters]. If neither is set, the entire query string will be included. If false, the query string will be excluded from the cache key entirely.

Note: This field applies to routes that use backend services. Attempting to set it on a route that points exclusively to Backend Buckets will result in a configuration error. For routes that point to a Backend Bucket, use [includedQueryParameters] to define which parameters should be part of the cache key. *)
    included_cookie_names : string list option;
        (** Allows HTTP cookies (by name) to be used in the cache key. The name=value pair will be used in the cache key Cloud CDN generates.

Note: This setting is only applicable to routes that use a Backend Service. It does not affect requests served by a Backend Bucket. Attempting to set it on a route that points exclusively to Backend Buckets will result in a configuration error. Up to 5 cookie names can be specified. *)
    included_header_names : string list option;
        (** Allows HTTP request headers (by name) to be used in the cache key. *)
    included_query_parameters : string list option;
        (** Names of query string parameters to include in cache keys. All other parameters will be excluded. Either specify [includedQueryParameters] or [excludedQueryParameters], not both. '&' and '=' will be percent encoded and not treated as delimiters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?excluded_query_parameters:string list ->
    ?include_host:bool ->
    ?include_protocol:bool ->
    ?include_query_string:bool ->
    ?included_cookie_names:string list ->
    ?included_header_names:string list ->
    ?included_query_parameters:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the cache setting for all responses from this route. If not specified, Cloud CDN uses [CACHE_ALL_STATIC] mode.

@canonical Gcloud_compute_v1.Cache_policy_cache_mode *)
module Cache_policy_cache_mode : sig
  type t =
    | BYPASS_CACHE
        (** Bypasses the cache for this route. All requests are forwarded to the origin, and responses are not cached. *)
    | CACHE_ALL_STATIC
        (** Automatically cache static content, including common image formats, media (video and audio), and web assets (JavaScript and CSS). Requests and responses that are marked as uncacheable, as well as dynamic content (including HTML), will not be cached. *)
    | FORCE_CACHE_ALL
        [@ocaml.doc
          "Cache all content, ignoring any \"private\", \"no-store\" or \
           \"no-cache\" directives in Cache-Control response headers. Warning: \
           this may result in Cloud CDN caching private, per-user (user \
           identifiable) content."]
    | USE_ORIGIN_HEADERS
        (** Requires the origin to set valid caching headers to cache content. Responses without these headers will not be cached at the edge, and will require a full trip to the origin on every request, potentially impacting performance and increasing load on the origin server. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specify CDN TTLs for response error codes.

@canonical Gcloud_compute_v1.Cache_policy_negative_caching_policy *)
module Cache_policy_negative_caching_policy : sig
  type t = {
    code : int option;
        (** The HTTP status code to define a TTL against. Only HTTP status codes 300, 301, 302, 307, 308, 404, 405, 410, 421, 451 and 501 can be specified as values, and you cannot specify a status code more than once. *)
    ttl : Duration.t option;
        (** The TTL (in seconds) for which to cache responses with the corresponding status code. The maximum allowed value is 1800s (30 minutes). Infrequently accessed objects may be evicted from the cache before the defined TTL. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?code:int -> ?ttl:Duration.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Message containing CachePolicy configuration for URL Map's Route Action.

@canonical Gcloud_compute_v1.Cache_policy *)
module Cache_policy : sig
  type t = {
    cache_bypass_request_header_names : string list option;
        (** Bypass the cache when the specified request headers are matched by name, e.g. Pragma or Authorization headers. Values are case-insensitive. Up to 5 header names can be specified. The cache is bypassed for all [cacheMode] values. *)
    cache_key_policy : Cache_policy_cache_key_policy.t option;
        (** The cache key configuration. If not specified, the default behavior depends on the backend type: for Backend Services, the complete request URI is used; for Backend Buckets, the request URI is used without the protocol or host, and only query parameters known to Cloud Storage are included. *)
    cache_mode : Cache_policy_cache_mode.t option;
        (** Specifies the cache setting for all responses from this route. If not specified, Cloud CDN uses [CACHE_ALL_STATIC] mode. *)
    client_ttl : Duration.t option;
        [@ocaml.doc
          "Specifies a separate client (e.g. browser client) maximum TTL for \
           cached content. This is used to clamp the max-age (or Expires) \
           value sent to the client. With [FORCE_CACHE_ALL], the lesser of \
           [clientTtl] and [defaultTtl] is used for the response max-age \
           directive, along with a \"public\" directive. For cacheable content \
           in [CACHE_ALL_STATIC] mode, [clientTtl] clamps the max-age from the \
           origin (if specified), or else sets the response max-age directive \
           to the lesser of the [clientTtl] and [defaultTtl], and also ensures \
           a \"public\" cache-control directive is present. The maximum \
           allowed value is 31,622,400s (1 year). If not specified, Cloud CDN \
           uses 3600s (1 hour) for [CACHE_ALL_STATIC] mode. Cannot exceed \
           [maxTtl]. Cannot be specified when [cacheMode] is \
           [USE_ORIGIN_HEADERS]."]
    default_ttl : Duration.t option;
        [@ocaml.doc
          "Specifies the default TTL for cached content for responses that do \
           not have an existing valid TTL (max-age or s-maxage). Setting a TTL \
           of \"0\" means \"always revalidate\". The value of [defaultTtl] \
           cannot be set to a value greater than that of [maxTtl]. When the \
           [cacheMode] is set to [FORCE_CACHE_ALL], the [defaultTtl] will \
           overwrite the TTL set in all responses. The maximum allowed value \
           is 31,622,400s (1 year). Infrequently accessed objects may be \
           evicted from the cache before the defined TTL. If not specified, \
           Cloud CDN uses 3600s (1 hour) for [CACHE_ALL_STATIC] and \
           [FORCE_CACHE_ALL] modes. Cannot be specified when [cacheMode] is \
           [USE_ORIGIN_HEADERS]."]
    max_ttl : Duration.t option;
        [@ocaml.doc
          "Specifies the maximum allowed TTL for cached content. Cache \
           directives that attempt to set a max-age or s-maxage higher than \
           this, or an Expires header more than [maxTtl] seconds in the future \
           will be capped at the value of [maxTtl], as if it were the value of \
           an s-maxage Cache-Control directive. Headers sent to the client \
           will not be modified. Setting a TTL of \"0\" means \"always \
           revalidate\". The maximum allowed value is 31,622,400s (1 year). \
           Infrequently accessed objects may be evicted from the cache before \
           the defined TTL. If not specified, Cloud CDN uses 86400s (1 day) \
           for [CACHE_ALL_STATIC] mode. Can be specified only for \
           [CACHE_ALL_STATIC] cache mode."]
    negative_caching : bool option;
        (** Negative caching allows per-status code TTLs to be set, in order to apply fine-grained caching for common errors or redirects. This can reduce the load on your origin and improve end-user experience by reducing response latency. When the [cacheMode] is set to [CACHE_ALL_STATIC] or [USE_ORIGIN_HEADERS], negative caching applies to responses with the specified response code that lack any Cache-Control, Expires, or Pragma: no-cache directives. When the [cacheMode] is set to [FORCE_CACHE_ALL], negative caching applies to all responses with the specified response code, and overrides any caching headers. By default, Cloud CDN applies the following TTLs to these HTTP status codes:

{ul
{- 300 (Multiple Choice), 301, 308 (Permanent Redirects): 10m}
{- 404 (Not Found), 410 (Gone), 451 (Unavailable For Legal Reasons): 120s}
{- 405 (Method Not Found), 501 (Not Implemented): 60s}}

These defaults can be overridden in [negativeCachingPolicy]. If not specified, Cloud CDN applies negative caching by default. *)
    negative_caching_policy :
      Cache_policy_negative_caching_policy.t list option;
        (** Sets a cache TTL for the specified HTTP status code. [negativeCaching] must be enabled to configure [negativeCachingPolicy]. Omitting the policy and leaving [negativeCaching] enabled will use Cloud CDN's default cache TTLs. Note that when specifying an explicit [negativeCachingPolicy], you should take care to specify a cache TTL for all response codes that you wish to cache. Cloud CDN will not apply any default negative caching when a policy exists. *)
    request_coalescing : bool option;
        (** If true then Cloud CDN will combine multiple concurrent cache fill requests into a small number of requests to the origin. If not specified, Cloud CDN applies request coalescing by default. *)
    serve_while_stale : Duration.t option;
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
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cache_bypass_request_header_names:string list ->
    ?cache_key_policy:Cache_policy_cache_key_policy.t ->
    ?cache_mode:Cache_policy_cache_mode.t ->
    ?client_ttl:Duration.t ->
    ?default_ttl:Duration.t ->
    ?max_ttl:Duration.t ->
    ?negative_caching:bool ->
    ?negative_caching_policy:Cache_policy_negative_caching_policy.t list ->
    ?request_coalescing:bool ->
    ?serve_while_stale:Duration.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The specification for allowing client-side cross-origin requests. For more information about the W3C recommendation for cross-origin resource sharing (CORS), see Fetch API Living Standard.

@canonical Gcloud_compute_v1.Cors_policy *)
module Cors_policy : sig
  type t = {
    allow_credentials : bool option;
        (** In response to a preflight request, setting this to true indicates that the actual request can include user credentials. This field translates to the Access-Control-Allow-Credentials header.

Default is false. *)
    allow_headers : string list option;
        (** Specifies the content for the Access-Control-Allow-Headers header. *)
    allow_methods : string list option;
        (** Specifies the content for the Access-Control-Allow-Methods header. *)
    allow_origin_regexes : string list option;
        (** Specifies a regular expression that matches allowed origins. For more information, see regular expression syntax.

An origin is allowed if it matches either an item inallowOrigins or an item inallowOriginRegexes.

Regular expressions can only be used when the loadBalancingScheme is set to INTERNAL_SELF_MANAGED. *)
    allow_origins : string list option;
        (** Specifies the list of origins that is allowed to do CORS requests.

An origin is allowed if it matches either an item inallowOrigins or an item inallowOriginRegexes. *)
    disabled : bool option;
        (** If true, disables the CORS policy. The default value is false, which indicates that the CORS policy is in effect. *)
    expose_headers : string list option;
        (** Specifies the content for the Access-Control-Expose-Headers header. *)
    max_age : int option;
        (** Specifies how long results of a preflight request can be cached in seconds. This field translates to the Access-Control-Max-Age header. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allow_credentials:bool ->
    ?allow_headers:string list ->
    ?allow_methods:string list ->
    ?allow_origin_regexes:string list ->
    ?allow_origins:string list ->
    ?disabled:bool ->
    ?expose_headers:string list ->
    ?max_age:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the mapping between the response code that will be returned along with the custom error content and the response code returned by the backend service.

@canonical Gcloud_compute_v1.Custom_error_response_policy_custom_error_response_rule *)
module Custom_error_response_policy_custom_error_response_rule : sig
  type t = {
    match_response_codes : string list option;
        (** Valid values include:

{[
 - A number between 400 and 599: For example
 401 or 503, in which case the load balancer
 applies the policy if the error code exactly matches this value.
 - 5xx: Load Balancer will apply the policy if the
 backend service responds with any response code in the range of
 500 to 599. 
]}

{ul
{- 4xx: Load Balancer will apply the policy if the backend service responds with any response code in the range of 400 to 499.}}

Values must be unique within matchResponseCodes and across allerrorResponseRules ofCustomErrorResponsePolicy. *)
    override_response_code : int option;
        (** The HTTP status code returned with the response containing the custom error content. If overrideResponseCode is not supplied, the same response code returned by the original backend bucket or backend service is returned to the client. *)
    path : string option;
        (** The full path to a file within backendBucket . For example:/errors/defaultError.html

path must start with a leading slash. path cannot have trailing slashes.

If the file is not available in backendBucket  or the load balancer cannot reach the BackendBucket, a simpleNot Found Error is returned to the client.

The value must be from 1 to 1024 characters *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?match_response_codes:string list ->
    ?override_response_code:int ->
    ?path:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the custom error response policy that must be applied when the backend service or backend bucket responds with an error.

@canonical Gcloud_compute_v1.Custom_error_response_policy *)
module Custom_error_response_policy : sig
  type t = {
    error_response_rules :
      Custom_error_response_policy_custom_error_response_rule.t list option;
        (** Specifies rules for returning error responses.

In a given policy, if you specify rules for both a range of error codes as well as rules for specific error codes then rules with specific error codes have a higher priority. For example, assume that you configure a rule for 401 (Un-authorized) code, and another for all 4 series error codes (4XX). If the backend service returns a401, then the rule for 401 will be applied. However if the backend service returns a 403, the rule for4xx takes effect. *)
    error_service : string option;
        (** The full or partial URL to the BackendBucket resource that contains the custom error content. Examples are:

{[
 - https://www.googleapis.com/compute/v1/projects/project/global/backendBuckets/myBackendBucket
 - compute/v1/projects/project/global/backendBuckets/myBackendBucket
 - global/backendBuckets/myBackendBucket
]}

If errorService is not specified at lower levels likepathMatcher, pathRule and routeRule, an errorService specified at a higher level in theUrlMap will be used. IfUrlMap.defaultCustomErrorResponsePolicy contains one or moreerrorResponseRules\[\], it must specifyerrorService.

If load balancer cannot reach the backendBucket, a simple Not Found Error will be returned, with the original response code (oroverrideResponseCode if configured).

errorService is not supported for internal or regionalHTTP/HTTPS load balancers. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error_response_rules:
      Custom_error_response_policy_custom_error_response_rule.t list ->
    ?error_service:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Compress text responses using Brotli or gzip compression, based on the client's Accept-Encoding header.

@canonical Gcloud_compute_v1.Dynamic_compression_policy_compression_mode *)
module Dynamic_compression_policy_compression_mode : sig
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

(** Dynamic compression policy for this URL Map's route.

@canonical Gcloud_compute_v1.Dynamic_compression_policy *)
module Dynamic_compression_policy : sig
  type t = {
    compression_mode : Dynamic_compression_policy_compression_mode.t option;
        (** Compress text responses using Brotli or gzip compression, based on the client's Accept-Encoding header. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?compression_mode:Dynamic_compression_policy_compression_mode.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** UrlMaps A host-matching rule for a URL. If matched, will use the namedPathMatcher to select the BackendService.

@canonical Gcloud_compute_v1.Host_rule *)
module Host_rule : sig
  type t = {
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    hosts : string list option;
        [@ocaml.doc
          "The list of host patterns to match. They must be valid hostnames \
           with optional port numbers in the format host:port.* matches any \
           string of (\\[a-z0-9-.\\]*). In that case, * must be the first \
           character, and if followed by anything, the immediate following \
           character must be either - or ..\n\n\
           {ul\n\
           {- based matching is not supported when the URL map is bound to a \
           target gRPC proxy that has the validateForProxyless field set to \
           true.}}"]
    path_matcher : string option;
        (** The name of the PathMatcher to use to match the path portion of the URL if the hostRule matches the URL's host portion. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?hosts:string list ->
    ?path_matcher:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specification for how requests are aborted as part of fault injection.

@canonical Gcloud_compute_v1.Http_fault_abort *)
module Http_fault_abort : sig
  type t = {
    http_status : int option;
        (** The HTTP status code used to abort the request.

The value must be from 200 to 599 inclusive.

For gRPC protocol, the gRPC status code is mapped to HTTP status code according to this mapping table. HTTP status 200 is mapped to gRPC status UNKNOWN. Injecting an OK status is currently not supported by Traffic Director. *)
    percentage : float option;
        (** The percentage of traffic for connections, operations, or requests that is aborted as part of fault injection.

The value must be from 0.0 to 100.0 inclusive. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?http_status:int -> ?percentage:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the delay introduced by the load balancer before forwarding the request to the backend service as part of fault injection.

@canonical Gcloud_compute_v1.Http_fault_delay *)
module Http_fault_delay : sig
  type t = {
    fixed_delay : Duration.t option;
        (** Specifies the value of the fixed delay interval. *)
    percentage : float option;
        (** The percentage of traffic for connections, operations, or requests for which a delay is introduced as part of fault injection.

The value must be from 0.0 to 100.0 inclusive. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?fixed_delay:Duration.t -> ?percentage:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The specification for fault injection introduced into traffic to test the resiliency of clients to backend service failure. As part of fault injection, when clients send requests to a backend service, delays can be introduced by the load balancer on a percentage of requests before sending those request to the backend service. Similarly requests from clients can be aborted by the load balancer for a percentage of requests.

@canonical Gcloud_compute_v1.Http_fault_injection *)
module Http_fault_injection : sig
  type t = {
    abort : Http_fault_abort.t option;
        (** The specification for how client requests are aborted as part of fault injection. *)
    delay : Http_fault_delay.t option;
        (** The specification for how client requests are delayed as part of fault injection, before being sent to a backend service. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?abort:Http_fault_abort.t -> ?delay:Http_fault_delay.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specification determining how headers are added to requests or responses.

@canonical Gcloud_compute_v1.Http_header_option *)
module Http_header_option : sig
  type t = {
    header_name : string option;  (** The name of the header. *)
    header_value : string option;  (** The value of the header to add. *)
    replace : bool option;
        (** If false, headerValue is appended to any values that already exist for the header. If true, headerValue is set for the header, discarding any values that were set for that header.

The default value is true, unless a variable is present in headerValue, in which case the default value is false. . *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?header_name:string -> ?header_value:string -> ?replace:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The request and response header transformations that take effect before the request is passed along to the selected backendService.

@canonical Gcloud_compute_v1.Http_header_action *)
module Http_header_action : sig
  type t = {
    request_headers_to_add : Http_header_option.t list option;
        (** Headers to add to a matching request before forwarding the request to thebackendService. *)
    request_headers_to_remove : string list option;
        (** A list of header names for headers that need to be removed from the request before forwarding the request to the backendService. *)
    response_headers_to_add : Http_header_option.t list option;
        (** Headers to add the response before sending the response back to the client. *)
    response_headers_to_remove : string list option;
        (** A list of header names for headers that need to be removed from the response before sending the response back to the client. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?request_headers_to_add:Http_header_option.t list ->
    ?request_headers_to_remove:string list ->
    ?response_headers_to_add:Http_header_option.t list ->
    ?response_headers_to_remove:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** HttpRouteRuleMatch criteria for field values that must stay within the specified integer range.

@canonical Gcloud_compute_v1.Int64_range_match *)
module Int64_range_match : sig
  type t = {
    range_end : int64 option;
        (** The end of the range (exclusive) in signed long integer format. *)
    range_start : int64 option;
        (** The start of the range (inclusive) in signed long integer format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?range_end:int64 -> ?range_start:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** matchRule criteria for request header matches.

@canonical Gcloud_compute_v1.Http_header_match *)
module Http_header_match : sig
  type t = {
    exact_match : string option;
        (** The value should exactly match contents of exactMatch.

Only one of exactMatch, prefixMatch,suffixMatch, regexMatch,presentMatch or rangeMatch must be set. *)
    header_name : string option;
        [@ocaml.doc
          "The name of the HTTP header to match.\n\n\
           For matching against the HTTP request's authority, use a \
           headerMatch with the header name \":authority\".\n\n\
           For matching a request's method, use the headerName \":method\".\n\n\
           When the URL map is bound to a target gRPC proxy that has the \
           validateForProxyless field set to true, only non-binary \
           user-specified custom metadata and the [content-type] header are \
           supported. The following transport-level headers cannot be used in \
           header matching rules: [:authority], [:method], [:path], [:scheme], \
           [user-agent], [accept-encoding], [content-encoding], \
           [grpc-accept-encoding], [grpc-encoding], \
           [grpc-previous-rpc-attempts], [grpc-tags-bin], [grpc-timeout] and \
           [grpc-trace-bin]."]
    invert_match : bool option;
        (** If set to false, the headerMatch is considered a match if the preceding match criteria are met. If set to true, the headerMatch is considered a match if the preceding match criteria are NOT met.

The default setting is false. *)
    prefix_match : string option;
        (** The value of the header must start with the contents ofprefixMatch.

Only one of exactMatch, prefixMatch,suffixMatch, regexMatch,presentMatch or rangeMatch must be set. *)
    present_match : bool option;
        (** A header with the contents of headerName must exist. The match takes place whether or not the request's header has a value.

Only one of exactMatch, prefixMatch,suffixMatch, regexMatch,presentMatch or rangeMatch must be set. *)
    range_match : Int64_range_match.t option;
        (** The header value must be an integer and its value must be in the range specified in rangeMatch. If the header does not contain an integer, number or is empty, the match fails.

For example for a range \[-5, 0\]

{[
  - -3 will match.
  - 0 will not match.
  - 0.25 will not match.
  - -3someString will not match.
]}

Only one of exactMatch, prefixMatch,suffixMatch, regexMatch,presentMatch or rangeMatch must be set.

rangeMatch is not supported for load balancers that have loadBalancingScheme set to EXTERNAL. *)
    regex_match : string option;
        (** The value of the header must match the regular expression specified inregexMatch. For more information about regular expression syntax, see Syntax.

For matching against a port specified in the HTTP request, use a headerMatch with headerName set to PORT and a regular expression that satisfies the RFC2616 Host header's port specifier.

Only one of exactMatch, prefixMatch,suffixMatch, regexMatch,presentMatch or rangeMatch must be set.

Regular expressions can only be used when the loadBalancingScheme is set to INTERNAL_SELF_MANAGED, EXTERNAL_MANAGED (regional scope) or INTERNAL_MANAGED. *)
    suffix_match : string option;
        (** The value of the header must end with the contents ofsuffixMatch.

Only one of exactMatch, prefixMatch,suffixMatch, regexMatch,presentMatch or rangeMatch must be set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?exact_match:string ->
    ?header_name:string ->
    ?invert_match:bool ->
    ?prefix_match:string ->
    ?present_match:bool ->
    ?range_match:Int64_range_match.t ->
    ?regex_match:string ->
    ?suffix_match:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** HttpRouteRuleMatch criteria for a request's query parameter.

@canonical Gcloud_compute_v1.Http_query_parameter_match *)
module Http_query_parameter_match : sig
  type t = {
    exact_match : string option;
        (** The queryParameterMatch matches if the value of the parameter exactly matches the contents of exactMatch.

Only one of presentMatch, exactMatch, orregexMatch must be set. *)
    name : string option;
        (** The name of the query parameter to match. The query parameter must exist in the request, in the absence of which the request match fails. *)
    present_match : bool option;
        (** Specifies that the queryParameterMatch matches if the request contains the query parameter, irrespective of whether the parameter has a value or not.

Only one of presentMatch, exactMatch, orregexMatch must be set. *)
    regex_match : string option;
        (** The queryParameterMatch matches if the value of the parameter matches the regular expression specified byregexMatch. For more information about regular expression syntax, see Syntax.

Only one of presentMatch, exactMatch, orregexMatch must be set.

Regular expressions can only be used when the loadBalancingScheme is set to INTERNAL_SELF_MANAGED, EXTERNAL_MANAGED (regional scope) or INTERNAL_MANAGED. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?exact_match:string ->
    ?name:string ->
    ?present_match:bool ->
    ?regex_match:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The HTTP Status code to use for this RedirectAction.

Supported values are:

{ul
{- MOVED_PERMANENTLY_DEFAULT, which is the default value and corresponds to 301.}
{- FOUND, which corresponds to 302.}
{- SEE_OTHER which corresponds to 303.}
{- TEMPORARY_REDIRECT, which corresponds to 307. In this case, the request method is retained.}
{- PERMANENT_REDIRECT, which corresponds to 308. In this case, the request method is retained.}}

@canonical Gcloud_compute_v1.Http_redirect_action_redirect_response_code *)
module Http_redirect_action_redirect_response_code : sig
  type t =
    | FOUND  (** Http Status Code 302 - Found. *)
    | MOVED_PERMANENTLY_DEFAULT
        (** Http Status Code 301 - Moved Permanently. *)
    | PERMANENT_REDIRECT
        (** Http Status Code 308 - Permanent Redirect maintaining HTTP method. *)
    | SEE_OTHER  (** Http Status Code 303 - See Other. *)
    | TEMPORARY_REDIRECT
        (** Http Status Code 307 - Temporary Redirect maintaining HTTP method. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies settings for an HTTP redirect.

@canonical Gcloud_compute_v1.Http_redirect_action *)
module Http_redirect_action : sig
  type t = {
    host_redirect : string option;
        (** The host that is used in the redirect response instead of the one that was supplied in the request.

The value must be from 1 to 255 characters. *)
    https_redirect : bool option;
        (** If set to true, the URL scheme in the redirected request is set to HTTPS. If set to false, the URL scheme of the redirected request remains the same as that of the request.

This must only be set for URL maps used inTargetHttpProxys. Setting this true forTargetHttpsProxy is not permitted.

The default is set to false. *)
    path_redirect : string option;
        (** The path that is used in the redirect response instead of the one that was supplied in the request.

pathRedirect cannot be supplied together withprefixRedirect. Supply one alone or neither. If neither is supplied, the path of the original request is used for the redirect.

The value must be from 1 to 1024 characters. *)
    prefix_redirect : string option;
        (** The prefix that replaces the prefixMatch specified in the HttpRouteRuleMatch, retaining the remaining portion of the URL before redirecting the request.

prefixRedirect cannot be supplied together withpathRedirect. Supply one alone or neither. If neither is supplied, the path of the original request is used for the redirect.

The value must be from 1 to 1024 characters. *)
    redirect_response_code :
      Http_redirect_action_redirect_response_code.t option;
        (** The HTTP Status code to use for this RedirectAction.

Supported values are:

{ul
{- MOVED_PERMANENTLY_DEFAULT, which is the default value and corresponds to 301.}
{- FOUND, which corresponds to 302.}
{- SEE_OTHER which corresponds to 303.}
{- TEMPORARY_REDIRECT, which corresponds to 307. In this case, the request method is retained.}
{- PERMANENT_REDIRECT, which corresponds to 308. In this case, the request method is retained.}} *)
    strip_query : bool option;
        (** If set to true, any accompanying query portion of the original URL is removed before redirecting the request. If set to false, the query portion of the original URL is retained.

The default is set to false. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?host_redirect:string ->
    ?https_redirect:bool ->
    ?path_redirect:string ->
    ?prefix_redirect:string ->
    ?redirect_response_code:Http_redirect_action_redirect_response_code.t ->
    ?strip_query:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The retry policy associates with HttpRouteRule

@canonical Gcloud_compute_v1.Http_retry_policy *)
module Http_retry_policy : sig
  type t = {
    num_retries : int option;
        (** Specifies the allowed number retries. This number must be > 0. If not specified, defaults to 1. *)
    per_try_timeout : Duration.t option;
        (** Specifies a non-zero timeout per retry attempt.

If not specified, will use the timeout set in theHttpRouteAction field. If timeout in the HttpRouteAction field is not set, this field uses the largest timeout among all backend services associated with the route.

Not supported when the URL map is bound to a target gRPC proxy that has the validateForProxyless field set to true. *)
    retry_conditions : string list option;
        (** Specifies one or more conditions when this retry policy applies. Valid values are:

{ul
{- 5xx: retry is attempted if the instance or endpoint responds with any 5xx response code, or if the instance or endpoint does not respond at all. For example, disconnects, reset, read timeout, connection failure, and refused streams.}
{- gateway-error: Similar to 5xx, but only applies to response codes 502, 503 or504.}
{- connect-failure: a retry is attempted on failures connecting to the instance or endpoint. For example, connection timeouts.}
{- retriable-4xx: a retry is attempted if the instance or endpoint responds with a 4xx response code. The only error that you can retry is error code 409.}
{- refused-stream: a retry is attempted if the instance or endpoint resets the stream with a REFUSED_STREAM error code. This reset type indicates that it is safe to retry.}
{- cancelled: a retry is attempted if the gRPC status code in the response header is set to cancelled.}
{- deadline-exceeded: a retry is attempted if the gRPC status code in the response header is set todeadline-exceeded.}
{- internal: a retry is attempted if the gRPC status code in the response header is set tointernal.}
{- resource-exhausted: a retry is attempted if the gRPC status code in the response header is set toresource-exhausted.}
{- unavailable: a retry is attempted if the gRPC status code in the response header is set tounavailable.}}

Only the following codes are supported when the URL map is bound to target gRPC proxy that has validateForProxyless field set to true.

{ul
{- cancelled}
{- deadline-exceeded}
{- internal}
{- resource-exhausted}
{- unavailable}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?num_retries:int ->
    ?per_try_timeout:Duration.t ->
    ?retry_conditions:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies whether to interpret query parameters for image optimization.

@canonical Gcloud_compute_v1.Image_optimization_policy_query_parameter_interpretation *)
module Image_optimization_policy_query_parameter_interpretation : sig
  type t =
    | DISABLED  (** Query parameters for image optimization are ignored. *)
    | ENABLED  (** Query parameters for image optimization are interpreted. *)
    | QUERY_PARAMETER_INTERPRETATION_UNSPECIFIED
        (** Default value. This field value translates to the default behavior, which is to ignore query parameters for image optimization. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The configuration for Cloud CDN's image optimization feature. This feature dynamically processes and delivers images from the network edge. Image Optimization is only available for Global External Application Load Balancers. Either Cloud CDN must be enabled on the backend service or backend bucket serving the route, or cache policy must be configured on the same route.

@canonical Gcloud_compute_v1.Image_optimization_policy *)
module Image_optimization_policy : sig
  type t = {
    query_parameter_interpretation :
      Image_optimization_policy_query_parameter_interpretation.t option;
        (** Specifies whether to interpret query parameters for image optimization. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?query_parameter_interpretation:
      Image_optimization_policy_query_parameter_interpretation.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A policy that specifies how requests intended for the route's backends are shadowed to a separate mirrored backend service. The load balancer doesn't wait for responses from the shadow service. Before sending traffic to the shadow service, the host or authority header is suffixed with-shadow.

@canonical Gcloud_compute_v1.Request_mirror_policy *)
module Request_mirror_policy : sig
  type t = {
    backend_service : string option;
        (** The full or partial URL to the BackendService resource being mirrored to.

The backend service configured for a mirroring policy must reference backends that are of the same type as the original backend service matched in the URL map.

Serverless NEG backends are not currently supported as a mirrored backend service. *)
    mirror_percent : float option;
        (** The percentage of requests to be mirrored to [backend_service]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?backend_service:string -> ?mirror_percent:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The spec for modifying the path using a regular expression.

@canonical Gcloud_compute_v1.Regex_rewrite *)
module Regex_rewrite : sig
  type t = {
    path_pattern : string option;
        (** Required. The regular expression used to match against the URL path. It uses RE2 syntax with the following constraints:

{[
 - Any single character operators
 - Groups are allowed to have only submatch operator inside
 - Groups are allowed only without any char repetition, e.g.
 .*
 - Any char repetition, e.g. .*, is
 only allowed to be used in a single regex together with:
   
  
        - Empty string operators
        - Other repetitions
        - Ranges
        - Repetitions of ranges
      
 
 - Ranges are only allowed to have:
   
  
        - Character range
        - Digits range
        - Symbols listed in characters allowed for ranges
]} *)
    path_substitution : string option;
        (** Required. Required when path pattern is specified. Used to rewrite matching parts of the path. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?path_pattern:string -> ?path_substitution:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The spec for modifying the path before sending the request to the matched backend service.

@canonical Gcloud_compute_v1.Url_rewrite *)
module Url_rewrite : sig
  type t = {
    host_rewrite : string option;
        (** Before forwarding the request to the selected service, the request's host header is replaced with contents of hostRewrite.

The value must be from 1 to 255 characters. *)
    path_prefix_rewrite : string option;
        (** Before forwarding the request to the selected backend service, the matching portion of the request's path is replaced bypathPrefixRewrite.

The value must be from 1 to 1024 characters. *)
    path_template_rewrite : string option;
        (** If specified, the pattern rewrites the URL path (based on the :path header) using the HTTP template syntax.

A corresponding path_template_match must be specified. Any template variables must exist in the path_template_match field.

{[
  - -At least one variable must be specified in the path_template_match
  field 
]}

{ul
{- You can omit variables from the rewritten URL

{ul
{- The * and ** operators cannot be matched unless they have a corresponding variable name - e.g. \{format=*\} or \{var=**\}.}}}}

For example, a path_template_match of /static/\{format={b \} could be rewritten as /static/content/\{format\} to prefix/content to the URL. Variables can also be re-ordered in a rewrite, so that /\{country\}/\{format\}/\{suffix=}\} can be rewritten as /content/\{format\}/\{country\}/\{suffix\}.

At least one non-empty routeRules\[\].matchRules\[\].path_template_match is required.

Only one of path_prefix_rewrite orpath_template_rewrite may be specified. *)
    regex_rewrite : Regex_rewrite.t option;
        (** The regex rewrite to be applied to the URL. Only one ofpathPrefixRewrite, pathTemplateRewrite, orregexRewrite may be specified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?host_rewrite:string ->
    ?path_prefix_rewrite:string ->
    ?path_template_rewrite:string ->
    ?regex_rewrite:Regex_rewrite.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** In contrast to a single BackendService in HttpRouteAction to which all matching traffic is directed to,WeightedBackendService allows traffic to be split across multiple backend services. The volume of traffic for each backend service is proportional to the weight specified in each WeightedBackendService

@canonical Gcloud_compute_v1.Weighted_backend_service *)
module Weighted_backend_service : sig
  type t = {
    backend_service : string option;
        (** The full or partial URL to the default BackendService resource. Before forwarding the request to backendService, the load balancer applies any relevant headerActions specified as part of thisbackendServiceWeight. *)
    header_action : Http_header_action.t option;
        (** Specifies changes to request and response headers that need to take effect for the selected backendService.

headerAction specified here take effect beforeheaderAction in the enclosing HttpRouteRule,PathMatcher and UrlMap.

headerAction is not supported for load balancers that have their loadBalancingScheme set to EXTERNAL.

Not supported when the URL map is bound to a target gRPC proxy that has validateForProxyless field set to true. *)
    weight : int option;
        (** Specifies the fraction of traffic sent to a backend service, computed asweight / (sum of all weightedBackendService weights in routeAction).

The selection of a backend service is determined only for new traffic. Once a user's request has been directed to a backend service, subsequent requests are sent to the same backend service as determined by the backend service's session affinity policy. Don't configure session affinity if you're using weighted traffic splitting. If you do, the weighted traffic splitting configuration takes precedence.

The value must be from 0 to 1000. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?backend_service:string ->
    ?header_action:Http_header_action.t ->
    ?weight:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [routeAction] member of {!Gcloud_compute_v1.Http_route_rule.t}.

@canonical Gcloud_compute_v1.Http_route_action *)
module Http_route_action : sig
  type t = {
    cache_policy : Cache_policy.t option;
        (** Specifies the cache policy configuration for matched traffic. Available only for Global [EXTERNAL_MANAGED] load balancer schemes. At least one property must be specified. This policy cannot be specified if any target backend has Identity-Aware Proxy enabled. *)
    cors_policy : Cors_policy.t option;
        (** The specification for allowing client-side cross-origin requests. For more information about the W3C recommendation for cross-origin resource sharing (CORS), see Fetch API Living Standard.

Not supported when the URL map is bound to a target gRPC proxy. *)
    dynamic_compression_policy : Dynamic_compression_policy.t option;
        (** Dynamic compression policy for this URL Map's route. Available only for Global EXTERNAL_MANAGED load balancer schemes. *)
    fault_injection_policy : Http_fault_injection.t option;
        (** The specification for fault injection introduced into traffic to test the resiliency of clients to backend service failure. As part of fault injection, when clients send requests to a backend service, delays can be introduced by a load balancer on a percentage of requests before sending those requests to the backend service. Similarly requests from clients can be aborted by the load balancer for a percentage of requests.timeout and retry_policy is ignored by clients that are configured with a fault_injection_policy if:

{ol
{- The traffic is generated by fault injection AND}
{- The fault injection is not a delay fault injection. Fault injection is not supported with the classic Application Load Balancer . To see which load balancers support fault injection, see Load balancing: Routing and traffic management features.}} *)
    image_optimization_policy : Image_optimization_policy.t option;
        (** Image optimization policy for this URL Map's route. Available only for Global EXTERNAL_MANAGED load balancer schemes. Either Cloud CDN must be enabled on the backend service or backend bucket serving the route, or cache policy must be configured on the same route *)
    max_stream_duration : Duration.t option;
        (** Specifies the maximum duration (timeout) for streams on the selected route. Unlike the timeout field where the timeout duration starts from the time the request has been fully processed (known as{e end-of-stream}), the duration in this field is computed from the beginning of the stream until the response has been processed, including all retries. A stream that does not complete in this duration is closed.

If not specified, this field uses the maximummaxStreamDuration value among all backend services associated with the route.

This field is only allowed if the Url map is used with backend services with loadBalancingScheme set toINTERNAL_SELF_MANAGED. *)
    request_mirror_policy : Request_mirror_policy.t option;
        (** Specifies the policy on how requests intended for the route's backends are shadowed to a separate mirrored backend service. The load balancer does not wait for responses from the shadow service. Before sending traffic to the shadow service, the host / authority header is suffixed with-shadow.

Not supported when the URL map is bound to a target gRPC proxy that has the validateForProxyless field set to true. *)
    retry_policy : Http_retry_policy.t option;
        (** Specifies the retry policy associated with this route. *)
    timeout : Duration.t option;
        (** Specifies the timeout for the selected route. Timeout is computed from the time the request has been fully processed (known as {e end-of-stream}) up until the response has been processed. Timeout includes all retries.

If not specified, this field uses the largest timeout among all backend services associated with the route.

Not supported when the URL map is bound to a target gRPC proxy that has validateForProxyless field set to true. *)
    url_rewrite : Url_rewrite.t option;
        (** The spec to modify the URL of the request, before forwarding the request to the matched service.

urlRewrite is the only action supported in UrlMaps for classic Application Load Balancers.

Not supported when the URL map is bound to a target gRPC proxy that has the validateForProxyless field set to true. *)
    weighted_backend_services : Weighted_backend_service.t list option;
        (** A list of weighted backend services to send traffic to when a route match occurs. The weights determine the fraction of traffic that flows to their corresponding backend service. If all traffic needs to go to a single backend service, there must be oneweightedBackendService with weight set to a non-zero number.

After a backend service is identified and before forwarding the request to the backend service, advanced routing actions such as URL rewrites and header transformations are applied depending on additional settings specified in this HttpRouteAction. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cache_policy:Cache_policy.t ->
    ?cors_policy:Cors_policy.t ->
    ?dynamic_compression_policy:Dynamic_compression_policy.t ->
    ?fault_injection_policy:Http_fault_injection.t ->
    ?image_optimization_policy:Image_optimization_policy.t ->
    ?max_stream_duration:Duration.t ->
    ?request_mirror_policy:Request_mirror_policy.t ->
    ?retry_policy:Http_retry_policy.t ->
    ?timeout:Duration.t ->
    ?url_rewrite:Url_rewrite.t ->
    ?weighted_backend_services:Weighted_backend_service.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** HttpRouteRuleMatch specifies a set of criteria for matching requests to an HttpRouteRule. All specified criteria must be satisfied for a match to occur.

@canonical Gcloud_compute_v1.Http_route_rule_match *)
module Http_route_rule_match : sig
  type t = {
    full_path_match : string option;
        (** For satisfying the matchRule condition, the path of the request must exactly match the value specified infullPathMatch after removing any query parameters and anchor that may be part of the original URL.

fullPathMatch must be from 1 to 1024 characters.

Only one of prefixMatch, fullPathMatch,regexMatch or path_template_match must be specified. *)
    header_matches : Http_header_match.t list option;
        (** Specifies a list of header match criteria, all of which must match corresponding headers in the request. *)
    ignore_case : bool option;
        (** Specifies that prefixMatch and fullPathMatch matches are case sensitive.

The default value is false.

ignoreCase must not be used with regexMatch.

Not supported when the URL map is bound to a target gRPC proxy. *)
    metadata_filters : Metadata_filter.t list option;
        (** Opaque filter criteria used by the load balancer to restrict routing configuration to a limited set of xDS compliant clients. In their xDS requests to the load balancer, xDS clients present node metadata. When there is a match, the relevant routing configuration is made available to those proxies.

For each metadataFilter in this list, if itsfilterMatchCriteria is set to MATCH_ANY, at least one of thefilterLabels must match the corresponding label provided in the metadata. If its filterMatchCriteria is set to MATCH_ALL, then all of its filterLabels must match with corresponding labels provided in the metadata. If multiple metadata filters are specified, all of them need to be satisfied in order to be considered a match.

metadataFilters specified here is applied after those specified in ForwardingRule that refers to theUrlMap this HttpRouteRuleMatch belongs to.

metadataFilters only applies to load balancers that haveloadBalancingScheme set toINTERNAL_SELF_MANAGED.

Not supported when the URL map is bound to a target gRPC proxy that has validateForProxyless field set to true. *)
    path_template_match : string option;
        [@ocaml.doc
          "If specified, this field defines a path template pattern that must \
           match the :path header after the query string is removed.\n\n\
           A path template pattern can include variables and wildcards. \
           Variables are enclosed in curly braces, for \
           example\\{variable_name\\}. Wildcards include * that matches a \
           single path segment, and ** that matches zero or more path \
           segments. The pattern must follow these rules:\n\n\
           {[\n\
          \  - The value must be between 1 and 1024 characters.\n\
          \  - The pattern must start with a leading slash (\"/\").\n\
          \  - No more than 5 operators (variables or wildcards) may appear in\n\
          \  the pattern.\n\
           ]}\n\n\
           Precisely one ofprefixMatch, fullPathMatch,regexMatch, or \
           pathTemplateMatch must be set."]
    prefix_match : string option;
        (** For satisfying the matchRule condition, the request's path must begin with the specified prefixMatch.prefixMatch must begin with a /.

The value must be from 1 to 1024 characters.

The * character inside a prefix match is treated as a literal character, not as a wildcard.

Only one of prefixMatch, fullPathMatch,regexMatch or path_template_match can be used within a matchRule. *)
    query_parameter_matches : Http_query_parameter_match.t list option;
        (** Specifies a list of query parameter match criteria, all of which must match corresponding query parameters in the request.

Not supported when the URL map is bound to a target gRPC proxy. *)
    regex_match : string option;
        (** For satisfying the matchRule condition, the path of the request must satisfy the regular expression specified inregexMatch after removing any query parameters and anchor supplied with the original URL. For more information about regular expression syntax, see Syntax.

Only one of prefixMatch, fullPathMatch,regexMatch or path_template_match must be specified.

Regular expressions can only be used when the loadBalancingScheme is set to INTERNAL_SELF_MANAGED, EXTERNAL_MANAGED (regional scope) or INTERNAL_MANAGED. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?full_path_match:string ->
    ?header_matches:Http_header_match.t list ->
    ?ignore_case:bool ->
    ?metadata_filters:Metadata_filter.t list ->
    ?path_template_match:string ->
    ?prefix_match:string ->
    ?query_parameter_matches:Http_query_parameter_match.t list ->
    ?regex_match:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The HttpRouteRule setting specifies how to match an HTTP request and the corresponding routing action that load balancing proxies perform.

@canonical Gcloud_compute_v1.Http_route_rule *)
module Http_route_rule : sig
  type t = {
    custom_error_response_policy : Custom_error_response_policy.t option;
        (** customErrorResponsePolicy specifies how the Load Balancer returns error responses when BackendServiceorBackendBucket responds with an error.

If a policy for an error code is not configured for the RouteRule, a policy for the error code configured inpathMatcher.defaultCustomErrorResponsePolicy is applied. If one is not specified inpathMatcher.defaultCustomErrorResponsePolicy, the policy configured in UrlMap.defaultCustomErrorResponsePolicy takes effect.

For example, consider a UrlMap with the following configuration:

{[
 - UrlMap.defaultCustomErrorResponsePolicy are configured
 with policies for 5xx and 4xx errors
 - A RouteRule for /coming_soon/ is configured for the
 error code 404.
]}

If the request is for www.myotherdomain.com and a404 is encountered, the policy underUrlMap.defaultCustomErrorResponsePolicy takes effect. If a404 response is encountered for the requestwww.example.com/current_events/, the pathMatcher's policy takes effect. If however, the request forwww.example.com/coming_soon/ encounters a 404, the policy in RouteRule.customErrorResponsePolicy takes effect. If any of the requests in this example encounter a 500 error code, the policy atUrlMap.defaultCustomErrorResponsePolicy takes effect.

When used in conjunction withrouteRules.routeAction.retryPolicy, retries take precedence. Only once all retries are exhausted, thecustomErrorResponsePolicy is applied. While attempting a retry, if load balancer is successful in reaching the service, the customErrorResponsePolicy is ignored and the response from the service is returned to the client.

customErrorResponsePolicy is supported only for global external Application Load Balancers. *)
    description : string option;
        (** The short description conveying the intent of this routeRule.

The description can have a maximum length of 1024 characters. *)
    header_action : Http_header_action.t option;
        (** Specifies changes to request and response headers that need to take effect for the selected backendService.

The headerAction value specified here is applied before the matching pathMatchers\[\].headerAction and afterpathMatchers\[\].routeRules\[\].routeAction.weightedBackendService.backendServiceWeightAction\[\].headerAction

HeaderAction is not supported for load balancers that have their loadBalancingScheme set to EXTERNAL.

Not supported when the URL map is bound to a target gRPC proxy that has validateForProxyless field set to true. *)
    match_rules : Http_route_rule_match.t list option;
        (** The list of criteria for matching attributes of a request to thisrouteRule. This list has OR semantics: the request matches this routeRule when any of thematchRules are satisfied. However predicates within a given matchRule have AND semantics. All predicates within a matchRule must match for the request to match the rule. *)
    priority : int option;
        (** For routeRules within a given pathMatcher, priority determines the order in which a load balancer interpretsrouteRules. RouteRules are evaluated in order of priority, from the lowest to highest number. The priority of a rule decreases as its number increases (1, 2, 3, N+1). The first rule that matches the request is applied.

You cannot configure two or more routeRules with the same priority. Priority for each rule must be set to a number from 0 to 2147483647 inclusive.

Priority numbers can have gaps, which enable you to add or remove rules in the future without affecting the rest of the rules. For example, 1, 2, 3, 4, 5, 9, 12, 16 is a valid series of priority numbers to which you could add rules numbered from 6 to 8, 10 to 11, and 13 to 15 in the future without any impact on existing rules. *)
    route_action : Http_route_action.t option;
        (** In response to a matching matchRule, the load balancer performs advanced routing actions, such as URL rewrites and header transformations, before forwarding the request to the selected backend.

Only one of urlRedirect, service orrouteAction.weightedBackendService can be set.

URL maps for classic Application Load Balancers only support the urlRewrite action within a route rule'srouteAction. *)
    service : string option;
        (** The full or partial URL of the backend service resource to which traffic is directed if this rule is matched. If routeAction is also specified, advanced routing actions, such as URL rewrites, take effect before sending the request to the backend.

Only one of urlRedirect, service orrouteAction.weightedBackendService can be set. *)
    url_redirect : Http_redirect_action.t option;
        (** When this rule is matched, the request is redirected to a URL specified by urlRedirect.

Only one of urlRedirect, service orrouteAction.weightedBackendService can be set.

Not supported when the URL map is bound to a target gRPC proxy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?custom_error_response_policy:Custom_error_response_policy.t ->
    ?description:string ->
    ?header_action:Http_header_action.t ->
    ?match_rules:Http_route_rule_match.t list ->
    ?priority:int ->
    ?route_action:Http_route_action.t ->
    ?service:string ->
    ?url_redirect:Http_redirect_action.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A path-matching rule for a URL. If matched, will use the specifiedBackendService to handle the traffic arriving at this URL.

@canonical Gcloud_compute_v1.Path_rule *)
module Path_rule : sig
  type t = {
    custom_error_response_policy : Custom_error_response_policy.t option;
        (** customErrorResponsePolicy specifies how the Load Balancer returns error responses when BackendServiceorBackendBucket responds with an error.

If a policy for an error code is not configured for the PathRule, a policy for the error code configured inpathMatcher.defaultCustomErrorResponsePolicy is applied. If one is not specified inpathMatcher.defaultCustomErrorResponsePolicy, the policy configured in UrlMap.defaultCustomErrorResponsePolicy takes effect.

For example, consider a UrlMap with the following configuration:

{[
 - UrlMap.defaultCustomErrorResponsePolicy are configured
 with policies for 5xx and 4xx errors
 - A PathRule for /coming_soon/ is configured for the error
 code 404.
]}

If the request is for www.myotherdomain.com and a404 is encountered, the policy underUrlMap.defaultCustomErrorResponsePolicy takes effect. If a404 response is encountered for the requestwww.example.com/current_events/, the pathMatcher's policy takes effect. If however, the request forwww.example.com/coming_soon/ encounters a 404, the policy in PathRule.customErrorResponsePolicy takes effect. If any of the requests in this example encounter a 500 error code, the policy atUrlMap.defaultCustomErrorResponsePolicy takes effect.

customErrorResponsePolicy is supported only for global external Application Load Balancers. *)
    paths : string list option;
        (** The list of path patterns to match. Each must start with / and the only place a * is allowed is at the end following a /.  The string fed to the path matcher does not include any text after the first ? or #, and those chars are not allowed here. *)
    route_action : Http_route_action.t option;
        (** In response to a matching path, the load balancer performs advanced routing actions, such as URL rewrites and header transformations, before forwarding the request to the selected backend.

Only one of urlRedirect, service orrouteAction.weightedBackendService can be set.

URL maps for classic Application Load Balancers only support the urlRewrite action within a path rule'srouteAction. *)
    service : string option;
        (** The full or partial URL of the backend service resource to which traffic is directed if this rule is matched. If routeAction is also specified, advanced routing actions, such as URL rewrites, take effect before sending the request to the backend.

Only one of urlRedirect, service orrouteAction.weightedBackendService can be set. *)
    url_redirect : Http_redirect_action.t option;
        (** When a path pattern is matched, the request is redirected to a URL specified by urlRedirect.

Only one of urlRedirect, service orrouteAction.weightedBackendService can be set.

Not supported when the URL map is bound to a target gRPC proxy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?custom_error_response_policy:Custom_error_response_policy.t ->
    ?paths:string list ->
    ?route_action:Http_route_action.t ->
    ?service:string ->
    ?url_redirect:Http_redirect_action.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A matcher for the path portion of the URL. The BackendService from the longest-matched rule will serve the URL. If no rule was matched, the default service is used.

@canonical Gcloud_compute_v1.Path_matcher *)
module Path_matcher : sig
  type t = {
    default_custom_error_response_policy :
      Custom_error_response_policy.t option;
        (** defaultCustomErrorResponsePolicy specifies how the Load Balancer returns error responses when BackendServiceorBackendBucket responds with an error.

This policy takes effect at the PathMatcher level and applies only when no policy has been defined for the error code at lower levels likeRouteRule and PathRule within thisPathMatcher. If an error code does not have a policy defined in defaultCustomErrorResponsePolicy, then a policy defined for the error code in UrlMap.defaultCustomErrorResponsePolicy takes effect.

For example, consider a UrlMap with the following configuration:

{[
 - UrlMap.defaultCustomErrorResponsePolicy is configured
 with policies for 5xx and 4xx errors
 - A RouteRule for /coming_soon/ is configured for the
 error code 404.
]}

If the request is for www.myotherdomain.com and a404 is encountered, the policy underUrlMap.defaultCustomErrorResponsePolicy takes effect. If a404 response is encountered for the requestwww.example.com/current_events/, the pathMatcher's policy takes effect. If however, the request forwww.example.com/coming_soon/ encounters a 404, the policy in RouteRule.customErrorResponsePolicy takes effect. If any of the requests in this example encounter a 500 error code, the policy atUrlMap.defaultCustomErrorResponsePolicy takes effect.

When used in conjunction withpathMatcher.defaultRouteAction.retryPolicy, retries take precedence. Only once all retries are exhausted, thedefaultCustomErrorResponsePolicy is applied. While attempting a retry, if load balancer is successful in reaching the service, the defaultCustomErrorResponsePolicy is ignored and the response from the service is returned to the client.

defaultCustomErrorResponsePolicy is supported only for global external Application Load Balancers. *)
    default_route_action : Http_route_action.t option;
        (** defaultRouteAction takes effect when none of the pathRules or routeRules match. The load balancer performs advanced routing actions, such as URL rewrites and header transformations, before forwarding the request to the selected backend.

Only one of defaultUrlRedirect, defaultService or defaultRouteAction.weightedBackendService can be set.

URL maps for classic Application Load Balancers only support the urlRewrite action within a path matcher'sdefaultRouteAction. *)
    default_service : string option;
        (** The full or partial URL to the BackendService resource. This URL is used if none of the pathRules orrouteRules defined by this PathMatcher are matched. For example, the following are all valid URLs to a BackendService resource:

{[
 - https://www.googleapis.com/compute/v1/projects/project/global/backendServices/backendService
 - compute/v1/projects/project/global/backendServices/backendService
 - global/backendServices/backendService
]}

If defaultRouteAction is also specified, advanced routing actions, such as URL rewrites, take effect before sending the request to the backend.

Only one of defaultUrlRedirect, defaultService or defaultRouteAction.weightedBackendService can be set.

Authorization requires one or more of the following Google IAM permissions on the specified resource default_service:

{[
  - compute.backendBuckets.use
  - compute.backendServices.use
]} *)
    default_url_redirect : Http_redirect_action.t option;
        (** When none of the specified pathRules orrouteRules match, the request is redirected to a URL specified by defaultUrlRedirect.

Only one of defaultUrlRedirect, defaultService or defaultRouteAction.weightedBackendService can be set.

Not supported when the URL map is bound to a target gRPC proxy. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    header_action : Http_header_action.t option;
        (** Specifies changes to request and response headers that need to take effect for the selected backend service.

HeaderAction specified here are applied after the matchingHttpRouteRule HeaderAction and before theHeaderAction in the UrlMap

HeaderAction is not supported for load balancers that have their loadBalancingScheme set to EXTERNAL.

Not supported when the URL map is bound to a target gRPC proxy that has validateForProxyless field set to true. *)
    name : string option;
        (** The name to which this PathMatcher is referred by theHostRule. *)
    path_rules : Path_rule.t list option;
        [@ocaml.doc
          "The list of path rules. Use this list instead of routeRules when \
           routing based on simple path matching is all that's required. A \
           path rule can only include a wildcard character (*) after a forward \
           slash character (\"/\").\n\n\
           The order by which path rules are specified does not matter. \
           Matches are always done on the longest-path-first basis.\n\n\
           For example: a pathRule with a path /a/b/c/* will match before \
           /a/b/* irrespective of the order in which those paths appear in \
           this list.\n\n\
           Within a given pathMatcher, only one ofpathRules or routeRules must \
           be set."]
    route_rules : Http_route_rule.t list option;
        (** The list of HTTP route rules. Use this list instead ofpathRules when advanced route matching and routing actions are desired. routeRules are evaluated in order of priority, from the lowest to highest number.

Within a given pathMatcher, you can set only one ofpathRules or routeRules. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?default_custom_error_response_policy:Custom_error_response_policy.t ->
    ?default_route_action:Http_route_action.t ->
    ?default_service:string ->
    ?default_url_redirect:Http_redirect_action.t ->
    ?description:string ->
    ?header_action:Http_header_action.t ->
    ?name:string ->
    ?path_rules:Path_rule.t list ->
    ?route_rules:Http_route_rule.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Message representing the quota usage for a UrlMap.

@canonical Gcloud_compute_v1.Url_map_quota_usage *)
module Url_map_quota_usage : sig
  type t = {
    forwarding_rules : int option;
        (** Output only. The number of forwarding rules that uses this UrlMap. *)
    units : int64 option;
        (** Output only. The number of quota units calculated for this UrlMap. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?forwarding_rules:int -> ?units:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The status of the URL map.

@canonical Gcloud_compute_v1.Url_map_status *)
module Url_map_status : sig
  type t = {
    quota_usage : Url_map_quota_usage.t option;
        (** Output only. Summary of quota usage for given UrlMap. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?quota_usage:Url_map_quota_usage.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** HTTP headers used in UrlMapTests.

@canonical Gcloud_compute_v1.Url_map_test_header *)
module Url_map_test_header : sig
  type t = {
    name : string option;  (** Header name. *)
    value : string option;  (** Header value. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Message for the expected URL mappings.

@canonical Gcloud_compute_v1.Url_map_test *)
module Url_map_test : sig
  type t = {
    description : string option;  (** Description of this test case. *)
    expected_output_url : string option;
        (** The expected output URL evaluated by the load balancer containing the scheme, host, path and query parameters.

For rules that forward requests to backends, the test passes only whenexpectedOutputUrl matches the request forwarded by the load balancer to backends. For rules with urlRewrite, the test verifies that the forwarded request matcheshostRewrite and pathPrefixRewrite in theurlRewrite action. When service is specified,expectedOutputUrl`s scheme is ignored.

For rules with urlRedirect, the test passes only ifexpectedOutputUrl matches the URL in the load balancer's redirect response. If urlRedirect specifieshttps_redirect, the test passes only if the scheme inexpectedOutputUrl is also set to HTTPS. If urlRedirect specifies strip_query, the test passes only if expectedOutputUrl does not contain any query parameters.

expectedOutputUrl is optional whenservice is specified. *)
    expected_redirect_response_code : int option;
        (** For rules with urlRedirect, the test passes only ifexpectedRedirectResponseCode matches the HTTP status code in load balancer's redirect response.

expectedRedirectResponseCode cannot be set whenservice is set. *)
    headers : Url_map_test_header.t list option;
        (** HTTP headers for this request. If headers contains a host header, then host must also match the header value. *)
    host : string option;
        (** Host portion of the URL. If headers contains a host header, then host must also match the header value. *)
    path : string option;  (** Path portion of the URL. *)
    service : string option;
        (** Expected BackendService or BackendBucket resource the given URL should be mapped to.

The service field cannot be set if expectedRedirectResponseCode is set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?expected_output_url:string ->
    ?expected_redirect_response_code:int ->
    ?headers:Url_map_test_header.t list ->
    ?host:string ->
    ?path:string ->
    ?service:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a URL Map resource.

Compute Engine has two URL Map resources:

{ul
{- {{:/compute/docs/reference/rest/v1/urlMaps} Global}}
{- {{:/compute/docs/reference/rest/v1/regionUrlMaps} Regional}}}

A URL map resource is a component of certain types of cloud load balancers and Traffic Director:

{ul
{- urlMaps are used by global external Application Load Balancers, classic Application Load Balancers, and cross-region internal Application Load Balancers.}
{- regionUrlMaps are used by internal Application Load Balancers, regional external Application Load Balancers and regional internal Application Load Balancers.}}

For a list of supported URL map features by the load balancer type, see the Load balancing features: Routing and traffic management table.

For a list of supported URL map features for Traffic Director, see the Traffic Director features: Routing and traffic management table.

This resource defines mappings from hostnames and URL paths to either a backend service or a backend bucket.

To use the global urlMaps resource, the backend service must have a loadBalancingScheme of either EXTERNAL,EXTERNAL_MANAGED, or INTERNAL_SELF_MANAGED. To use the regionUrlMaps resource, the backend service must have aloadBalancingScheme of INTERNAL_MANAGED. For more information, read URL Map Concepts.

@canonical Gcloud_compute_v1.Url_map *)
module Url_map : sig
  type t = {
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    default_custom_error_response_policy :
      Custom_error_response_policy.t option;
        (** defaultCustomErrorResponsePolicy specifies how the Load Balancer returns error responses when BackendServiceorBackendBucket responds with an error.

This policy takes effect at the load balancer level and applies only when no policy has been defined for the error code at lower levels like PathMatcher, RouteRule and PathRule within this UrlMap.

For example, consider a UrlMap with the following configuration:

{[
 - defaultCustomErrorResponsePolicy containing policies for
 responding to 5xx and 4xx errors
 - A PathMatcher configured for *.example.com has
 defaultCustomErrorResponsePolicy for 4xx.
]}

If a request for http://www.example.com/ encounters a404, the policy inpathMatcher.defaultCustomErrorResponsePolicy will be enforced. When the request for http://www.example.com/ encounters a502, the policy inUrlMap.defaultCustomErrorResponsePolicy will be enforced. When a request that does not match any host in *.example.com such as http://www.myotherexample.com/, encounters a404, UrlMap.defaultCustomErrorResponsePolicy takes effect.

When used in conjunction withdefaultRouteAction.retryPolicy, retries take precedence. Only once all retries are exhausted, thedefaultCustomErrorResponsePolicy is applied. While attempting a retry, if load balancer is successful in reaching the service, the defaultCustomErrorResponsePolicy is ignored and the response from the service is returned to the client.

defaultCustomErrorResponsePolicy is supported only for global external Application Load Balancers. *)
    default_route_action : Http_route_action.t option;
        (** defaultRouteAction takes effect when none of the hostRules match. The load balancer performs advanced routing actions, such as URL rewrites and header transformations, before forwarding the request to the selected backend.

Only one of defaultUrlRedirect, defaultService or defaultRouteAction.weightedBackendService can be set.

URL maps for classic Application Load Balancers only support the urlRewrite action within defaultRouteAction.

defaultRouteAction has no effect when the URL map is bound to a target gRPC proxy that has the validateForProxyless field set to true. *)
    default_service : string option;
        (** The full or partial URL of the defaultService resource to which traffic is directed if none of the hostRules match. If defaultRouteAction is also specified, advanced routing actions, such as URL rewrites, take effect before sending the request to the backend.

Only one of defaultUrlRedirect, defaultService or defaultRouteAction.weightedBackendService can be set.

defaultService has no effect when the URL map is bound to a target gRPC proxy that has the validateForProxyless field set to true. *)
    default_url_redirect : Http_redirect_action.t option;
        (** When none of the specified hostRules match, the request is redirected to a URL specified by defaultUrlRedirect.

Only one of defaultUrlRedirect, defaultService or defaultRouteAction.weightedBackendService can be set.

Not supported when the URL map is bound to a target gRPC proxy. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    fingerprint : string option;
        (** Fingerprint of this resource. A hash of the contents stored in this object. This field is used in optimistic locking. This field is ignored when inserting a UrlMap. An up-to-date fingerprint must be provided in order to update the UrlMap, otherwise the request will fail with error 412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve a UrlMap. *)
    header_action : Http_header_action.t option;
        (** Specifies changes to request and response headers that need to take effect for the selected backendService.

The headerAction specified here take effect afterheaderAction specified under pathMatcher.

headerAction is not supported for load balancers that have their loadBalancingScheme set to EXTERNAL.

Not supported when the URL map is bound to a target gRPC proxy that has validateForProxyless field set to true. *)
    host_rules : Host_rule.t list option;
        (** The list of host rules to use against the URL. *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#urlMaps for url maps. Default: [compute#urlMap]. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    path_matchers : Path_matcher.t list option;
        (** The list of named PathMatchers to use against the URL. *)
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the regional URL map resides. This field is not applicable to global URL maps. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    status : Url_map_status.t option;
        (** Output only. \[Output Only\] The status of the URL map. *)
    tests : Url_map_test.t list option;
        (** The list of expected URL mapping tests. Request to update theUrlMap succeeds only if all test cases pass. You can specify a maximum of 100 tests per UrlMap.

Not supported when the URL map is bound to a target gRPC proxy that has validateForProxyless field set to true. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?default_custom_error_response_policy:Custom_error_response_policy.t ->
    ?default_route_action:Http_route_action.t ->
    ?default_service:string ->
    ?default_url_redirect:Http_redirect_action.t ->
    ?description:string ->
    ?fingerprint:string ->
    ?header_action:Http_header_action.t ->
    ?host_rules:Host_rule.t list ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?path_matchers:Path_matcher.t list ->
    ?region:string ->
    ?self_link:string ->
    ?status:Url_map_status.t ->
    ?tests:Url_map_test.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [testFailures] member of {!Gcloud_compute_v1.Url_map_validation_result.t}.

@canonical Gcloud_compute_v1.Test_failure *)
module Test_failure : sig
  type t = {
    actual_output_url : string option;
        (** The actual output URL evaluated by a load balancer containing the scheme, host, path and query parameters. *)
    actual_redirect_response_code : int option;
        (** Actual HTTP status code for rule with [urlRedirect] calculated by load balancer *)
    actual_service : string option;
        (** BackendService or BackendBucket returned by load balancer. *)
    expected_output_url : string option;
        (** The expected output URL evaluated by a load balancer containing the scheme, host, path and query parameters. *)
    expected_redirect_response_code : int option;
        (** Expected HTTP status code for rule with [urlRedirect] calculated by load balancer *)
    expected_service : string option;
        (** Expected BackendService or BackendBucket resource the given URL should be mapped to. *)
    headers : Url_map_test_header.t list option;
        (** HTTP headers of the request. *)
    host : string option;  (** Host portion of the URL. *)
    path : string option;
        (** Path portion including query parameters in the URL. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?actual_output_url:string ->
    ?actual_redirect_response_code:int ->
    ?actual_service:string ->
    ?expected_output_url:string ->
    ?expected_redirect_response_code:int ->
    ?expected_service:string ->
    ?headers:Url_map_test_header.t list ->
    ?host:string ->
    ?path:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Url_map_list_warning_code *)
module Url_map_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Url_map_list_warning.t}.

@canonical Gcloud_compute_v1.Url_map_list_warning_data_item *)
module Url_map_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Url_map_list_warning *)
module Url_map_list_warning : sig
  type t = {
    code : Url_map_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Url_map_list_warning_data_item.t list option;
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
    ?code:Url_map_list_warning_code.t ->
    ?data:Url_map_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of UrlMap resources.

@canonical Gcloud_compute_v1.Url_map_list *)
module Url_map_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Url_map.t list option;  (** A list of UrlMap resources. *)
    kind : string option;
        (** Output only. Type of resource. Default: [compute#urlMapList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Url_map_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Url_map.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Url_map_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Message representing the validation result for a UrlMap.

@canonical Gcloud_compute_v1.Url_map_validation_result *)
module Url_map_validation_result : sig
  type t = {
    load_errors : string list option;
    load_succeeded : bool option;
        (** Whether the given UrlMap can be successfully loaded. If false, 'loadErrors' indicates the reasons. *)
    quota_usage : Url_map_quota_usage.t option;
        (** Output only. Summary of quota usage for given UrlMap. *)
    test_failures : Test_failure.t list option;
    test_passed : bool option;
        (** If successfully loaded, this field indicates whether the test passed. If false, 'testFailures's indicate the reason of failure. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?load_errors:string list ->
    ?load_succeeded:bool ->
    ?quota_usage:Url_map_quota_usage.t ->
    ?test_failures:Test_failure.t list ->
    ?test_passed:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Url_maps_validate_response *)
module Url_maps_validate_response : sig
  type t = {
    result : Url_map_validation_result.t option;
        (** Message representing the validation result for a UrlMap. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?result:Url_map_validation_result.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

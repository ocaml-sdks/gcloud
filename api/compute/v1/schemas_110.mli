(** Schemas (part 110): see {!Gcloud_compute_v1}. *)

(** Bypass the cache when the specified request headers are present, e.g. Pragma or Authorization headers. Values are case insensitive. The presence of such a header overrides the cache_mode setting.

@canonical Gcloud_compute_v1.Backend_bucket_cdn_policy_bypass_cache_on_request_header *)
module Backend_bucket_cdn_policy_bypass_cache_on_request_header : sig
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

@canonical Gcloud_compute_v1.Backend_bucket_cdn_policy_cache_key_policy *)
module Backend_bucket_cdn_policy_cache_key_policy : sig
  type t = {
    include_http_headers : string list option;
        (** Allows HTTP request headers (by name) to be used in the cache key. *)
    query_string_whitelist : string list option;
        (** Names of query string parameters to include in cache keys. Default parameters are always included. '&' and '=' will be percent encoded and not treated as delimiters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?include_http_headers:string list ->
    ?query_string_whitelist:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

module Backend_bucket_cdn_policy_cache_mode : sig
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
   @canonical Gcloud_compute_v1.Backend_bucket_cdn_policy_cache_mode"]

(** Specify CDN TTLs for response error codes.

@canonical Gcloud_compute_v1.Backend_bucket_cdn_policy_negative_caching_policy *)
module Backend_bucket_cdn_policy_negative_caching_policy : sig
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

(** Message containing Cloud CDN configuration for a backend bucket.

@canonical Gcloud_compute_v1.Backend_bucket_cdn_policy *)
module Backend_bucket_cdn_policy : sig
  type t = {
    bypass_cache_on_request_headers :
      Backend_bucket_cdn_policy_bypass_cache_on_request_header.t list option;
        (** Bypass the cache when the specified request headers are matched - e.g. Pragma or Authorization headers. Up to 5 headers can be specified. The cache is bypassed for all cdnPolicy.cacheMode settings. *)
    cache_key_policy : Backend_bucket_cdn_policy_cache_key_policy.t option;
        (** The CacheKeyPolicy for this CdnPolicy. *)
    cache_mode : Backend_bucket_cdn_policy_cache_mode.t option;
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
      Backend_bucket_cdn_policy_negative_caching_policy.t list option;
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
      Backend_bucket_cdn_policy_bypass_cache_on_request_header.t list ->
    ?cache_key_policy:Backend_bucket_cdn_policy_cache_key_policy.t ->
    ?cache_mode:Backend_bucket_cdn_policy_cache_mode.t ->
    ?client_ttl:int ->
    ?default_ttl:int ->
    ?max_ttl:int ->
    ?negative_caching:bool ->
    ?negative_caching_policy:
      Backend_bucket_cdn_policy_negative_caching_policy.t list ->
    ?request_coalescing:bool ->
    ?serve_while_stale:int ->
    ?signed_url_cache_max_age_sec:int64 ->
    ?signed_url_key_names:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Compress text responses using Brotli or gzip compression, based on the client's Accept-Encoding header.

@canonical Gcloud_compute_v1.Backend_bucket_compression_mode *)
module Backend_bucket_compression_mode : sig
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

(** The value can only be INTERNAL_MANAGED for cross-region internal layer 7 load balancer.

If loadBalancingScheme is not specified, the backend bucket can be used by classic global external load balancers, or global application external load balancers, or both.

@canonical Gcloud_compute_v1.Backend_bucket_load_balancing_scheme *)
module Backend_bucket_load_balancing_scheme : sig
  type t =
    | EXTERNAL_MANAGED
        (** Signifies that this will be used for regional external Application Load Balancers. *)
    | INTERNAL_MANAGED
        (** Signifies that this will be used for internal Application Load Balancers. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Additional Backend Bucket parameters.

@canonical Gcloud_compute_v1.Backend_bucket_params *)
module Backend_bucket_params : sig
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

(** Type of the [usedBy] member of {!Gcloud_compute_v1.Backend_bucket.t}.

@canonical Gcloud_compute_v1.Backend_bucket_used_by *)
module Backend_bucket_used_by : sig
  type t = {
    reference : string option;
        (** Output only. \[Output Only\] Server-defined URL for UrlMaps referencing that BackendBucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?reference:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a Cloud Storage Bucket resource.

This Cloud Storage bucket resource is referenced by a URL map of a load balancer. For more information, readBackend Buckets.

@canonical Gcloud_compute_v1.Backend_bucket *)
module Backend_bucket : sig
  type t = {
    bucket_name : string option;  (** Cloud Storage bucket name. *)
    cdn_policy : Backend_bucket_cdn_policy.t option;
        (** Cloud CDN configuration for this BackendBucket. *)
    compression_mode : Backend_bucket_compression_mode.t option;
        (** Compress text responses using Brotli or gzip compression, based on the client's Accept-Encoding header. *)
    creation_timestamp : string option;
        (** \[Output Only\] Creation timestamp inRFC3339 text format. *)
    custom_response_headers : string list option;
        (** Headers that the Application Load Balancer should add to proxied responses. *)
    description : string option;
        (** An optional textual description of the resource; provided by the client when the resource is created. *)
    edge_security_policy : string option;
        (** \[Output Only\] The resource URL for the edge security policy associated with this backend bucket. *)
    enable_cdn : bool option;
        (** If true, enable Cloud CDN for this BackendBucket. *)
    id : int64 option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    kind : string option;
        (** Output only. Type of the resource. Default: [compute#backendBucket]. *)
    load_balancing_scheme : Backend_bucket_load_balancing_scheme.t option;
        (** The value can only be INTERNAL_MANAGED for cross-region internal layer 7 load balancer.

If loadBalancingScheme is not specified, the backend bucket can be used by classic global external load balancers, or global application external load balancers, or both. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    params : Backend_bucket_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the regional backend bucket resides. This field is not applicable to global backend buckets. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    used_by : Backend_bucket_used_by.t list option;
        (** Output only. \[Output Only\] List of resources referencing that backend bucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket_name:string ->
    ?cdn_policy:Backend_bucket_cdn_policy.t ->
    ?compression_mode:Backend_bucket_compression_mode.t ->
    ?creation_timestamp:string ->
    ?custom_response_headers:string list ->
    ?description:string ->
    ?edge_security_policy:string ->
    ?enable_cdn:bool ->
    ?id:int64 ->
    ?kind:string ->
    ?load_balancing_scheme:Backend_bucket_load_balancing_scheme.t ->
    ?name:string ->
    ?params:Backend_bucket_params.t ->
    ?region:string ->
    ?self_link:string ->
    ?used_by:Backend_bucket_used_by.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Backend_bucket_list_warning_code *)
module Backend_bucket_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Backend_bucket_list_warning.t}.

@canonical Gcloud_compute_v1.Backend_bucket_list_warning_data_item *)
module Backend_bucket_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Backend_bucket_list_warning *)
module Backend_bucket_list_warning : sig
  type t = {
    code : Backend_bucket_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Backend_bucket_list_warning_data_item.t list option;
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
    ?code:Backend_bucket_list_warning_code.t ->
    ?data:Backend_bucket_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of BackendBucket resources.

@canonical Gcloud_compute_v1.Backend_bucket_list *)
module Backend_bucket_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Backend_bucket.t list option;
        (** A list of BackendBucket resources. *)
    kind : string option;
        (** Output only. Type of resource. Default: [compute#backendBucketList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Backend_bucket_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Backend_bucket.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Backend_bucket_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Backend_bucket_list_usable_warning_code *)
module Backend_bucket_list_usable_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Backend_bucket_list_usable_warning.t}.

@canonical Gcloud_compute_v1.Backend_bucket_list_usable_warning_data_item *)
module Backend_bucket_list_usable_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Backend_bucket_list_usable_warning *)
module Backend_bucket_list_usable_warning : sig
  type t = {
    code : Backend_bucket_list_usable_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Backend_bucket_list_usable_warning_data_item.t list option;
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
    ?code:Backend_bucket_list_usable_warning_code.t ->
    ?data:Backend_bucket_list_usable_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Backend_bucket_list_usable *)
module Backend_bucket_list_usable : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Backend_bucket.t list option;
        (** A list of BackendBucket resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#usableBackendBucketList for lists of usable backend buckets. Default: [compute#usableBackendBucketList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Backend_bucket_list_usable_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Backend_bucket.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Backend_bucket_list_usable_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

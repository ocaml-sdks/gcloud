(** Schemas (part 144): see {!Gcloud_compute_v1}. *)

(** Output only. \[Output Only\] The version of BYOIP API.

@canonical Gcloud_compute_v1.Public_advertised_prefix_byoip_api_version *)
module Public_advertised_prefix_byoip_api_version : sig
  type t =
    | V1
        (** This public advertised prefix can be used to create both regional and global public delegated prefixes. It usually takes 4 weeks to create or delete a public delegated prefix. The BGP status cannot be changed. *)
    | V2
        (** This public advertised prefix can only be used to create regional public delegated prefixes. Public delegated prefix creation and deletion takes minutes and the BGP status can be modified. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The internet access type for IPv6 Public Advertised Prefixes.

@canonical Gcloud_compute_v1.Public_advertised_prefix_ipv6_access_type *)
module Public_advertised_prefix_ipv6_access_type : sig
  type t =
    | EXTERNAL
        (** Default IPv6 access type. The prefix will be announced to the internet. All children Public Delegated Prefixes will have IPv6 access type as EXTERNAL. *)
    | INTERNAL
        (** The prefix will not be announced to the internet. Prefix will be used privately within Cloud. All children Public Delegated Prefixes will have IPv6 access type as INTERNAL. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies how child public delegated prefix will be scoped. It could be one of following values:

{[
 - `REGIONAL`: The public delegated prefix is regional only. The
 provisioning will take a few minutes.
 - `GLOBAL`: The public delegated prefix is global only. The
 provisioning will take ~4 weeks.
 - `GLOBAL_AND_REGIONAL` [output only]: The public delegated prefixes is
  BYOIP V1 legacy prefix. This is output only value and no longer
  supported in BYOIP V2.
]}

@canonical Gcloud_compute_v1.Public_advertised_prefix_pdp_scope *)
module Public_advertised_prefix_pdp_scope : sig
  type t =
    | GLOBAL
        (** The public delegated prefix is global only. The provisioning will take ~4 weeks. *)
    | GLOBAL_AND_REGIONAL
        (** The public delegated prefixes is BYOIP V1 legacy prefix. This is output only value and no longer supported in BYOIP V2. *)
    | REGIONAL
        (** The public delegated prefix is regional only. The provisioning will take a few minutes. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a CIDR range which can be used to assign addresses.

@canonical Gcloud_compute_v1.Public_advertised_prefix_public_delegated_prefix *)
module Public_advertised_prefix_public_delegated_prefix : sig
  type t = {
    ip_range : string option;
        (** The IP address range of the public delegated prefix *)
    name : string option;  (** The name of the public delegated prefix *)
    project : string option;
        (** The project number of the public delegated prefix *)
    region : string option;
        (** The region of the public delegated prefix if it is regional. If absent, the prefix is global. *)
    status : string option;
        (** The status of the public delegated prefix. Possible values are: INITIALIZING: The public delegated prefix is being initialized and addresses cannot be created yet. ANNOUNCED: The public delegated prefix is active. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ip_range:string ->
    ?name:string ->
    ?project:string ->
    ?region:string ->
    ?status:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The status of the public advertised prefix. Possible values include:

{[
 - `INITIAL`: RPKI validation is complete.
 - `PTR_CONFIGURED`: User has configured the PTR.
 - `VALIDATED`: Reverse DNS lookup is successful.
 - `REVERSE_DNS_LOOKUP_FAILED`: Reverse DNS lookup failed.
 - `PREFIX_CONFIGURATION_IN_PROGRESS`: The prefix is being
 configured.
 - `PREFIX_CONFIGURATION_COMPLETE`: The prefix is fully configured.
 - `PREFIX_REMOVAL_IN_PROGRESS`: The prefix is being removed.
]}

@canonical Gcloud_compute_v1.Public_advertised_prefix_status *)
module Public_advertised_prefix_status : sig
  type t =
    | ANNOUNCED_TO_INTERNET  (** The prefix is announced to Internet. *)
    | INITIAL  (** RPKI validation is complete. *)
    | PREFIX_CONFIGURATION_COMPLETE  (** The prefix is fully configured. *)
    | PREFIX_CONFIGURATION_IN_PROGRESS  (** The prefix is being configured. *)
    | PREFIX_REMOVAL_IN_PROGRESS  (** The prefix is being removed. *)
    | PTR_CONFIGURED  (** User has configured the PTR. *)
    | READY_TO_ANNOUNCE
        (** The prefix is currently withdrawn but ready to be announced. *)
    | REVERSE_DNS_LOOKUP_FAILED  (** Reverse DNS lookup failed. *)
    | VALIDATED  (** Reverse DNS lookup is successful. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A public advertised prefix represents an aggregated IP prefix or netblock which customers bring to cloud. The IP prefix is a single unit of route advertisement and is announced globally to the internet.

@canonical Gcloud_compute_v1.Public_advertised_prefix *)
module Public_advertised_prefix : sig
  type t = {
    byoip_api_version : Public_advertised_prefix_byoip_api_version.t option;
        (** Output only. \[Output Only\] The version of BYOIP API. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    dns_verification_ip : string option;
        (** The address to be used for reverse DNS verification. *)
    fingerprint : string option;
        (** Fingerprint of this resource. A hash of the contents stored in this object. This field is used in optimistic locking. This field will be ignored when inserting a new PublicAdvertisedPrefix. An up-to-date fingerprint must be provided in order to update thePublicAdvertisedPrefix, otherwise the request will fail with error 412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve a PublicAdvertisedPrefix. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource type. The server generates this identifier. *)
    ip_cidr_range : string option;
        (** The address range, in CIDR format, represented by this public advertised prefix. *)
    ipv6_access_type : Public_advertised_prefix_ipv6_access_type.t option;
        (** The internet access type for IPv6 Public Advertised Prefixes. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#publicAdvertisedPrefix for public advertised prefixes. Default: [compute#publicAdvertisedPrefix]. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    pdp_scope : Public_advertised_prefix_pdp_scope.t option;
        (** Specifies how child public delegated prefix will be scoped. It could be one of following values:

{[
 - `REGIONAL`: The public delegated prefix is regional only. The
 provisioning will take a few minutes.
 - `GLOBAL`: The public delegated prefix is global only. The
 provisioning will take ~4 weeks.
 - `GLOBAL_AND_REGIONAL` [output only]: The public delegated prefixes is
  BYOIP V1 legacy prefix. This is output only value and no longer
  supported in BYOIP V2.
]} *)
    public_delegated_prefixs :
      Public_advertised_prefix_public_delegated_prefix.t list option;
        (** Output only. \[Output Only\] The list of public delegated prefixes that exist for this public advertised prefix. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    shared_secret : string option;
        (** \[Output Only\] The shared secret to be used for reverse DNS verification. *)
    status : Public_advertised_prefix_status.t option;
        (** The status of the public advertised prefix. Possible values include:

{[
 - `INITIAL`: RPKI validation is complete.
 - `PTR_CONFIGURED`: User has configured the PTR.
 - `VALIDATED`: Reverse DNS lookup is successful.
 - `REVERSE_DNS_LOOKUP_FAILED`: Reverse DNS lookup failed.
 - `PREFIX_CONFIGURATION_IN_PROGRESS`: The prefix is being
 configured.
 - `PREFIX_CONFIGURATION_COMPLETE`: The prefix is fully configured.
 - `PREFIX_REMOVAL_IN_PROGRESS`: The prefix is being removed.
]} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?byoip_api_version:Public_advertised_prefix_byoip_api_version.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?dns_verification_ip:string ->
    ?fingerprint:string ->
    ?id:int64 ->
    ?ip_cidr_range:string ->
    ?ipv6_access_type:Public_advertised_prefix_ipv6_access_type.t ->
    ?kind:string ->
    ?name:string ->
    ?pdp_scope:Public_advertised_prefix_pdp_scope.t ->
    ?public_delegated_prefixs:
      Public_advertised_prefix_public_delegated_prefix.t list ->
    ?self_link:string ->
    ?shared_secret:string ->
    ?status:Public_advertised_prefix_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Public_advertised_prefix_list_warning_code *)
module Public_advertised_prefix_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Public_advertised_prefix_list_warning.t}.

@canonical Gcloud_compute_v1.Public_advertised_prefix_list_warning_data_item *)
module Public_advertised_prefix_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Public_advertised_prefix_list_warning *)
module Public_advertised_prefix_list_warning : sig
  type t = {
    code : Public_advertised_prefix_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Public_advertised_prefix_list_warning_data_item.t list option;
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
    ?code:Public_advertised_prefix_list_warning_code.t ->
    ?data:Public_advertised_prefix_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Public_advertised_prefix_list *)
module Public_advertised_prefix_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Public_advertised_prefix.t list option;
        (** A list of PublicAdvertisedPrefix resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#publicAdvertisedPrefix for public advertised prefixes. Default: [compute#publicAdvertisedPrefixList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for this resource. *)
    warning : Public_advertised_prefix_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Public_advertised_prefix.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Public_advertised_prefix_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

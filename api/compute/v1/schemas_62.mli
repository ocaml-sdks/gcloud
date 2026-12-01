(** Schemas (part 62): see {!Gcloud_compute_v1}. *)

(** Output only. \[Output Only\] The version of BYOIP API.

@canonical Gcloud_compute_v1.Public_delegated_prefix_byoip_api_version *)
module Public_delegated_prefix_byoip_api_version : sig
  type t =
    | V1
        (** This public delegated prefix usually takes 4 weeks to delete, and the BGP status cannot be changed. Announce and Withdraw APIs can not be used on this prefix. *)
    | V2
        (** This public delegated prefix takes minutes to delete. Announce and Withdraw APIs can be used on this prefix to change the BGP status. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The internet access type for IPv6 Public Delegated Prefixes. Inherited from parent prefix.

@canonical Gcloud_compute_v1.Public_delegated_prefix_ipv6_access_type *)
module Public_delegated_prefix_ipv6_access_type : sig
  type t =
    | EXTERNAL
        (** The parent public advertised prefix will be announced to the internet. All children public delegated prefixes will have IPv6 access type as EXTERNAL. *)
    | INTERNAL
        (** The parent public advertised prefix will not be announced to the internet. Prefix will be used privately within Cloud. All children public delegated prefixes will have IPv6 access type as INTERNAL. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The public delegated prefix mode for IPv6 only.

@canonical Gcloud_compute_v1.Public_delegated_prefix_mode *)
module Public_delegated_prefix_mode : sig
  type t =
    | DELEGATION
        (** The public delegated prefix is used for further sub-delegation only. Such prefixes cannot set allocatablePrefixLength. *)
    | EXTERNAL_IPV6_FORWARDING_RULE_CREATION
        (** The public delegated prefix is used for creating forwarding rules only. Such prefixes cannot set publicDelegatedSubPrefixes. Parent public delegated prefix must have IPv6 access type as EXTERNAL. *)
    | EXTERNAL_IPV6_SUBNETWORK_CREATION
        (** The public delegated prefix is used for creating dual-mode subnetworks only. Such prefixes cannot set publicDelegatedSubPrefixes. Parent public delegated prefix must have IPv6 access type as EXTERNAL. *)
    | INTERNAL_IPV6_SUBNETWORK_CREATION
        (** The public delegated prefix is used for creating dual stack or IPv6-only subnetwork with internal access only. Such prefixes cannot set publicDelegatedSubPrefixes and allocatablePrefixLength. Parent public delegated prefix must have IPv6 access type as INTERNAL. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The internet access type for IPv6 Public Delegated Sub Prefixes. Inherited from parent prefix.

@canonical Gcloud_compute_v1.Public_delegated_prefix_public_delegated_sub_prefix_ipv6_access_type *)
module Public_delegated_prefix_public_delegated_sub_prefix_ipv6_access_type : sig
  type t =
    | EXTERNAL
        (** The parent public advertised prefix will be announced to the internet. All children public delegated prefixes will have IPv6 access type as EXTERNAL. *)
    | INTERNAL
        (** The parent public advertised prefix will not be announced to the internet. Prefix will be used privately within Cloud. All children public delegated prefixes will have IPv6 access type as INTERNAL. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The PublicDelegatedSubPrefix mode for IPv6 only.

@canonical Gcloud_compute_v1.Public_delegated_prefix_public_delegated_sub_prefix_mode *)
module Public_delegated_prefix_public_delegated_sub_prefix_mode : sig
  type t =
    | DELEGATION
        (** The public delegated prefix is used for further sub-delegation only. Such prefixes cannot set allocatablePrefixLength. *)
    | EXTERNAL_IPV6_FORWARDING_RULE_CREATION
        (** The public delegated prefix is used for creating forwarding rules only. Such prefixes cannot set publicDelegatedSubPrefixes. Parent public delegated prefix must have IPv6 access type as EXTERNAL. *)
    | EXTERNAL_IPV6_SUBNETWORK_CREATION
        (** The public delegated prefix is used for creating dual-mode subnetworks only. Such prefixes cannot set publicDelegatedSubPrefixes. Parent public delegated prefix must have IPv6 access type as EXTERNAL. *)
    | INTERNAL_IPV6_SUBNETWORK_CREATION
        (** The public delegated prefix is used for creating dual stack or IPv6-only subnetwork with internal access only. Such prefixes cannot set publicDelegatedSubPrefixes and allocatablePrefixLength. Parent public delegated prefix must have IPv6 access type as INTERNAL. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The purpose of the sub public delegated prefix. Inherited from parent prefix.

@canonical Gcloud_compute_v1.Public_delegated_prefix_public_delegated_sub_prefix_purpose *)
module Public_delegated_prefix_public_delegated_sub_prefix_purpose : sig
  type t =
    | APPLICATION_AND_PROXY_LOAD_BALANCERS
        (** The global public delegated prefix can only be used by Global External Application and Proxy Load Balancers to allocate addresses for forwarding rules. This is the default value. *)
    | PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP0
        (** The global public delegated prefix can only be used by Global External Passthrough Network Load Balancers to allocate Availability Group 0 addresses for forwarding rules. *)
    | PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP1
        (** The global public delegated prefix can only be used by Global External Passthrough Network Load Balancers to allocate Availability Group 1 addresses for forwarding rules. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The status of the sub public delegated prefix.

@canonical Gcloud_compute_v1.Public_delegated_prefix_public_delegated_sub_prefix_status *)
module Public_delegated_prefix_public_delegated_sub_prefix_status : sig
  type t =
    | ACTIVE
    | INACTIVE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a sub PublicDelegatedPrefix.

@canonical Gcloud_compute_v1.Public_delegated_prefix_public_delegated_sub_prefix *)
module Public_delegated_prefix_public_delegated_sub_prefix : sig
  type t = {
    allocatable_prefix_length : int option;
        (** The allocatable prefix length supported by this PublicDelegatedSubPrefix. *)
    delegatee_project : string option;
        (** Name of the project scoping this PublicDelegatedSubPrefix. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    enable_enhanced_ipv4_allocation : bool option;
        (** Output only. \[Output Only\] Whether this PDP supports enhanced IPv4 allocations. Applicable for IPv4 PDPs only. *)
    ip_cidr_range : string option;
        (** The IP address range, in CIDR format, represented by this sub public delegated prefix. *)
    ipv6_access_type :
      Public_delegated_prefix_public_delegated_sub_prefix_ipv6_access_type.t
      option;
        (** Output only. \[Output Only\] The internet access type for IPv6 Public Delegated Sub Prefixes. Inherited from parent prefix. *)
    is_address : bool option;
        (** Whether the sub prefix is delegated to create Address resources in the delegatee project. *)
    mode : Public_delegated_prefix_public_delegated_sub_prefix_mode.t option;
        (** The PublicDelegatedSubPrefix mode for IPv6 only. *)
    name : string option;  (** The name of the sub public delegated prefix. *)
    purpose :
      Public_delegated_prefix_public_delegated_sub_prefix_purpose.t option;
        (** Output only. \[Output Only\] The purpose of the sub public delegated prefix. Inherited from parent prefix. *)
    region : string option;
        (** Output only. \[Output Only\] The region of the sub public delegated prefix if it is regional. If absent, the sub prefix is global. *)
    status : Public_delegated_prefix_public_delegated_sub_prefix_status.t option;
        (** Output only. \[Output Only\] The status of the sub public delegated prefix. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allocatable_prefix_length:int ->
    ?delegatee_project:string ->
    ?description:string ->
    ?enable_enhanced_ipv4_allocation:bool ->
    ?ip_cidr_range:string ->
    ?ipv6_access_type:
      Public_delegated_prefix_public_delegated_sub_prefix_ipv6_access_type.t ->
    ?is_address:bool ->
    ?mode:Public_delegated_prefix_public_delegated_sub_prefix_mode.t ->
    ?name:string ->
    ?purpose:Public_delegated_prefix_public_delegated_sub_prefix_purpose.t ->
    ?region:string ->
    ?status:Public_delegated_prefix_public_delegated_sub_prefix_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Immutable. The purpose of the public delegated prefix.

This field can only be set for the top-level global public delegated prefix. It is an output-only field for the sub-delegates that inherit the value from the top-level global public delegated prefix. Once the value is set, it cannot be changed.

The field cannot be set for regional public delegated prefixes.

The supported values are:

{[
 - APPLICATION_AND_PROXY_LOAD_BALANCERS: The global public
 delegated prefix can only be used by Global External Application and
 Proxy Load Balancers to allocate addresses for forwarding rules. This is
 the default value.
 - PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP0: The
 global public delegated prefix can only be used by Global External
 Passthrough Network Load Balancers to allocate Availability Group 0
 addresses for forwarding rules.
 - PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP1: The
 global public delegated prefix can only be used by Global External
 Passthrough Network Load Balancers to allocate Availability Group 1
 addresses for forwarding rules.
]}

@canonical Gcloud_compute_v1.Public_delegated_prefix_purpose *)
module Public_delegated_prefix_purpose : sig
  type t =
    | APPLICATION_AND_PROXY_LOAD_BALANCERS
        (** The global public delegated prefix can only be used by Global External Application and Proxy Load Balancers to allocate addresses for forwarding rules. This is the default value. *)
    | PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP0
        (** The global public delegated prefix can only be used by Global External Passthrough Network Load Balancers to allocate Availability Group 0 addresses for forwarding rules. *)
    | PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP1
        (** The global public delegated prefix can only be used by Global External Passthrough Network Load Balancers to allocate Availability Group 1 addresses for forwarding rules. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] The status of the public delegated prefix, which can be one of following values:

{[
 - `INITIALIZING` The public delegated prefix is being initialized and
 addresses cannot be created yet.
 - `READY_TO_ANNOUNCE` The public delegated prefix is a live migration
 prefix and is active.
 - `ANNOUNCED` The public delegated prefix is announced and ready to
 use.
 - `DELETING` The public delegated prefix is being deprovsioned.
 - `ACTIVE` The public delegated prefix is ready to use.
]}

@canonical Gcloud_compute_v1.Public_delegated_prefix_status *)
module Public_delegated_prefix_status : sig
  type t =
    | ACTIVE  (** The public delegated prefix is ready to use. *)
    | ANNOUNCED
        (** The public delegated prefix is announced and ready to use. *)
    | ANNOUNCED_TO_GOOGLE  (** The prefix is announced within Google network. *)
    | ANNOUNCED_TO_INTERNET
        (** The prefix is announced to Internet and within Google. *)
    | DELETING  (** The public delegated prefix is being deprovsioned. *)
    | INITIALIZING
        (** The public delegated prefix is being initialized and addresses cannot be created yet. *)
    | READY_TO_ANNOUNCE
        (** The public delegated prefix is currently withdrawn but ready to be announced. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A PublicDelegatedPrefix resource represents an IP block within a PublicAdvertisedPrefix that is configured within a single cloud scope (global or region). IPs in the block can be allocated to resources within that scope. Public delegated prefixes may be further broken up into smaller IP blocks in the same scope as the parent block.

@canonical Gcloud_compute_v1.Public_delegated_prefix *)
module Public_delegated_prefix : sig
  type t = {
    allocatable_prefix_length : int option;
        (** The allocatable prefix length supported by this public delegated prefix. This field is optional and cannot be set for prefixes in DELEGATION mode. It cannot be set for IPv4 prefixes either, and it always defaults to 32. *)
    byoip_api_version : Public_delegated_prefix_byoip_api_version.t option;
        (** Output only. \[Output Only\] The version of BYOIP API. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    enable_enhanced_ipv4_allocation : bool option;
        (** Output only. \[Output Only\] Whether this PDP supports enhanced IPv4 allocations. Applicable for IPv4 PDPs only. *)
    fingerprint : string option;
        (** Fingerprint of this resource. A hash of the contents stored in this object. This field is used in optimistic locking. This field will be ignored when inserting a new PublicDelegatedPrefix. An up-to-date fingerprint must be provided in order to update thePublicDelegatedPrefix, otherwise the request will fail with error 412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve a PublicDelegatedPrefix. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource type. The server generates this identifier. *)
    ip_cidr_range : string option;
        (** The IP address range, in CIDR format, represented by this public delegated prefix. *)
    ipv6_access_type : Public_delegated_prefix_ipv6_access_type.t option;
        (** Output only. \[Output Only\] The internet access type for IPv6 Public Delegated Prefixes. Inherited from parent prefix. *)
    is_live_migration : bool option;
        (** If true, the prefix will be live migrated. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#publicDelegatedPrefix for public delegated prefixes. Default: [compute#publicDelegatedPrefix]. *)
    mode : Public_delegated_prefix_mode.t option;
        (** The public delegated prefix mode for IPv6 only. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    parent_prefix : string option;
        (** The URL of parent prefix. Either PublicAdvertisedPrefix or PublicDelegatedPrefix. *)
    public_delegated_sub_prefixs :
      Public_delegated_prefix_public_delegated_sub_prefix.t list option;
        (** The list of sub public delegated prefixes that exist for this public delegated prefix. *)
    purpose : Public_delegated_prefix_purpose.t option;
        (** Immutable. The purpose of the public delegated prefix.

This field can only be set for the top-level global public delegated prefix. It is an output-only field for the sub-delegates that inherit the value from the top-level global public delegated prefix. Once the value is set, it cannot be changed.

The field cannot be set for regional public delegated prefixes.

The supported values are:

{[
 - APPLICATION_AND_PROXY_LOAD_BALANCERS: The global public
 delegated prefix can only be used by Global External Application and
 Proxy Load Balancers to allocate addresses for forwarding rules. This is
 the default value.
 - PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP0: The
 global public delegated prefix can only be used by Global External
 Passthrough Network Load Balancers to allocate Availability Group 0
 addresses for forwarding rules.
 - PASSTHROUGH_LOAD_BALANCER_AVAILABILITY_GROUP1: The
 global public delegated prefix can only be used by Global External
 Passthrough Network Load Balancers to allocate Availability Group 1
 addresses for forwarding rules.
]} *)
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the public delegated prefix resides. This field applies only to the region resource. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    status : Public_delegated_prefix_status.t option;
        (** \[Output Only\] The status of the public delegated prefix, which can be one of following values:

{[
 - `INITIALIZING` The public delegated prefix is being initialized and
 addresses cannot be created yet.
 - `READY_TO_ANNOUNCE` The public delegated prefix is a live migration
 prefix and is active.
 - `ANNOUNCED` The public delegated prefix is announced and ready to
 use.
 - `DELETING` The public delegated prefix is being deprovsioned.
 - `ACTIVE` The public delegated prefix is ready to use.
]} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allocatable_prefix_length:int ->
    ?byoip_api_version:Public_delegated_prefix_byoip_api_version.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?enable_enhanced_ipv4_allocation:bool ->
    ?fingerprint:string ->
    ?id:int64 ->
    ?ip_cidr_range:string ->
    ?ipv6_access_type:Public_delegated_prefix_ipv6_access_type.t ->
    ?is_live_migration:bool ->
    ?kind:string ->
    ?mode:Public_delegated_prefix_mode.t ->
    ?name:string ->
    ?parent_prefix:string ->
    ?public_delegated_sub_prefixs:
      Public_delegated_prefix_public_delegated_sub_prefix.t list ->
    ?purpose:Public_delegated_prefix_purpose.t ->
    ?region:string ->
    ?self_link:string ->
    ?status:Public_delegated_prefix_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Public_delegated_prefix_list_warning_code *)
module Public_delegated_prefix_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Public_delegated_prefix_list_warning.t}.

@canonical Gcloud_compute_v1.Public_delegated_prefix_list_warning_data_item *)
module Public_delegated_prefix_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Public_delegated_prefix_list_warning *)
module Public_delegated_prefix_list_warning : sig
  type t = {
    code : Public_delegated_prefix_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Public_delegated_prefix_list_warning_data_item.t list option;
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
    ?code:Public_delegated_prefix_list_warning_code.t ->
    ?data:Public_delegated_prefix_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Public_delegated_prefix_list *)
module Public_delegated_prefix_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Public_delegated_prefix.t list option;
        (** A list of PublicDelegatedPrefix resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#publicDelegatedPrefixList for public delegated prefixes. Default: [compute#publicDelegatedPrefixList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for this resource. *)
    warning : Public_delegated_prefix_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Public_delegated_prefix.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Public_delegated_prefix_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

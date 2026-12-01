(** Schemas (part 115): see {!Gcloud_compute_v1}. *)

(**/**)

module Duration = Schemas_123.Duration

(**/**)

(** Additional license params.

@canonical Gcloud_compute_v1.License_params *)
module License_params : sig
  type t = {
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the license. Tag \
           keys and values have the same definition as resource manager tags. \
           Keys and values can be either in numeric format, such as \
           [tagKeys/{tag_key_id}] and [tagValues/{tag_value_id}] or in \
           namespaced format such as \
           [{org_id|project_id}/{tag_key_short_name}] and \
           [{tag_value_short_name}]. The field is ignored (both PUT & PATCH) \
           when empty."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?resource_manager_tags:string Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [resourceRequirements] member of {!Gcloud_compute_v1.License.t}.

@canonical Gcloud_compute_v1.License_resource_requirements *)
module License_resource_requirements : sig
  type t = {
    min_guest_cpu_count : int option;
        (** \[Input Only\] Deprecated. This field no longer reflects the minimum number of guest cpus required to use the Instance. *)
    min_memory_mb : int option;
        (** \[Input Only\] Deprecated. This field no longer reflects the minimum memory required to use the Instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?min_guest_cpu_count:int -> ?min_memory_mb:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a License resource.

A License represents billing and aggregate usage data forpublic andmarketplace images. {e Caution} This resource is intended for use only by third-party partners who are creatingCloud Marketplace images.

@canonical Gcloud_compute_v1.License *)
module License : sig
  type t = {
    allowed_replacement_licenses : string list option;
        (** Specifies licenseCodes of licenses that can replace this license. Note: such replacements are allowed even if removable_from_disk is false. *)
    appendable_to_disk : bool option;
        (** If true, this license can be appended to an existing disk's set of licenses. *)
    charges_use_fee : bool option;
        (** \[Output Only\] Deprecated. This field no longer reflects whether a license charges a usage fee. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional textual description of the resource; provided by the client when the resource is created. *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    incompatible_licenses : string list option;
        (** Specifies licenseCodes of licenses that are incompatible with this license. If a license is incompatible with this license, it cannot be attached to the same disk or image. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#license for licenses. Default: [compute#license]. *)
    license_code : int64 option;
        (** \[Output Only\] The unique code used to attach this license to images, snapshots, and disks. *)
    minimum_retention : Duration.t option;
        (** If set, this license will be unable to be removed or replaced once attached to a disk until the minimum_retention period has passed. *)
    multi_tenant_only : bool option;
        (** If true, this license can only be used on VMs on multi tenant nodes. *)
    name : string option;
        (** Name of the resource. The name must be 1-63 characters long and comply withRFC1035. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    os_license : bool option;
        (** If true, indicates this is an OS license. Only one OS license can be attached to a disk or image at a time. *)
    params : License_params.t option;
        (** Input only. Additional params passed with the request, but not persisted as part of resource payload. *)
    removable_from_disk : bool option;
        (** If true, this license can be removed from a disk's set of licenses, with no replacement license needed. *)
    required_coattached_licenses : string list option;
        (** Specifies the set of permissible coattached licenseCodes of licenses that satisfy the coattachment requirement of this license. At least one license from the set must be attached to the same disk or image as this license. *)
    resource_requirements : License_resource_requirements.t option;
        (** \[Input Only\] Deprecated. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource with the resource id. *)
    sole_tenant_only : bool option;
        (** If true, this license can only be used on VMs on sole tenant nodes. *)
    transferable : bool option;
        (** If false, licenses will not be copied from the source resource when creating an image from a disk, disk from snapshot, or snapshot from disk. *)
    update_timestamp : string option;
        (** Output only. \[Output Only\] Last update timestamp inRFC3339 text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allowed_replacement_licenses:string list ->
    ?appendable_to_disk:bool ->
    ?charges_use_fee:bool ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?id:int64 ->
    ?incompatible_licenses:string list ->
    ?kind:string ->
    ?license_code:int64 ->
    ?minimum_retention:Duration.t ->
    ?multi_tenant_only:bool ->
    ?name:string ->
    ?os_license:bool ->
    ?params:License_params.t ->
    ?removable_from_disk:bool ->
    ?required_coattached_licenses:string list ->
    ?resource_requirements:License_resource_requirements.t ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?sole_tenant_only:bool ->
    ?transferable:bool ->
    ?update_timestamp:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Licenses_list_response_warning_code *)
module Licenses_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Licenses_list_response_warning.t}.

@canonical Gcloud_compute_v1.Licenses_list_response_warning_data_item *)
module Licenses_list_response_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Licenses_list_response_warning *)
module Licenses_list_response_warning : sig
  type t = {
    code : Licenses_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Licenses_list_response_warning_data_item.t list option;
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
    ?code:Licenses_list_response_warning_code.t ->
    ?data:Licenses_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Licenses_list_response *)
module Licenses_list_response : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : License.t list option;  (** A list of License resources. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Licenses_list_response_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:License.t list ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Licenses_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

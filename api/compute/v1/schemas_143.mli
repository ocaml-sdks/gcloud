(** Schemas (part 143): see {!Gcloud_compute_v1}. *)

(**/**)

module Project = Schemas_141.Project

(**/**)

(** @canonical Gcloud_compute_v1.Disk_move_request *)
module Disk_move_request : sig
  type t = {
    destination_zone : string option;
        (** The URL of the destination zone to move the disk. This can be a full or partial URL. For example, the following are all valid URLs to a zone:

{ul
{- https://www.googleapis.com/compute/v1/projects/project/zones/zone}
{- projects/project/zones/zone}
{- zones/zone}} *)
    target_disk : string option;
        (** The URL of the target disk to move. This can be a full or partial URL. For example, the following are all valid URLs to a disk:

{ul
{- https://www.googleapis.com/compute/v1/projects/project/zones/zone/disks/disk}
{- projects/project/zones/zone/disks/disk}
{- zones/zone/disks/disk}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?destination_zone:string -> ?target_disk:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_move_request *)
module Instance_move_request : sig
  type t = {
    destination_zone : string option;
        (** The URL of the destination zone to move the instance. This can be a full or partial URL. For example, the following are all valid URLs to a zone:

{ul
{- https://www.googleapis.com/compute/v1/projects/project/zones/zone}
{- projects/project/zones/zone}
{- zones/zone}} *)
    target_instance : string option;
        (** The URL of the target instance to move. This can be a full or partial URL. For example, the following are all valid URLs to an instance:

{ul
{- https://www.googleapis.com/compute/v1/projects/project/zones/zone/instances/instance}
{- projects/project/zones/zone/instances/instance}
{- zones/zone/instances/instance}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?destination_zone:string -> ?target_instance:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The type of the service resource.

@canonical Gcloud_compute_v1.Xpn_resource_id_type *)
module Xpn_resource_id_type : sig
  type t =
    | PROJECT
    | XPN_RESOURCE_TYPE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Service resource (a.k.a service project) ID.

@canonical Gcloud_compute_v1.Xpn_resource_id *)
module Xpn_resource_id : sig
  type t = {
    id : string option;
        (** The ID of the service resource. In the case of projects, this field supports project id (e.g., my-project-123) and project number (e.g. 12345678). *)
    type_ : Xpn_resource_id_type.t option;
        (** The type of the service resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?id:string -> ?type_:Xpn_resource_id_type.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Projects_disable_xpn_resource_request *)
module Projects_disable_xpn_resource_request : sig
  type t = {
    xpn_resource : Xpn_resource_id.t option;
        (** Service resource (a.k.a service project) ID. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?xpn_resource:Xpn_resource_id.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Projects_enable_xpn_resource_request *)
module Projects_enable_xpn_resource_request : sig
  type t = {
    xpn_resource : Xpn_resource_id.t option;
        (** Service resource (a.k.a service project) ID. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?xpn_resource:Xpn_resource_id.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Projects_get_xpn_resources *)
module Projects_get_xpn_resources : sig
  type t = {
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#projectsGetXpnResources for lists of service resources (a.k.a service projects) Default: [compute#projectsGetXpnResources]. *)
    next_page_token : string option;
        (** Output only. \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    resources : Xpn_resource_id.t list option;
        (** Service resources (a.k.a service projects) attached to this project as their shared VPC host. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?kind:string ->
    ?next_page_token:string ->
    ?resources:Xpn_resource_id.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Projects_list_xpn_hosts_request *)
module Projects_list_xpn_hosts_request : sig
  type t = {
    organization : string option;
        (** Optional organization ID managed by Cloud Resource Manager, for which to list shared VPC host projects. If not specified, the organization will be inferred from the project. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?organization:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Managed protection tier to be set.

@canonical Gcloud_compute_v1.Projects_set_cloud_armor_tier_request_cloud_armor_tier *)
module Projects_set_cloud_armor_tier_request_cloud_armor_tier : sig
  type t =
    | CA_ENTERPRISE_ANNUAL  (** Enterprise tier protection billed annually. *)
    | CA_ENTERPRISE_PAYGO  (** Enterprise tier protection billed monthly. *)
    | CA_STANDARD  (** Standard protection. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** @canonical Gcloud_compute_v1.Projects_set_cloud_armor_tier_request *)
module Projects_set_cloud_armor_tier_request : sig
  type t = {
    cloud_armor_tier :
      Projects_set_cloud_armor_tier_request_cloud_armor_tier.t option;
        (** Managed protection tier to be set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cloud_armor_tier:Projects_set_cloud_armor_tier_request_cloud_armor_tier.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Default network tier to be set.

@canonical Gcloud_compute_v1.Projects_set_default_network_tier_request_network_tier *)
module Projects_set_default_network_tier_request_network_tier : sig
  type t =
    | FIXED_STANDARD  (** Public internet quality with fixed bandwidth. *)
    | PREMIUM
        (** High quality, Google-grade network tier, support for all networking products. *)
    | STANDARD
        (** Public internet quality, only limited support for other networking products. *)
    | STANDARD_OVERRIDES_FIXED_STANDARD
        (** (Output only) Temporary tier for FIXED_STANDARD when fixed standard tier is expired or not configured. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** @canonical Gcloud_compute_v1.Projects_set_default_network_tier_request *)
module Projects_set_default_network_tier_request : sig
  type t = {
    network_tier :
      Projects_set_default_network_tier_request_network_tier.t option;
        (** Default network tier to be set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?network_tier:Projects_set_default_network_tier_request_network_tier.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Xpn_host_list_warning_code *)
module Xpn_host_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Xpn_host_list_warning.t}.

@canonical Gcloud_compute_v1.Xpn_host_list_warning_data_item *)
module Xpn_host_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Xpn_host_list_warning *)
module Xpn_host_list_warning : sig
  type t = {
    code : Xpn_host_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Xpn_host_list_warning_data_item.t list option;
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
    ?code:Xpn_host_list_warning_code.t ->
    ?data:Xpn_host_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Xpn_host_list *)
module Xpn_host_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Project.t list option;
        (** \[Output Only\] A list of shared VPC host project URLs. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#xpnHostList for lists of shared VPC hosts. Default: [compute#xpnHostList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Xpn_host_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Project.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Xpn_host_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

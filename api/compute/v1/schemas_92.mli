(** Schemas (part 92): see {!Gcloud_compute_v1}. *)

(**/**)

module Instance_properties = Schemas_91.Instance_properties

(**/**)

(** Specifies whether to include the disk and what image to use. Possible values are:

{[
 - source-image: to use the same image that was used to
 create the source instance's corresponding disk. Applicable to the boot
 disk and additional read-write disks.
 - source-image-family: to use the same image family that
 was used to create the source instance's corresponding disk. Applicable
 to the boot disk and additional read-write disks.
 - custom-image: to use a user-provided image url for disk
 creation. Applicable to the boot disk and additional read-write
 disks. 
]}

{ul
{- attach-read-only: to attach a read-only disk. Applicable to read-only disks.

{ul
{- do-not-include: to exclude a disk from the template. Applicable to additional read-write disks, local SSDs, and read-only disks.}}}}

@canonical Gcloud_compute_v1.Disk_instantiation_config_instantiate_from *)
module Disk_instantiation_config_instantiate_from : sig
  type t =
    | ATTACH_READ_ONLY
        (** Attach the existing disk in read-only mode. The request will fail if the disk was attached in read-write mode on the source instance. Applicable to: read-only disks. *)
    | BLANK
        (** Create a blank disk. The disk will be created unformatted. Applicable to: additional read-write disks, local SSDs. *)
    | CUSTOM_IMAGE
        (** Use the custom image specified in the custom_image field. Applicable to: boot disk, additional read-write disks. *)
    | DEFAULT
        (** Use the default instantiation option for the corresponding type of disk. For boot disk and any other R/W disks, new custom images will be created from each disk. For read-only disks, they will be attached in read-only mode. Local SSD disks will be created as blank volumes. *)
    | DO_NOT_INCLUDE
        (** Do not include the disk in the instance template. Applicable to: additional read-write disks, local SSDs, read-only disks. *)
    | SOURCE_IMAGE
        (** Use the same source image used for creation of the source instance's corresponding disk. The request will fail if the source VM's disk was created from a snapshot. Applicable to: boot disk, additional read-write disks. *)
    | SOURCE_IMAGE_FAMILY
        (** Use the same source image family used for creation of the source instance's corresponding disk. The request will fail if the source image of the source disk does not belong to any image family. Applicable to: boot disk, additional read-write disks. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A specification of the desired way to instantiate a disk in the instance template when its created from a source instance.

@canonical Gcloud_compute_v1.Disk_instantiation_config *)
module Disk_instantiation_config : sig
  type t = {
    auto_delete : bool option;
        (** Specifies whether the disk will be auto-deleted when the instance is deleted (but not when the disk is detached from the instance). *)
    custom_image : string option;
        (** The custom source image to be used to restore this disk when instantiating this instance template. *)
    device_name : string option;
        (** Specifies the device name of the disk to which the configurations apply to. *)
    instantiate_from : Disk_instantiation_config_instantiate_from.t option;
        (** Specifies whether to include the disk and what image to use. Possible values are:

{[
 - source-image: to use the same image that was used to
 create the source instance's corresponding disk. Applicable to the boot
 disk and additional read-write disks.
 - source-image-family: to use the same image family that
 was used to create the source instance's corresponding disk. Applicable
 to the boot disk and additional read-write disks.
 - custom-image: to use a user-provided image url for disk
 creation. Applicable to the boot disk and additional read-write
 disks. 
]}

{ul
{- attach-read-only: to attach a read-only disk. Applicable to read-only disks.

{ul
{- do-not-include: to exclude a disk from the template. Applicable to additional read-write disks, local SSDs, and read-only disks.}}}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_delete:bool ->
    ?custom_image:string ->
    ?device_name:string ->
    ?instantiate_from:Disk_instantiation_config_instantiate_from.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A specification of the parameters to use when creating the instance template from a source instance.

@canonical Gcloud_compute_v1.Source_instance_params *)
module Source_instance_params : sig
  type t = {
    disk_configs : Disk_instantiation_config.t list option;
        (** Attached disks configuration. If not provided, defaults are applied: For boot disk and any other R/W disks, the source images for each disk will be used. For read-only disks, they will be attached in read-only mode. Local SSD disks will be created as blank volumes. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?disk_configs:Disk_instantiation_config.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents an Instance Template resource.

Google Compute Engine has two Instance Template resources:

{ul
{- {{:/compute/docs/reference/rest/v1/instanceTemplates} Global}}
{- {{:/compute/docs/reference/rest/v1/regionInstanceTemplates} Regional}}}

You can reuse a global instance template in different regions whereas you can use a regional instance template in a specified region only. If you want to reduce cross-region dependency or achieve data residency, use a regional instance template.

To create VMs, managed instance groups, and reservations, you can use either global or regional instance templates.

For more information, readInstance Templates.

@canonical Gcloud_compute_v1.Instance_template *)
module Instance_template : sig
  type t = {
    creation_timestamp : string option;
        (** Output only. \[Output Only\] The creation timestamp for this instance template inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    id : int64 option;
        (** Output only. \[Output Only\] A unique identifier for this instance template. The server defines this identifier. *)
    kind : string option;
        (** Output only. \[Output Only\] The resource type, which is alwayscompute#instanceTemplate for instance templates. Default: [compute#instanceTemplate]. *)
    name : string option;
        (** Name of the resource; provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    properties : Instance_properties.t option;
        (** The instance properties for this instance template. *)
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the instance template resides. Only applicable for regional resources. *)
    self_link : string option;
        (** Output only. \[Output Only\] The URL for this instance template. The server defines this URL. *)
    source_instance : string option;
        (** The source instance used to create the template. You can provide this as a partial or full URL to the resource. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone/instances/instance 
]}

{ul
{- projects/project/zones/zone/instances/instance}} *)
    source_instance_params : Source_instance_params.t option;
        (** The source instance params to use to create this instance template. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?description:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?properties:Instance_properties.t ->
    ?region:string ->
    ?self_link:string ->
    ?source_instance:string ->
    ?source_instance_params:Source_instance_params.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Instance_template_list_warning_code *)
module Instance_template_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Instance_template_list_warning.t}.

@canonical Gcloud_compute_v1.Instance_template_list_warning_data_item *)
module Instance_template_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Instance_template_list_warning *)
module Instance_template_list_warning : sig
  type t = {
    code : Instance_template_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Instance_template_list_warning_data_item.t list option;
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
    ?code:Instance_template_list_warning_code.t ->
    ?data:Instance_template_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of instance templates.

@canonical Gcloud_compute_v1.Instance_template_list *)
module Instance_template_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Instance_template.t list option;
        (** A list of InstanceTemplate resources. *)
    kind : string option;
        (** Output only. \[Output Only\] The resource type, which is alwayscompute#instanceTemplatesListResponse for instance template lists. Default: [compute#instanceTemplateList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Instance_template_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Instance_template.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Instance_template_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

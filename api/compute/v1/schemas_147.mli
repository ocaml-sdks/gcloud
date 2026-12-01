(** Schemas (part 147): see {!Gcloud_compute_v1}. *)

(**/**)

module Reservation = Schemas_148.Reservation

(**/**)

(** The category of the commitment; specifies whether the commitment is for hardware or software resources. Category MACHINE specifies that you are committing to hardware machine resources such asVCPU or MEMORY, listed in resources. Category LICENSE specifies that you are committing to software licenses, listed in licenseResources. Note that if you specify MACHINE commitments, then you must also specify a type to indicate the machine series of the hardware resource that you are committing to.

@canonical Gcloud_compute_v1.Commitment_category *)
module Commitment_category : sig
  type t =
    | CATEGORY_UNSPECIFIED
    | LICENSE
    | MACHINE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Commitment for a particular license resource.

@canonical Gcloud_compute_v1.License_resource_commitment *)
module License_resource_commitment : sig
  type t = {
    amount : int64 option;  (** The number of licenses you plan to purchase. *)
    cores_per_license : string option;  (** The number of cores per license. *)
    license : string option;  (** The applicable license URI. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?amount:int64 -> ?cores_per_license:string -> ?license:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Additional commitment params.

@canonical Gcloud_compute_v1.Commitment_params *)
module Commitment_params : sig
  type t = {
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the commitment. \
           Tag keys and values have the same definition as resource manager \
           tags. Keys and values can be either in numeric format, such as \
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

(** The minimum time duration that you commit to purchasing resources. The plan that you choose determines the preset term length of the commitment (which is 1 year or 3 years) and affects the discount rate that you receive for your resources. Committing to a longer time duration typically gives you a higher discount rate. The supported values for this field are TWELVE_MONTH (1 year), andTHIRTY_SIX_MONTH (3 years).

@canonical Gcloud_compute_v1.Commitment_plan *)
module Commitment_plan : sig
  type t =
    | INVALID
    | THIRTY_SIX_MONTH
    | TWELVE_MONTH
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] Contains output only fields.

@canonical Gcloud_compute_v1.Commitment_resource_status *)
module Commitment_resource_status : sig
  type t = {
    custom_term_eligibility_end_timestamp : string option;
        (** Output only. \[Output Only\] Indicates the end time of customer's eligibility to send custom term requests in RFC3339 text format. Term extension requests that (not the end time in the request) after this time will be rejected. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?custom_term_eligibility_end_timestamp:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The type of hardware resource that you want to specify. You can specify any of the following values:

{ul
{- VCPU}
{- MEMORY}
{- LOCAL_SSD}
{- ACCELERATOR}}

Specify as a separate entry in the list for each individual resource type.

@canonical Gcloud_compute_v1.Resource_commitment_type *)
module Resource_commitment_type : sig
  type t =
    | ACCELERATOR
    | LOCAL_SSD
    | MEMORY
    | UNSPECIFIED
    | VCPU
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Commitment for a particular hardware resource (a commitment is composed of one or more of these).

@canonical Gcloud_compute_v1.Resource_commitment *)
module Resource_commitment : sig
  type t = {
    accelerator_type : string option;
        (** Name of the accelerator type or GPU resource. Specify this field only when the type of hardware resource is ACCELERATOR. *)
    amount : int64 option;
        (** The quantity of the hardware resource that you want to commit to purchasing (in a type-dependent unit).

{ul
{- For vCPUs, you must specify an integer value.}
{- For memory, you specify the amount of MB that you want. The value you specify must be a multiple of 256 MB, with up to 6.5 GB of memory per every vCPU.}
{- For GPUs, you must specify an integer value.}
{- For Local SSD disks, you must specify the amount in GB. The size of a single Local SSD disk is 375 GB.}} *)
    type_ : Resource_commitment_type.t option;
        (** The type of hardware resource that you want to specify. You can specify any of the following values:

{ul
{- VCPU}
{- MEMORY}
{- LOCAL_SSD}
{- ACCELERATOR}}

Specify as a separate entry in the list for each individual resource type. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerator_type:string ->
    ?amount:int64 ->
    ?type_:Resource_commitment_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] Status of the commitment with regards to eventual expiration (each commitment has an end date defined). Status can be one of the following values: NOT_YET_ACTIVE, ACTIVE, orEXPIRED.

@canonical Gcloud_compute_v1.Commitment_status *)
module Commitment_status : sig
  type t =
    | ACTIVE
    | CANCELLED
        (** Deprecate CANCELED status. Will use separate status to differentiate cancel by mergeCud or manual cancellation. *)
    | CREATING
    | EXPIRED
    | NOT_YET_ACTIVE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The type of commitment; specifies the machine series for which you want to commit to purchasing resources. The choice of machine series affects the discount rate and the eligible resource types.

The type must be one of the following:ACCELERATOR_OPTIMIZED, ACCELERATOR_OPTIMIZED_A3,ACCELERATOR_OPTIMIZED_A3_MEGA,COMPUTE_OPTIMIZED, COMPUTE_OPTIMIZED_C2D, COMPUTE_OPTIMIZED_C3, COMPUTE_OPTIMIZED_C3D,COMPUTE_OPTIMIZED_H3, GENERAL_PURPOSE,GENERAL_PURPOSE_C4, GENERAL_PURPOSE_E2,GENERAL_PURPOSE_N2, GENERAL_PURPOSE_N2D,GENERAL_PURPOSE_N4, GENERAL_PURPOSE_T2D,GRAPHICS_OPTIMIZED, GRAPHICS_OPTIMIZED_G4,GRAPHICS_OPTIMIZED_G4_VGPU,MEMORY_OPTIMIZED, MEMORY_OPTIMIZED_M3,MEMORY_OPTIMIZED_X4, STORAGE_OPTIMIZED_Z3,STORAGE_OPTIMIZED_Z4DS, STORAGE_OPTIMIZED_Z4DH,STORAGE_OPTIMIZED_Z4D4T,STORAGE_OPTIMIZED_Z4M. For example, type MEMORY_OPTIMIZED specifies a commitment that applies only to eligible resources of memory optimized M1 and M2 machine series. Type GENERAL_PURPOSE specifies a commitment that applies only to eligible resources of general purpose N1 machine series.

@canonical Gcloud_compute_v1.Commitment_type *)
module Commitment_type : sig
  type t =
    | ACCELERATOR_OPTIMIZED
    | ACCELERATOR_OPTIMIZED_A3
    | ACCELERATOR_OPTIMIZED_A3_MEGA
    | ACCELERATOR_OPTIMIZED_A3_ULTRA
    | ACCELERATOR_OPTIMIZED_A4
    | COMPUTE_OPTIMIZED
    | COMPUTE_OPTIMIZED_C2D
    | COMPUTE_OPTIMIZED_C3
    | COMPUTE_OPTIMIZED_C3D
    | COMPUTE_OPTIMIZED_H3
    | COMPUTE_OPTIMIZED_H4D
    | COMPUTE_OPTIMIZED_H4D_3TB
        (** CUD bucket for COMPUTE_OPTIMIZED_H4D_3TB machines. *)
    | GENERAL_PURPOSE
    | GENERAL_PURPOSE_C4
    | GENERAL_PURPOSE_C4A
    | GENERAL_PURPOSE_C4D
    | GENERAL_PURPOSE_E2
    | GENERAL_PURPOSE_N2
    | GENERAL_PURPOSE_N2D
    | GENERAL_PURPOSE_N4
    | GENERAL_PURPOSE_N4A
    | GENERAL_PURPOSE_N4D
    | GENERAL_PURPOSE_T2D
    | GRAPHICS_OPTIMIZED
    | GRAPHICS_OPTIMIZED_G4
    | GRAPHICS_OPTIMIZED_G4_VGPU
    | MEMORY_OPTIMIZED
    | MEMORY_OPTIMIZED_M3
    | MEMORY_OPTIMIZED_M4
    | MEMORY_OPTIMIZED_M4N
        (** CUD bucket for M4N machines with less than 6TB of memory. *)
    | MEMORY_OPTIMIZED_M4N_6TB
        (** CUD bucket for M4N machines with 6TB of memory. *)
    | MEMORY_OPTIMIZED_M4_6TB
    | MEMORY_OPTIMIZED_X4_1440_24T
        (** CUD bucket for X4 machine with 1440 vCPUs and 24TB of memory. *)
    | MEMORY_OPTIMIZED_X4_16TB
    | MEMORY_OPTIMIZED_X4_1920_32T
        (** CUD bucket for X4 machine with 1920 vCPUs and 32TB of memory. *)
    | MEMORY_OPTIMIZED_X4_24TB
    | MEMORY_OPTIMIZED_X4_32TB
    | MEMORY_OPTIMIZED_X4_480_6T
        (** CUD bucket for X4 machine with 480 vCPUs and 6TB of memory. *)
    | MEMORY_OPTIMIZED_X4_480_8T
        (** CUD bucket for X4 machine with 480 vCPUs and 8TB of memory. *)
    | MEMORY_OPTIMIZED_X4_960_12T
        (** CUD bucket for X4 machine with 960 vCPUs and 12TB of memory. *)
    | MEMORY_OPTIMIZED_X4_960_16T
        (** CUD bucket for X4 machine with 960 vCPUs and 16TB of memory. *)
    | MEMORY_OPTIMIZED_X5_1376_24T
        (** CUD bucket for X5 machine with 1376 vCPUs and 24TB of memory. *)
    | MEMORY_OPTIMIZED_X5_1376_32T
        (** CUD bucket for X5 machine with 1376 vCPUs and 32TB of memory. *)
    | MEMORY_OPTIMIZED_X5_2064_48T
        (** CUD bucket for X5 machine with 2064 vCPUs and 48TB of memory. *)
    | MEMORY_OPTIMIZED_X5_688_12T
        (** CUD bucket for X5 machine with 688 vCPUs and 12TB of memory. *)
    | MEMORY_OPTIMIZED_X5_688_16T
        (** CUD bucket for X5 machine with 688 vCPUs and 16TB of memory. *)
    | NETWORK_OPTIMIZED_C4N  (** CUD bucket for C4N (dual Diorite) machines. *)
    | NETWORK_OPTIMIZED_U4C
        (** CUD bucket for NETWORK_OPTIMIZED_U4C machines. *)
    | NETWORK_OPTIMIZED_U4P
        (** CUD bucket for NETWORK_OPTIMIZED_U4P machines. *)
    | NETWORK_OPTIMIZED_U4S
        (** CUD bucket for NETWORK_OPTIMIZED_U4S machines. *)
    | STORAGE_OPTIMIZED_Z3
    | STORAGE_OPTIMIZED_Z4D4T  (** CUD bucket for Z4D-4T machines. *)
    | STORAGE_OPTIMIZED_Z4DH  (** CUD bucket for Z4DH machines. *)
    | STORAGE_OPTIMIZED_Z4DS  (** CUD bucket for Z4DS machines. *)
    | STORAGE_OPTIMIZED_Z4M  (** CUD bucket for Z4M (bare metal) machines. *)
    | TYPE_UNSPECIFIED
        (** Note for internal users: When adding a new enum Type for v1, make sure to also add it in the comment for the [optional Type type] definition. This ensures that the public documentation displays the new enum Type. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a regional resource-based commitment resource.

Creating this commitment resource means that you are purchasing a resource-based committed use contract, with an explicit start and end time. You can purchase resource-based commitments for both hardware and software resources. For more information, read Resource-based committed use discounts

@canonical Gcloud_compute_v1.Commitment *)
module Commitment : sig
  type t = {
    auto_renew : bool option;
        (** Specifies whether to automatically renew the commitment at the end of its current term. The default value is false. If you set the field to true, each time your commitment reaches the end of its term, Compute Engine automatically renews it for another term. You can update this field anytime before the commitment expires. For example, if the commitment is set to expire at 12 AM UTC-8 on January 3, 2027, you can update this field until 11:59 PM UTC-8 on January 2, 2027. *)
    category : Commitment_category.t option;
        (** The category of the commitment; specifies whether the commitment is for hardware or software resources. Category MACHINE specifies that you are committing to hardware machine resources such asVCPU or MEMORY, listed in resources. Category LICENSE specifies that you are committing to software licenses, listed in licenseResources. Note that if you specify MACHINE commitments, then you must also specify a type to indicate the machine series of the hardware resource that you are committing to. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    custom_end_timestamp : string option;
        (** \[Input Only\] Optional, specifies the requested commitment end time inRFC3339 text format. Use this option when the desired commitment's end date is later than the start date + term duration. *)
    description : string option;
        (** An optional description of the commitment. You can provide this property when you create the resource. *)
    end_timestamp : string option;
        (** Output only. \[Output Only\] Commitment end time inRFC3339 text format. *)
    existing_reservations : string list option;
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#commitment for commitments. Default: [compute#commitment]. *)
    license_resource : License_resource_commitment.t option;
        (** The license specification required as part of a license commitment. *)
    merge_source_commitments : string list option;
        (** The list of source commitments that you are merging to create the new merged commitment. For more information, see Merging commitments. *)
    name : string option;
        (** Name of the commitment. You must specify a name when you purchase the commitment. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    params : Commitment_params.t option;
        (** Input only. Additional params passed with the request, but not persisted as part of resource payload. *)
    plan : Commitment_plan.t option;
        (** The minimum time duration that you commit to purchasing resources. The plan that you choose determines the preset term length of the commitment (which is 1 year or 3 years) and affects the discount rate that you receive for your resources. Committing to a longer time duration typically gives you a higher discount rate. The supported values for this field are TWELVE_MONTH (1 year), andTHIRTY_SIX_MONTH (3 years). *)
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the commitment and committed resources are located. *)
    reservations : Reservation.t list option;
        (** The list of new reservations that you want to create and attach to this commitment.

You must attach reservations to your commitment if your commitment specifies any GPUs or Local SSD disks. For more information, see Attach reservations to resource-based commitments.

Specify this property only if you want to create new reservations to attach. To attach existing reservations, specify theexistingReservations property instead. *)
    resource_status : Commitment_resource_status.t option;
        (** Output only. \[Output Only\] Status information for Commitment resource. *)
    resources : Resource_commitment.t list option;
        (** The list of all the hardware resources, with their types and amounts, that you want to commit to. Specify as a separate entry in the list for each individual resource type. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    split_source_commitment : string option;
        (** The source commitment from which you are transferring resources to create the new split commitment. For more information, see Split commitments. *)
    start_timestamp : string option;
        (** Output only. \[Output Only\] Commitment start time inRFC3339 text format. *)
    status : Commitment_status.t option;
        (** Output only. \[Output Only\] Status of the commitment with regards to eventual expiration (each commitment has an end date defined). Status can be one of the following values: NOT_YET_ACTIVE, ACTIVE, orEXPIRED. *)
    status_message : string option;
        (** Output only. \[Output Only\] An optional, human-readable explanation of the status. *)
    type_ : Commitment_type.t option;
        (** The type of commitment; specifies the machine series for which you want to commit to purchasing resources. The choice of machine series affects the discount rate and the eligible resource types.

The type must be one of the following:ACCELERATOR_OPTIMIZED, ACCELERATOR_OPTIMIZED_A3,ACCELERATOR_OPTIMIZED_A3_MEGA,COMPUTE_OPTIMIZED, COMPUTE_OPTIMIZED_C2D, COMPUTE_OPTIMIZED_C3, COMPUTE_OPTIMIZED_C3D,COMPUTE_OPTIMIZED_H3, GENERAL_PURPOSE,GENERAL_PURPOSE_C4, GENERAL_PURPOSE_E2,GENERAL_PURPOSE_N2, GENERAL_PURPOSE_N2D,GENERAL_PURPOSE_N4, GENERAL_PURPOSE_T2D,GRAPHICS_OPTIMIZED, GRAPHICS_OPTIMIZED_G4,GRAPHICS_OPTIMIZED_G4_VGPU,MEMORY_OPTIMIZED, MEMORY_OPTIMIZED_M3,MEMORY_OPTIMIZED_X4, STORAGE_OPTIMIZED_Z3,STORAGE_OPTIMIZED_Z4DS, STORAGE_OPTIMIZED_Z4DH,STORAGE_OPTIMIZED_Z4D4T,STORAGE_OPTIMIZED_Z4M. For example, type MEMORY_OPTIMIZED specifies a commitment that applies only to eligible resources of memory optimized M1 and M2 machine series. Type GENERAL_PURPOSE specifies a commitment that applies only to eligible resources of general purpose N1 machine series. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_renew:bool ->
    ?category:Commitment_category.t ->
    ?creation_timestamp:string ->
    ?custom_end_timestamp:string ->
    ?description:string ->
    ?end_timestamp:string ->
    ?existing_reservations:string list ->
    ?id:int64 ->
    ?kind:string ->
    ?license_resource:License_resource_commitment.t ->
    ?merge_source_commitments:string list ->
    ?name:string ->
    ?params:Commitment_params.t ->
    ?plan:Commitment_plan.t ->
    ?region:string ->
    ?reservations:Reservation.t list ->
    ?resource_status:Commitment_resource_status.t ->
    ?resources:Resource_commitment.t list ->
    ?self_link:string ->
    ?split_source_commitment:string ->
    ?start_timestamp:string ->
    ?status:Commitment_status.t ->
    ?status_message:string ->
    ?type_:Commitment_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Commitments_scoped_list_warning_code *)
module Commitments_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Commitments_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Commitments_scoped_list_warning_data_item *)
module Commitments_scoped_list_warning_data_item : sig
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

(** \[Output Only\] Informational warning which replaces the list of commitments when the list is empty.

@canonical Gcloud_compute_v1.Commitments_scoped_list_warning *)
module Commitments_scoped_list_warning : sig
  type t = {
    code : Commitments_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Commitments_scoped_list_warning_data_item.t list option;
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
    ?code:Commitments_scoped_list_warning_code.t ->
    ?data:Commitments_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Commitment_aggregated_list.t}.

@canonical Gcloud_compute_v1.Commitments_scoped_list *)
module Commitments_scoped_list : sig
  type t = {
    commitments : Commitment.t list option;
        (** \[Output Only\] The list of commitments contained in this scope. *)
    warning : Commitments_scoped_list_warning.t option;
        (** \[Output Only\] Informational warning which replaces the list of commitments when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?commitments:Commitment.t list ->
    ?warning:Commitments_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Commitment_aggregated_list_warning_code *)
module Commitment_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Commitment_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Commitment_aggregated_list_warning_data_item *)
module Commitment_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Commitment_aggregated_list_warning *)
module Commitment_aggregated_list_warning : sig
  type t = {
    code : Commitment_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Commitment_aggregated_list_warning_data_item.t list option;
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
    ?code:Commitment_aggregated_list_warning_code.t ->
    ?data:Commitment_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Commitment_aggregated_list *)
module Commitment_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Commitments_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of CommitmentsScopedList resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#commitmentAggregatedList for aggregated lists of commitments. Default: [compute#commitmentAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Commitment_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Commitments_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Commitment_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Commitment_list_warning_code *)
module Commitment_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Commitment_list_warning.t}.

@canonical Gcloud_compute_v1.Commitment_list_warning_data_item *)
module Commitment_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Commitment_list_warning *)
module Commitment_list_warning : sig
  type t = {
    code : Commitment_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Commitment_list_warning_data_item.t list option;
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
    ?code:Commitment_list_warning_code.t ->
    ?data:Commitment_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of Commitment resources.

@canonical Gcloud_compute_v1.Commitment_list *)
module Commitment_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Commitment.t list option;  (** A list of Commitment resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#commitmentList for lists of commitments. Default: [compute#commitmentList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Commitment_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Commitment.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Commitment_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

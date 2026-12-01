(** Schemas (part 15): see {!Gcloud_compute_v1}. *)

(** The location scope of the rollout plan. If not specified, the location scope is considered as ZONAL.

@canonical Gcloud_compute_v1.Rollout_plan_location_scope *)
module Rollout_plan_location_scope : sig
  type t =
    | LOCATION_SCOPE_UNSPECIFIED  (** Unspecified value. Considered as ZONAL. *)
    | REGIONAL  (** Regional scope. *)
    | ZONAL  (** Zonal scope. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. Controls whether the delay should only be added between batches of projects corresponding to different locations, or also between batches of projects corresponding to the same location.

Must be set to DELIMITER_UNSPECIFIED if no delay is to be added.

@canonical Gcloud_compute_v1.Rollout_plan_wave_orchestration_options_delay_delimiter *)
module Rollout_plan_wave_orchestration_options_delay_delimiter : sig
  type t =
    | DELIMITER_BATCH
        (** The delay will also be added between batches of projects corresponding to the same location. *)
    | DELIMITER_LOCATION
        (** The delay will only be added between batches of projects corresponding to different locations. *)
    | DELIMITER_UNSPECIFIED
        (** No delay will be added between batches of projects. Processing will continue with the next batch as soon as the previous batch of LROs is done. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. Controls whether the specified duration is to be added at the end of each batch, or if the total processing time for each batch will be padded if needed to meet the specified duration.

Must be set to TYPE_UNSPECIFIED if no delay is to be added.

@canonical Gcloud_compute_v1.Rollout_plan_wave_orchestration_options_delay_type *)
module Rollout_plan_wave_orchestration_options_delay_type : sig
  type t =
    | TYPE_MINIMUM
        (** The total processing time for each batch of projects will be padded if needed to meet the specified delay duration. *)
    | TYPE_OFFSET
        (** The specified delay will directly be added after each batch of projects as specified by the delimiter. *)
    | TYPE_UNSPECIFIED
        (** No delay will be added between batches of projects. Processing will continue with the next batch as soon as the previous batch of LROs is done. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Options to control the delay, if any, between batches of projects.

@canonical Gcloud_compute_v1.Rollout_plan_wave_orchestration_options_delay *)
module Rollout_plan_wave_orchestration_options_delay : sig
  type t = {
    delimiter :
      Rollout_plan_wave_orchestration_options_delay_delimiter.t option;
        (** Optional. Controls whether the delay should only be added between batches of projects corresponding to different locations, or also between batches of projects corresponding to the same location.

Must be set to DELIMITER_UNSPECIFIED if no delay is to be added. *)
    duration : string option;
        (** Optional. The duration of the delay, if any, to be added between batches of projects. A zero duration corresponds to no delay. *)
    type_ : Rollout_plan_wave_orchestration_options_delay_type.t option;
        (** Optional. Controls whether the specified duration is to be added at the end of each batch, or if the total processing time for each batch will be padded if needed to meet the specified duration.

Must be set to TYPE_UNSPECIFIED if no delay is to be added. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?delimiter:Rollout_plan_wave_orchestration_options_delay_delimiter.t ->
    ?duration:string ->
    ?type_:Rollout_plan_wave_orchestration_options_delay_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Options to control the pace of orchestration of a wave. These options are required only if the resource being rolled out follows the Orchestrated pattern.

@canonical Gcloud_compute_v1.Rollout_plan_wave_orchestration_options *)
module Rollout_plan_wave_orchestration_options : sig
  type t = {
    delays : Rollout_plan_wave_orchestration_options_delay.t list option;
        (** Optional. Delays, if any, to be added between batches of projects. We allow multiple Delays to be specified, letting users set separate delays between batches of projects corresponding to different locations and batches of projects corresponding to the same location. *)
    max_concurrent_locations : int64 option;
        (** Optional. Maximum number of locations to be orchestrated in parallel. *)
    max_concurrent_resources_per_location : int64 option;
        (** Optional. Maximum number of resources to be orchestrated per location in parallel. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?delays:Rollout_plan_wave_orchestration_options_delay.t list ->
    ?max_concurrent_locations:int64 ->
    ?max_concurrent_resources_per_location:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Roll out to resources by location.

@canonical Gcloud_compute_v1.Rollout_plan_wave_selector_location_selector *)
module Rollout_plan_wave_selector_location_selector : sig
  type t = {
    included_locations : string list option;
        [@ocaml.doc "Optional. Example: \"us-central1-a\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?included_locations:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Roll out to resources by Cloud Resource Manager resource hierarchy nodes such as projects, folders, orgs.

@canonical Gcloud_compute_v1.Rollout_plan_wave_selector_resource_hierarchy_selector *)
module Rollout_plan_wave_selector_resource_hierarchy_selector : sig
  type t = {
    included_folders : string list option;
        [@ocaml.doc "Optional. Format: \"folders/\\{folder_id\\}\""]
    included_organizations : string list option;
        [@ocaml.doc "Optional. Format: \"organizations/\\{organization_id\\}\""]
    included_projects : string list option;
        [@ocaml.doc "Optional. Format: \"projects/\\{project_id\\}\""]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?included_folders:string list ->
    ?included_organizations:string list ->
    ?included_projects:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A selector which specifies what resource(s) are included in a given wave.

@canonical Gcloud_compute_v1.Rollout_plan_wave_selector *)
module Rollout_plan_wave_selector : sig
  type t = {
    location_selector : Rollout_plan_wave_selector_location_selector.t option;
        (** Optional. Roll out to resources by Cloud locations. *)
    resource_hierarchy_selector :
      Rollout_plan_wave_selector_resource_hierarchy_selector.t option;
        (** Optional. Roll out to resources by Cloud Resource Manager resource hierarchy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?location_selector:Rollout_plan_wave_selector_location_selector.t ->
    ?resource_hierarchy_selector:
      Rollout_plan_wave_selector_resource_hierarchy_selector.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

module Rollout_plan_wave_validation_time_based_validation_metadata : sig
  type t = {
    wait_duration : string option;
        (** Optional. The duration that the system waits in between waves. This wait starts after all changes in the wave are rolled out. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?wait_duration:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Metadata required if type = \"time\".\n\n\
   @canonical \
   Gcloud_compute_v1.Rollout_plan_wave_validation_time_based_validation_metadata"]

(** The validation to be performed before progressing to the next wave.

@canonical Gcloud_compute_v1.Rollout_plan_wave_validation *)
module Rollout_plan_wave_validation : sig
  type t = {
    time_based_validation_metadata :
      Rollout_plan_wave_validation_time_based_validation_metadata.t option;
        [@ocaml.doc "Optional. Metadata required if type = \"time\"."]
    type_ : string option;
        [@ocaml.doc
          "Required. The type of the validation. If a type of validation is \
           associated with a metadata object, the appropriate metadata field \
           mapping to the validation type must be provided in the validation \
           message. Possible values are in quotes below alongside an \
           explanation: \"manual\": The system waits for an end-user approval \
           API before progressing to the next wave. \"time\": The system waits \
           for a user specified duration before progressing to the next wave. \
           TimeBasedValidation must be provided."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?time_based_validation_metadata:
      Rollout_plan_wave_validation_time_based_validation_metadata.t ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A single wave in a rollout plan.

@canonical Gcloud_compute_v1.Rollout_plan_wave *)
module Rollout_plan_wave : sig
  type t = {
    display_name : string option;
        (** Optional. The display name of this wave of the rollout plan. *)
    number : int64 option;  (** Output only. The wave number. *)
    orchestration_options : Rollout_plan_wave_orchestration_options.t option;
        (** Optional. The orchestration options for this wave. *)
    selectors : Rollout_plan_wave_selector.t list option;
        (** Required. The selectors for this wave. There is a logical AND between each selector defined in a wave, so a resource must satisfy the criteria of {e all} the specified selectors to be in scope for the wave. *)
    validation : Rollout_plan_wave_validation.t option;
        (** Required. The validation to be performed at the end of this wave. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?display_name:string ->
    ?number:int64 ->
    ?orchestration_options:Rollout_plan_wave_orchestration_options.t ->
    ?selectors:Rollout_plan_wave_selector.t list ->
    ?validation:Rollout_plan_wave_validation.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

module Rollout_plan : sig
  type t = {
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#rolloutPlan for rolloutPlans. Default: [compute#rolloutPlan]. *)
    location_scope : Rollout_plan_location_scope.t option;
        (** The location scope of the rollout plan. If not specified, the location scope is considered as ZONAL. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource's resource id. *)
    waves : Rollout_plan_wave.t list option;
        (** Required. The waves included in this rollout plan. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?description:string ->
    ?id:int64 ->
    ?kind:string ->
    ?location_scope:Rollout_plan_location_scope.t ->
    ?name:string ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?waves:Rollout_plan_wave.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "RolloutPlan resource.\n\n\
   A RolloutPlan is the customer-defined strategy to divide a large-scale \
   change into smaller increments, referred to as \"waves\". Each wave targets \
   a specific portion of the overall affected area and defines criteria that \
   must be met before progressing to the subsequent wave.\n\n\
   @canonical Gcloud_compute_v1.Rollout_plan"]

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Rollout_plans_list_response_warning_code *)
module Rollout_plans_list_response_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Rollout_plans_list_response_warning.t}.

@canonical Gcloud_compute_v1.Rollout_plans_list_response_warning_data_item *)
module Rollout_plans_list_response_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Rollout_plans_list_response_warning *)
module Rollout_plans_list_response_warning : sig
  type t = {
    code : Rollout_plans_list_response_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Rollout_plans_list_response_warning_data_item.t list option;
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
    ?code:Rollout_plans_list_response_warning_code.t ->
    ?data:Rollout_plans_list_response_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of RolloutPlan resources.

@canonical Gcloud_compute_v1.Rollout_plans_list_response *)
module Rollout_plans_list_response : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Rollout_plan.t list option;  (** A list of RolloutPlan resources. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. end_interface: MixerListResponseWithEtagBuilder *)
    warning : Rollout_plans_list_response_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Rollout_plan.t list ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Rollout_plans_list_response_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

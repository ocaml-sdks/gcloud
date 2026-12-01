(** Schemas (part 138): see {!Gcloud_compute_v1}. *)

(** Represents a whole or partial calendar date, such as a birthday. The time of day and time zone are either specified elsewhere or are insignificant. The date is relative to the Gregorian Calendar. This can represent one of the following:

{ul
{- A full date, with non-zero year, month, and day values.}
{- A month and day, with a zero year (for example, an anniversary).}
{- A year on its own, with a zero month and a zero day.}
{- A year and month, with a zero day (for example, a credit card expiration date).}}

Related types:

{ul
{- google.type.TimeOfDay}
{- google.type.DateTime}
{- google.protobuf.Timestamp}}

@canonical Gcloud_compute_v1.Date *)
module Date : sig
  type t = {
    day : int option;
        (** Day of a month. Must be from 1 to 31 and valid for the year and month, or 0 to specify a year by itself or a year and month where the day isn't significant. *)
    month : int option;
        (** Month of a year. Must be from 1 to 12, or 0 to specify a year without a month and day. *)
    year : int option;
        (** Year of the date. Must be from 1 to 9999, or 0 to specify a date without a year. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?day:int -> ?month:int -> ?year:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies whether the feature is enabled or disabled.

@canonical Gcloud_compute_v1.Preview_feature_activation_status *)
module Preview_feature_activation_status : sig
  type t =
    | ACTIVATION_STATE_UNSPECIFIED
    | DISABLED
    | ENABLED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Predefined rollout plan.

@canonical Gcloud_compute_v1.Preview_feature_rollout_operation_rollout_input_predefined_rollout_plan *)
module Preview_feature_rollout_operation_rollout_input_predefined_rollout_plan : sig
  type t =
    | ROLLOUT_PLAN_FAST_ROLLOUT
    | ROLLOUT_PLAN_TWO_DAY_ROLLOUT
    | ROLLOUT_PLAN_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents the input for the rollout operation.

@canonical Gcloud_compute_v1.Preview_feature_rollout_operation_rollout_input *)
module Preview_feature_rollout_operation_rollout_input : sig
  type t = {
    name : string option;
        (** The name of the rollout plan Ex. organizations//locations/global/rolloutPlans/ Ex. folders//locations/global/rolloutPlans/ Ex. projects//locations/global/rolloutPlans/. *)
    predefined_rollout_plan :
      Preview_feature_rollout_operation_rollout_input_predefined_rollout_plan.t
      option;
        (** Predefined rollout plan. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string ->
    ?predefined_rollout_plan:
      Preview_feature_rollout_operation_rollout_input_predefined_rollout_plan.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents the rollout operation

@canonical Gcloud_compute_v1.Preview_feature_rollout_operation *)
module Preview_feature_rollout_operation : sig
  type t = {
    rollout_input : Preview_feature_rollout_operation_rollout_input.t option;
        (** Input only. The input for the rollout operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?rollout_input:Preview_feature_rollout_operation_rollout_input.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The stage of the feature.

@canonical Gcloud_compute_v1.Preview_feature_status_release_status_stage *)
module Preview_feature_status_release_status_stage : sig
  type t =
    | DEPRECATED
    | GA
    | PREVIEW
    | STAGE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] The release status of the feature.

@canonical Gcloud_compute_v1.Preview_feature_status_release_status *)
module Preview_feature_status_release_status : sig
  type t = {
    stage : Preview_feature_status_release_status_stage.t option;
        (** Output only. \[Output Only\] The stage of the feature. *)
    update_date : Date.t option;
        (** Output only. The last date when a feature transitioned between ReleaseStatuses. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?stage:Preview_feature_status_release_status_stage.t ->
    ?update_date:Date.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The status of the feature.

@canonical Gcloud_compute_v1.Preview_feature_status *)
module Preview_feature_status : sig
  type t = {
    description : string option;
        (** Output only. \[Output Only\] The description of the feature. *)
    help_link : string option;
        (** Output only. \[Output Only\] Link to the public documentation for the feature. *)
    release_status : Preview_feature_status_release_status.t option;
        (** \[Output Only\] The release status of the feature. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?help_link:string ->
    ?release_status:Preview_feature_status_release_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a single Google Compute Engine preview feature.

@canonical Gcloud_compute_v1.Preview_feature *)
module Preview_feature : sig
  type t = {
    activation_status : Preview_feature_activation_status.t option;
        (** Specifies whether the feature is enabled or disabled. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** Output only. \[Output Only\] Description of the feature. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        [@ocaml.doc
          "Output only. \\[Output only\\] The type of the feature. Always \
           \"compute#previewFeature\" for preview features. Default: \
           [compute#previewFeature]."]
    name : string option;  (** Name of the feature. *)
    rollout_operation : Preview_feature_rollout_operation.t option;
        (** Rollout operation of the feature. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    status : Preview_feature_status.t option;
        (** Output only. \[Output only\] Status of the feature. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?activation_status:Preview_feature_activation_status.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?rollout_operation:Preview_feature_rollout_operation.t ->
    ?self_link:string ->
    ?status:Preview_feature_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Preview_feature_list_warning_code *)
module Preview_feature_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Preview_feature_list_warning.t}.

@canonical Gcloud_compute_v1.Preview_feature_list_warning_data_item *)
module Preview_feature_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Preview_feature_list_warning *)
module Preview_feature_list_warning : sig
  type t = {
    code : Preview_feature_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Preview_feature_list_warning_data_item.t list option;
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
    ?code:Preview_feature_list_warning_code.t ->
    ?data:Preview_feature_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Preview_feature_list *)
module Preview_feature_list : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Preview_feature.t list option;
        (** A list of PreviewFeature resources. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. end_interface: MixerListResponseWithEtagBuilder *)
    warning : Preview_feature_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Preview_feature.t list ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Preview_feature_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

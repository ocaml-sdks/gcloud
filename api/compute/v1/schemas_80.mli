(** Schemas (part 80): see {!Gcloud_compute_v1}. *)

(**/**)

module Fixed_or_percent = Schemas_79.Fixed_or_percent

(**/**)

(** Indicates whether predictive autoscaling based on CPU metric is enabled. Valid values are:

{ul
{- NONE (default). No predictive method is used. The autoscaler scales the group to meet current demand based on real-time metrics.}
{- OPTIMIZE_AVAILABILITY. Predictive autoscaling improves availability by monitoring daily and weekly load patterns and scaling out ahead of anticipated demand.}}

@canonical Gcloud_compute_v1.Autoscaling_policy_cpu_utilization_predictive_method *)
module Autoscaling_policy_cpu_utilization_predictive_method : sig
  type t =
    | NONE
        (** No predictive method is used. The autoscaler scales the group to meet current demand based on real-time metrics *)
    | OPTIMIZE_AVAILABILITY
        (** Predictive autoscaling improves availability by monitoring daily and weekly load patterns and scaling out ahead of anticipated demand. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** CPU utilization policy.

@canonical Gcloud_compute_v1.Autoscaling_policy_cpu_utilization *)
module Autoscaling_policy_cpu_utilization : sig
  type t = {
    predictive_method :
      Autoscaling_policy_cpu_utilization_predictive_method.t option;
        (** Indicates whether predictive autoscaling based on CPU metric is enabled. Valid values are:

{ul
{- NONE (default). No predictive method is used. The autoscaler scales the group to meet current demand based on real-time metrics.}
{- OPTIMIZE_AVAILABILITY. Predictive autoscaling improves availability by monitoring daily and weekly load patterns and scaling out ahead of anticipated demand.}} *)
    utilization_target : float option;
        (** The target CPU utilization that the autoscaler maintains. Must be a float value in the range (0, 1\]. If not specified, the default is0.6.

If the CPU level is below the target utilization, the autoscaler scales in the number of instances until it reaches the minimum number of instances you specified or until the average CPU of your instances reaches the target utilization.

If the average CPU is above the target utilization, the autoscaler scales out until it reaches the maximum number of instances you specified or until the average utilization reaches the target utilization. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?predictive_method:Autoscaling_policy_cpu_utilization_predictive_method.t ->
    ?utilization_target:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Defines how target utilization value is expressed for a Stackdriver Monitoring metric. Either GAUGE,DELTA_PER_SECOND, or DELTA_PER_MINUTE.

@canonical Gcloud_compute_v1.Autoscaling_policy_custom_metric_utilization_utilization_target_type *)
module Autoscaling_policy_custom_metric_utilization_utilization_target_type : sig
  type t =
    | DELTA_PER_MINUTE
        (** Sets the utilization target value for a cumulative or delta metric, expressed as the rate of growth per minute. *)
    | DELTA_PER_SECOND
        (** Sets the utilization target value for a cumulative or delta metric, expressed as the rate of growth per second. *)
    | GAUGE
        (** Sets the utilization target value for a gauge metric. The autoscaler will collect the average utilization of the virtual machines from the last couple of minutes, and compare the value to the utilization target value to perform autoscaling. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Custom utilization metric policy.

@canonical Gcloud_compute_v1.Autoscaling_policy_custom_metric_utilization *)
module Autoscaling_policy_custom_metric_utilization : sig
  type t = {
    filter : string option;
        (** A filter string, compatible with a Stackdriver Monitoringfilter string forTimeSeries.list API call. This filter is used to select a specific TimeSeries for the purpose of autoscaling and to determine whether the metric is exporting per-instance or per-group data.

For the filter to be valid for autoscaling purposes, the following rules apply:

{[
- You can only use the AND operator for joining
   selectors.
- You can only use direct equality comparison operator
   (=) without any functions for each selector.
- You can specify the metric in both the filter string and in the
   metric field. However, if specified in both places, the metric must
   be identical.
- The monitored resource type
   determines what kind of values are expected for the metric. If it is
   a gce_instance, the autoscaler expects the metric to
   include a separate TimeSeries for each instance in a group. In such a
   case, you cannot filter on resource labels.
]}

If the resource type is any other value, the autoscaler expects this metric to contain values that apply to the entire autoscaled instance group and resource label filtering can be performed to point autoscaler at the correct TimeSeries to scale upon. This is called a {e per-group metric} for the purpose of autoscaling.

{[
   If not specified, the type defaults to
   gce_instance.
]}

Try to provide a filter that is selective enough to pick just one TimeSeries for the autoscaled group or for each of the instances (if you are using gce_instance resource type). If multiple TimeSeries are returned upon the query execution, the autoscaler will sum their respective values to obtain its scaling value. *)
    metric : string option;
        (** The identifier (type) of the Stackdriver Monitoring metric. The metric cannot have negative values.

The metric must have a value type of INT64 orDOUBLE. *)
    single_instance_assignment : float option;
        (** If scaling is based on a per-group metric value that represents the total amount of work to be done or resource usage, set this value to an amount assigned for a single instance of the scaled group. Autoscaler keeps the number of instances proportional to the value of this metric. The metric itself does not change value due to group resizing.

A good metric to use with the target is for examplepubsub.googleapis.com/subscription/num_undelivered_messages or a custom metric exporting the total number of requests coming to your instances.

A bad example would be a metric exporting an average or median latency, since this value can't include a chunk assignable to a single instance, it could be better used with utilization_target instead. *)
    utilization_target : float option;
        (** The target value of the metric that autoscaler maintains. This must be a positive value. A utilization metric scales number of virtual machines handling requests to increase or decrease proportionally to the metric.

For example, a good metric to use as a utilization_target ishttps://www.googleapis.com/compute/v1/instance/network/received_bytes_count. The autoscaler works to keep this value constant for each of the instances. *)
    utilization_target_type :
      Autoscaling_policy_custom_metric_utilization_utilization_target_type.t
      option;
        (** Defines how target utilization value is expressed for a Stackdriver Monitoring metric. Either GAUGE,DELTA_PER_SECOND, or DELTA_PER_MINUTE. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?filter:string ->
    ?metric:string ->
    ?single_instance_assignment:float ->
    ?utilization_target:float ->
    ?utilization_target_type:
      Autoscaling_policy_custom_metric_utilization_utilization_target_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration parameters of autoscaling based on load balancing.

@canonical Gcloud_compute_v1.Autoscaling_policy_load_balancing_utilization *)
module Autoscaling_policy_load_balancing_utilization : sig
  type t = {
    utilization_target : float option;
        (** Fraction of backend capacity utilization (set in HTTP(S) load balancing configuration) that the autoscaler maintains. Must be a positive float value. If not defined, the default is 0.8. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?utilization_target:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

module Autoscaling_policy_mode : sig
  type t =
    | OFF
        (** Do not automatically scale the MIG in or out. The recommended_size field contains the size of MIG that would be set if the actuation mode was enabled. *)
    | ON  (** Automatically scale the MIG in and out according to the policy. *)
    | ONLY_SCALE_OUT
        (** Automatically create VMs according to the policy, but do not scale the MIG in. *)
    | ONLY_UP
        (** Automatically create VMs according to the policy, but do not scale the MIG in. It's recommended to use ONLY_SCALE_OUT instead of ONLY_UP. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "Defines the operating mode for this policy. The following modes are \
   available:\n\n\
   {ul\n\
   {- OFF: Disables the autoscaler but maintains its configuration.}\n\
   {- ONLY_SCALE_OUT: Restricts the autoscaler to add VM instances only.}\n\
   {- ON: Enables all autoscaler activities according to its policy.}}\n\n\
   For more information, see \"Turning off or restricting an autoscaler\"\n\n\
   @canonical Gcloud_compute_v1.Autoscaling_policy_mode"]

(** Configuration that allows for slower scale in so that even if Autoscaler recommends an abrupt scale in of a MIG, it will be throttled as specified by the parameters below.

@canonical Gcloud_compute_v1.Autoscaling_policy_scale_in_control *)
module Autoscaling_policy_scale_in_control : sig
  type t = {
    max_scaled_in_replicas : Fixed_or_percent.t option;
        (** Maximum allowed number (or %) of VMs that can be deducted from the peak recommendation during the window autoscaler looks at when computing recommendations. Possibly all these VMs can be deleted at once so user service needs to be prepared to lose that many VMs in one step. *)
    time_window_sec : int option;
        (** How far back autoscaling looks when computing recommendations to include directives regarding slower scale in, as described above. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?max_scaled_in_replicas:Fixed_or_percent.t ->
    ?time_window_sec:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Scaling based on user-defined schedule. The message describes a single scaling schedule. A scaling schedule changes the minimum number of VM instances an autoscaler can recommend, which can trigger scaling out.

@canonical Gcloud_compute_v1.Autoscaling_policy_scaling_schedule *)
module Autoscaling_policy_scaling_schedule : sig
  type t = {
    description : string option;  (** A description of a scaling schedule. *)
    disabled : bool option;
        (** A boolean value that specifies whether a scaling schedule can influence autoscaler recommendations. If set to true, then a scaling schedule has no effect. This field is optional, and its value is false by default. *)
    duration_sec : int option;
        (** The duration of time intervals, in seconds, for which this scaling schedule is to run. The minimum allowed value is 300. This field is required. *)
    min_required_replicas : int option;
        (** The minimum number of VM instances that the autoscaler will recommend in time intervals starting according to schedule. This field is required. *)
    schedule : string option;
        (** The start timestamps of time intervals when this scaling schedule is to provide a scaling signal. This field uses the extended cron format (with an optional year field). The expression can describe a single timestamp if the optional year is set, in which case the scaling schedule runs once. The schedule is interpreted with respect to time_zone. This field is required. Note: These timestamps only describe when autoscaler starts providing the scaling signal. The VMs need additional time to become serving. *)
    time_zone : string option;
        [@ocaml.doc
          "The time zone to use when interpreting the schedule. The value of \
           this field must be a time zone name from the tz database: \
           https://en.wikipedia.org/wiki/Tz_database. This field is assigned a \
           default value of \"UTC\" if left empty."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?disabled:bool ->
    ?duration_sec:int ->
    ?min_required_replicas:int ->
    ?schedule:string ->
    ?time_zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Cloud Autoscaler policy.

@canonical Gcloud_compute_v1.Autoscaling_policy *)
module Autoscaling_policy : sig
  type t = {
    cool_down_period_sec : int option;
        (** The number of seconds that your application takes to initialize on a VM instance. This is referred to as the {{:/compute/docs/autoscaler#cool_down_period} initialization period}. Specifying an accurate initialization period improves autoscaler decisions. For example, when scaling out, the autoscaler ignores data from VMs that are still initializing because those VMs might not yet represent normal usage of your application. The default initialization period is 60 seconds.

Initialization periods might vary because of numerous factors. We recommend that you test how long your application takes to initialize. To do this, create a VM and time your application's startup process. *)
    cpu_utilization : Autoscaling_policy_cpu_utilization.t option;
        (** Defines the CPU utilization policy that allows the autoscaler to scale based on the average CPU utilization of a managed instance group. *)
    custom_metric_utilizations :
      Autoscaling_policy_custom_metric_utilization.t list option;
        (** Configuration parameters of autoscaling based on a custom metric. *)
    load_balancing_utilization :
      Autoscaling_policy_load_balancing_utilization.t option;
        (** Configuration parameters of autoscaling based on load balancer. *)
    max_num_replicas : int option;
        (** The maximum number of instances that the autoscaler can scale out to. This is required when creating or updating an autoscaler. The maximum number of replicas must not be lower than minimal number of replicas. *)
    min_num_replicas : int option;
        (** The minimum number of replicas that the autoscaler can scale in to. This cannot be less than 0. If not provided, autoscaler chooses a default value depending on maximum number of instances allowed. *)
    mode : Autoscaling_policy_mode.t option;
        [@ocaml.doc
          "Defines the operating mode for this policy. The following modes are \
           available:\n\n\
           {ul\n\
           {- OFF: Disables the autoscaler but maintains its configuration.}\n\
           {- ONLY_SCALE_OUT: Restricts the autoscaler to add VM instances \
           only.}\n\
           {- ON: Enables all autoscaler activities according to its policy.}}\n\n\
           For more information, see \"Turning off or restricting an \
           autoscaler\""]
    scale_in_control : Autoscaling_policy_scale_in_control.t option;
        (** Configuration that allows for slower scale in so that even if Autoscaler recommends an abrupt scale in of a MIG, it will be throttled as specified by the parameters below. *)
    scaling_schedules :
      Autoscaling_policy_scaling_schedule.t Gcloud_runtime.String_map.t option;
        (** Scaling schedules defined for an autoscaler. Multiple schedules can be set on an autoscaler, and they can overlap. During overlapping periods the greatest min_required_replicas of all scaling schedules is applied. Up to 128 scaling schedules are allowed. *)
    stabilization_period_sec : int option;
        (** The number of seconds that autoscaler waits for load stabilization before making scale-in decisions. This is referred to as the {{:/compute/docs/autoscaler#stabilization_period} stabilization period}. This might appear as a delay in scaling in but it is an important mechanism for your application to not have fluctuating size due to short term load fluctuations.

The default stabilization period is 600 seconds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cool_down_period_sec:int ->
    ?cpu_utilization:Autoscaling_policy_cpu_utilization.t ->
    ?custom_metric_utilizations:
      Autoscaling_policy_custom_metric_utilization.t list ->
    ?load_balancing_utilization:Autoscaling_policy_load_balancing_utilization.t ->
    ?max_num_replicas:int ->
    ?min_num_replicas:int ->
    ?mode:Autoscaling_policy_mode.t ->
    ?scale_in_control:Autoscaling_policy_scale_in_control.t ->
    ?scaling_schedules:
      Autoscaling_policy_scaling_schedule.t Gcloud_runtime.String_map.t ->
    ?stabilization_period_sec:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The current state of a scaling schedule.

@canonical Gcloud_compute_v1.Scaling_schedule_status_state *)
module Scaling_schedule_status_state : sig
  type t =
    | ACTIVE
        (** The current autoscaling recommendation is influenced by this scaling schedule. *)
    | DISABLED  (** This scaling schedule has been disabled by the user. *)
    | OBSOLETE  (** This scaling schedule will never become active again. *)
    | READY
        (** The current autoscaling recommendation is not influenced by this scaling schedule. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [scalingScheduleStatus] member of {!Gcloud_compute_v1.Autoscaler.t}.

@canonical Gcloud_compute_v1.Scaling_schedule_status *)
module Scaling_schedule_status : sig
  type t = {
    last_start_time : string option;
        (** \[Output Only\] The last time the scaling schedule became active. Note: this is a timestamp when a schedule actually became active, not when it was planned to do so. The timestamp is in RFC3339 text format. *)
    next_start_time : string option;
        (** \[Output Only\] The next time the scaling schedule is to become active. Note: this is a timestamp when a schedule is planned to run, but the actual time might be slightly different. The timestamp is in RFC3339 text format. *)
    state : Scaling_schedule_status_state.t option;
        (** \[Output Only\] The current state of a scaling schedule. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?last_start_time:string ->
    ?next_start_time:string ->
    ?state:Scaling_schedule_status_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] The status of the autoscaler configuration. Current set of possible values:

{ul
{- PENDING: Autoscaler backend hasn't read new/updated configuration.}
{- DELETING: Configuration is being deleted.}
{- ACTIVE: Configuration is acknowledged to be effective. Some warnings might be present in the statusDetails field.}
{- ERROR: Configuration has errors. Actionable for users. Details are present in the statusDetails field.}}

New values might be added in the future.

@canonical Gcloud_compute_v1.Autoscaler_status *)
module Autoscaler_status : sig
  type t =
    | ACTIVE  (** Configuration is acknowledged to be effective *)
    | DELETING  (** Configuration is being deleted *)
    | ERROR  (** Configuration has errors. Actionable for users. *)
    | PENDING  (** Autoscaler backend hasn't read new/updated configuration *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

module Autoscaler_status_details_type : sig
  type t =
    | ALL_INSTANCES_UNHEALTHY
        (** All instances in the instance group are unhealthy (not in RUNNING state). *)
    | BACKEND_SERVICE_DOES_NOT_EXIST
        (** There is no backend service attached to the instance group. *)
    | CAPPED_AT_MAX_NUM_REPLICAS
        (** Autoscaler recommends a size greater than maxNumReplicas. *)
    | CUSTOM_METRIC_DATA_POINTS_TOO_SPARSE
        (** The custom metric samples are not exported often enough to be a credible base for autoscaling. *)
    | CUSTOM_METRIC_INVALID
        (** The custom metric that was specified does not exist or does not have the necessary labels. *)
    | MIN_EQUALS_MAX
        (** The minNumReplicas is equal to maxNumReplicas. This means the autoscaler cannot add or remove instances from the instance group. *)
    | MISSING_CUSTOM_METRIC_DATA_POINTS
        (** The autoscaler did not receive any data from the custom metric configured for autoscaling. *)
    | MISSING_LOAD_BALANCING_DATA_POINTS
        (** The autoscaler is configured to scale based on a load balancing signal but the instance group has not received any requests from the load balancer. *)
    | MODE_OFF
        (** Autoscaling is turned off. The number of instances in the group won't change automatically. The autoscaling configuration is preserved. *)
    | MODE_ONLY_SCALE_OUT
        [@ocaml.doc
          "Autoscaling is in the \"Autoscale only scale out\" mode. Instances \
           in the group will be only added."]
    | MODE_ONLY_UP
        [@ocaml.doc
          "Autoscaling is in the \"Autoscale only out\" mode. Instances in the \
           group will be only added."]
    | MORE_THAN_ONE_BACKEND_SERVICE
        (** The instance group cannot be autoscaled because it has more than one backend service attached to it. *)
    | NOT_ENOUGH_QUOTA_AVAILABLE
        (** There is insufficient quota for the necessary resources, such as CPU or number of instances. *)
    | REGION_RESOURCE_STOCKOUT
        (** Showed only for regional autoscalers: there is a resource stockout in the chosen region. *)
    | SCALING_TARGET_DOES_NOT_EXIST
        (** The target to be scaled does not exist. *)
    | SCHEDULED_INSTANCES_GREATER_THAN_AUTOSCALER_MAX
        (** For some scaling schedules minRequiredReplicas is greater than maxNumReplicas. Autoscaler always recommends at most maxNumReplicas instances. *)
    | SCHEDULED_INSTANCES_LESS_THAN_AUTOSCALER_MIN
        (** For some scaling schedules minRequiredReplicas is less than minNumReplicas. Autoscaler always recommends at least minNumReplicas instances. *)
    | UNKNOWN
    | UNSUPPORTED_MAX_RATE_LOAD_BALANCING_CONFIGURATION
        (** Autoscaling does not work with an HTTP/S load balancer that has been configured for maxRate. *)
    | ZONE_RESOURCE_STOCKOUT
        (** For zonal autoscalers: there is a resource stockout in the chosen zone. For regional autoscalers: in at least one of the zones you're using there is a resource stockout. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "The type of error, warning, or notice returned. Current set of possible \
   values:\n\n\
   {ul\n\
   {- ALL_INSTANCES_UNHEALTHY (WARNING): All instances in the instance group \
   are unhealthy (not in RUNNING state).}\n\
   {- BACKEND_SERVICE_DOES_NOT_EXIST (ERROR): There is no backend service \
   attached to the instance group.}\n\
   {- CAPPED_AT_MAX_NUM_REPLICAS (WARNING): Autoscaler recommends a size \
   greater than maxNumReplicas.}\n\
   {- CUSTOM_METRIC_DATA_POINTS_TOO_SPARSE (WARNING): The custom metric \
   samples are not exported often enough to be a credible base for \
   autoscaling.}\n\
   {- CUSTOM_METRIC_INVALID (ERROR): The custom metric that was specified does \
   not exist or does not have the necessary labels.}\n\
   {- MIN_EQUALS_MAX (WARNING): The minNumReplicas is equal to maxNumReplicas. \
   This means the autoscaler cannot add or remove instances from the instance \
   group.}\n\
   {- MISSING_CUSTOM_METRIC_DATA_POINTS (WARNING): The autoscaler did not \
   receive any data from the custom metric configured for autoscaling.}\n\
   {- MISSING_LOAD_BALANCING_DATA_POINTS (WARNING): The autoscaler is \
   configured to scale based on a load balancing signal but the instance group \
   has not received any requests from the load balancer.}\n\
   {- MODE_OFF (WARNING): Autoscaling is turned off. The number of instances \
   in the group won't change automatically. The autoscaling configuration is \
   preserved.}\n\
   {- MODE_ONLY_UP (WARNING): Autoscaling is in the \"Autoscale only out\" \
   mode. The autoscaler can add instances but not remove any.}\n\
   {- MORE_THAN_ONE_BACKEND_SERVICE (ERROR): The instance group cannot be \
   autoscaled because it has more than one backend service attached to it.}\n\
   {- NOT_ENOUGH_QUOTA_AVAILABLE (ERROR): There is insufficient quota for the \
   necessary resources, such as CPU or number of instances.}\n\
   {- REGION_RESOURCE_STOCKOUT (ERROR): Shown only for regional autoscalers: \
   there is a resource stockout in the chosen region.}\n\
   {- SCALING_TARGET_DOES_NOT_EXIST (ERROR): The target to be scaled does not \
   exist.}\n\
   {- UNSUPPORTED_MAX_RATE_LOAD_BALANCING_CONFIGURATION (ERROR): Autoscaling \
   does not work with an HTTP/S load balancer that has been configured for \
   maxRate.}\n\
   {- ZONE_RESOURCE_STOCKOUT (ERROR): For zonal autoscalers: there is a \
   resource stockout in the chosen zone. For regional autoscalers: in at least \
   one of the zones you're using there is a resource stockout.}}\n\n\
   New values might be added in the future. Some of the values might not be \
   available in all API versions.\n\n\
   @canonical Gcloud_compute_v1.Autoscaler_status_details_type"]

(** Type of the [statusDetails] member of {!Gcloud_compute_v1.Autoscaler.t}.

@canonical Gcloud_compute_v1.Autoscaler_status_details *)
module Autoscaler_status_details : sig
  type t = {
    message : string option;  (** The status message. *)
    type_ : Autoscaler_status_details_type.t option;
        [@ocaml.doc
          "The type of error, warning, or notice returned. Current set of \
           possible values:\n\n\
           {ul\n\
           {- ALL_INSTANCES_UNHEALTHY (WARNING): All instances in the instance \
           group are unhealthy (not in RUNNING state).}\n\
           {- BACKEND_SERVICE_DOES_NOT_EXIST (ERROR): There is no backend \
           service attached to the instance group.}\n\
           {- CAPPED_AT_MAX_NUM_REPLICAS (WARNING): Autoscaler recommends a \
           size greater than maxNumReplicas.}\n\
           {- CUSTOM_METRIC_DATA_POINTS_TOO_SPARSE (WARNING): The custom \
           metric samples are not exported often enough to be a credible base \
           for autoscaling.}\n\
           {- CUSTOM_METRIC_INVALID (ERROR): The custom metric that was \
           specified does not exist or does not have the necessary labels.}\n\
           {- MIN_EQUALS_MAX (WARNING): The minNumReplicas is equal to \
           maxNumReplicas. This means the autoscaler cannot add or remove \
           instances from the instance group.}\n\
           {- MISSING_CUSTOM_METRIC_DATA_POINTS (WARNING): The autoscaler did \
           not receive any data from the custom metric configured for \
           autoscaling.}\n\
           {- MISSING_LOAD_BALANCING_DATA_POINTS (WARNING): The autoscaler is \
           configured to scale based on a load balancing signal but the \
           instance group has not received any requests from the load \
           balancer.}\n\
           {- MODE_OFF (WARNING): Autoscaling is turned off. The number of \
           instances in the group won't change automatically. The autoscaling \
           configuration is preserved.}\n\
           {- MODE_ONLY_UP (WARNING): Autoscaling is in the \"Autoscale only \
           out\" mode. The autoscaler can add instances but not remove any.}\n\
           {- MORE_THAN_ONE_BACKEND_SERVICE (ERROR): The instance group cannot \
           be autoscaled because it has more than one backend service attached \
           to it.}\n\
           {- NOT_ENOUGH_QUOTA_AVAILABLE (ERROR): There is insufficient quota \
           for the necessary resources, such as CPU or number of instances.}\n\
           {- REGION_RESOURCE_STOCKOUT (ERROR): Shown only for regional \
           autoscalers: there is a resource stockout in the chosen region.}\n\
           {- SCALING_TARGET_DOES_NOT_EXIST (ERROR): The target to be scaled \
           does not exist.}\n\
           {- UNSUPPORTED_MAX_RATE_LOAD_BALANCING_CONFIGURATION (ERROR): \
           Autoscaling does not work with an HTTP/S load balancer that has \
           been configured for maxRate.}\n\
           {- ZONE_RESOURCE_STOCKOUT (ERROR): For zonal autoscalers: there is \
           a resource stockout in the chosen zone. For regional autoscalers: \
           in at least one of the zones you're using there is a resource \
           stockout.}}\n\n\
           New values might be added in the future. Some of the values might \
           not be available in all API versions."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?message:string -> ?type_:Autoscaler_status_details_type.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents an Autoscaler resource.

Google Compute Engine has two Autoscaler resources:

{ul
{- {{:/compute/docs/reference/rest/v1/autoscalers} Zonal}}
{- {{:/compute/docs/reference/rest/v1/regionAutoscalers} Regional}}}

Use autoscalers to automatically add or delete instances from a managed instance group according to your defined autoscaling policy. For more information, read Autoscaling Groups of Instances.

For zonal managed instance groups resource, use the autoscaler resource.

For regional managed instance groups, use theregionAutoscalers resource.

@canonical Gcloud_compute_v1.Autoscaler *)
module Autoscaler : sig
  type t = {
    autoscaling_policy : Autoscaling_policy.t option;
        (** The configuration parameters for the autoscaling algorithm. You can define one or more signals for an autoscaler: cpuUtilization,customMetricUtilizations, andloadBalancingUtilization.

If none of these are specified, the default will be to autoscale based oncpuUtilization to 0.6 or 60%. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#autoscaler for autoscalers. Default: [compute#autoscaler]. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    recommended_size : int option;
        (** Output only. \[Output Only\] Target recommended MIG size (number of instances) computed by autoscaler. Autoscaler calculates the recommended MIG size even when the autoscaling policy mode is different from ON. This field is empty when autoscaler is not connected to an existing managed instance group or autoscaler did not generate its prediction. *)
    region : string option;
        (** Output only. \[Output Only\] URL of theregion where the instance group resides (for autoscalers living in regional scope). *)
    scaling_schedule_status :
      Scaling_schedule_status.t Gcloud_runtime.String_map.t option;
        (** Output only. \[Output Only\] Status information of existing scaling schedules. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    status : Autoscaler_status.t option;
        (** \[Output Only\] The status of the autoscaler configuration. Current set of possible values:

{ul
{- PENDING: Autoscaler backend hasn't read new/updated configuration.}
{- DELETING: Configuration is being deleted.}
{- ACTIVE: Configuration is acknowledged to be effective. Some warnings might be present in the statusDetails field.}
{- ERROR: Configuration has errors. Actionable for users. Details are present in the statusDetails field.}}

New values might be added in the future. *)
    status_details : Autoscaler_status_details.t list option;
        (** \[Output Only\] Human-readable details about the current state of the autoscaler. Read the documentation forCommonly returned status messages for examples of status messages you might encounter. *)
    target : string option;
        (** URL of the managed instance group that this autoscaler will scale. This field is required when creating an autoscaler. *)
    zone : string option;
        (** Output only. \[Output Only\] URL of thezone where the instance group resides (for autoscalers living in zonal scope). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?autoscaling_policy:Autoscaling_policy.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?recommended_size:int ->
    ?region:string ->
    ?scaling_schedule_status:
      Scaling_schedule_status.t Gcloud_runtime.String_map.t ->
    ?self_link:string ->
    ?status:Autoscaler_status.t ->
    ?status_details:Autoscaler_status_details.t list ->
    ?target:string ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

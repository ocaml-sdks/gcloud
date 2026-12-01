(** Schemas (part 14): see {!Gcloud_compute_v1}. *)

(** Resource policy for disk consistency groups.

@canonical Gcloud_compute_v1.Resource_policy_disk_consistency_group_policy *)
module Resource_policy_disk_consistency_group_policy : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the connection mode for the accelerator topology. If not specified, the default is AUTO_CONNECT.

@canonical Gcloud_compute_v1.Resource_policy_group_placement_policy_accelerator_topology_mode *)
module Resource_policy_group_placement_policy_accelerator_topology_mode : sig
  type t =
    | AUTO_CONNECT
        (** The interconnected chips are pre-configured at the time of VM creation. *)
    | PROVISION_ONLY
        (** The interconnected chips are connected on demand. At the time of VM creation, the chips are not connected. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies network collocation

@canonical Gcloud_compute_v1.Resource_policy_group_placement_policy_collocation *)
module Resource_policy_group_placement_policy_collocation : sig
  type t =
    | COLLOCATED
    | UNSPECIFIED_COLLOCATION
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A GroupPlacementPolicy specifies resource placement configuration. It specifies the failure bucket separation

@canonical Gcloud_compute_v1.Resource_policy_group_placement_policy *)
module Resource_policy_group_placement_policy : sig
  type t = {
    accelerator_topology_mode :
      Resource_policy_group_placement_policy_accelerator_topology_mode.t option;
        (** Specifies the connection mode for the accelerator topology. If not specified, the default is AUTO_CONNECT. *)
    availability_domain_count : int option;
        (** The number of availability domains to spread instances across. If two instances are in different availability domain, they are not in the same low latency network. *)
    collocation : Resource_policy_group_placement_policy_collocation.t option;
        (** Specifies network collocation *)
    gpu_topology : string option;
        (** Specifies the shape of the GPU slice, in slice based GPU families eg. A4X. *)
    vm_count : int option;
        (** Number of VMs in this placement group. Google does not recommend that you use this field unless you use a compact policy and you want your policy to work only if it contains this exact number of VMs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerator_topology_mode:
      Resource_policy_group_placement_policy_accelerator_topology_mode.t ->
    ?availability_domain_count:int ->
    ?collocation:Resource_policy_group_placement_policy_collocation.t ->
    ?gpu_topology:string ->
    ?vm_count:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Schedule for an instance operation.

@canonical Gcloud_compute_v1.Resource_policy_instance_schedule_policy_schedule *)
module Resource_policy_instance_schedule_policy_schedule : sig
  type t = {
    schedule : string option;
        (** Specifies the frequency for the operation, using the unix-cron format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?schedule:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An InstanceSchedulePolicy specifies when and how frequent certain operations are performed on the instance.

@canonical Gcloud_compute_v1.Resource_policy_instance_schedule_policy *)
module Resource_policy_instance_schedule_policy : sig
  type t = {
    expiration_time : string option;
        (** The expiration time of the schedule. The timestamp is an RFC3339 string. *)
    start_time : string option;
        (** The start time of the schedule. The timestamp is an RFC3339 string. *)
    time_zone : string option;
        (** Specifies the time zone to be used in interpreting Schedule.schedule. The value of this field must be a time zone name from the tz database: https://wikipedia.org/wiki/Tz_database. *)
    vm_start_schedule :
      Resource_policy_instance_schedule_policy_schedule.t option;
        (** Specifies the schedule for starting instances. *)
    vm_stop_schedule :
      Resource_policy_instance_schedule_policy_schedule.t option;
        (** Specifies the schedule for stopping instances. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?expiration_time:string ->
    ?start_time:string ->
    ?time_zone:string ->
    ?vm_start_schedule:Resource_policy_instance_schedule_policy_schedule.t ->
    ?vm_stop_schedule:Resource_policy_instance_schedule_policy_schedule.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [instanceSchedulePolicy] member of {!Gcloud_compute_v1.Resource_policy_resource_status.t}.

@canonical Gcloud_compute_v1.Resource_policy_resource_status_instance_schedule_policy_status *)
module Resource_policy_resource_status_instance_schedule_policy_status : sig
  type t = {
    last_run_start_time : string option;
        (** Output only. \[Output Only\] The last time the schedule successfully ran. The timestamp is an RFC3339 string. *)
    next_run_start_time : string option;
        (** Output only. \[Output Only\] The next time the schedule is planned to run. The actual time might be slightly different. The timestamp is an RFC3339 string. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?last_run_start_time:string -> ?next_run_start_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

module Resource_policy_resource_status : sig
  type t = {
    instance_schedule_policy :
      Resource_policy_resource_status_instance_schedule_policy_status.t option;
        (** Output only. \[Output Only\] Specifies a set of output values reffering to the instance_schedule_policy system status. This field should have the same name as corresponding policy field. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_schedule_policy:
      Resource_policy_resource_status_instance_schedule_policy_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Contains output only fields. Use this sub-message for all output fields set \
   on ResourcePolicy. The internal structure of this \"status\" field should \
   mimic the structure of ResourcePolicy proto specification.\n\n\
   @canonical Gcloud_compute_v1.Resource_policy_resource_status"]

(** Specifies the behavior to apply to scheduled snapshots when the source disk is deleted.

@canonical Gcloud_compute_v1.Resource_policy_snapshot_schedule_policy_retention_policy_on_source_disk_delete *)
module
  Resource_policy_snapshot_schedule_policy_retention_policy_on_source_disk_delete : sig
  type t =
    | APPLY_RETENTION_POLICY
    | KEEP_AUTO_SNAPSHOTS
    | UNSPECIFIED_ON_SOURCE_DISK_DELETE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Policy for retention of scheduled snapshots.

@canonical Gcloud_compute_v1.Resource_policy_snapshot_schedule_policy_retention_policy *)
module Resource_policy_snapshot_schedule_policy_retention_policy : sig
  type t = {
    max_retention_days : int option;
        (** Maximum age of the snapshot that is allowed to be kept. *)
    on_source_disk_delete :
      Resource_policy_snapshot_schedule_policy_retention_policy_on_source_disk_delete
      .t
      option;
        (** Specifies the behavior to apply to scheduled snapshots when the source disk is deleted. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?max_retention_days:int ->
    ?on_source_disk_delete:
      Resource_policy_snapshot_schedule_policy_retention_policy_on_source_disk_delete
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Time window specified for daily operations.

@canonical Gcloud_compute_v1.Resource_policy_daily_cycle *)
module Resource_policy_daily_cycle : sig
  type t = {
    days_in_cycle : int option;
        (** Defines a schedule with units measured in days. The value determines how many days pass between the start of each cycle. *)
    duration : string option;
        (** Output only. \[Output only\] A predetermined duration for the window, automatically chosen to be the smallest possible in the given scenario. *)
    start_time : string option;
        (** Start time of the window. This must be in UTC format that resolves to one of 00:00, 04:00, 08:00,12:00, 16:00, or 20:00. For example, both 13:00-5 and 08:00 are valid. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?days_in_cycle:int -> ?duration:string -> ?start_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Time window specified for hourly operations.

@canonical Gcloud_compute_v1.Resource_policy_hourly_cycle *)
module Resource_policy_hourly_cycle : sig
  type t = {
    duration : string option;
        (** Output only. \[Output only\] Duration of the time window, automatically chosen to be smallest possible in the given scenario. *)
    hours_in_cycle : int option;
        (** Defines a schedule with units measured in hours. The value determines how many hours pass between the start of each cycle. *)
    start_time : string option;
        [@ocaml.doc
          "Time within the window to start the operations. It must be in \
           format \"HH:MM\", where HH : \\[00-23\\] and MM : \\[00-00\\] GMT."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?duration:string -> ?hours_in_cycle:int -> ?start_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Defines a schedule that runs on specific days of the week. Specify one or more days. The following options are available: MONDAY, TUESDAY, WEDNESDAY, THURSDAY, FRIDAY, SATURDAY, SUNDAY.

@canonical Gcloud_compute_v1.Resource_policy_weekly_cycle_day_of_week_day *)
module Resource_policy_weekly_cycle_day_of_week_day : sig
  type t =
    | FRIDAY
    | INVALID
    | MONDAY
    | SATURDAY
    | SUNDAY
    | THURSDAY
    | TUESDAY
    | WEDNESDAY
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [dayOfWeeks] member of {!Gcloud_compute_v1.Resource_policy_weekly_cycle.t}.

@canonical Gcloud_compute_v1.Resource_policy_weekly_cycle_day_of_week *)
module Resource_policy_weekly_cycle_day_of_week : sig
  type t = {
    day : Resource_policy_weekly_cycle_day_of_week_day.t option;
        (** Defines a schedule that runs on specific days of the week. Specify one or more days. The following options are available: MONDAY, TUESDAY, WEDNESDAY, THURSDAY, FRIDAY, SATURDAY, SUNDAY. *)
    duration : string option;
        (** Output only. \[Output only\] Duration of the time window, automatically chosen to be smallest possible in the given scenario. *)
    start_time : string option;
        [@ocaml.doc
          "Time within the window to start the operations. It must be in \
           format \"HH:MM\", where HH : \\[00-23\\] and MM : \\[00-00\\] GMT."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?day:Resource_policy_weekly_cycle_day_of_week_day.t ->
    ?duration:string ->
    ?start_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Time window specified for weekly operations.

@canonical Gcloud_compute_v1.Resource_policy_weekly_cycle *)
module Resource_policy_weekly_cycle : sig
  type t = {
    day_of_weeks : Resource_policy_weekly_cycle_day_of_week.t list option;
        (** Up to 7 intervals/windows, one for each day of the week. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?day_of_weeks:Resource_policy_weekly_cycle_day_of_week.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A schedule for disks where the schedueled operations are performed.

@canonical Gcloud_compute_v1.Resource_policy_snapshot_schedule_policy_schedule *)
module Resource_policy_snapshot_schedule_policy_schedule : sig
  type t = {
    daily_schedule : Resource_policy_daily_cycle.t option;
        (** Time window specified for daily operations. *)
    hourly_schedule : Resource_policy_hourly_cycle.t option;
        (** Time window specified for hourly operations. *)
    weekly_schedule : Resource_policy_weekly_cycle.t option;
        (** Time window specified for weekly operations. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?daily_schedule:Resource_policy_daily_cycle.t ->
    ?hourly_schedule:Resource_policy_hourly_cycle.t ->
    ?weekly_schedule:Resource_policy_weekly_cycle.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specified snapshot properties for scheduled snapshots created by this policy.

@canonical Gcloud_compute_v1.Resource_policy_snapshot_schedule_policy_snapshot_properties *)
module Resource_policy_snapshot_schedule_policy_snapshot_properties : sig
  type t = {
    chain_name : string option;
        (** Chain name that the snapshot is created in. *)
    guest_flush : bool option;
        (** Indication to perform a 'guest aware' snapshot. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels to apply to scheduled snapshots. These can be later modified by the setLabels method. Label values may be empty. *)
    storage_locations : string list option;
        (** Cloud Storage bucket storage location of the auto snapshot (regional or multi-regional). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?chain_name:string ->
    ?guest_flush:bool ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?storage_locations:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A snapshot schedule policy specifies when and how frequently snapshots are to be created for the target disk. Also specifies how many and how long these scheduled snapshots should be retained.

@canonical Gcloud_compute_v1.Resource_policy_snapshot_schedule_policy *)
module Resource_policy_snapshot_schedule_policy : sig
  type t = {
    retention_policy :
      Resource_policy_snapshot_schedule_policy_retention_policy.t option;
        (** Retention policy applied to snapshots created by this resource policy. *)
    schedule : Resource_policy_snapshot_schedule_policy_schedule.t option;
        (** A Vm Maintenance Policy specifies what kind of infrastructure maintenance we are allowed to perform on this VM and when. Schedule that is applied to disks covered by this policy. *)
    snapshot_properties :
      Resource_policy_snapshot_schedule_policy_snapshot_properties.t option;
        (** Properties with which snapshots are created such as labels, encryption keys. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?retention_policy:
      Resource_policy_snapshot_schedule_policy_retention_policy.t ->
    ?schedule:Resource_policy_snapshot_schedule_policy_schedule.t ->
    ?snapshot_properties:
      Resource_policy_snapshot_schedule_policy_snapshot_properties.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The status of resource policy creation.

@canonical Gcloud_compute_v1.Resource_policy_status *)
module Resource_policy_status : sig
  type t =
    | CREATING  (** Resource policy is being created. *)
    | DELETING  (** Resource policy is being deleted. *)
    | EXPIRED  (** Resource policy is expired and will not run again. *)
    | INVALID
    | READY  (** Resource policy is ready to be used. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the connection mode for the accelerator topology. If not specified, the default is AUTO_CONNECT.

@canonical Gcloud_compute_v1.Resource_policy_workload_policy_accelerator_topology_mode *)
module Resource_policy_workload_policy_accelerator_topology_mode : sig
  type t =
    | AUTO_CONNECT
        (** The interconnected chips are pre-configured at the time of VM creation. *)
    | PROVISION_ONLY
        (** The interconnected chips are connected on demand. At the time of VM creation, the chips are not connected. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the maximum distance between instances.

@canonical Gcloud_compute_v1.Resource_policy_workload_policy_max_topology_distance *)
module Resource_policy_workload_policy_max_topology_distance : sig
  type t =
    | BLOCK  (** VMs must be provisioned in the same block. *)
    | CLUSTER  (** VMs must be provisioned in the same cluster. *)
    | SUBBLOCK  (** VMs must be provisioned in the same subblock. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the intent of the instance placement in the MIG.

@canonical Gcloud_compute_v1.Resource_policy_workload_policy_type *)
module Resource_policy_workload_policy_type : sig
  type t =
    | HIGH_AVAILABILITY
        (** MIG spreads out the instances as much as possible for high availability. *)
    | HIGH_THROUGHPUT
        (** MIG provisions instances as close to each other as possible for high throughput. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents the workload policy.

@canonical Gcloud_compute_v1.Resource_policy_workload_policy *)
module Resource_policy_workload_policy : sig
  type t = {
    accelerator_topology : string option;
        (** Specifies the topology required to create a partition for VMs that have interconnected GPUs. *)
    accelerator_topology_mode :
      Resource_policy_workload_policy_accelerator_topology_mode.t option;
        (** Specifies the connection mode for the accelerator topology. If not specified, the default is AUTO_CONNECT. *)
    max_topology_distance :
      Resource_policy_workload_policy_max_topology_distance.t option;
        (** Specifies the maximum distance between instances. *)
    type_ : Resource_policy_workload_policy_type.t option;
        (** Specifies the intent of the instance placement in the MIG. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerator_topology:string ->
    ?accelerator_topology_mode:
      Resource_policy_workload_policy_accelerator_topology_mode.t ->
    ?max_topology_distance:
      Resource_policy_workload_policy_max_topology_distance.t ->
    ?type_:Resource_policy_workload_policy_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a Resource Policy resource. You can use resource policies to schedule actions for some Compute Engine resources. For example, you can use them toschedule persistent disk snapshots.

@canonical Gcloud_compute_v1.Resource_policy *)
module Resource_policy : sig
  type t = {
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
    disk_consistency_group_policy :
      Resource_policy_disk_consistency_group_policy.t option;
        (** Resource policy for disk consistency groups. *)
    group_placement_policy : Resource_policy_group_placement_policy.t option;
        (** Resource policy for instances for placement configuration. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    instance_schedule_policy :
      Resource_policy_instance_schedule_policy.t option;
        (** Resource policy for scheduling instance operations. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#resource_policies for resource policies. Default: [compute#resourcePolicy]. *)
    name : string option;
        (** The name of the resource, provided by the client when initially creating the resource. The resource name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    region : string option;
    resource_status : Resource_policy_resource_status.t option;
        (** Output only. \[Output Only\] The system status of the resource policy. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    snapshot_schedule_policy :
      Resource_policy_snapshot_schedule_policy.t option;
        (** Resource policy for persistent disks for creating snapshots. *)
    status : Resource_policy_status.t option;
        (** Output only. \[Output Only\] The status of resource policy creation. *)
    workload_policy : Resource_policy_workload_policy.t option;
        (** Resource policy for defining instance placement for MIGs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?description:string ->
    ?disk_consistency_group_policy:
      Resource_policy_disk_consistency_group_policy.t ->
    ?group_placement_policy:Resource_policy_group_placement_policy.t ->
    ?id:int64 ->
    ?instance_schedule_policy:Resource_policy_instance_schedule_policy.t ->
    ?kind:string ->
    ?name:string ->
    ?region:string ->
    ?resource_status:Resource_policy_resource_status.t ->
    ?self_link:string ->
    ?snapshot_schedule_policy:Resource_policy_snapshot_schedule_policy.t ->
    ?status:Resource_policy_status.t ->
    ?workload_policy:Resource_policy_workload_policy.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Resource_policies_scoped_list_warning_code *)
module Resource_policies_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Resource_policies_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Resource_policies_scoped_list_warning_data_item *)
module Resource_policies_scoped_list_warning_data_item : sig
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

(** Informational warning which replaces the list of resourcePolicies when the list is empty.

@canonical Gcloud_compute_v1.Resource_policies_scoped_list_warning *)
module Resource_policies_scoped_list_warning : sig
  type t = {
    code : Resource_policies_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Resource_policies_scoped_list_warning_data_item.t list option;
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
    ?code:Resource_policies_scoped_list_warning_code.t ->
    ?data:Resource_policies_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Resource_policy_aggregated_list.t}.

@canonical Gcloud_compute_v1.Resource_policies_scoped_list *)
module Resource_policies_scoped_list : sig
  type t = {
    resource_policies : Resource_policy.t list option;
        (** A list of resourcePolicies contained in this scope. *)
    warning : Resource_policies_scoped_list_warning.t option;
        (** Informational warning which replaces the list of resourcePolicies when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?resource_policies:Resource_policy.t list ->
    ?warning:Resource_policies_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Resource_policy_aggregated_list_warning_code *)
module Resource_policy_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Resource_policy_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Resource_policy_aggregated_list_warning_data_item *)
module Resource_policy_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Resource_policy_aggregated_list_warning *)
module Resource_policy_aggregated_list_warning : sig
  type t = {
    code : Resource_policy_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Resource_policy_aggregated_list_warning_data_item.t list option;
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
    ?code:Resource_policy_aggregated_list_warning_code.t ->
    ?data:Resource_policy_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of resourcePolicies.

@canonical Gcloud_compute_v1.Resource_policy_aggregated_list *)
module Resource_policy_aggregated_list : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Resource_policies_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of ResourcePolicy resources. *)
    kind : string option;
        (** Output only. Type of resource. Default: [compute#resourcePolicyAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Resource_policy_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Resource_policies_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Resource_policy_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Resource_policy_list_warning_code *)
module Resource_policy_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Resource_policy_list_warning.t}.

@canonical Gcloud_compute_v1.Resource_policy_list_warning_data_item *)
module Resource_policy_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Resource_policy_list_warning *)
module Resource_policy_list_warning : sig
  type t = {
    code : Resource_policy_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Resource_policy_list_warning_data_item.t list option;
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
    ?code:Resource_policy_list_warning_code.t ->
    ?data:Resource_policy_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Resource_policy_list *)
module Resource_policy_list : sig
  type t = {
    etag : string option;
    id : string option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    items : Resource_policy.t list option;
        (** \[Output Only\] A list of ResourcePolicy resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource.Alwayscompute#resourcePoliciesList for listsof resourcePolicies Default: [compute#resourcePolicyList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Resource_policy_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?id:string ->
    ?items:Resource_policy.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Resource_policy_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

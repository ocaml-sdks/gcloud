(** Schemas (part 84): see {!Gcloud_compute_v1}. *)

(**/**)

module Attached_disk = Schemas_83.Attached_disk
module Duration = Schemas_123.Duration
module Error_info = Schemas_7.Error_info
module Fixed_or_percent = Schemas_79.Fixed_or_percent
module Help = Schemas_7.Help
module Localized_message = Schemas_7.Localized_message
module Named_port = Schemas_82.Named_port
module Preserved_state = Schemas_76.Preserved_state
module Quota_exceeded_info = Schemas_7.Quota_exceeded_info

(**/**)

(** The distribution shape to which the group converges either proactively or on resize events (depending on the value set inupdatePolicy.instanceRedistributionType).

@canonical Gcloud_compute_v1.Distribution_policy_target_shape *)
module Distribution_policy_target_shape : sig
  type t =
    | ANY
        (** The group picks zones for creating VM instances to fulfill the requested number of VMs within present resource constraints and to maximize utilization of unused zonal reservations. Recommended for batch workloads that do not require high availability. *)
    | ANY_SINGLE_ZONE
        (** The group creates all VM instances within a single zone. The zone is selected based on the present resource constraints and to maximize utilization of unused zonal reservations. Recommended for batch workloads with heavy interprocess communication. *)
    | BALANCED
        (** The group prioritizes acquisition of resources, scheduling VMs in zones where resources are available while distributing VMs as evenly as possible across selected zones to minimize the impact of zonal failure. Recommended for highly available serving workloads. *)
    | EVEN
        (** The group schedules VM instance creation and deletion to achieve and maintain an even number of managed instances across the selected zones. The distribution is even when the number of managed instances does not differ by more than 1 between any two zones. Recommended for highly available serving workloads. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [zones] member of {!Gcloud_compute_v1.Distribution_policy.t}.

@canonical Gcloud_compute_v1.Distribution_policy_zone_configuration *)
module Distribution_policy_zone_configuration : sig
  type t = {
    zone : string option;
        (** The URL of thezone. The zone must exist in the region where the managed instance group is located. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?zone:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [distributionPolicy] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Distribution_policy *)
module Distribution_policy : sig
  type t = {
    target_shape : Distribution_policy_target_shape.t option;
        (** The distribution shape to which the group converges either proactively or on resize events (depending on the value set inupdatePolicy.instanceRedistributionType). *)
    zones : Distribution_policy_zone_configuration.t list option;
        (** Zones where the regional managed instance group will create and manage its instances. By default, a regional MIG doesn't automatically select an AI zone to create instances, even if an AI zone is available in the specified region. To create instances in an AI zone in the selected region, you must explicitly specify it in the distribution policy together with the other preferred zones. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?target_shape:Distribution_policy_target_shape.t ->
    ?zones:Distribution_policy_zone_configuration.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents the change that you want to make to the instance properties.

@canonical Gcloud_compute_v1.Instance_properties_patch *)
module Instance_properties_patch : sig
  type t = {
    expose_host_topology : bool option;
        (** This optional flag exposes the hashed physical host ID. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** The label key-value pairs that you want to patch onto the instance. *)
    metadata : string Gcloud_runtime.String_map.t option;
        (** The metadata key-value pairs that you want to patch onto the instance. For more information, see Project and instance metadata. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?expose_host_topology:bool ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?metadata:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [allInstancesConfig] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_all_instances_config *)
module Instance_group_manager_all_instances_config : sig
  type t = {
    properties : Instance_properties_patch.t option;
        (** Properties to set on all instances in the group.

You can add or modify properties using theinstanceGroupManagers.patch orregionInstanceGroupManagers.patch. After settingallInstancesConfig on the group, you must update the group's instances to apply the configuration. To apply the configuration, set the group's updatePolicy.type field to use proactive updates or use the applyUpdatesToInstances method. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?properties:Instance_properties_patch.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [autoHealingPolicies] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_auto_healing_policy *)
module Instance_group_manager_auto_healing_policy : sig
  type t = {
    health_check : string option;
        (** The URL for the health check that signals autohealing. *)
    initial_delay_sec : int option;
        (** The initial delay is the number of seconds that a new VM takes to initialize and run its startup script. During a VM's initial delay period, the MIG ignores unsuccessful health checks because the VM might be in the startup process. This prevents the MIG from prematurely recreating a VM. If the health check receives a healthy response during the initial delay, it indicates that the startup process is complete and the VM is ready. The value of initial delay must be between 0 and 3600 seconds. The default value is 0. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?health_check:string -> ?initial_delay_sec:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [currentActions] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_actions_summary *)
module Instance_group_manager_actions_summary : sig
  type t = {
    abandoning : int option;
        (** Output only. The total number of instances in the managed instance group that are scheduled to be abandoned. Abandoning an instance removes it from the managed instance group without deleting it. *)
    creating : int option;
        (** Output only. The number of instances in the managed instance group that are scheduled to be created or are currently being created. If the group fails to create any of these instances, it tries again until it creates the instance successfully.

If you have disabled creation retries, this field will not be populated; instead, the creatingWithoutRetries field will be populated. *)
    creating_without_retries : int option;
        (** Output only. The number of instances that the managed instance group will attempt to create. The group attempts to create each instance only once. If the group fails to create any of these instances, it decreases the group's targetSize value accordingly. *)
    deleting : int option;
        (** Output only. The number of instances in the managed instance group that are scheduled to be deleted or are currently being deleted. *)
    none : int option;
        (** Output only. The number of instances in the managed instance group that are running and have no scheduled actions. *)
    recreating : int option;
        (** Output only. The number of instances in the managed instance group that are scheduled to be recreated or are currently being being recreated. Recreating an instance deletes the existing root persistent disk and creates a new disk from the image that is defined in the instance template. *)
    refreshing : int option;
        (** Output only. The number of instances in the managed instance group that are being reconfigured with properties that do not require a restart or a recreate action. For example, setting or removing target pools for the instance. *)
    restarting : int option;
        (** Output only. The number of instances in the managed instance group that are scheduled to be restarted or are currently being restarted. *)
    resuming : int option;
        (** Output only. The number of instances in the managed instance group that are scheduled to be resumed or are currently being resumed. *)
    starting : int option;
        (** Output only. The number of instances in the managed instance group that are scheduled to be started or are currently being started. *)
    stopping : int option;
        (** Output only. The number of instances in the managed instance group that are scheduled to be stopped or are currently being stopped. *)
    suspending : int option;
        (** Output only. The number of instances in the managed instance group that are scheduled to be suspended or are currently being suspended. *)
    verifying : int option;
        (** Output only. The number of instances in the managed instance group that are being verified. See the managedInstances\[\].currentAction property in the listManagedInstances method documentation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?abandoning:int ->
    ?creating:int ->
    ?creating_without_retries:int ->
    ?deleting:int ->
    ?none:int ->
    ?recreating:int ->
    ?refreshing:int ->
    ?restarting:int ->
    ?resuming:int ->
    ?starting:int ->
    ?stopping:int ->
    ?suspending:int ->
    ?verifying:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [instanceSelections] member of {!Gcloud_compute_v1.Instance_group_manager_instance_flexibility_policy.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_instance_flexibility_policy_instance_selection *)
module Instance_group_manager_instance_flexibility_policy_instance_selection : sig
  type t = {
    disks : Attached_disk.t list option;
        (** List of disks to be attached to the instances created from this selection. *)
    machine_types : string list option;
        [@ocaml.doc "Full machine-type names, e.g. \"n1-standard-16\"."]
    min_cpu_platform : string option;
        (** Name of the minimum CPU platform to be used by this instance selection. e.g. 'Intel Ice Lake'. *)
    rank : int option;
        (** Preference of this instance selection. Lower number means higher preference. MIG will first try to create a VM based on the machine-type with lowest rank and fallback to next rank based on availability. Machine types and instance selections with the same rank have the same preference. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disks:Attached_disk.t list ->
    ?machine_types:string list ->
    ?min_cpu_platform:string ->
    ?rank:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [instanceFlexibilityPolicy] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_instance_flexibility_policy *)
module Instance_group_manager_instance_flexibility_policy : sig
  type t = {
    instance_selections :
      Instance_group_manager_instance_flexibility_policy_instance_selection.t
      Gcloud_runtime.String_map.t
      option;
        (** Named instance selections configuring properties that the group will use when creating new VMs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_selections:
      Instance_group_manager_instance_flexibility_policy_instance_selection.t
      Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The action that a MIG performs on a failed VM. If the value of the onFailedHealthCheck field is [DEFAULT_ACTION], then the same action also applies to the VMs on which your application fails a health check. Valid values are

{ul
{- REPAIR (default): MIG automatically repairs a failed VM by recreating it. For more information, see About repairing VMs in a MIG.}
{- DO_NOTHING: MIG does not repair a failed VM.}}

@canonical Gcloud_compute_v1.Instance_group_manager_instance_lifecycle_policy_default_action_on_failure *)
module
  Instance_group_manager_instance_lifecycle_policy_default_action_on_failure : sig
  type t =
    | DO_NOTHING  (** MIG does not repair a failed VM. *)
    | REPAIR
        (** (default): MIG automatically repairs a failed VM by recreating it. For more information, see About repairing VMs in a MIG. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A bit indicating whether to forcefully apply the group's latest configuration when repairing a VM. Valid options are:

{[
 -  NO (default): If configuration updates are available, they are not
 forcefully applied during repair. Instead, configuration updates are
 applied according to the group's update policy.

 -  YES: If configuration updates are available, they are applied
 during repair.
]}

@canonical Gcloud_compute_v1.Instance_group_manager_instance_lifecycle_policy_force_update_on_repair *)
module Instance_group_manager_instance_lifecycle_policy_force_update_on_repair : sig
  type t =
    | NO
    | YES
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The action that a MIG performs on an unhealthy VM. A VM is marked as unhealthy when the application running on that VM fails a health check. Valid values are:

{ul
{- DEFAULT_ACTION (default): MIG uses the same action configured for instanceLifecyclePolicy.defaultActionOnFailure field.}
{- REPAIR: MIG automatically repairs an unhealthy VM by recreating it.}
{- DO_NOTHING: MIG doesn't repair an unhealthy VM. For more information, see About repairing VMs in a MIG.}}

@canonical Gcloud_compute_v1.Instance_group_manager_instance_lifecycle_policy_on_failed_health_check *)
module Instance_group_manager_instance_lifecycle_policy_on_failed_health_check : sig
  type t =
    | DEFAULT_ACTION
        (** (Default) MIG uses the same action configured for instanceLifecyclePolicy.defaultActionOnFailure field. *)
    | DO_NOTHING  (** MIG doesn't repair an unhealthy VM. *)
    | REPAIR  (** MIG automatically repairs an unhealthy VM by recreating it. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies whether the MIG can change a VM's zone during a repair. Valid values are:

{ul
{- NO (default): MIG cannot change a VM's zone during a repair.}
{- YES: MIG can select a different zone for the VM during a repair.}}

@canonical Gcloud_compute_v1.Instance_group_manager_instance_lifecycle_policy_on_repair_allow_changing_zone *)
module
  Instance_group_manager_instance_lifecycle_policy_on_repair_allow_changing_zone : sig
  type t =
    | NO  (** \[Default\] MIG cannot change a VM's zone during a repair. *)
    | YES  (** MIG can select a different zone for the VM during a repair. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for VM repairs in the MIG.

@canonical Gcloud_compute_v1.Instance_group_manager_instance_lifecycle_policy_on_repair *)
module Instance_group_manager_instance_lifecycle_policy_on_repair : sig
  type t = {
    allow_changing_zone :
      Instance_group_manager_instance_lifecycle_policy_on_repair_allow_changing_zone
      .t
      option;
        (** Specifies whether the MIG can change a VM's zone during a repair. Valid values are:

{ul
{- NO (default): MIG cannot change a VM's zone during a repair.}
{- YES: MIG can select a different zone for the VM during a repair.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allow_changing_zone:
      Instance_group_manager_instance_lifecycle_policy_on_repair_allow_changing_zone
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [instanceLifecyclePolicy] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_instance_lifecycle_policy *)
module Instance_group_manager_instance_lifecycle_policy : sig
  type t = {
    default_action_on_failure :
      Instance_group_manager_instance_lifecycle_policy_default_action_on_failure
      .t
      option;
        (** The action that a MIG performs on a failed VM. If the value of the onFailedHealthCheck field is [DEFAULT_ACTION], then the same action also applies to the VMs on which your application fails a health check. Valid values are

{ul
{- REPAIR (default): MIG automatically repairs a failed VM by recreating it. For more information, see About repairing VMs in a MIG.}
{- DO_NOTHING: MIG does not repair a failed VM.}} *)
    force_update_on_repair :
      Instance_group_manager_instance_lifecycle_policy_force_update_on_repair.t
      option;
        (** A bit indicating whether to forcefully apply the group's latest configuration when repairing a VM. Valid options are:

{[
 -  NO (default): If configuration updates are available, they are not
 forcefully applied during repair. Instead, configuration updates are
 applied according to the group's update policy.

 -  YES: If configuration updates are available, they are applied
 during repair.
]} *)
    on_failed_health_check :
      Instance_group_manager_instance_lifecycle_policy_on_failed_health_check.t
      option;
        (** The action that a MIG performs on an unhealthy VM. A VM is marked as unhealthy when the application running on that VM fails a health check. Valid values are:

{ul
{- DEFAULT_ACTION (default): MIG uses the same action configured for instanceLifecyclePolicy.defaultActionOnFailure field.}
{- REPAIR: MIG automatically repairs an unhealthy VM by recreating it.}
{- DO_NOTHING: MIG doesn't repair an unhealthy VM. For more information, see About repairing VMs in a MIG.}} *)
    on_repair :
      Instance_group_manager_instance_lifecycle_policy_on_repair.t option;
        (** Configuration for VM repairs in the MIG. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?default_action_on_failure:
      Instance_group_manager_instance_lifecycle_policy_default_action_on_failure
      .t ->
    ?force_update_on_repair:
      Instance_group_manager_instance_lifecycle_policy_force_update_on_repair.t ->
    ?on_failed_health_check:
      Instance_group_manager_instance_lifecycle_policy_on_failed_health_check.t ->
    ?on_repair:Instance_group_manager_instance_lifecycle_policy_on_repair.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Pagination behavior of the listManagedInstances API method for this managed instance group.

@canonical Gcloud_compute_v1.Instance_group_manager_list_managed_instances_results *)
module Instance_group_manager_list_managed_instances_results : sig
  type t =
    | PAGELESS
        (** (Default) Pagination is disabled for the group'slistManagedInstances API method. maxResults and pageToken query parameters are ignored and all instances are returned in a single response. *)
    | PAGINATED
        (** Pagination is enabled for the group's listManagedInstances API method. maxResults and pageToken query parameters are respected. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [resourcePolicies] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_resource_policies *)
module Instance_group_manager_resource_policies : sig
  type t = {
    workload_policy : string option;
        (** The URL of the workload policy that is specified for this managed instance group. It can be a full or partial URL. For example, the following are all valid URLs to a workload policy:

{[
  - https://www.googleapis.com/compute/v1/projects/project/regions/region/resourcePolicies/resourcePolicy
  - projects/project/regions/region/resourcePolicies/resourcePolicy
  - regions/region/resourcePolicies/resourcePolicy
]} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?workload_policy:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Defines how a MIG resumes or starts VMs from a standby pool when the group scales out. The default mode is [MANUAL].

@canonical Gcloud_compute_v1.Instance_group_manager_standby_policy_mode *)
module Instance_group_manager_standby_policy_mode : sig
  type t =
    | MANUAL
        (** MIG does not automatically resume or start VMs in the standby pool when the group scales out. *)
    | SCALE_OUT_POOL
        (** MIG automatically resumes or starts VMs in the standby pool when the group scales out, and replenishes the standby pool afterwards. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [standbyPolicy] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_standby_policy *)
module Instance_group_manager_standby_policy : sig
  type t = {
    initial_delay_sec : int option;
        (** Specifies the number of seconds that the MIG should wait to suspend or stop a VM after that VM was created. The initial delay gives the initialization script the time to prepare your VM for a quick scale out. The value of initial delay must be between 0 and 3600 seconds. The default value is 0. *)
    mode : Instance_group_manager_standby_policy_mode.t option;
        (** Defines how a MIG resumes or starts VMs from a standby pool when the group scales out. The default mode is [MANUAL]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?initial_delay_sec:int ->
    ?mode:Instance_group_manager_standby_policy_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** These stateful disks will never be deleted during autohealing, update or VM instance recreate operations. This flag is used to configure if the disk should be deleted after it is no longer used by the group, e.g. when the given instance or the whole group is deleted. Note: disks attached inREAD_ONLY mode cannot be auto-deleted.

@canonical Gcloud_compute_v1.Stateful_policy_preserved_state_disk_device_auto_delete *)
module Stateful_policy_preserved_state_disk_device_auto_delete : sig
  type t =
    | NEVER
    | ON_PERMANENT_INSTANCE_DELETION
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [disks] member of {!Gcloud_compute_v1.Stateful_policy_preserved_state.t}.

@canonical Gcloud_compute_v1.Stateful_policy_preserved_state_disk_device *)
module Stateful_policy_preserved_state_disk_device : sig
  type t = {
    auto_delete :
      Stateful_policy_preserved_state_disk_device_auto_delete.t option;
        (** These stateful disks will never be deleted during autohealing, update or VM instance recreate operations. This flag is used to configure if the disk should be deleted after it is no longer used by the group, e.g. when the given instance or the whole group is deleted. Note: disks attached inREAD_ONLY mode cannot be auto-deleted. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_delete:Stateful_policy_preserved_state_disk_device_auto_delete.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** These stateful IPs will never be released during autohealing, update or VM instance recreate operations. This flag is used to configure if the IP reservation should be deleted after it is no longer used by the group, e.g. when the given instance or the whole group is deleted.

@canonical Gcloud_compute_v1.Stateful_policy_preserved_state_network_ip_auto_delete *)
module Stateful_policy_preserved_state_network_ip_auto_delete : sig
  type t =
    | NEVER
    | ON_PERMANENT_INSTANCE_DELETION
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [externalIPs] member of {!Gcloud_compute_v1.Stateful_policy_preserved_state.t}.

@canonical Gcloud_compute_v1.Stateful_policy_preserved_state_network_ip *)
module Stateful_policy_preserved_state_network_ip : sig
  type t = {
    auto_delete :
      Stateful_policy_preserved_state_network_ip_auto_delete.t option;
        (** These stateful IPs will never be released during autohealing, update or VM instance recreate operations. This flag is used to configure if the IP reservation should be deleted after it is no longer used by the group, e.g. when the given instance or the whole group is deleted. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_delete:Stateful_policy_preserved_state_network_ip_auto_delete.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration of preserved resources.

@canonical Gcloud_compute_v1.Stateful_policy_preserved_state *)
module Stateful_policy_preserved_state : sig
  type t = {
    disks :
      Stateful_policy_preserved_state_disk_device.t Gcloud_runtime.String_map.t
      option;
        (** Disks created on the instances that will be preserved on instance delete, update, etc. This map is keyed with the device names of the disks. *)
    external_i_ps :
      Stateful_policy_preserved_state_network_ip.t Gcloud_runtime.String_map.t
      option;
        (** External network IPs assigned to the instances that will be preserved on instance delete, update, etc. This map is keyed with the network interface name. *)
    internal_i_ps :
      Stateful_policy_preserved_state_network_ip.t Gcloud_runtime.String_map.t
      option;
        (** Internal network IPs assigned to the instances that will be preserved on instance delete, update, etc. This map is keyed with the network interface name. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disks:
      Stateful_policy_preserved_state_disk_device.t Gcloud_runtime.String_map.t ->
    ?external_i_ps:
      Stateful_policy_preserved_state_network_ip.t Gcloud_runtime.String_map.t ->
    ?internal_i_ps:
      Stateful_policy_preserved_state_network_ip.t Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [statefulPolicy] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Stateful_policy *)
module Stateful_policy : sig
  type t = {
    preserved_state : Stateful_policy_preserved_state.t option;
        (** Configuration of preserved resources. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?preserved_state:Stateful_policy_preserved_state.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [allInstancesConfig] member of {!Gcloud_compute_v1.Instance_group_manager_status.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_status_all_instances_config *)
module Instance_group_manager_status_all_instances_config : sig
  type t = {
    current_revision : string option;
        (** Output only. Current all-instances configuration revision. This value is in RFC3339 text format. *)
    effective : bool option;
        (** Output only. A bit indicating whether this configuration has been applied to all managed instances in the group. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?current_revision:string -> ?effective:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The state of the accelerator topology.

@canonical Gcloud_compute_v1.Instance_group_manager_status_accelerator_topology_state *)
module Instance_group_manager_status_accelerator_topology_state : sig
  type t =
    | ACTIVATING  (** The accelerator topology is being activated. *)
    | ACTIVE  (** The accelerator topology is active. *)
    | ACTIVE_DEGRADED
        (** The accelerator topology is active but operating in degraded mode. *)
    | DEACTIVATING  (** The accelerator topology is being deactivated. *)
    | FAILED  (** The accelerator topology failed. *)
    | INCOMPLETE
        (** The configuration is incomplete and the accelerator topology cannot be activated due to insufficient number of running VMs. *)
    | REACTIVATING  (** The accelerator topology is being reactivated. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Container for structured error details providing additional context specific to the encountered error code.

@canonical Gcloud_compute_v1.Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error_errors_item_error_details_item *)
module
  Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error_errors_item_error_details_item : sig
  type t = {
    error_info : Error_info.t option;
        (** Error information containing structured domain, reason, and metadata. *)
    help : Help.t option;
        (** Links and information to help the user resolve the error. *)
    localized_message : Localized_message.t option;
        (** A localized human-readable error message intended for end users. *)
    quota_info : Quota_exceeded_info.t option;
        (** Details about quota limits and metrics when a quota is exceeded. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error_info:Error_info.t ->
    ?help:Help.t ->
    ?localized_message:Localized_message.t ->
    ?quota_info:Quota_exceeded_info.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a single error encountered during the processing of an operation.

@canonical Gcloud_compute_v1.Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error_errors_item *)
module
  Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error_errors_item : sig
  type t = {
    code : string option;
        (** \[Output Only\] The error type identifier for this error. *)
    error_details :
      Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error_errors_item_error_details_item
      .t
      list
      option;
        (** \[Output Only\] An optional list of messages that contain the error details. There is a set of defined message types to use for providing details.The syntax depends on the error code. For example, QuotaExceededInfo will have details when the error code is QUOTA_EXCEEDED. *)
    location : string option;
        (** \[Output Only\] Indicates the field in the request that caused the error. This property is optional. *)
    message : string option;
        (** \[Output Only\] An optional, human-readable error message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:string ->
    ?error_details:
      Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error_errors_item_error_details_item
      .t
      list ->
    ?location:string ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Encountered errors.

@canonical Gcloud_compute_v1.Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error *)
module
  Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error : sig
  type t = {
    errors :
      Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error_errors_item
      .t
      list
      option;
        (** \[Output Only\] The array of errors encountered while processing this operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?errors:
      Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error_errors_item
      .t
      list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [stateDetails] member of {!Gcloud_compute_v1.Instance_group_manager_status_accelerator_topology.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details *)
module
  Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details : sig
  type t = {
    error :
      Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error
      .t
      option;
        (** Output only. Encountered errors. *)
    timestamp : string option;
        (** Output only. Timestamp is shown only if there is an error. The field has // RFC3339 // text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error:
      Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details_error
      .t ->
    ?timestamp:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [appliedAcceleratorTopologies] member of {!Gcloud_compute_v1.Instance_group_manager_status.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_status_accelerator_topology *)
module Instance_group_manager_status_accelerator_topology : sig
  type t = {
    accelerator_topology : string option;
        [@ocaml.doc
          "Output only. Topology in the format of: \"16x16\", \"4x4x4\", etc. \
           The value is the same as configured in the WorkloadPolicy."]
    state : Instance_group_manager_status_accelerator_topology_state.t option;
        (** Output only. The state of the accelerator topology. *)
    state_details :
      Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details
      .t
      option;
        (** Output only. The result of the latest accelerator topology state check. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerator_topology:string ->
    ?state:Instance_group_manager_status_accelerator_topology_state.t ->
    ?state_details:
      Instance_group_manager_status_accelerator_topology_accelerator_topology_state_details
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Container for structured error details providing additional context specific to the encountered error code.

@canonical Gcloud_compute_v1.Instance_group_manager_status_bulk_instance_operation_last_progress_check_error_errors_item_error_details_item *)
module
  Instance_group_manager_status_bulk_instance_operation_last_progress_check_error_errors_item_error_details_item : sig
  type t = {
    error_info : Error_info.t option;
        (** Error information containing structured domain, reason, and metadata. *)
    help : Help.t option;
        (** Links and information to help the user resolve the error. *)
    localized_message : Localized_message.t option;
        (** A localized human-readable error message intended for end users. *)
    quota_info : Quota_exceeded_info.t option;
        (** Details about quota limits and metrics when a quota is exceeded. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error_info:Error_info.t ->
    ?help:Help.t ->
    ?localized_message:Localized_message.t ->
    ?quota_info:Quota_exceeded_info.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a single error encountered during the processing of an operation.

@canonical Gcloud_compute_v1.Instance_group_manager_status_bulk_instance_operation_last_progress_check_error_errors_item *)
module
  Instance_group_manager_status_bulk_instance_operation_last_progress_check_error_errors_item : sig
  type t = {
    code : string option;
        (** \[Output Only\] The error type identifier for this error. *)
    error_details :
      Instance_group_manager_status_bulk_instance_operation_last_progress_check_error_errors_item_error_details_item
      .t
      list
      option;
        (** \[Output Only\] An optional list of messages that contain the error details. There is a set of defined message types to use for providing details.The syntax depends on the error code. For example, QuotaExceededInfo will have details when the error code is QUOTA_EXCEEDED. *)
    location : string option;
        (** \[Output Only\] Indicates the field in the request that caused the error. This property is optional. *)
    message : string option;
        (** \[Output Only\] An optional, human-readable error message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:string ->
    ?error_details:
      Instance_group_manager_status_bulk_instance_operation_last_progress_check_error_errors_item_error_details_item
      .t
      list ->
    ?location:string ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Errors encountered during bulk instance operation.

@canonical Gcloud_compute_v1.Instance_group_manager_status_bulk_instance_operation_last_progress_check_error *)
module
  Instance_group_manager_status_bulk_instance_operation_last_progress_check_error : sig
  type t = {
    errors :
      Instance_group_manager_status_bulk_instance_operation_last_progress_check_error_errors_item
      .t
      list
      option;
        (** \[Output Only\] The array of errors encountered while processing this operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?errors:
      Instance_group_manager_status_bulk_instance_operation_last_progress_check_error_errors_item
      .t
      list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [lastProgressCheck] member of {!Gcloud_compute_v1.Instance_group_manager_status_bulk_instance_operation.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_status_bulk_instance_operation_last_progress_check *)
module Instance_group_manager_status_bulk_instance_operation_last_progress_check : sig
  type t = {
    error :
      Instance_group_manager_status_bulk_instance_operation_last_progress_check_error
      .t
      option;
        (** Output only. Errors encountered during bulk instance operation. *)
    timestamp : string option;
        (** Output only. Timestamp of the last progress check of bulk instance operation. Timestamp is in RFC3339 text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error:
      Instance_group_manager_status_bulk_instance_operation_last_progress_check_error
      .t ->
    ?timestamp:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Bulk instance operation is the creation of VMs in a MIG when the targetSizePolicy.mode is set to BULK.

@canonical Gcloud_compute_v1.Instance_group_manager_status_bulk_instance_operation *)
module Instance_group_manager_status_bulk_instance_operation : sig
  type t = {
    in_progress : bool option;
        (** Output only. Informs whether bulk instance operation is in progress. *)
    last_progress_check :
      Instance_group_manager_status_bulk_instance_operation_last_progress_check
      .t
      option;
        (** Output only. Information from the last progress check of bulk instance operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?in_progress:bool ->
    ?last_progress_check:
      Instance_group_manager_status_bulk_instance_operation_last_progress_check
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The list of instance statuses and the number of instances in this managed instance group that have the status. For more information about how to interpret each status check the instance lifecycle documentation. Currently only shown for TPU MIGs.

@canonical Gcloud_compute_v1.Instance_group_manager_status_instance_status_summary *)
module Instance_group_manager_status_instance_status_summary : sig
  type t = {
    deprovisioning : int option;
        (** Output only. The number of instances in the managed instance group that have DEPROVISIONING status. *)
    non_existent : int option;
        (** Output only. The number of instances that have not been created yet or have been deleted. Includes only instances that would be shown in the listManagedInstances method and not all instances that have been deleted in the lifetime of the MIG. Does not include FlexStart instances that are waiting for the resources availability, they are considered as 'pending'. *)
    pending : int option;
        (** Output only. The number of instances in the managed instance group that have PENDING status, that is FlexStart instances that are waiting for resources. Instances that do not exist because of the other reasons are counted as 'non_existent'. *)
    pending_stop : int option;
        (** Output only. The number of instances in the managed instance group that have PENDING_STOP status. *)
    provisioning : int option;
        (** Output only. The number of instances in the managed instance group that have PROVISIONING status. *)
    repairing : int option;
        (** Output only. The number of instances in the managed instance group that have REPAIRING status. *)
    running : int option;
        (** Output only. The number of instances in the managed instance group that have RUNNING status. *)
    staging : int option;
        (** Output only. The number of instances in the managed instance group that have STAGING status. *)
    stopped : int option;
        (** Output only. The number of instances in the managed instance group that have STOPPED status. *)
    stopping : int option;
        (** Output only. The number of instances in the managed instance group that have STOPPING status. *)
    suspended : int option;
        (** Output only. The number of instances in the managed instance group that have SUSPENDED status. *)
    suspending : int option;
        (** Output only. The number of instances in the managed instance group that have SUSPENDING status. *)
    terminated : int option;
        (** Output only. The number of instances in the managed instance group that have TERMINATED status. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?deprovisioning:int ->
    ?non_existent:int ->
    ?pending:int ->
    ?pending_stop:int ->
    ?provisioning:int ->
    ?repairing:int ->
    ?running:int ->
    ?staging:int ->
    ?stopped:int ->
    ?stopping:int ->
    ?suspended:int ->
    ?suspending:int ->
    ?terminated:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [perInstanceConfigs] member of {!Gcloud_compute_v1.Instance_group_manager_status_stateful.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_status_stateful_per_instance_configs *)
module Instance_group_manager_status_stateful_per_instance_configs : sig
  type t = {
    all_effective : bool option;
        (** Output only. A bit indicating if all of the group's per-instance configurations (listed in the output of a listPerInstanceConfigs API call) have status EFFECTIVE or there are no per-instance-configs. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?all_effective:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [stateful] member of {!Gcloud_compute_v1.Instance_group_manager_status.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_status_stateful *)
module Instance_group_manager_status_stateful : sig
  type t = {
    has_stateful_config : bool option;
        (** Output only. A bit indicating whether the managed instance group has stateful configuration, that is, if you have configured any items in a stateful policy or in per-instance configs. The group might report that it has no stateful configuration even when there is still some preserved state on a managed instance, for example, if you have deleted all PICs but not yet applied those deletions. *)
    per_instance_configs :
      Instance_group_manager_status_stateful_per_instance_configs.t option;
        (** Output only. Status of per-instance configurations on the instances. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?has_stateful_config:bool ->
    ?per_instance_configs:
      Instance_group_manager_status_stateful_per_instance_configs.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [versionTarget] member of {!Gcloud_compute_v1.Instance_group_manager_status.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_status_version_target *)
module Instance_group_manager_status_version_target : sig
  type t = {
    is_reached : bool option;
        (** Output only. A bit indicating whether version target has been reached in this managed instance group, i.e. all instances are in their target version. Instances' target version are specified byversion field on Instance Group Manager. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?is_reached:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [status] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_status *)
module Instance_group_manager_status : sig
  type t = {
    all_instances_config :
      Instance_group_manager_status_all_instances_config.t option;
        (** Output only. Status of all-instances configuration on the group. *)
    applied_accelerator_topologies :
      Instance_group_manager_status_accelerator_topology.t list option;
        (** Output only. The accelerator topology applied to this MIG. Currently only one accelerator topology is supported. *)
    autoscaler : string option;
        (** Output only. The URL of theAutoscaler that targets this instance group manager. *)
    bulk_instance_operation :
      Instance_group_manager_status_bulk_instance_operation.t option;
        (** Output only. The status of bulk instance operation. *)
    current_instance_statuses :
      Instance_group_manager_status_instance_status_summary.t option;
        (** Output only. The list of instance statuses and the number of instances in this managed instance group that have the status. Currently only shown for TPU MIGs *)
    is_stable : bool option;
        (** Output only. A bit indicating whether the managed instance group is in a stable state. A stable state means that: none of the instances in the managed instance group is currently undergoing any type of change (for example, creation, restart, or deletion); no future changes are scheduled for instances in the managed instance group; and the managed instance group itself is not being modified. *)
    stateful : Instance_group_manager_status_stateful.t option;
        (** Output only. Stateful status of the given Instance Group Manager. *)
    version_target : Instance_group_manager_status_version_target.t option;
        (** Output only. A status of consistency of Instances' versions with their target version specified by version field on Instance Group Manager. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?all_instances_config:Instance_group_manager_status_all_instances_config.t ->
    ?applied_accelerator_topologies:
      Instance_group_manager_status_accelerator_topology.t list ->
    ?autoscaler:string ->
    ?bulk_instance_operation:
      Instance_group_manager_status_bulk_instance_operation.t ->
    ?current_instance_statuses:
      Instance_group_manager_status_instance_status_summary.t ->
    ?is_stable:bool ->
    ?stateful:Instance_group_manager_status_stateful.t ->
    ?version_target:Instance_group_manager_status_version_target.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The mode of target size policy based on which the MIG creates its VMs individually or all at once.

@canonical Gcloud_compute_v1.Instance_group_manager_target_size_policy_mode *)
module Instance_group_manager_target_size_policy_mode : sig
  type t =
    | BULK
        (** The mode in which the MIG creates VMs all at once. In this mode, if the MIG is unable to create even one VM, the MIG waits until all VMs can be created at the same time. *)
    | INDIVIDUAL
        (** The mode in which the MIG creates VMs individually. In this mode, if the MIG is unable to create a VM, the MIG will continue to create the other VMs in the group. This is the default mode. *)
    | UNSPECIFIED_MODE
        (** If mode is unspecified, MIG will behave as in the default [INDIVIDUAL] mode. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [targetSizePolicy] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_target_size_policy *)
module Instance_group_manager_target_size_policy : sig
  type t = {
    mode : Instance_group_manager_target_size_policy_mode.t option;
        (** The mode of target size policy based on which the MIG creates its VMs individually or all at once. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?mode:Instance_group_manager_target_size_policy_mode.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The instance redistribution policy for regional managed instance groups. Valid values are:

{ul
{- PROACTIVE (default): The group attempts to maintain an even distribution of VM instances across zones in the region.}
{- NONE: For non-autoscaled groups, proactive redistribution is disabled.}}

@canonical Gcloud_compute_v1.Instance_group_manager_update_policy_instance_redistribution_type *)
module Instance_group_manager_update_policy_instance_redistribution_type : sig
  type t =
    | NONE
        (** No action is being proactively performed in order to bring this IGM to its target instance distribution. *)
    | PROACTIVE
        (** This IGM will actively converge to its target instance distribution. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Minimal action to be taken on an instance. Use this option to minimize disruption as much as possible or to apply a more disruptive action than is necessary.

{ul
{- To limit disruption as much as possible, set the minimal action toREFRESH. If your update requires a more disruptive action, Compute Engine performs the necessary action to execute the update.}
{- To apply a more disruptive action than is strictly necessary, set the minimal action to RESTART or REPLACE. For example, Compute Engine does not need to restart a VM to change its metadata. But if your application reads instance metadata only when a VM is restarted, you can set the minimal action to RESTART in order to pick up metadata changes.}}

@canonical Gcloud_compute_v1.Instance_group_manager_update_policy_minimal_action *)
module Instance_group_manager_update_policy_minimal_action : sig
  type t =
    | NONE  (** Do not perform any action. *)
    | REFRESH  (** Do not stop the instance. *)
    | REPLACE
        (** (Default.) Replace the instance according to the replacement method option. *)
    | RESTART  (** Stop the instance and start it again. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Most disruptive action that is allowed to be taken on an instance. You can specify either NONE to forbid any actions,REFRESH to avoid restarting the VM and to limit disruption as much as possible. RESTART to allow actions that can be applied without instance replacing or REPLACE to allow all possible actions. If the Updater determines that the minimal update action needed is more disruptive than most disruptive allowed action you specify it will not perform the update at all.

@canonical Gcloud_compute_v1.Instance_group_manager_update_policy_most_disruptive_allowed_action *)
module Instance_group_manager_update_policy_most_disruptive_allowed_action : sig
  type t =
    | NONE  (** Do not perform any action. *)
    | REFRESH  (** Do not stop the instance. *)
    | REPLACE
        (** (Default.) Replace the instance according to the replacement method option. *)
    | RESTART  (** Stop the instance and start it again. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** What action should be used to replace instances. See minimal_action.REPLACE

@canonical Gcloud_compute_v1.Instance_group_manager_update_policy_replacement_method *)
module Instance_group_manager_update_policy_replacement_method : sig
  type t =
    | RECREATE  (** Instances will be recreated (with the same name) *)
    | SUBSTITUTE
        (** Default option: instances will be deleted and created (with a new name) *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The type of update process. You can specify either PROACTIVE so that the MIG automatically updates VMs to the latest configurations orOPPORTUNISTIC so that you can select the VMs that you want to update.

@canonical Gcloud_compute_v1.Instance_group_manager_update_policy_type *)
module Instance_group_manager_update_policy_type : sig
  type t =
    | OPPORTUNISTIC
        (** MIG will apply new configurations to existing VMs only when you selectively target specific or all VMs to be updated. *)
    | PROACTIVE
        (** MIG will automatically apply new configurations to all or a subset of existing VMs and also to new VMs that are added to the group. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [updatePolicy] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_update_policy *)
module Instance_group_manager_update_policy : sig
  type t = {
    instance_redistribution_type :
      Instance_group_manager_update_policy_instance_redistribution_type.t option;
        (** The instance redistribution policy for regional managed instance groups. Valid values are:

{ul
{- PROACTIVE (default): The group attempts to maintain an even distribution of VM instances across zones in the region.}
{- NONE: For non-autoscaled groups, proactive redistribution is disabled.}} *)
    max_surge : Fixed_or_percent.t option;
        (** The maximum number of instances that can be created above the specifiedtargetSize during the update process. This value can be either a fixed number or, if the group has 10 or more instances, a percentage. If you set a percentage, the number of instances is rounded if necessary.  The default value for maxSurge is a fixed value equal to the number of zones in which the managed instance group operates.

At least one of either maxSurge ormaxUnavailable must be greater than 0. Learn more about maxSurge. *)
    max_unavailable : Fixed_or_percent.t option;
        (** The maximum number of instances that can be unavailable during the update process. An instance is considered available if all of the following conditions are satisfied:

{[
 - The instance's status is
 RUNNING. 
]}

{ul
{- If there is a health check on the instance group, the instance's health check status must be HEALTHY at least once. If there is no health check on the group, then the instance only needs to have a status of RUNNING to be considered available.}}

This value can be either a fixed number or, if the group has 10 or more instances, a percentage. If you set a percentage, the number of instances is rounded if necessary. The default value formaxUnavailable is a fixed value equal to the number of zones in which the managed instance group operates.

At least one of either maxSurge ormaxUnavailable must be greater than 0. Learn more about maxUnavailable. *)
    minimal_action :
      Instance_group_manager_update_policy_minimal_action.t option;
        (** Minimal action to be taken on an instance. Use this option to minimize disruption as much as possible or to apply a more disruptive action than is necessary.

{ul
{- To limit disruption as much as possible, set the minimal action toREFRESH. If your update requires a more disruptive action, Compute Engine performs the necessary action to execute the update.}
{- To apply a more disruptive action than is strictly necessary, set the minimal action to RESTART or REPLACE. For example, Compute Engine does not need to restart a VM to change its metadata. But if your application reads instance metadata only when a VM is restarted, you can set the minimal action to RESTART in order to pick up metadata changes.}} *)
    most_disruptive_allowed_action :
      Instance_group_manager_update_policy_most_disruptive_allowed_action.t
      option;
        (** Most disruptive action that is allowed to be taken on an instance. You can specify either NONE to forbid any actions,REFRESH to avoid restarting the VM and to limit disruption as much as possible. RESTART to allow actions that can be applied without instance replacing or REPLACE to allow all possible actions. If the Updater determines that the minimal update action needed is more disruptive than most disruptive allowed action you specify it will not perform the update at all. *)
    replacement_method :
      Instance_group_manager_update_policy_replacement_method.t option;
        (** What action should be used to replace instances. See minimal_action.REPLACE *)
    type_ : Instance_group_manager_update_policy_type.t option;
        (** The type of update process. You can specify either PROACTIVE so that the MIG automatically updates VMs to the latest configurations orOPPORTUNISTIC so that you can select the VMs that you want to update. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_redistribution_type:
      Instance_group_manager_update_policy_instance_redistribution_type.t ->
    ?max_surge:Fixed_or_percent.t ->
    ?max_unavailable:Fixed_or_percent.t ->
    ?minimal_action:Instance_group_manager_update_policy_minimal_action.t ->
    ?most_disruptive_allowed_action:
      Instance_group_manager_update_policy_most_disruptive_allowed_action.t ->
    ?replacement_method:
      Instance_group_manager_update_policy_replacement_method.t ->
    ?type_:Instance_group_manager_update_policy_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [versions] member of {!Gcloud_compute_v1.Instance_group_manager.t}.

@canonical Gcloud_compute_v1.Instance_group_manager_version *)
module Instance_group_manager_version : sig
  type t = {
    instance_template : string option;
        (** The URL of the instance template that is specified for this managed instance group. The group uses this template to create new instances in the managed instance group until the [targetSize] for this version is reached. The templates for existing instances in the group do not change unless you run recreateInstances, runapplyUpdatesToInstances, or set the group'supdatePolicy.type to PROACTIVE; in those cases, existing instances are updated until the [targetSize] for this version is reached. *)
    name : string option;
        (** Name of the version. Unique among all versions in the scope of this managed instance group. *)
    target_size : Fixed_or_percent.t option;
        (** Specifies the intended number of instances to be created from theinstanceTemplate. The final number of instances created from the template will be equal to:

{[
 - If expressed as a fixed number, the minimum of either
  targetSize.fixed or
  instanceGroupManager.targetSize is used.
 - if expressed as a percent, the targetSize
 would be (targetSize.percent/100 *
 InstanceGroupManager.targetSize) If there is a remainder, the
 number is rounded.
]}

If unset, this version will update any remaining instances not updated by another version. ReadStarting a canary update for more information. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_template:string ->
    ?name:string ->
    ?target_size:Fixed_or_percent.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a Managed Instance Group resource.

An instance group is a collection of VM instances that you can manage as a single entity. For more information, readInstance groups.

For zonal Managed Instance Group, use the instanceGroupManagers resource.

For regional Managed Instance Group, use theregionInstanceGroupManagers resource.

@canonical Gcloud_compute_v1.Instance_group_manager *)
module Instance_group_manager : sig
  type t = {
    all_instances_config : Instance_group_manager_all_instances_config.t option;
        (** Specifies configuration that overrides the instance template configuration for the group. *)
    auto_healing_policies :
      Instance_group_manager_auto_healing_policy.t list option;
        (** The autohealing policy for this managed instance group. You can specify only one value. *)
    base_instance_name : string option;
        [@ocaml.doc
          "The base instance name is a prefix that you want to attach to the \
           names of all VMs in a MIG. The maximum character length is 58 and \
           the name must comply with RFC1035 format.\n\n\
           When a VM is created in the group, the MIG appends a hyphen and a \
           random four-character string to the base instance name. If you want \
           the MIG to assign sequential numbers instead of a random string, \
           then end the base instance name with a hyphen followed by one or \
           more hash symbols. The hash symbols indicate the number of digits. \
           For example, a base instance name of \"vm-###\" results in \
           \"vm-001\" as a VM name. \\@pattern a-z"]
    creation_timestamp : string option;
        (** Output only. The creation timestamp for this managed instance group inRFC3339 text format. *)
    current_actions : Instance_group_manager_actions_summary.t option;
        (** Output only. The list of instance actions and the number of instances in this managed instance group that are scheduled for each of those actions. *)
    description : string option;
        (** An optional description of this resource. *)
    distribution_policy : Distribution_policy.t option;
        (** Policy specifying the intended distribution of managed instances across zones in a regional managed instance group. *)
    fingerprint : string option;
        (** Fingerprint of this resource. This field may be used in optimistic locking. It will be ignored when inserting an InstanceGroupManager. An up-to-date fingerprint must be provided in order to update the InstanceGroupManager, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make a get() request to retrieve an InstanceGroupManager. *)
    id : int64 option;
        (** Output only. A unique identifier for this resource type. The server generates this identifier. *)
    instance_flexibility_policy :
      Instance_group_manager_instance_flexibility_policy.t option;
        (** Instance flexibility allowing MIG to create VMs from multiple types of machines. Instance flexibility configuration on MIG overrides instance template configuration. *)
    instance_group : string option;
        (** Output only. The URL of the Instance Group resource. *)
    instance_lifecycle_policy :
      Instance_group_manager_instance_lifecycle_policy.t option;
        (** The repair policy for this managed instance group. *)
    instance_template : string option;
        (** The URL of the instance template that is specified for this managed instance group. The group uses this template to create all new instances in the managed instance group. The templates for existing instances in the group do not change unless you run recreateInstances, runapplyUpdatesToInstances, or set the group'supdatePolicy.type to PROACTIVE. *)
    kind : string option;
        (** Output only. The resource type, which is alwayscompute#instanceGroupManager for managed instance groups. Default: [compute#instanceGroupManager]. *)
    list_managed_instances_results :
      Instance_group_manager_list_managed_instances_results.t option;
        (** Pagination behavior of the listManagedInstances API method for this managed instance group. *)
    name : string option;
        (** The name of the managed instance group. The name must be 1-63 characters long, and comply withRFC1035. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    named_ports : Named_port.t list option;
        (** \[Output Only\] Named ports configured on the Instance Groups complementary to this Instance Group Manager. *)
    region : string option;
        (** Output only. \[Output Only\] The URL of theregion where the managed instance group resides (for regional resources). *)
    resource_policies : Instance_group_manager_resource_policies.t option;
        (** Resource policies for this managed instance group. *)
    satisfies_pzi : bool option;  (** Output only. Reserved for future use. *)
    satisfies_pzs : bool option;  (** Output only. Reserved for future use. *)
    self_link : string option;
        (** Output only. The URL for this managed instance group. The server defines this URL. *)
    standby_policy : Instance_group_manager_standby_policy.t option;
        (** Standby policy for stopped and suspended instances. *)
    stateful_policy : Stateful_policy.t option;
        (** Stateful configuration for this Instanced Group Manager *)
    status : Instance_group_manager_status.t option;
        (** Output only. The status of this managed instance group. *)
    target_pools : string list option;
        (** The URLs for all TargetPool resources to which instances in theinstanceGroup field are added. The target pools automatically apply to all of the instances in the managed instance group. *)
    target_size : int option;
        (** The target number of running instances for this managed instance group. You can reduce this number by using the instanceGroupManager deleteInstances or abandonInstances methods. Resizing the group also changes this number. *)
    target_size_policy : Instance_group_manager_target_size_policy.t option;
        (** The policy that specifies how the MIG creates its VMs to achieve the target size. *)
    target_stopped_size : int option;
        (** The target number of stopped instances for this managed instance group. This number changes when you:

{ul
{- Stop instance using the stopInstances method or start instances using the startInstances method.}
{- Manually change the targetStoppedSize using the update method.}} *)
    target_suspended_size : int option;
        (** The target number of suspended instances for this managed instance group. This number changes when you:

{ul
{- Suspend instance using the suspendInstances method or resume instances using the resumeInstances method.}
{- Manually change the targetSuspendedSize using the update method.}} *)
    update_policy : Instance_group_manager_update_policy.t option;
        (** The update policy for this managed instance group. *)
    versions : Instance_group_manager_version.t list option;
        (** Specifies the instance templates used by this managed instance group to create instances.

Each version is defined by an instanceTemplate and aname. Every version can appear at most once per instance group. This field overrides the top-level instanceTemplate field. Read more about therelationships between these fields. Exactly one version must leave thetargetSize field unset. That version will be applied to all remaining instances. For more information, read aboutcanary updates. *)
    zone : string option;
        (** Output only. The URL of azone where the managed instance group is located (for zonal resources). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?all_instances_config:Instance_group_manager_all_instances_config.t ->
    ?auto_healing_policies:Instance_group_manager_auto_healing_policy.t list ->
    ?base_instance_name:string ->
    ?creation_timestamp:string ->
    ?current_actions:Instance_group_manager_actions_summary.t ->
    ?description:string ->
    ?distribution_policy:Distribution_policy.t ->
    ?fingerprint:string ->
    ?id:int64 ->
    ?instance_flexibility_policy:
      Instance_group_manager_instance_flexibility_policy.t ->
    ?instance_group:string ->
    ?instance_lifecycle_policy:
      Instance_group_manager_instance_lifecycle_policy.t ->
    ?instance_template:string ->
    ?kind:string ->
    ?list_managed_instances_results:
      Instance_group_manager_list_managed_instances_results.t ->
    ?name:string ->
    ?named_ports:Named_port.t list ->
    ?region:string ->
    ?resource_policies:Instance_group_manager_resource_policies.t ->
    ?satisfies_pzi:bool ->
    ?satisfies_pzs:bool ->
    ?self_link:string ->
    ?standby_policy:Instance_group_manager_standby_policy.t ->
    ?stateful_policy:Stateful_policy.t ->
    ?status:Instance_group_manager_status.t ->
    ?target_pools:string list ->
    ?target_size:int ->
    ?target_size_policy:Instance_group_manager_target_size_policy.t ->
    ?target_stopped_size:int ->
    ?target_suspended_size:int ->
    ?update_policy:Instance_group_manager_update_policy.t ->
    ?versions:Instance_group_manager_version.t list ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [error] member of {!Gcloud_compute_v1.Instance_managed_by_igm_error.t}.

@canonical Gcloud_compute_v1.Instance_managed_by_igm_error_managed_instance_error *)
module Instance_managed_by_igm_error_managed_instance_error : sig
  type t = {
    code : string option;  (** Output only. Error code. *)
    message : string option;  (** Output only. Error message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?code:string -> ?message:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Action that managed instance group was executing on the instance when the error occurred. Possible values:

@canonical Gcloud_compute_v1.Instance_managed_by_igm_error_instance_action_details_action *)
module Instance_managed_by_igm_error_instance_action_details_action : sig
  type t =
    | ABANDONING
        (** The managed instance group is abandoning this instance. The instance will be removed from the instance group and from any target pools that are associated with this group. *)
    | CREATING
        (** The managed instance group is creating this instance. If the group fails to create this instance, it will try again until it is successful. *)
    | CREATING_WITHOUT_RETRIES
        (** The managed instance group is attempting to create this instance only once. If the group fails to create this instance, it does not try again and the group's targetSize value is decreased. *)
    | DELETING
        (** The managed instance group is permanently deleting this instance. *)
    | NONE
        (** The managed instance group has not scheduled any actions for this instance. *)
    | RECREATING  (** The managed instance group is recreating this instance. *)
    | REFRESHING
        (** The managed instance group is applying configuration changes to the instance without stopping it. For example, the group can update the target pool list for an instance without stopping that instance. *)
    | RESTARTING  (** The managed instance group is restarting this instance. *)
    | RESUMING  (** The managed instance group is resuming this instance. *)
    | STARTING  (** The managed instance group is starting this instance. *)
    | STOPPING  (** The managed instance group is stopping this instance. *)
    | SUSPENDING  (** The managed instance group is suspending this instance. *)
    | VERIFYING
        (** The managed instance group is verifying this already created instance. Verification happens every time the instance is (re)created or restarted and consists of:

{ol
{- Waiting until health check specified as part of this managed instance group's autohealing policy reports HEALTHY. Note: Applies only if autohealing policy has a health check specified}
{- Waiting for addition verification steps performed as post-instance creation (subject to future extensions).}} *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [version] member of {!Gcloud_compute_v1.Instance_managed_by_igm_error_instance_action_details.t}.

@canonical Gcloud_compute_v1.Managed_instance_version *)
module Managed_instance_version : sig
  type t = {
    instance_template : string option;
        (** Output only. \[Output Only\] The intended template of the instance. This field is empty when current_action is one of \{ DELETING, ABANDONING \}. *)
    name : string option;
        (** Output only. \[Output Only\] Name of the version. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instance_template:string -> ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [instanceActionDetails] member of {!Gcloud_compute_v1.Instance_managed_by_igm_error.t}.

@canonical Gcloud_compute_v1.Instance_managed_by_igm_error_instance_action_details *)
module Instance_managed_by_igm_error_instance_action_details : sig
  type t = {
    action :
      Instance_managed_by_igm_error_instance_action_details_action.t option;
        (** Output only. Action that managed instance group was executing on the instance when the error occurred. Possible values: *)
    instance : string option;
        (** Output only. The URL of the instance. The URL can be set even if the instance has not yet been created. *)
    version : Managed_instance_version.t option;
        (** Output only. Version this instance was created from, or was being created from, but the creation failed. Corresponds to one of the versions that were set on the Instance Group Manager resource at the time this instance was being created. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?action:Instance_managed_by_igm_error_instance_action_details_action.t ->
    ?instance:string ->
    ?version:Managed_instance_version.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Instance_group_managers_list_errors_response.t}.

@canonical Gcloud_compute_v1.Instance_managed_by_igm_error *)
module Instance_managed_by_igm_error : sig
  type t = {
    error : Instance_managed_by_igm_error_managed_instance_error.t option;
        (** Output only. Contents of the error. *)
    instance_action_details :
      Instance_managed_by_igm_error_instance_action_details.t option;
        (** Output only. Details of the instance action that triggered this error. May be null, if the error was not caused by an action on an instance. This field is optional. *)
    timestamp : string option;
        (** Output only. The time that this error occurred. This value is in RFC3339 text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error:Instance_managed_by_igm_error_managed_instance_error.t ->
    ?instance_action_details:
      Instance_managed_by_igm_error_instance_action_details.t ->
    ?timestamp:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The current action that the managed instance group has scheduled for the instance. Possible values:

{ul
{- NONE The instance is running, and the managed instance group does not have any scheduled actions for this instance.}
{- CREATING The managed instance group is creating this instance. If the group fails to create this instance, it will try again until it is successful.}
{- CREATING_WITHOUT_RETRIES The managed instance group is attempting to create this instance only once. If the group fails to create this instance, it does not try again and the group'stargetSize value is decreased instead.}
{- RECREATING The managed instance group is recreating this instance.}
{- DELETING The managed instance group is permanently deleting this instance.}
{- ABANDONING The managed instance group is abandoning this instance. The instance will be removed from the instance group and from any target pools that are associated with this group.}
{- RESTARTING The managed instance group is restarting the instance.}
{- REFRESHING The managed instance group is applying configuration changes to the instance without stopping it. For example, the group can update the target pool list for an instance without stopping that instance.}
{- VERIFYING The managed instance group has created the instance and it is in the process of being verified.}}

@canonical Gcloud_compute_v1.Managed_instance_current_action *)
module Managed_instance_current_action : sig
  type t =
    | ABANDONING
        (** The managed instance group is abandoning this instance. The instance will be removed from the instance group and from any target pools that are associated with this group. *)
    | CREATING
        (** The managed instance group is creating this instance. If the group fails to create this instance, it will try again until it is successful. *)
    | CREATING_WITHOUT_RETRIES
        (** The managed instance group is attempting to create this instance only once. If the group fails to create this instance, it does not try again and the group's targetSize value is decreased. *)
    | DELETING
        (** The managed instance group is permanently deleting this instance. *)
    | NONE
        (** The managed instance group has not scheduled any actions for this instance. *)
    | RECREATING  (** The managed instance group is recreating this instance. *)
    | REFRESHING
        (** The managed instance group is applying configuration changes to the instance without stopping it. For example, the group can update the target pool list for an instance without stopping that instance. *)
    | RESTARTING  (** The managed instance group is restarting this instance. *)
    | RESUMING  (** The managed instance group is resuming this instance. *)
    | STARTING  (** The managed instance group is starting this instance. *)
    | STOPPING  (** The managed instance group is stopping this instance. *)
    | SUSPENDING  (** The managed instance group is suspending this instance. *)
    | VERIFYING
        (** The managed instance group is verifying this already created instance. Verification happens every time the instance is (re)created or restarted and consists of:

{ol
{- Waiting until health check specified as part of this managed instance group's autohealing policy reports HEALTHY. Note: Applies only if autohealing policy has a health check specified}
{- Waiting for addition verification steps performed as post-instance creation (subject to future extensions).}} *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The current detailed instance health state.

@canonical Gcloud_compute_v1.Managed_instance_instance_health_detailed_health_state *)
module Managed_instance_instance_health_detailed_health_state : sig
  type t =
    | DRAINING
        (** The instance is being drained. The existing connections to the instance have time to complete, but the new ones are being refused. *)
    | HEALTHY
        (** The instance is reachable i.e. a connection to the application health checking endpoint can be established, and conforms to the requirements defined by the health check. *)
    | TIMEOUT
        (** The instance is unreachable i.e. a connection to the application health checking endpoint cannot be established, or the server does not respond within the specified timeout. *)
    | UNHEALTHY
        (** The instance is reachable, but does not conform to the requirements defined by the health check. *)
    | UNKNOWN
        (** The health checking system is aware of the instance but its health is not known at the moment. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [instanceHealth] member of {!Gcloud_compute_v1.Managed_instance.t}.

@canonical Gcloud_compute_v1.Managed_instance_instance_health *)
module Managed_instance_instance_health : sig
  type t = {
    detailed_health_state :
      Managed_instance_instance_health_detailed_health_state.t option;
        (** Output only. \[Output Only\] The current detailed instance health state. *)
    health_check : string option;
        (** Output only. \[Output Only\] The URL for the health check that verifies whether the instance is healthy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?detailed_health_state:
      Managed_instance_instance_health_detailed_health_state.t ->
    ?health_check:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The status of the instance. This field is empty when the instance does not exist.

@canonical Gcloud_compute_v1.Managed_instance_instance_status *)
module Managed_instance_instance_status : sig
  type t =
    | DEPROVISIONING
        (** The instance is halted and we are performing tear down tasks like network deprogramming, releasing quota, IP, tearing down disks etc. *)
    | PENDING
        (** For Flex Start provisioning instance is waiting for available capacity from Dynamic Workload Scheduler (DWS). *)
    | PENDING_STOP  (** The instance is gracefully shutting down. *)
    | PROVISIONING  (** Resources are being allocated for the instance. *)
    | REPAIRING  (** The instance is in repair. *)
    | RUNNING  (** The instance is running. *)
    | STAGING
        (** All required resources have been allocated and the instance is being started. *)
    | STOPPED  (** The instance has stopped successfully. *)
    | STOPPING
        (** The instance is currently stopping (either being deleted or killed). *)
    | SUSPENDED  (** The instance has suspended. *)
    | SUSPENDING  (** The instance is suspending. *)
    | TERMINATED
        (** The instance has stopped (either by explicit action or underlying failure). *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Container for structured error details providing additional context specific to the encountered error code.

@canonical Gcloud_compute_v1.Managed_instance_last_attempt_errors_errors_item_error_details_item *)
module Managed_instance_last_attempt_errors_errors_item_error_details_item : sig
  type t = {
    error_info : Error_info.t option;
        (** Error information containing structured domain, reason, and metadata. *)
    help : Help.t option;
        (** Links and information to help the user resolve the error. *)
    localized_message : Localized_message.t option;
        (** A localized human-readable error message intended for end users. *)
    quota_info : Quota_exceeded_info.t option;
        (** Details about quota limits and metrics when a quota is exceeded. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?error_info:Error_info.t ->
    ?help:Help.t ->
    ?localized_message:Localized_message.t ->
    ?quota_info:Quota_exceeded_info.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a single error encountered during the processing of an operation.

@canonical Gcloud_compute_v1.Managed_instance_last_attempt_errors_errors_item *)
module Managed_instance_last_attempt_errors_errors_item : sig
  type t = {
    code : string option;
        (** \[Output Only\] The error type identifier for this error. *)
    error_details :
      Managed_instance_last_attempt_errors_errors_item_error_details_item.t list
      option;
        (** \[Output Only\] An optional list of messages that contain the error details. There is a set of defined message types to use for providing details.The syntax depends on the error code. For example, QuotaExceededInfo will have details when the error code is QUOTA_EXCEEDED. *)
    location : string option;
        (** \[Output Only\] Indicates the field in the request that caused the error. This property is optional. *)
    message : string option;
        (** \[Output Only\] An optional, human-readable error message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:string ->
    ?error_details:
      Managed_instance_last_attempt_errors_errors_item_error_details_item.t list ->
    ?location:string ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] Encountered errors during the last attempt to create or delete the instance.

@canonical Gcloud_compute_v1.Managed_instance_last_attempt_errors *)
module Managed_instance_last_attempt_errors : sig
  type t = {
    errors : Managed_instance_last_attempt_errors_errors_item.t list option;
        (** \[Output Only\] The array of errors encountered while processing this operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?errors:Managed_instance_last_attempt_errors_errors_item.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [lastAttempt] member of {!Gcloud_compute_v1.Managed_instance.t}.

@canonical Gcloud_compute_v1.Managed_instance_last_attempt *)
module Managed_instance_last_attempt : sig
  type t = {
    errors : Managed_instance_last_attempt_errors.t option;
        (** Output only. \[Output Only\] Encountered errors during the last attempt to create or delete the instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?errors:Managed_instance_last_attempt_errors.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [propertiesFromFlexibilityPolicy] member of {!Gcloud_compute_v1.Managed_instance.t}.

@canonical Gcloud_compute_v1.Managed_instance_properties_from_flexibility_policy *)
module Managed_instance_properties_from_flexibility_policy : sig
  type t = {
    disks : Attached_disk.t list option;
        (** List of disks to be attached to the instance. *)
    machine_type : string option;
        (** Output only. The machine type to be used for this instance. *)
    min_cpu_platform : string option;
        (** Name of the minimum CPU platform to be used by this instance. e.g. 'Intel Ice Lake'. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disks:Attached_disk.t list ->
    ?machine_type:string ->
    ?min_cpu_platform:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [scheduling] member of {!Gcloud_compute_v1.Managed_instance.t}.

@canonical Gcloud_compute_v1.Managed_instance_scheduling *)
module Managed_instance_scheduling : sig
  type t = {
    graceful_shutdown_timestamp : string option;
        (** Output only. The timestamp at which the underlying instance will be triggered for graceful shutdown if it is configured. This is in RFC3339 text format. *)
    termination_timestamp : string option;
        (** Output only. The timestamp at which the managed instance will be terminated. This is in RFC3339 text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?graceful_shutdown_timestamp:string ->
    ?termination_timestamp:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [shutdownDetails] member of {!Gcloud_compute_v1.Managed_instance.t}.

@canonical Gcloud_compute_v1.Managed_instance_shutdown_details *)
module Managed_instance_shutdown_details : sig
  type t = {
    max_duration : Duration.t option;
        (** Output only. The duration for graceful shutdown. Only applicable when the instance is in [PENDING_STOP] state. *)
    request_timestamp : string option;
        (** Output only. Past timestamp indicating the beginning of [PENDING_STOP] state of instance in RFC3339 text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?max_duration:Duration.t -> ?request_timestamp:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The eventual status of the instance. The instance group manager will not be identified as stable till each managed instance reaches its targetStatus.

@canonical Gcloud_compute_v1.Managed_instance_target_status *)
module Managed_instance_target_status : sig
  type t =
    | ABANDONED
        (** The managed instance will eventually be ABANDONED, i.e. dissociated from the managed instance group. *)
    | DELETED  (** The managed instance will eventually be DELETED. *)
    | INVALID  (** Only present to map the STATUS_INVALID value. *)
    | RUNNING  (** The managed instance will eventually reach status RUNNING. *)
    | STOPPED
        (** The managed instance will eventually reach status TERMINATED. *)
    | SUSPENDED
        (** The managed instance will eventually reach status SUSPENDED. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A Managed Instance resource.

@canonical Gcloud_compute_v1.Managed_instance *)
module Managed_instance : sig
  type t = {
    current_action : Managed_instance_current_action.t option;
        (** Output only. \[Output Only\] The current action that the managed instance group has scheduled for the instance. Possible values:

{ul
{- NONE The instance is running, and the managed instance group does not have any scheduled actions for this instance.}
{- CREATING The managed instance group is creating this instance. If the group fails to create this instance, it will try again until it is successful.}
{- CREATING_WITHOUT_RETRIES The managed instance group is attempting to create this instance only once. If the group fails to create this instance, it does not try again and the group'stargetSize value is decreased instead.}
{- RECREATING The managed instance group is recreating this instance.}
{- DELETING The managed instance group is permanently deleting this instance.}
{- ABANDONING The managed instance group is abandoning this instance. The instance will be removed from the instance group and from any target pools that are associated with this group.}
{- RESTARTING The managed instance group is restarting the instance.}
{- REFRESHING The managed instance group is applying configuration changes to the instance without stopping it. For example, the group can update the target pool list for an instance without stopping that instance.}
{- VERIFYING The managed instance group has created the instance and it is in the process of being verified.}} *)
    id : int64 option;
        (** Output only. \[Output only\] The unique identifier for this resource. This field is empty when instance does not exist. *)
    instance : string option;
        (** Output only. \[Output Only\] The URL of the instance. The URL can exist even if the instance has not yet been created. *)
    instance_health : Managed_instance_instance_health.t list option;
        (** Output only. \[Output Only\] Health state of the instance per health-check. *)
    instance_status : Managed_instance_instance_status.t option;
        (** Output only. \[Output Only\] The status of the instance. This field is empty when the instance does not exist. *)
    last_attempt : Managed_instance_last_attempt.t option;
        (** Output only. \[Output Only\] Information about the last attempt to create or delete the instance. *)
    name : string option;
        (** Output only. \[Output Only\] The name of the instance. The name always exists even if the instance has not yet been created. *)
    preserved_state_from_config : Preserved_state.t option;
        (** Output only. \[Output Only\] Preserved state applied from per-instance config for this instance. *)
    preserved_state_from_policy : Preserved_state.t option;
        (** Output only. \[Output Only\] Preserved state generated based on stateful policy for this instance. *)
    properties_from_flexibility_policy :
      Managed_instance_properties_from_flexibility_policy.t option;
        (** Output only. \[Output Only\] Instance properties selected for this instance resulting from InstanceFlexibilityPolicy. *)
    scheduling : Managed_instance_scheduling.t option;
        (** Output only. Information about the termination timestamp of the instance, if applicable. *)
    shutdown_details : Managed_instance_shutdown_details.t option;
        (** Output only. Specifies the graceful shutdown details if the instance is in [PENDING_STOP] state or there is a programmed stop scheduled. *)
    target_status : Managed_instance_target_status.t option;
        (** Output only. The eventual status of the instance. The instance group manager will not be identified as stable till each managed instance reaches its targetStatus. *)
    version : Managed_instance_version.t option;
        (** Output only. \[Output Only\] Intended version of this instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?current_action:Managed_instance_current_action.t ->
    ?id:int64 ->
    ?instance:string ->
    ?instance_health:Managed_instance_instance_health.t list ->
    ?instance_status:Managed_instance_instance_status.t ->
    ?last_attempt:Managed_instance_last_attempt.t ->
    ?name:string ->
    ?preserved_state_from_config:Preserved_state.t ->
    ?preserved_state_from_policy:Preserved_state.t ->
    ?properties_from_flexibility_policy:
      Managed_instance_properties_from_flexibility_policy.t ->
    ?scheduling:Managed_instance_scheduling.t ->
    ?shutdown_details:Managed_instance_shutdown_details.t ->
    ?target_status:Managed_instance_target_status.t ->
    ?version:Managed_instance_version.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

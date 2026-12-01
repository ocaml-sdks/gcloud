(** Schemas (part 60): see {!Gcloud_compute_v1}. *)

(**/**)

module Accelerator_config = Schemas_61.Accelerator_config

(**/**)

(** Indicates if the reservation allocation strategy is static (DENSE) or dynamic (STANDARD). Defaults to DENSE.

@canonical Gcloud_compute_v1.Future_resources_spec_deployment_type *)
module Future_resources_spec_deployment_type : sig
  type t =
    | DENSE
        (** The reserved capacity is made up of densely deployed reservation blocks. *)
    | DEPLOYMENT_TYPE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Preference for this location.

@canonical Gcloud_compute_v1.Future_resources_spec_location_policy_location_preference *)
module Future_resources_spec_location_policy_location_preference : sig
  type t =
    | ALLOW  (** Location is allowed for use. *)
    | DENY  (** Location is prohibited. *)
    | PREFERENCE_UNSPECIFIED  (** Default value, unused. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Preference for a single specified location.

@canonical Gcloud_compute_v1.Future_resources_spec_location_policy_location *)
module Future_resources_spec_location_policy_location : sig
  type t = {
    preference :
      Future_resources_spec_location_policy_location_preference.t option;
        (** Preference for this location. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?preference:Future_resources_spec_location_policy_location_preference.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specification of locations to create resources in.

@canonical Gcloud_compute_v1.Future_resources_spec_location_policy *)
module Future_resources_spec_location_policy : sig
  type t = {
    locations :
      Future_resources_spec_location_policy_location.t
      Gcloud_runtime.String_map.t
      option;
        (** Preferences for specified locations. Keys of the map are locations - zones, in format of 'zones/'. Values are preferences for the zones. If a zone is not specified in this map, it is ALLOWed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?locations:
      Future_resources_spec_location_policy_location.t
      Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The VM family that all instances scheduled against this reservation must belong to. Use for TPU reservations.

@canonical Gcloud_compute_v1.Future_resources_spec_aggregate_resources_vm_family *)
module Future_resources_spec_aggregate_resources_vm_family : sig
  type t =
    | VM_FAMILY_CLOUD_TPU_DEVICE_CT3
    | VM_FAMILY_CLOUD_TPU_LITE_DEVICE_CT5L
    | VM_FAMILY_CLOUD_TPU_LITE_POD_SLICE_CT5LP
    | VM_FAMILY_CLOUD_TPU_LITE_POD_SLICE_CT6E
    | VM_FAMILY_CLOUD_TPU_POD_SLICE_CT3P
    | VM_FAMILY_CLOUD_TPU_POD_SLICE_CT4P
    | VM_FAMILY_CLOUD_TPU_POD_SLICE_CT5P
    | VM_FAMILY_CLOUD_TPU_POD_SLICE_TPU7X
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Workload type. Use for TPU reservations.

@canonical Gcloud_compute_v1.Future_resources_spec_aggregate_resources_workload_type *)
module Future_resources_spec_aggregate_resources_workload_type : sig
  type t =
    | BATCH
        (** Reserved resources will be optimized for BATCH workloads, such as ML training. *)
    | SERVING
        (** Reserved resources will be optimized for SERVING workloads, such as ML inference. *)
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [aggregateResources] member of {!Gcloud_compute_v1.Future_resources_spec_target_resources.t}.

@canonical Gcloud_compute_v1.Future_resources_spec_aggregate_resources *)
module Future_resources_spec_aggregate_resources : sig
  type t = {
    accelerator_count : int64 option;
        (** Size of the request, in accelerator (chip) count. *)
    vm_family : Future_resources_spec_aggregate_resources_vm_family.t option;
        (** The VM family that all instances scheduled against this reservation must belong to. Use for TPU reservations. *)
    workload_type :
      Future_resources_spec_aggregate_resources_workload_type.t option;
        (** Workload type. Use for TPU reservations. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerator_count:int64 ->
    ?vm_family:Future_resources_spec_aggregate_resources_vm_family.t ->
    ?workload_type:Future_resources_spec_aggregate_resources_workload_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Disk interface. Defaults to SCSI.

@canonical Gcloud_compute_v1.Future_resources_spec_local_ssd_partition_disk_interface *)
module Future_resources_spec_local_ssd_partition_disk_interface : sig
  type t =
    | NVME
    | SCSI
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [localSsdPartitions] member of {!Gcloud_compute_v1.Future_resources_spec_specific_sku_resources.t}.

@canonical Gcloud_compute_v1.Future_resources_spec_local_ssd_partition *)
module Future_resources_spec_local_ssd_partition : sig
  type t = {
    disk_interface :
      Future_resources_spec_local_ssd_partition_disk_interface.t option;
        (** Disk interface. Defaults to SCSI. *)
    disk_size_gb : int64 option;  (** The size of the disk in GB. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disk_interface:Future_resources_spec_local_ssd_partition_disk_interface.t ->
    ?disk_size_gb:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [specificSkuResources] member of {!Gcloud_compute_v1.Future_resources_spec_target_resources.t}.

@canonical Gcloud_compute_v1.Future_resources_spec_specific_sku_resources *)
module Future_resources_spec_specific_sku_resources : sig
  type t = {
    instance_count : int64 option;
        (** Size of the request, in instance count. *)
    local_ssd_partitions :
      Future_resources_spec_local_ssd_partition.t list option;
        (** Local SSD partitions. You do not have to include SSD partitions that are built in the machine type. *)
    machine_type : string option;
        (** The machine type to use for instances that will use the reservation. This field only accepts machine type names. e.g. n2-standard-4 and does not accept machine type full or partial url. e.g. projects/my-l7ilb-project/zones/us-central1-a/machineTypes/n2-standard-4. Use for GPU reservations. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_count:int64 ->
    ?local_ssd_partitions:Future_resources_spec_local_ssd_partition.t list ->
    ?machine_type:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specification of reserved resources.

@canonical Gcloud_compute_v1.Future_resources_spec_target_resources *)
module Future_resources_spec_target_resources : sig
  type t = {
    aggregate_resources : Future_resources_spec_aggregate_resources.t option;
    specific_sku_resources :
      Future_resources_spec_specific_sku_resources.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aggregate_resources:Future_resources_spec_aggregate_resources.t ->
    ?specific_sku_resources:Future_resources_spec_specific_sku_resources.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies a flexible time range with flexible start time and duration.

It is possible to specify a contradictory time range that cannot be matched by any Interval. This causes a validation error.

@canonical Gcloud_compute_v1.Flexible_time_range *)
module Flexible_time_range : sig
  type t = {
    max_duration : string option;
    min_duration : string option;
    start_time_not_earlier_than : string option;
    start_time_not_later_than : string option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?max_duration:string ->
    ?min_duration:string ->
    ?start_time_not_earlier_than:string ->
    ?start_time_not_later_than:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specification of resources to be created at some time in the future within an optionally specified set of locations, and within the specified time range.

@canonical Gcloud_compute_v1.Future_resources_spec *)
module Future_resources_spec : sig
  type t = {
    deployment_type : Future_resources_spec_deployment_type.t option;
        (** Indicates if the reservation allocation strategy is static (DENSE) or dynamic (STANDARD). Defaults to DENSE. *)
    location_policy : Future_resources_spec_location_policy.t option;
        (** Optional location policy allowing to exclude some zone(s) in which the resources must not be created. *)
    target_resources : Future_resources_spec_target_resources.t option;
        (** Specification of the reserved resources. *)
    time_range_spec : Flexible_time_range.t option;
        (** Specification of a time range in which the resources may be created. The time range specifies start of resource use and planned end of resource use. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?deployment_type:Future_resources_spec_deployment_type.t ->
    ?location_policy:Future_resources_spec_location_policy.t ->
    ?target_resources:Future_resources_spec_target_resources.t ->
    ?time_range_spec:Flexible_time_range.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A request to recommend the best way to consume the specified resources in the future.

@canonical Gcloud_compute_v1.Calendar_mode_advice_request *)
module Calendar_mode_advice_request : sig
  type t = {
    future_resources_specs :
      Future_resources_spec.t Gcloud_runtime.String_map.t option;
        (** Specification of resources to create in the future. The key of the map is an arbitrary string specified by the caller. Value of the map is a specification of required resources and their constraints. Currently only one value is allowed in this map. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?future_resources_specs:Future_resources_spec.t Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Status of recommendation in this location.

@canonical Gcloud_compute_v1.Future_resources_recommendation_other_location_status *)
module Future_resources_recommendation_other_location_status : sig
  type t =
    | CONDITIONS_NOT_MET
        (** The requested resources are offered in this location but the requested time window is does not meet the required conditions. *)
    | NOT_SUPPORTED
        (** The requested resources are not offered in this location. Retrying the request will not change this status. *)
    | NO_CAPACITY
        (** The requested resources are offered in this location and the requested time window is accepted but there is no capacity within the requested time window. *)
    | OTHER_LOCATION_STATUS_UNDEFINED  (** Default value, unused. *)
    | RECOMMENDED
        (** The requested resources are offered in this location and it is possible to request them. However, another location was better and was recommended. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Information about recommendation status for locations that were allowed but not used by the response.

@canonical Gcloud_compute_v1.Future_resources_recommendation_other_location *)
module Future_resources_recommendation_other_location : sig
  type t = {
    details : string option;
        (** Details (human readable) describing the situation. For example, if status is CONDITION_NOT_MET, then details contain information about the parameters of the time window that did not meet the required conditions. *)
    status : Future_resources_recommendation_other_location_status.t option;
        (** Status of recommendation in this location. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?details:string ->
    ?status:Future_resources_recommendation_other_location_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of recommendation. Currently only FUTURE_RESERVATION is supported.

@canonical Gcloud_compute_v1.Future_resources_recommendation_recommendation_type *)
module Future_resources_recommendation_recommendation_type : sig
  type t =
    | FUTURE_RESERVATION  (** A Future Reservation is recommended. *)
    | RECOMMENDATION_TYPE_UNSPECIFIED  (** Default value, unused. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Recommendation for single resources specification, to be created in the future.

@canonical Gcloud_compute_v1.Future_resources_recommendation *)
module Future_resources_recommendation : sig
  type t = {
    end_time : string option;
    location : string option;
        (** The advised location for resource usage. When a zone, in format 'zones/'. If not set, it means that no location is recommended - see other_locations for details. *)
    other_locations :
      Future_resources_recommendation_other_location.t
      Gcloud_runtime.String_map.t
      option;
        (** List of locations in the request scope that were not recommended. Keys of the map are zones, in format 'zones/'. The values are status information indicating the recommendation status. *)
    recommendation_id : string option;
        (** Unique id of the recommendation, a UUID string generated by the API. *)
    recommendation_type :
      Future_resources_recommendation_recommendation_type.t option;
        (** Type of recommendation. Currently only FUTURE_RESERVATION is supported. *)
    start_time : string option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?end_time:string ->
    ?location:string ->
    ?other_locations:
      Future_resources_recommendation_other_location.t
      Gcloud_runtime.String_map.t ->
    ?recommendation_id:string ->
    ?recommendation_type:Future_resources_recommendation_recommendation_type.t ->
    ?start_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A single recommendation to create requested resources. Contains detailed recommendations for every future resources specification specified in CalendarModeAdviceRequest.

@canonical Gcloud_compute_v1.Calendar_mode_recommendation *)
module Calendar_mode_recommendation : sig
  type t = {
    recommendations_per_spec :
      Future_resources_recommendation.t Gcloud_runtime.String_map.t option;
        (** Recommendations for every future resource specification passed in CalendarModeAdviceRequest. Keys of the map correspond to keys specified in the request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?recommendations_per_spec:
      Future_resources_recommendation.t Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A response containing the recommended way of creating the specified resources in the future. It contains (will contain) multiple recommendations that can be analyzed by the customer and the best one can be picked.

@canonical Gcloud_compute_v1.Calendar_mode_advice_response *)
module Calendar_mode_advice_response : sig
  type t = {
    recommendations : Calendar_mode_recommendation.t list option;
        (** Recommendations where, how and when to create the requested resources in order to maximize their obtainability and minimize cost. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?recommendations:Calendar_mode_recommendation.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Target distribution shape. You can specify the following values:ANY, ANY_SINGLE_ZONE, or BALANCED.

@canonical Gcloud_compute_v1.Capacity_advice_request_distribution_policy_target_shape *)
module Capacity_advice_request_distribution_policy_target_shape : sig
  type t =
    | ANY
        (** Picks zones for creating VM instances to fulfill the requested number of VMs within present resource constraints. *)
    | ANY_SINGLE_ZONE
        (** Creates all VM instances within a single zone. The zone is selected based on the present resource constraints. *)
    | BALANCED
        (** Prioritizes acquisition of resources, scheduling VMs in zones where resources are available while distributing VMs as evenly as possible across selected zones to minimize the impact of zonal failure. *)
    | TARGET_SHAPE_UNSPECIFIED  (** Default value, unused. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Zone configuration for the distribution policy.

@canonical Gcloud_compute_v1.Capacity_advice_request_distribution_policy_zone_configuration *)
module Capacity_advice_request_distribution_policy_zone_configuration : sig
  type t = {
    zone : string option;
        (** The URL of the zone. It can be a partial or full URL. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone 
]}

{ul
{- projects/project/zones/zone}
{- zones/zone}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?zone:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Distribution policy.

@canonical Gcloud_compute_v1.Capacity_advice_request_distribution_policy *)
module Capacity_advice_request_distribution_policy : sig
  type t = {
    target_shape :
      Capacity_advice_request_distribution_policy_target_shape.t option;
        (** Target distribution shape. You can specify the following values:ANY, ANY_SINGLE_ZONE, or BALANCED. *)
    zones :
      Capacity_advice_request_distribution_policy_zone_configuration.t list
      option;
        (** Zones where Capacity Advisor looks for capacity. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?target_shape:Capacity_advice_request_distribution_policy_target_shape.t ->
    ?zones:Capacity_advice_request_distribution_policy_zone_configuration.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the type of the disk.

@canonical Gcloud_compute_v1.Capacity_advice_request_instance_flexibility_policy_instance_selection_attached_disk_type *)
module
  Capacity_advice_request_instance_flexibility_policy_instance_selection_attached_disk_type : sig
  type t =
    | DISK_TYPE_UNSPECIFIED  (** Default value, unspecified disk type. *)
    | SCRATCH  (** Scratch disk (Local SSD). *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Attached disk configuration.

@canonical Gcloud_compute_v1.Capacity_advice_request_instance_flexibility_policy_instance_selection_attached_disk *)
module
  Capacity_advice_request_instance_flexibility_policy_instance_selection_attached_disk : sig
  type t = {
    type_ :
      Capacity_advice_request_instance_flexibility_policy_instance_selection_attached_disk_type
      .t
      option;
        (** Specifies the type of the disk. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?type_:
      Capacity_advice_request_instance_flexibility_policy_instance_selection_attached_disk_type
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Machine specification.

@canonical Gcloud_compute_v1.Capacity_advice_request_instance_flexibility_policy_instance_selection *)
module Capacity_advice_request_instance_flexibility_policy_instance_selection : sig
  type t = {
    disks :
      Capacity_advice_request_instance_flexibility_policy_instance_selection_attached_disk
      .t
      list
      option;
        (** Local SSDs. *)
    guest_accelerators : Accelerator_config.t list option;
        (** Accelerators configuration. *)
    machine_types : string list option;
        [@ocaml.doc "Full machine-type names, e.g. \"n1-standard-16\"."]
    rank : int64 option;
        (** Optional. Rank when prioritizing the shape flexibilities. The instance selections are considered in the ascending order of the rank. If not set, defaults to 0. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disks:
      Capacity_advice_request_instance_flexibility_policy_instance_selection_attached_disk
      .t
      list ->
    ?guest_accelerators:Accelerator_config.t list ->
    ?machine_types:string list ->
    ?rank:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specification of alternative, flexible instance configurations.

@canonical Gcloud_compute_v1.Capacity_advice_request_instance_flexibility_policy *)
module Capacity_advice_request_instance_flexibility_policy : sig
  type t = {
    instance_selections :
      Capacity_advice_request_instance_flexibility_policy_instance_selection.t
      Gcloud_runtime.String_map.t
      option;
        (** Named instance selections to configure properties. The key is an arbitrary, unique RFC1035 string that identifies the instance selection. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_selections:
      Capacity_advice_request_instance_flexibility_policy_instance_selection.t
      Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the provisioning model.

@canonical Gcloud_compute_v1.Capacity_advice_request_instance_properties_scheduling_provisioning_model *)
module Capacity_advice_request_instance_properties_scheduling_provisioning_model : sig
  type t =
    | FLEX_START
        (** Instance is provisioned using the Flex Start provisioning model and has a limited runtime. *)
    | RESERVATION_BOUND
        (** Bound to the lifecycle of the reservation in which it is provisioned. *)
    | SPOT  (** Heavily discounted, no guaranteed runtime. *)
    | STANDARD
        (** Standard provisioning with user controlled runtime, no discounts. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines the instance scheduling options.

@canonical Gcloud_compute_v1.Capacity_advice_request_instance_properties_scheduling *)
module Capacity_advice_request_instance_properties_scheduling : sig
  type t = {
    provisioning_model :
      Capacity_advice_request_instance_properties_scheduling_provisioning_model
      .t
      option;
        (** Specifies the provisioning model. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?provisioning_model:
      Capacity_advice_request_instance_properties_scheduling_provisioning_model
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Instance provisioning properties.

@canonical Gcloud_compute_v1.Capacity_advice_request_instance_properties *)
module Capacity_advice_request_instance_properties : sig
  type t = {
    scheduling : Capacity_advice_request_instance_properties_scheduling.t option;
        (** Specifies the scheduling options. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?scheduling:Capacity_advice_request_instance_properties_scheduling.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A request to provide Assistant Scores. These scores determine VM obtainability and preemption likelihood.

@canonical Gcloud_compute_v1.Capacity_advice_request *)
module Capacity_advice_request : sig
  type t = {
    distribution_policy : Capacity_advice_request_distribution_policy.t option;
        (** Policy specifying the distribution of instances across zones within the requested region. *)
    instance_flexibility_policy :
      Capacity_advice_request_instance_flexibility_policy.t option;
        (** Policy for instance selectors. *)
    instance_properties : Capacity_advice_request_instance_properties.t option;
        (** Instance properties for this request. *)
    size : int option;  (** The number of VM instances to request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?distribution_policy:Capacity_advice_request_distribution_policy.t ->
    ?instance_flexibility_policy:
      Capacity_advice_request_instance_flexibility_policy.t ->
    ?instance_properties:Capacity_advice_request_instance_properties.t ->
    ?size:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Groups information about a shard of capacity.

@canonical Gcloud_compute_v1.Capacity_advice_response_recommendation_scores *)
module Capacity_advice_response_recommendation_scores : sig
  type t = {
    estimated_uptime : string option;
        (** The estimated run time of the majority of Spot VMs in the request before preemption. The estimate is best-effort only. It is based on historical data and current conditions. *)
    obtainability : float option;
        (** The obtainability score indicates the likelihood of successfully obtaining (provisioning) the requested number of VMs. The score range is 0.0 through 1.0. Higher is better. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?estimated_uptime:string -> ?obtainability:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The provisioning model that you want to view recommendations for.

@canonical Gcloud_compute_v1.Capacity_advice_response_recommendation_shard_provisioning_model *)
module Capacity_advice_response_recommendation_shard_provisioning_model : sig
  type t =
    | FLEX_START
        (** Instance is provisioned using the Flex Start provisioning model and has a limited runtime. *)
    | RESERVATION_BOUND
        (** Bound to the lifecycle of the reservation in which it is provisioned. *)
    | SPOT  (** Heavily discounted, no guaranteed runtime. *)
    | STANDARD
        (** Standard provisioning with user controlled runtime, no discounts. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Shards represent blocks of uniform capacity in recommendations. Each shard is for a single zone and a single machine shape. Each shard defines a size expressed as the number of VMs.

@canonical Gcloud_compute_v1.Capacity_advice_response_recommendation_shard *)
module Capacity_advice_response_recommendation_shard : sig
  type t = {
    instance_count : int option;  (** The number of instances. *)
    machine_type : string option;
        (** The machine type corresponds to the instance selection in the request. *)
    provisioning_model :
      Capacity_advice_response_recommendation_shard_provisioning_model.t option;
        (** The provisioning model that you want to view recommendations for. *)
    zone : string option;  (** Output only. The zone name for this shard. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_count:int ->
    ?machine_type:string ->
    ?provisioning_model:
      Capacity_advice_response_recommendation_shard_provisioning_model.t ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Recommendation.

@canonical Gcloud_compute_v1.Capacity_advice_response_recommendation *)
module Capacity_advice_response_recommendation : sig
  type t = {
    scores : Capacity_advice_response_recommendation_scores.t option;
        (** Scores for the recommendation. *)
    shards : Capacity_advice_response_recommendation_shard.t list option;
        (** Shards represent blocks of uniform capacity in recommendations. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?scores:Capacity_advice_response_recommendation_scores.t ->
    ?shards:Capacity_advice_response_recommendation_shard.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A response contains scoring recommendations.

@canonical Gcloud_compute_v1.Capacity_advice_response *)
module Capacity_advice_response : sig
  type t = {
    recommendations : Capacity_advice_response_recommendation.t list option;
        (** Initially the API will provide one recommendation which balances the individual scores according to the service provider's preference. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?recommendations:Capacity_advice_response_recommendation.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies the type of the disk.

@canonical Gcloud_compute_v1.Capacity_history_request_instance_properties_attached_disk_type *)
module Capacity_history_request_instance_properties_attached_disk_type : sig
  type t =
    | DISK_TYPE_UNSPECIFIED  (** Default value, unused. *)
    | SCRATCH  (** Scratch disk (Local SSD). *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** AttachedDisk modeled after Instance's AttachedDisk.

@canonical Gcloud_compute_v1.Capacity_history_request_instance_properties_attached_disk *)
module Capacity_history_request_instance_properties_attached_disk : sig
  type t = {
    type_ :
      Capacity_history_request_instance_properties_attached_disk_type.t option;
        (** Specifies the type of the disk. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?type_:Capacity_history_request_instance_properties_attached_disk_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The provisioning model to get capacity history for. This field must be set to SPOT.

For more information, see Compute Engine instances provisioning models.

@canonical Gcloud_compute_v1.Capacity_history_request_instance_properties_scheduling_provisioning_model *)
module
  Capacity_history_request_instance_properties_scheduling_provisioning_model : sig
  type t =
    | FLEX_START
        (** Instance is provisioned using the Flex Start provisioning model and has a limited runtime. *)
    | RESERVATION_BOUND
        (** Bound to the lifecycle of the reservation in which it is provisioned. *)
    | SPOT  (** Heavily discounted, no guaranteed runtime. *)
    | STANDARD
        (** Standard provisioning with user controlled runtime, no discounts. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Scheduling options.

@canonical Gcloud_compute_v1.Capacity_history_request_instance_properties_scheduling *)
module Capacity_history_request_instance_properties_scheduling : sig
  type t = {
    provisioning_model :
      Capacity_history_request_instance_properties_scheduling_provisioning_model
      .t
      option;
        (** The provisioning model to get capacity history for. This field must be set to SPOT.

For more information, see Compute Engine instances provisioning models. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?provisioning_model:
      Capacity_history_request_instance_properties_scheduling_provisioning_model
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Instance properties for this request.

@canonical Gcloud_compute_v1.Capacity_history_request_instance_properties *)
module Capacity_history_request_instance_properties : sig
  type t = {
    disks :
      Capacity_history_request_instance_properties_attached_disk.t list option;
        (** Local SSDs. *)
    guest_accelerators : Accelerator_config.t list option;
        (** Accelerators configuration. *)
    machine_type : string option;
        (** The machine type for the VM, such as [n2-standard-4]. *)
    scheduling :
      Capacity_history_request_instance_properties_scheduling.t option;
        (** Specifies the scheduling options. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disks:Capacity_history_request_instance_properties_attached_disk.t list ->
    ?guest_accelerators:Accelerator_config.t list ->
    ?machine_type:string ->
    ?scheduling:Capacity_history_request_instance_properties_scheduling.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Location policy for this request.

@canonical Gcloud_compute_v1.Capacity_history_request_location_policy *)
module Capacity_history_request_location_policy : sig
  type t = {
    location : string option;
        (** The region or zone to get capacity history for.

It can be a partial or full URL. For example, the following are valid values:

{[
 - https://www.googleapis.com/compute/v1/projects/project/zones/zone 
]}

{ul
{- projects/project/zones/zone}
{- zones/zone}}

This field is optional. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?location:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [types] member of {!Gcloud_compute_v1.Capacity_history_request.t}.

@canonical Gcloud_compute_v1.Capacity_history_request_types_item *)
module Capacity_history_request_types_item : sig
  type t =
    | HISTORY_TYPE_UNSPECIFIED  (** Default value, unused. *)
    | PREEMPTION  (** Preemption history. *)
    | PRICE  (** Price history. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A request to get the capacity history.

@canonical Gcloud_compute_v1.Capacity_history_request *)
module Capacity_history_request : sig
  type t = {
    instance_properties : Capacity_history_request_instance_properties.t option;
        (** Instance properties for this request. *)
    location_policy : Capacity_history_request_location_policy.t option;
        (** Location policy for this request. *)
    types : Capacity_history_request_types_item.t list option;
        (** List of history types to get capacity history for. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_properties:Capacity_history_request_instance_properties.t ->
    ?location_policy:Capacity_history_request_location_policy.t ->
    ?types:Capacity_history_request_types_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a time interval, encoded as a Timestamp start (inclusive) and a Timestamp end (exclusive).

The start must be less than or equal to the end. When the start equals the end, the interval is empty (matches no time). When both start and end are unspecified, the interval matches any time.

@canonical Gcloud_compute_v1.Interval *)
module Interval : sig
  type t = {
    end_time : string option;
        (** Optional. Exclusive end of the interval.

If specified, a Timestamp matching this interval will have to be before the end. *)
    start_time : string option;
        (** Optional. Inclusive start of the interval.

If specified, a Timestamp matching this interval will have to be the same or after the start. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?end_time:string -> ?start_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A record of Spot VM preemption history.

@canonical Gcloud_compute_v1.Capacity_history_response_preemption_record *)
module Capacity_history_response_preemption_record : sig
  type t = {
    interval : Interval.t option;
        (** The time interval for this preemption record. *)
    preemption_rate : float option;
        (** The preemption rate during the interval, representing the fraction of Spot VMs that were preempted. Range: 0.0 to 1.0. Preemption rate is calculated as (total preempted Spots) / (total Spots that stopped running). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?interval:Interval.t -> ?preemption_rate:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents an amount of money with its currency type.

@canonical Gcloud_compute_v1.Money *)
module Money : sig
  type t = {
    currency_code : string option;
        (** The three-letter currency code defined in ISO 4217. *)
    nanos : int option;
        (** Number of nano (10^-9) units of the amount. The value must be between -999,999,999 and +999,999,999 inclusive. If [units] is positive, [nanos] must be positive or zero. If [units] is zero, [nanos] can be positive, zero, or negative. If [units] is negative, [nanos] must be negative or zero. For example $-1.75 is represented as [units]=-1 and [nanos]=-750,000,000. *)
    units : int64 option;
        [@ocaml.doc
          "The whole units of the amount. For example if [currencyCode] is \
           [\"USD\"], then 1 unit is one US dollar."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?currency_code:string -> ?nanos:int -> ?units:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A record of price history.

@canonical Gcloud_compute_v1.Capacity_history_response_price_record *)
module Capacity_history_response_price_record : sig
  type t = {
    interval : Interval.t option;
        (** The time interval for this price record. *)
    list_price : Money.t option;
        (** The Spot VM list price during the interval. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?interval:Interval.t -> ?list_price:Money.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Contains the capacity history.

@canonical Gcloud_compute_v1.Capacity_history_response *)
module Capacity_history_response : sig
  type t = {
    location : string option;
        (** Output only. The location (region or zone) for which the capacity history is returned. It is returned as a URL - For example,https://www.googleapis.com/compute/v1/projects/project/zones/zone. *)
    machine_type : string option;
        (** The machine type for which the capacity history is returned. *)
    preemption_history :
      Capacity_history_response_preemption_record.t list option;
        (** The preemption history for the requested machine type and location. *)
    price_history : Capacity_history_response_price_record.t list option;
        (** The price history for the requested machine type and location. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?location:string ->
    ?machine_type:string ->
    ?preemption_history:Capacity_history_response_preemption_record.t list ->
    ?price_history:Capacity_history_response_price_record.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 95): see {!Gcloud_compute_v1}. *)

(**/**)

module Attached_disk = Schemas_83.Attached_disk
module Instance_properties = Schemas_91.Instance_properties

(**/**)

(** Specification of machine type to use. Every position inside this message is an alternative. The count specified in the shape flexibility must not exceed the number of entries in per_instance_properties or the capacity of the name_pattern, if used.

@canonical Gcloud_compute_v1.Instance_flexibility_policy_instance_selection *)
module Instance_flexibility_policy_instance_selection : sig
  type t = {
    disks : Attached_disk.t list option;
        (** Disks to be attached to the instances created from in this selection. They override the disks specified in the instance properties. *)
    machine_types : string list option;
        (** Alternative machine types to use for instances that are created from these properties. This field only accepts a machine type names, for example [n2-standard-4] and not URLs or partial URLs. *)
    min_cpu_platform : string option;
        (** Name of the minimum CPU platform to be used by this instance selection. e.g. 'Intel Ice Lake'. *)
    rank : int64 option;
        (** Rank when prioritizing the shape flexibilities. The instance selections with rank are considered first, in the ascending order of the rank. If not set, defaults to 0. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disks:Attached_disk.t list ->
    ?machine_types:string list ->
    ?min_cpu_platform:string ->
    ?rank:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A flexible specification of machine types for instances to create.

@canonical Gcloud_compute_v1.Instance_flexibility_policy *)
module Instance_flexibility_policy : sig
  type t = {
    instance_selections :
      Instance_flexibility_policy_instance_selection.t
      Gcloud_runtime.String_map.t
      option;
        (** Specifies named instance selections that define properties for instances created in bulk. Key is an arbitrary, unique RFC1035 string that identifies the instance selection. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instance_selections:
      Instance_flexibility_policy_instance_selection.t
      Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Per-zone constraints on location policy for this zone.

@canonical Gcloud_compute_v1.Location_policy_location_constraints *)
module Location_policy_location_constraints : sig
  type t = {
    max_count : int option;
        (** Maximum number of items that are allowed to be placed in this zone. The value must be non-negative. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?max_count:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Preference for a given location. Set to either ALLOW orDENY.

@canonical Gcloud_compute_v1.Location_policy_location_preference *)
module Location_policy_location_preference : sig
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

(** Type of the [locations] member of {!Gcloud_compute_v1.Location_policy.t}.

@canonical Gcloud_compute_v1.Location_policy_location *)
module Location_policy_location : sig
  type t = {
    constraints : Location_policy_location_constraints.t option;
        (** Constraints that the caller requires on the result distribution in this zone. *)
    preference : Location_policy_location_preference.t option;
        (** Preference for a given location. Set to either ALLOW orDENY. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?constraints:Location_policy_location_constraints.t ->
    ?preference:Location_policy_location_preference.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Strategy for distributing VMs across zones in a region.

@canonical Gcloud_compute_v1.Location_policy_target_shape *)
module Location_policy_target_shape : sig
  type t =
    | ANY
        (** GCE picks zones for creating VM instances to fulfill the requested number of VMs within present resource constraints and to maximize utilization of unused zonal reservations. Recommended for batch workloads that do not require high availability. *)
    | ANY_SINGLE_ZONE
        (** GCE always selects a single zone for all the VMs, optimizing for resource quotas, available reservations and general capacity. Recommended for batch workloads that cannot tollerate distribution over multiple zones. This the default shape in Bulk Insert and Capacity Advisor APIs. *)
    | BALANCED
        (** GCE prioritizes acquisition of resources, scheduling VMs in zones where resources are available while distributing VMs as evenly as possible across allowed zones to minimize the impact of zonal failure. Recommended for highly available serving workloads. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [zones] member of {!Gcloud_compute_v1.Location_policy.t}.

@canonical Gcloud_compute_v1.Location_policy_zone_configuration *)
module Location_policy_zone_configuration : sig
  type t = {
    zone : string option;
        (** The URL of the zone. The zone must exist in the region where the request is called. Zones must be represented as valid partial URLs, such as zones/us-central1-a. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?zone:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for location policy among multiple possible locations (e.g. preferences for zone selection among zones in a single region).

@canonical Gcloud_compute_v1.Location_policy *)
module Location_policy : sig
  type t = {
    locations : Location_policy_location.t Gcloud_runtime.String_map.t option;
        (** Location configurations mapped by location name. Currently only zone names are supported and must be represented as valid internal URLs, such as zones/us-central1-a. The bulkInsert operation doesn't create instances in an AI zone, even if an AI zone is available in the specified region. For example, if you set a DENY preference for us-central1-a, Compute Engine will consider us-central1-b and us-central1-c for instance creation, but not us-central1-ai1a. Also, you can't use the locations\[\] configuration to allow instance creation in an AI zone. To include an AI zone in bulkInsert operations, use the locationPolicy.zones\[\] field. *)
    target_shape : Location_policy_target_shape.t option;
        (** Strategy for distributing VMs across zones in a region. *)
    zones : Location_policy_zone_configuration.t list option;
        (** The bulkInsert operation applies any preferences set in the locations field to the specific zones listed in the zones field if the same zones are specified in both fields. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?locations:Location_policy_location.t Gcloud_runtime.String_map.t ->
    ?target_shape:Location_policy_target_shape.t ->
    ?zones:Location_policy_zone_configuration.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Per-instance properties to be set on individual instances. To be extended in the future.

@canonical Gcloud_compute_v1.Bulk_insert_instance_resource_per_instance_properties *)
module Bulk_insert_instance_resource_per_instance_properties : sig
  type t = {
    hostname : string option;
        (** Specifies the hostname of the instance. More details in: https://cloud.google.com/compute/docs/instances/custom-hostname-vm#naming_convention *)
    name : string option;
        (** Output only. This field is only temporary. It will be removed. Do not use it. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?hostname:string -> ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A transient resource used in compute.instances.bulkInsert and compute.regionInstances.bulkInsert . This resource is not persisted anywhere, it is used only for processing the requests.

@canonical Gcloud_compute_v1.Bulk_insert_instance_resource *)
module Bulk_insert_instance_resource : sig
  type t = {
    count : int64 option;  (** The maximum number of instances to create. *)
    instance_flexibility_policy : Instance_flexibility_policy.t option;
        (** A specification of alternative machine types to use when creating instances. A single bulkInsert request can create instances with multiple different machine types based on capacity and quota availability. This field is supported only for regional bulkInsert requests. For more information, see About instance flexibility for VMs created in bulk. *)
    instance_properties : Instance_properties.t option;
        (** The instance properties defining the VM instances to be created. Required if sourceInstanceTemplate is not provided. *)
    location_policy : Location_policy.t option;
        (** Policy for choosing target zone. For more information, seeCreate VMs in bulk. *)
    min_count : int64 option;
        (** The minimum number of instances to create. If no min_count is specified then count is used as the default value. Ifmin_count instances cannot be created, then no instances will be created and instances already created will be deleted. *)
    name_pattern : string option;
        (** The string pattern used for the names of the VMs. Either name_pattern or per_instance_properties must be set. The pattern must contain one continuous sequence of placeholder hash characters (#) with each character corresponding to one digit of the generated instance name. Example: a name_pattern of inst-#### generates instance names such asinst-0001 and inst-0002. If existing instances in the same project and zone have names that match the name pattern then the generated instance numbers start after the biggest existing number. For example, if there exists an instance with nameinst-0050, then instance names generated using the patterninst-#### begin with inst-0051. The name pattern placeholder #...# can contain up to 18 characters. *)
    per_instance_properties :
      Bulk_insert_instance_resource_per_instance_properties.t
      Gcloud_runtime.String_map.t
      option;
        (** Per-instance properties to be set on individual instances. Keys of this map specify requested instance names. Can be empty if name_pattern is used. *)
    source_instance_template : string option;
        (** Specifies the instance template from which to create instances. You may combine sourceInstanceTemplate withinstanceProperties to override specific values from an existing instance template. Bulk API follows the semantics of JSON Merge Patch described by RFC 7396.

It can be a full or partial URL. For example, the following are all valid URLs to an instance template:

{[
  - https://www.googleapis.com/compute/v1/projects/project/global/instanceTemplates/instanceTemplate
  - projects/project/global/instanceTemplates/instanceTemplate
  - global/instanceTemplates/instanceTemplate
]}

This field is optional. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?count:int64 ->
    ?instance_flexibility_policy:Instance_flexibility_policy.t ->
    ?instance_properties:Instance_properties.t ->
    ?location_policy:Location_policy.t ->
    ?min_count:int64 ->
    ?name_pattern:string ->
    ?per_instance_properties:
      Bulk_insert_instance_resource_per_instance_properties.t
      Gcloud_runtime.String_map.t ->
    ?source_instance_template:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 93): see {!Gcloud_compute_v1}. *)

(**/**)

module Accelerator_config = Schemas_61.Accelerator_config
module Advanced_machine_features = Schemas_91.Advanced_machine_features
module Attached_disk = Schemas_83.Attached_disk
module Confidential_instance_config = Schemas_91.Confidential_instance_config
module Customer_encryption_key = Schemas_162.Customer_encryption_key
module Duration = Schemas_123.Duration
module Firewall = Schemas_24.Firewall
module Firewall_policy_rule = Schemas_10.Firewall_policy_rule
module Metadata = Schemas_90.Metadata
module Network_interface = Schemas_91.Network_interface
module Network_performance_config = Schemas_91.Network_performance_config
module Reservation_affinity = Schemas_91.Reservation_affinity
module Scheduling = Schemas_91.Scheduling
module Service_account = Schemas_91.Service_account
module Shielded_instance_config = Schemas_91.Shielded_instance_config
module Tags = Schemas_91.Tags
module Upcoming_maintenance = Schemas_94.Upcoming_maintenance
module Workload_identity_config = Schemas_91.Workload_identity_config

(**/**)

(** Type of the [disks] member of {!Gcloud_compute_v1.Instances_start_with_encryption_key_request.t}.

@canonical Gcloud_compute_v1.Customer_encryption_key_protected_disk *)
module Customer_encryption_key_protected_disk : sig
  type t = {
    disk_encryption_key : Customer_encryption_key.t option;
        (** Decrypts data associated with the disk with acustomer-supplied encryption key. *)
    source : string option;
        [@ocaml.doc
          "Specifies a valid partial or full URL to an existing Persistent \
           Disk resource. This field is only applicable for persistent disks. \
           For example:\n\n\
           \"source\": \"/compute/v1/projects/project_id/zones/zone/disks/ \
           disk_name"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disk_encryption_key:Customer_encryption_key.t ->
    ?source:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A set of Display Device options

@canonical Gcloud_compute_v1.Display_device *)
module Display_device : sig
  type t = {
    enable_display : bool option;
        (** Defines whether the instance has Display enabled. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?enable_display:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A guest attributes namespace/key/value entry.

@canonical Gcloud_compute_v1.Guest_attributes_entry *)
module Guest_attributes_entry : sig
  type t = {
    key : string option;  (** Key for the guest attribute entry. *)
    namespace : string option;  (** Namespace for the guest attribute entry. *)
    value : string option;  (** Value for the guest attribute entry. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key:string -> ?namespace:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Array of guest attribute namespace/key/value tuples.

@canonical Gcloud_compute_v1.Guest_attributes_value *)
module Guest_attributes_value : sig
  type t = { items : Guest_attributes_entry.t list option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?items:Guest_attributes_entry.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A guest attributes entry.

@canonical Gcloud_compute_v1.Guest_attributes *)
module Guest_attributes : sig
  type t = {
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#guestAttributes for guest attributes entry. Default: [compute#guestAttributes]. *)
    query_path : string option;
        (** The path to be queried. This can be the default namespace ('') or a nested namespace ('/') or a specified key ('/'). *)
    query_value : Guest_attributes_value.t option;
        (** Output only. \[Output Only\] The value of the requested queried path. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    variable_key : string option;  (** The key to search for. *)
    variable_value : string option;
        (** Output only. \[Output Only\] The value found for the requested key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?kind:string ->
    ?query_path:string ->
    ?query_value:Guest_attributes_value.t ->
    ?self_link:string ->
    ?variable_key:string ->
    ?variable_value:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

module Instance_key_revocation_action_type : sig
  type t =
    | KEY_REVOCATION_ACTION_TYPE_UNSPECIFIED
        (** Default value. This value is unused. *)
    | NONE  (** Indicates user chose no operation. *)
    | STOP
        (** Indicates user chose to opt for VM shutdown on key revocation. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "KeyRevocationActionType of the instance. Supported options are \"STOP\" and \
   \"NONE\". The default value is \"NONE\" if it is not specified.\n\n\
   @canonical Gcloud_compute_v1.Instance_key_revocation_action_type"]

(** Specifies which method should be used for encrypting the Local SSDs attached to the VM.

@canonical Gcloud_compute_v1.Instance_local_ssd_encryption_mode *)
module Instance_local_ssd_encryption_mode : sig
  type t =
    | EPHEMERAL_KEY_ENCRYPTION
        (** The given VM will opt-in for using ephemeral key for encryption of Local SSDs. The Local SSDs will not be able to recover data in case of VM crash. *)
    | LOCAL_SSD_ENCRYPTION_MODE_UNSPECIFIED
        (** The given VM will be encrypted using keys managed by the cloud infrastructure and the keys will be deleted when the VM is deleted. *)
    | STANDARD_ENCRYPTION
        (** The given VM will be encrypted using keys managed by the cloud infrastructure and the keys will be deleted when the VM is deleted. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Additional instance params.

@canonical Gcloud_compute_v1.Instance_params *)
module Instance_params : sig
  type t = {
    request_valid_for_duration : Duration.t option;
        (** Relative deadline for waiting for capacity. Relevant only for Instances.Insert API. *)
    resource_manager_tags : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Input only. Resource manager tags to be bound to the instance. Tag \
           keys and values have the same definition as resource manager tags. \
           Keys and values can be either in numeric format, such as \
           [tagKeys/{tag_key_id}] and [tagValues/{tag_value_id}] or in \
           namespaced format such as \
           [{org_id|project_id}/{tag_key_short_name}] and \
           [{tag_value_short_name}]. The field is ignored (both PUT & PATCH) \
           when empty."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?request_valid_for_duration:Duration.t ->
    ?resource_manager_tags:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The private IPv6 google access type for the VM. If not specified, use  INHERIT_FROM_SUBNETWORK as default.

@canonical Gcloud_compute_v1.Instance_private_ipv6_google_access *)
module Instance_private_ipv6_google_access : sig
  type t =
    | ENABLE_BIDIRECTIONAL_ACCESS_TO_GOOGLE
        (** Bidirectional private IPv6 access to/from Google services. If specified, the subnetwork who is attached to the instance's default network interface will be assigned an internal IPv6 prefix if it doesn't have before. *)
    | ENABLE_OUTBOUND_VM_ACCESS_TO_GOOGLE
        (** Outbound private IPv6 access from VMs in this subnet to Google services. If specified, the subnetwork who is attached to the instance's default network interface will be assigned an internal IPv6 prefix if it doesn't have before. *)
    | INHERIT_FROM_SUBNETWORK
        (** Each network interface inherits PrivateIpv6GoogleAccess from its subnetwork. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Effective values of predefined metadata keys for an instance.

@canonical Gcloud_compute_v1.Resource_status_effective_instance_metadata *)
module Resource_status_effective_instance_metadata : sig
  type t = {
    block_project_ssh_keys_metadata_value : bool option;
        (** Effective block-project-ssh-keys value at Instance level. *)
    enable_guest_attributes_metadata_value : bool option;
        (** Effective enable-guest-attributes value at Instance level. *)
    enable_os_inventory_metadata_value : bool option;
        (** Effective enable-os-inventory value at Instance level. *)
    enable_osconfig_metadata_value : bool option;
        (** Effective enable-osconfig value at Instance level. *)
    enable_oslogin_metadata_value : bool option;
        (** Effective enable-oslogin value at Instance level. *)
    gce_container_declaration_metadata_value : bool option;
        (** Effective gce-container-declaration value at Instance level. *)
    serial_port_enable_metadata_value : bool option;
        (** Effective serial-port-enable value at Instance level. *)
    serial_port_logging_enable_metadata_value : bool option;
        (** Effective serial-port-logging-enable value at Instance level. *)
    vm_dns_setting_metadata_value : string option;
        (** Effective VM DNS setting at Instance level. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?block_project_ssh_keys_metadata_value:bool ->
    ?enable_guest_attributes_metadata_value:bool ->
    ?enable_os_inventory_metadata_value:bool ->
    ?enable_osconfig_metadata_value:bool ->
    ?enable_oslogin_metadata_value:bool ->
    ?gce_container_declaration_metadata_value:bool ->
    ?serial_port_enable_metadata_value:bool ->
    ?serial_port_logging_enable_metadata_value:bool ->
    ?vm_dns_setting_metadata_value:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Additional location information of the running instance.

@canonical Gcloud_compute_v1.Resource_status_physical_host_topology_additional_attributes *)
module Resource_status_physical_host_topology_additional_attributes : sig
  type t = {
    accelerator_topology_ids : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Output only. The IDs of the accelerator topologies the instance \
           belongs to. For example The key will be topologies like \"4x4\", \
           \"2x2x2\" and the value will be the location ID of the topologies."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accelerator_topology_ids:string Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents the physical host topology of the host on which the VM is running.

@canonical Gcloud_compute_v1.Resource_status_physical_host_topology *)
module Resource_status_physical_host_topology : sig
  type t = {
    additional_attributes :
      Resource_status_physical_host_topology_additional_attributes.t option;
        (** Output only. \[Output Only\] Additional location information of the running instance. *)
    block : string option;
        (** \[Output Only\] The ID of the block in which the running instance is located. Instances within the same block experience low network latency. *)
    cluster : string option;
        (** \[Output Only\] The global name of the Compute Engine cluster where the running instance is located. *)
    host : string option;
        (** \[Output Only\] The ID of the host on which the running instance is located. Instances on the same host experience the lowest possible network latency. *)
    subblock : string option;
        (** \[Output Only\] The ID of the sub-block in which the running instance is located. Instances in the same sub-block experience lower network latency than instances in the same block. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?additional_attributes:
      Resource_status_physical_host_topology_additional_attributes.t ->
    ?block:string ->
    ?cluster:string ->
    ?host:string ->
    ?subblock:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Reservation consumption information that the instance is consuming from.

@canonical Gcloud_compute_v1.Resource_status_reservation_consumption_info *)
module Resource_status_reservation_consumption_info : sig
  type t = {
    consumed_reservation : string option;
        (** Output only. \[Output Only\] The full resource name of the reservation that this instance is consuming from. *)
    consumed_reservation_block : string option;
        (** Output only. \[Output Only\] The full resource name of the reservation block that this instance is consuming from. *)
    consumed_reservation_sub_block : string option;
        (** Output only. \[Output Only\] The full resource name of the reservation sub-block that this instance is consuming from. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?consumed_reservation:string ->
    ?consumed_reservation_block:string ->
    ?consumed_reservation_sub_block:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Protection tier for the workload which specifies the workload expectations in the event of infrastructure failures at data center (e.g. power and/or cooling failures).

@canonical Gcloud_compute_v1.Resource_status_scheduling_protection_tier *)
module Resource_status_scheduling_protection_tier : sig
  type t =
    | PROTECTION_TIER_CAPACITY_OPTIMIZED
        (** CAPACITY_OPTIMIZED capacity leverages redundancies (e.g. power, cooling) at the data center during normal operating conditions. In the event of infrastructure failures at data center (e.g. power and/or cooling failures), this workload may be disrupted. As a consequence, it has a weaker availability SLO than STANDARD. *)
    | PROTECTION_TIER_STANDARD
        (** STANDARD protection for workload that should be protected by redundancies (e.g. power, cooling) at the data center level. In the event of infrastructure failures at data center (e.g. power and/or cooling failures), this workload is expected to continue as normal using the redundancies. *)
    | PROTECTION_TIER_UNSPECIFIED  (** Unspecified protection tier. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [scheduling] member of {!Gcloud_compute_v1.Resource_status.t}.

@canonical Gcloud_compute_v1.Resource_status_scheduling *)
module Resource_status_scheduling : sig
  type t = {
    availability_domain : int option;
        (** Specifies the availability domain to place the instance in. The value must be a number between 1 and the number of availability domains specified in the spread placement policy attached to the instance. *)
    graceful_shutdown_timestamp : string option;
        (** Output only. Specifies the timestamp, when the instance will start graceful shutdown process, in RFC3339 text format. *)
    protection_tier : Resource_status_scheduling_protection_tier.t option;
        (** Output only. Protection tier for the workload which specifies the workload expectations in the event of infrastructure failures at data center (e.g. power and/or cooling failures). *)
    termination_timestamp : string option;
        (** Time in future when the instance will be terminated inRFC3339 text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?availability_domain:int ->
    ?graceful_shutdown_timestamp:string ->
    ?protection_tier:Resource_status_scheduling_protection_tier.t ->
    ?termination_timestamp:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Current stopping state of the instance.

@canonical Gcloud_compute_v1.Resource_status_shutdown_details_stop_state *)
module Resource_status_shutdown_details_stop_state : sig
  type t =
    | PENDING_STOP  (** The instance is gracefully shutting down. *)
    | STOPPING  (** The instance is stopping. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Target instance state.

@canonical Gcloud_compute_v1.Resource_status_shutdown_details_target_state *)
module Resource_status_shutdown_details_target_state : sig
  type t =
    | DELETED  (** The instance will be deleted. *)
    | STOPPED  (** The instance will be stopped. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies if the instance is in [PENDING_STOP] state or there is a programmed stop scheduled.

@canonical Gcloud_compute_v1.Resource_status_shutdown_details *)
module Resource_status_shutdown_details : sig
  type t = {
    max_duration : Duration.t option;
        (** The duration for graceful shutdown. Only applicable when [stop_state=PENDING_STOP]. *)
    request_timestamp : string option;
        (** Past timestamp indicating the beginning of current [stopState] in RFC3339 text format. *)
    stop_state : Resource_status_shutdown_details_stop_state.t option;
        (** Current stopping state of the instance. *)
    target_state : Resource_status_shutdown_details_target_state.t option;
        (** Target instance state. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?max_duration:Duration.t ->
    ?request_timestamp:string ->
    ?stop_state:Resource_status_shutdown_details_stop_state.t ->
    ?target_state:Resource_status_shutdown_details_target_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains output only fields. Use this sub-message for actual values set on Instance attributes as compared to the value requested by the user (intent) in their instance CRUD calls.

@canonical Gcloud_compute_v1.Resource_status *)
module Resource_status : sig
  type t = {
    effective_instance_metadata :
      Resource_status_effective_instance_metadata.t option;
        (** Output only. \[Output Only\] Effective metadata is a field that consolidates project, zonal instance settings, and instance-level predefined metadata keys to provide the overridden value for those metadata keys at the instance level. *)
    physical_host : string option;
        (** Output only. \[Output Only\] The precise location of your instance within the zone's data center, including the block, sub-block, and host. The field is formatted as follows: blockId/subBlockId/hostId. *)
    physical_host_topology : Resource_status_physical_host_topology.t option;
        (** Output only. \[Output Only\] A series of fields containing the global name of the Compute Engine cluster, as well as the ID of the block, sub-block, and host on which the running instance is located. *)
    reservation_consumption_info :
      Resource_status_reservation_consumption_info.t option;
        (** Output only. \[Output Only\] Reservation information that the instance is consuming from. *)
    scheduling : Resource_status_scheduling.t option;
    shutdown_details : Resource_status_shutdown_details.t option;
        (** Output only. \[Output Only\] Details about the instance stopping state. *)
    upcoming_maintenance : Upcoming_maintenance.t option;
        (** Upcoming Maintenance notification information. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?effective_instance_metadata:Resource_status_effective_instance_metadata.t ->
    ?physical_host:string ->
    ?physical_host_topology:Resource_status_physical_host_topology.t ->
    ?reservation_consumption_info:Resource_status_reservation_consumption_info.t ->
    ?scheduling:Resource_status_scheduling.t ->
    ?shutdown_details:Resource_status_shutdown_details.t ->
    ?upcoming_maintenance:Upcoming_maintenance.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The policy describes the baseline against which Instance boot integrity is measured.

@canonical Gcloud_compute_v1.Shielded_instance_integrity_policy *)
module Shielded_instance_integrity_policy : sig
  type t = {
    update_auto_learn_policy : bool option;
        (** Updates the integrity policy baseline using the measurements from the VM instance's most recent boot. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?update_auto_learn_policy:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The status of the instance. One of the following values: PROVISIONING, STAGING,RUNNING, STOPPING, SUSPENDING,SUSPENDED, REPAIRING, andTERMINATED. For more information about the status of the instance, see Instance life cycle.

@canonical Gcloud_compute_v1.Instance_status *)
module Instance_status : sig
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

(** Represents an Instance resource.

An instance is a virtual machine that is hosted on Google Cloud Platform. For more information, readVirtual Machine Instances.

@canonical Gcloud_compute_v1.Instance *)
module Instance : sig
  type t = {
    advanced_machine_features : Advanced_machine_features.t option;
        (** Controls for advanced machine-related behavior features. *)
    can_ip_forward : bool option;
        (** Allows this instance to send and receive packets with non-matching destination or source IPs. This is required if you plan to use this instance to forward routes. For more information, seeEnabling IP Forwarding. *)
    confidential_instance_config : Confidential_instance_config.t option;
        (** A set of Confidential Instance options. *)
    cpu_platform : string option;
        (** Output only. \[Output Only\] The CPU platform used by this instance. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    deletion_protection : bool option;
        (** Whether the resource should be protected against deletion. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    disks : Attached_disk.t list option;
        (** Array of disks associated with this instance. Persistent disks must be created before you can assign them. *)
    display_device : Display_device.t option;
        (** Enables display device for the instance. *)
    fingerprint : string option;
        (** Specifies a fingerprint for this resource, which is essentially a hash of the instance's contents and used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update the instance. You must always provide an up-to-date fingerprint hash in order to update the instance.

To see the latest fingerprint, make get() request to the instance. *)
    guest_accelerators : Accelerator_config.t list option;
        (** A list of the type and count of accelerator cards attached to the instance. *)
    hostname : string option;
        (** Specifies the hostname of the instance. The specified hostname must be RFC1035 compliant. If hostname is not specified, the default hostname is \[INSTANCE_NAME\].c.\[PROJECT_ID\].internal when using the global DNS, and \[INSTANCE_NAME\].\[ZONE\].c.\[PROJECT_ID\].internal when using zonal DNS. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    instance_encryption_key : Customer_encryption_key.t option;
        (** Encrypts suspended data for an instance with acustomer-managed encryption key.

If you are creating a new instance, this field will encrypt the local SSD and in-memory contents of the instance during the suspend operation.

If you do not provide an encryption key when creating the instance, then the local SSD and in-memory contents will be encrypted using an automatically generated key during the suspend operation. *)
    key_revocation_action_type : Instance_key_revocation_action_type.t option;
        [@ocaml.doc
          "KeyRevocationActionType of the instance. Supported options are \
           \"STOP\" and \"NONE\". The default value is \"NONE\" if it is not \
           specified."]
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#instance for instances. Default: [compute#instance]. *)
    label_fingerprint : string option;
        (** A fingerprint for this request, which is essentially a hash of the label's contents and used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels.

To see the latest fingerprint, make get() request to the instance. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels to apply to this instance. These can be later modified by the setLabels method. *)
    last_start_timestamp : string option;
        (** Output only. \[Output Only\] Last start timestamp inRFC3339 text format. *)
    last_stop_timestamp : string option;
        (** Output only. \[Output Only\] Last stop timestamp inRFC3339 text format. *)
    last_suspended_timestamp : string option;
        (** Output only. \[Output Only\] Last suspended timestamp inRFC3339 text format. *)
    local_ssd_encryption_mode : Instance_local_ssd_encryption_mode.t option;
        (** Specifies which method should be used for encrypting the Local SSDs attached to the VM. *)
    machine_type : string option;
        (** Full or partial URL of the machine type resource to use for this instance, in the format:zones/zone/machineTypes/machine-type. This is provided by the client when the instance is created. For example, the following is a valid partial url to a predefined machine type:

zones/us-central1-f/machineTypes/n1-standard-1

To create acustom machine type, provide a URL to a machine type in the following format, where CPUS is 1 or an even number up to 32 (2, 4, 6, ... 24, etc), and MEMORY is the total memory for this instance. Memory must be a multiple of 256 MB and must be supplied in MB (e.g. 5 GB of memory is 5120 MB):

zones/zone/machineTypes/custom-CPUS-MEMORY

For example: zones/us-central1-f/machineTypes/custom-4-5120

For a full list of restrictions, read theSpecifications for custom machine types. *)
    metadata : Metadata.t option;
        (** The metadata key/value pairs assigned to this instance. This includes metadata keys that were explicitly defined for the instance. *)
    min_cpu_platform : string option;
        [@ocaml.doc
          "Specifies aminimum CPU platform for the VM instance. Applicable \
           values are the friendly names of CPU platforms, such as \
           minCpuPlatform: \"Intel Haswell\" or minCpuPlatform: \"Intel Sandy \
           Bridge\"."]
    name : string option;
        (** The name of the resource, provided by the client when initially creating the resource. The resource name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    network_interfaces : Network_interface.t list option;
        (** An array of network configurations for this instance. These specify how interfaces are configured to interact with other network services, such as connecting to the internet. Multiple interfaces are supported per instance. *)
    network_performance_config : Network_performance_config.t option;
    params : Instance_params.t option;
        (** Input only. \[Input Only\] Additional params passed with the request, but not persisted as part of resource payload. *)
    private_ipv6_google_access : Instance_private_ipv6_google_access.t option;
        (** The private IPv6 google access type for the VM. If not specified, use  INHERIT_FROM_SUBNETWORK as default. *)
    reservation_affinity : Reservation_affinity.t option;
        (** Specifies the reservations that this instance can consume from. *)
    resource_policies : string list option;
        (** Resource policies applied to this instance. *)
    resource_status : Resource_status.t option;
        (** Output only. \[Output Only\] Specifies values set for instance attributes as compared to the values requested by user in the corresponding input only field. *)
    satisfies_pzi : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
    satisfies_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
    scheduling : Scheduling.t option;
        (** Sets the scheduling options for this instance. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    service_accounts : Service_account.t list option;
        (** A list of service accounts, with their specified scopes, authorized for this instance. Only one service account per VM instance is supported.

Service accounts generate access tokens that can be accessed through the metadata server and used to authenticate applications on the instance. SeeService Accounts for more information. *)
    shielded_instance_config : Shielded_instance_config.t option;
        (** A set of Shielded Instance options. *)
    shielded_instance_integrity_policy :
      Shielded_instance_integrity_policy.t option;
        (** The policy describes the baseline against which Instance boot integrity is measured. *)
    source_machine_image : string option;  (** Source machine image *)
    source_machine_image_encryption_key : Customer_encryption_key.t option;
        (** Source machine image encryption key when creating an instance from a machine image. *)
    start_restricted : bool option;
        (** Output only. \[Output Only\] Whether a VM has been restricted for start because Compute Engine has detected suspicious activity. *)
    status : Instance_status.t option;
        (** Output only. \[Output Only\] The status of the instance. One of the following values: PROVISIONING, STAGING,RUNNING, STOPPING, SUSPENDING,SUSPENDED, REPAIRING, andTERMINATED. For more information about the status of the instance, see Instance life cycle. *)
    status_message : string option;
        (** Output only. \[Output Only\] An optional, human-readable explanation of the status. *)
    tags : Tags.t option;
        (** Tags to apply to this instance. Tags are used to identify valid sources or targets for network firewalls and are specified by the client during instance creation. The tags can be later modified by the setTags method. Each tag within the list must comply withRFC1035. Multiple tags can be specified via the 'tags.items' field. *)
    workload_identity_config : Workload_identity_config.t option;
    zone : string option;
        (** Output only. \[Output Only\] URL of the zone where the instance resides. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?advanced_machine_features:Advanced_machine_features.t ->
    ?can_ip_forward:bool ->
    ?confidential_instance_config:Confidential_instance_config.t ->
    ?cpu_platform:string ->
    ?creation_timestamp:string ->
    ?deletion_protection:bool ->
    ?description:string ->
    ?disks:Attached_disk.t list ->
    ?display_device:Display_device.t ->
    ?fingerprint:string ->
    ?guest_accelerators:Accelerator_config.t list ->
    ?hostname:string ->
    ?id:int64 ->
    ?instance_encryption_key:Customer_encryption_key.t ->
    ?key_revocation_action_type:Instance_key_revocation_action_type.t ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?last_start_timestamp:string ->
    ?last_stop_timestamp:string ->
    ?last_suspended_timestamp:string ->
    ?local_ssd_encryption_mode:Instance_local_ssd_encryption_mode.t ->
    ?machine_type:string ->
    ?metadata:Metadata.t ->
    ?min_cpu_platform:string ->
    ?name:string ->
    ?network_interfaces:Network_interface.t list ->
    ?network_performance_config:Network_performance_config.t ->
    ?params:Instance_params.t ->
    ?private_ipv6_google_access:Instance_private_ipv6_google_access.t ->
    ?reservation_affinity:Reservation_affinity.t ->
    ?resource_policies:string list ->
    ?resource_status:Resource_status.t ->
    ?satisfies_pzi:bool ->
    ?satisfies_pzs:bool ->
    ?scheduling:Scheduling.t ->
    ?self_link:string ->
    ?service_accounts:Service_account.t list ->
    ?shielded_instance_config:Shielded_instance_config.t ->
    ?shielded_instance_integrity_policy:Shielded_instance_integrity_policy.t ->
    ?source_machine_image:string ->
    ?source_machine_image_encryption_key:Customer_encryption_key.t ->
    ?start_restricted:bool ->
    ?status:Instance_status.t ->
    ?status_message:string ->
    ?tags:Tags.t ->
    ?workload_identity_config:Workload_identity_config.t ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Instances_scoped_list_warning_code *)
module Instances_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Instances_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Instances_scoped_list_warning_data_item *)
module Instances_scoped_list_warning_data_item : sig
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

(** \[Output Only\] Informational warning which replaces the list of instances when the list is empty.

@canonical Gcloud_compute_v1.Instances_scoped_list_warning *)
module Instances_scoped_list_warning : sig
  type t = {
    code : Instances_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Instances_scoped_list_warning_data_item.t list option;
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
    ?code:Instances_scoped_list_warning_code.t ->
    ?data:Instances_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Instance_aggregated_list.t}.

@canonical Gcloud_compute_v1.Instances_scoped_list *)
module Instances_scoped_list : sig
  type t = {
    instances : Instance.t list option;
        (** \[Output Only\] A list of instances contained in this scope. *)
    warning : Instances_scoped_list_warning.t option;
        (** \[Output Only\] Informational warning which replaces the list of instances when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?instances:Instance.t list ->
    ?warning:Instances_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Instance_aggregated_list_warning_code *)
module Instance_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Instance_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Instance_aggregated_list_warning_data_item *)
module Instance_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Instance_aggregated_list_warning *)
module Instance_aggregated_list_warning : sig
  type t = {
    code : Instance_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Instance_aggregated_list_warning_data_item.t list option;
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
    ?code:Instance_aggregated_list_warning_code.t ->
    ?data:Instance_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instance_aggregated_list *)
module Instance_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Instances_scoped_list.t Gcloud_runtime.String_map.t option;
        (** An object that contains a list of instances scoped by zone. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#instanceAggregatedList for aggregated lists of Instance resources. Default: [compute#instanceAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    unreachables : string list option;
        (** Output only. \[Output Only\] Unreachable resources. *)
    warning : Instance_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Instances_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?unreachables:string list ->
    ?warning:Instance_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Instance_list_warning_code *)
module Instance_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Instance_list_warning.t}.

@canonical Gcloud_compute_v1.Instance_list_warning_data_item *)
module Instance_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Instance_list_warning *)
module Instance_list_warning : sig
  type t = {
    code : Instance_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Instance_list_warning_data_item.t list option;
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
    ?code:Instance_list_warning_code.t ->
    ?data:Instance_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of instances.

@canonical Gcloud_compute_v1.Instance_list *)
module Instance_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Instance.t list option;  (** A list of Instance resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Always compute#instanceList for lists of Instance resources. Default: [compute#instanceList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Instance_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Instance.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Instance_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a reference to a resource.

@canonical Gcloud_compute_v1.Reference *)
module Reference : sig
  type t = {
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#reference for references. Default: [compute#reference]. *)
    reference_type : string option;
        (** A description of the reference type with no implied semantics. Possible values include:

{[
1. MEMBER_OF
]} *)
    referrer : string option;
        (** URL of the resource which refers to the target. *)
    target : string option;
        (** URL of the resource to which this reference points. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?kind:string ->
    ?reference_type:string ->
    ?referrer:string ->
    ?target:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Instance_list_referrers_warning_code *)
module Instance_list_referrers_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Instance_list_referrers_warning.t}.

@canonical Gcloud_compute_v1.Instance_list_referrers_warning_data_item *)
module Instance_list_referrers_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Instance_list_referrers_warning *)
module Instance_list_referrers_warning : sig
  type t = {
    code : Instance_list_referrers_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Instance_list_referrers_warning_data_item.t list option;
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
    ?code:Instance_list_referrers_warning_code.t ->
    ?data:Instance_list_referrers_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of instance referrers.

@canonical Gcloud_compute_v1.Instance_list_referrers *)
module Instance_list_referrers : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Reference.t list option;  (** A list of Reference resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#instanceListReferrers for lists of Instance referrers. Default: [compute#instanceListReferrers]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Instance_list_referrers_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Reference.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Instance_list_referrers_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_add_resource_policies_request *)
module Instances_add_resource_policies_request : sig
  type t = {
    resource_policies : string list option;
        (** Resource policies to be added to this instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource_policies:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] The type of the firewall policy. Can be one of HIERARCHY, NETWORK, NETWORK_REGIONAL, SYSTEM_GLOBAL, SYSTEM_REGIONAL.

@canonical Gcloud_compute_v1.Instances_get_effective_firewalls_response_effective_firewall_policy_type *)
module Instances_get_effective_firewalls_response_effective_firewall_policy_type : sig
  type t =
    | HIERARCHY
    | NETWORK
    | NETWORK_REGIONAL
    | SYSTEM_GLOBAL
    | SYSTEM_REGIONAL
    | UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [firewallPolicys] member of {!Gcloud_compute_v1.Instances_get_effective_firewalls_response.t}.

@canonical Gcloud_compute_v1.Instances_get_effective_firewalls_response_effective_firewall_policy *)
module Instances_get_effective_firewalls_response_effective_firewall_policy : sig
  type t = {
    display_name : string option;
        (** Output only. \[Output Only\] Deprecated, please use short name instead. The display name of the firewall policy.

{b Deprecated.} *)
    name : string option;
        (** Output only. \[Output Only\] The name of the firewall policy. *)
    packet_mirroring_rules : Firewall_policy_rule.t list option;
        (** Output only. \[Output Only\] The packet mirroring rules that apply to the instance. *)
    priority : int option;
        (** Output only. \[Output only\] Priority of firewall policy association. Not applicable for type=HIERARCHY. *)
    rules : Firewall_policy_rule.t list option;
        (** \[Output Only\] The rules that apply to the instance. Only rules that target the specific VM instance are returned if target service accounts or target secure tags are specified in the rules. *)
    short_name : string option;
        (** Output only. \[Output Only\] The short name of the firewall policy. *)
    type_ :
      Instances_get_effective_firewalls_response_effective_firewall_policy_type
      .t
      option;
        (** Output only. \[Output Only\] The type of the firewall policy. Can be one of HIERARCHY, NETWORK, NETWORK_REGIONAL, SYSTEM_GLOBAL, SYSTEM_REGIONAL. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?display_name:string ->
    ?name:string ->
    ?packet_mirroring_rules:Firewall_policy_rule.t list ->
    ?priority:int ->
    ?rules:Firewall_policy_rule.t list ->
    ?short_name:string ->
    ?type_:
      Instances_get_effective_firewalls_response_effective_firewall_policy_type
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_get_effective_firewalls_response *)
module Instances_get_effective_firewalls_response : sig
  type t = {
    firewall_policys :
      Instances_get_effective_firewalls_response_effective_firewall_policy.t
      list
      option;
        (** \[Output Only\] Effective firewalls from firewall policies. *)
    firewalls : Firewall.t list option;
        (** Effective firewalls on the instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?firewall_policys:
      Instances_get_effective_firewalls_response_effective_firewall_policy.t
      list ->
    ?firewalls:Firewall.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_remove_resource_policies_request *)
module Instances_remove_resource_policies_request : sig
  type t = {
    resource_policies : string list option;
        (** Resource policies to be removed from this instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?resource_policies:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The disruption schedule for the VM. Required field, only allows IMMEDIATE.

@canonical Gcloud_compute_v1.Instances_report_host_as_faulty_request_disruption_schedule *)
module Instances_report_host_as_faulty_request_disruption_schedule : sig
  type t =
    | DISRUPTION_SCHEDULE_UNSPECIFIED  (** Not used. Required as per aip/126. *)
    | FUTURE  (** Delay disruption for caller control. Will be default soon. *)
    | IMMEDIATE  (** Default value. Disrupt the VM immediately. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [behavior] member of {!Gcloud_compute_v1.Instances_report_host_as_faulty_request_fault_reason.t}.

@canonical Gcloud_compute_v1.Instances_report_host_as_faulty_request_fault_reason_behavior *)
module Instances_report_host_as_faulty_request_fault_reason_behavior : sig
  type t =
    | BEHAVIOR_UNSPECIFIED  (** Public reportable behaviors *)
    | CHIP_ERROR
        (** Any GPU or TPU errors or faults where the accelerator becomes unusable *)
    | PERFORMANCE
    | SILENT_DATA_CORRUPTION
    | UNRECOVERABLE_GPU_ERROR
        (** Unrecoverable GPU error identified by an XID *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [faultReasons] member of {!Gcloud_compute_v1.Instances_report_host_as_faulty_request.t}.

@canonical Gcloud_compute_v1.Instances_report_host_as_faulty_request_fault_reason *)
module Instances_report_host_as_faulty_request_fault_reason : sig
  type t = {
    behavior :
      Instances_report_host_as_faulty_request_fault_reason_behavior.t option;
    description : string option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?behavior:Instances_report_host_as_faulty_request_fault_reason_behavior.t ->
    ?description:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_report_host_as_faulty_request *)
module Instances_report_host_as_faulty_request : sig
  type t = {
    disruption_schedule :
      Instances_report_host_as_faulty_request_disruption_schedule.t option;
        (** The disruption schedule for the VM. Required field, only allows IMMEDIATE. *)
    fault_reasons :
      Instances_report_host_as_faulty_request_fault_reason.t list option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disruption_schedule:
      Instances_report_host_as_faulty_request_disruption_schedule.t ->
    ?fault_reasons:Instances_report_host_as_faulty_request_fault_reason.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_set_labels_request *)
module Instances_set_labels_request : sig
  type t = {
    label_fingerprint : string option;
        (** Fingerprint of the previous set of labels for this resource, used to prevent conflicts. Provide the latest fingerprint value when making a request to add or change labels. *)
    labels : string Gcloud_runtime.String_map.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_set_machine_resources_request *)
module Instances_set_machine_resources_request : sig
  type t = {
    guest_accelerators : Accelerator_config.t list option;
        (** A list of the type and count of accelerator cards attached to the instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?guest_accelerators:Accelerator_config.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_set_machine_type_request *)
module Instances_set_machine_type_request : sig
  type t = {
    machine_type : string option;
        (** Full or partial URL of the machine type resource. See Machine Types for a full list of machine types. For example:zones/us-central1-f/machineTypes/n1-standard-1 *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?machine_type:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_set_min_cpu_platform_request *)
module Instances_set_min_cpu_platform_request : sig
  type t = {
    min_cpu_platform : string option;
        (** Minimum cpu/platform this instance should be started at. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?min_cpu_platform:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_set_name_request *)
module Instances_set_name_request : sig
  type t = {
    current_name : string option;
        (** The current name of this resource, used to prevent conflicts. Provide the latest name when making a request to change name. *)
    name : string option;
        (** The name to be applied to the instance. Needs to be RFC 1035 compliant. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?current_name:string -> ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_set_security_policy_request *)
module Instances_set_security_policy_request : sig
  type t = {
    network_interfaces : string list option;
        (** The network interfaces that the security policy will be applied to. Network interfaces use the nicN naming format. You can only set a security policy for network interfaces with an access config. *)
    security_policy : string option;
        (** A full or partial URL to a security policy to add to this instance. If this field is set to an empty string it will remove the associated security policy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?network_interfaces:string list -> ?security_policy:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_set_service_account_request *)
module Instances_set_service_account_request : sig
  type t = {
    email : string option;  (** Email address of the service account. *)
    scopes : string list option;
        (** The list of scopes to be made available for this service account. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?email:string -> ?scopes:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Instances_start_with_encryption_key_request *)
module Instances_start_with_encryption_key_request : sig
  type t = {
    disks : Customer_encryption_key_protected_disk.t list option;
        (** Array of disks associated with this instance that are protected with acustomer-supplied encryption key.

In order to start the instance, the disk url and its corresponding key must be provided.

If the disk is not protected with a customer-supplied encryption key it should not be specified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?disks:Customer_encryption_key_protected_disk.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An instance's screenshot.

@canonical Gcloud_compute_v1.Screenshot *)
module Screenshot : sig
  type t = {
    contents : string option;
        (** \[Output Only\] The Base64-encoded screenshot data. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#screenshot for the screenshots. Default: [compute#screenshot]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?contents:string -> ?kind:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An instance serial console output.

@canonical Gcloud_compute_v1.Serial_port_output *)
module Serial_port_output : sig
  type t = {
    contents : string option;
        (** \[Output Only\] The contents of the console output. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#serialPortOutput for serial port output. Default: [compute#serialPortOutput]. *)
    next : int64 option;
        (** \[Output Only\] The position of the next byte of content, regardless of whether the content exists, following the output returned in the [contents] property. Use this value in the next request as the start parameter. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    start : int64 option;
        (** The starting byte position of the output that was returned. This should match the start parameter sent with the request. If the serial console output exceeds the size of the buffer (1 MB), older output is overwritten by newer content. The output start value will indicate the byte position of the output that was returned, which might be different than the [start] value that was specified in the request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?contents:string ->
    ?kind:string ->
    ?next:int64 ->
    ?self_link:string ->
    ?start:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A Shielded Instance Identity Entry.

@canonical Gcloud_compute_v1.Shielded_instance_identity_entry *)
module Shielded_instance_identity_entry : sig
  type t = {
    ek_cert : string option;
        (** A PEM-encoded X.509 certificate. This field can be empty. *)
    ek_pub : string option;  (** A PEM-encoded public key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ek_cert:string -> ?ek_pub:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A Shielded Instance Identity.

@canonical Gcloud_compute_v1.Shielded_instance_identity *)
module Shielded_instance_identity : sig
  type t = {
    ecc_p256_encryption_key : Shielded_instance_identity_entry.t option;
        (** An Endorsement Key (EK) made by the ECC P256 algorithm issued to the Shielded Instance's vTPM. *)
    ecc_p256_signing_key : Shielded_instance_identity_entry.t option;
        (** An Attestation Key (AK) made by the ECC P256 algorithm issued to the Shielded Instance's vTPM. *)
    encryption_key : Shielded_instance_identity_entry.t option;
        (** An Endorsement Key (EK) made by the RSA 2048 algorithm issued to the Shielded Instance's vTPM. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#shieldedInstanceIdentity for shielded Instance identity entry. Default: [compute#shieldedInstanceIdentity]. *)
    signing_key : Shielded_instance_identity_entry.t option;
        (** An Attestation Key (AK) made by the RSA 2048 algorithm issued to the Shielded Instance's vTPM. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ecc_p256_encryption_key:Shielded_instance_identity_entry.t ->
    ?ecc_p256_signing_key:Shielded_instance_identity_entry.t ->
    ?encryption_key:Shielded_instance_identity_entry.t ->
    ?kind:string ->
    ?signing_key:Shielded_instance_identity_entry.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

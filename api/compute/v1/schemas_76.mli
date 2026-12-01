(** Schemas (part 76): see {!Gcloud_compute_v1}. *)

(** These stateful disks will never be deleted during autohealing, update, instance recreate operations. This flag is used to configure if the disk should be deleted after it is no longer used by the group, e.g. when the given instance or the whole MIG is deleted. Note: disks attached in READ_ONLY mode cannot be auto-deleted.

@canonical Gcloud_compute_v1.Preserved_state_preserved_disk_auto_delete *)
module Preserved_state_preserved_disk_auto_delete : sig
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

(** The mode in which to attach this disk, either READ_WRITE orREAD_ONLY. If not specified, the default is to attach the disk in READ_WRITE mode.

@canonical Gcloud_compute_v1.Preserved_state_preserved_disk_mode *)
module Preserved_state_preserved_disk_mode : sig
  type t =
    | READ_ONLY
        (** Attaches this disk in read-only mode. Multiple VM instances can use a disk in READ_ONLY mode at a time. *)
    | READ_WRITE
        (** {e \[Default\]} Attaches this disk in READ_WRITE mode. Only one VM instance at a time can be attached to a disk inREAD_WRITE mode. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [disks] member of {!Gcloud_compute_v1.Preserved_state.t}.

@canonical Gcloud_compute_v1.Preserved_state_preserved_disk *)
module Preserved_state_preserved_disk : sig
  type t = {
    auto_delete : Preserved_state_preserved_disk_auto_delete.t option;
        (** These stateful disks will never be deleted during autohealing, update, instance recreate operations. This flag is used to configure if the disk should be deleted after it is no longer used by the group, e.g. when the given instance or the whole MIG is deleted. Note: disks attached in READ_ONLY mode cannot be auto-deleted. *)
    mode : Preserved_state_preserved_disk_mode.t option;
        (** The mode in which to attach this disk, either READ_WRITE orREAD_ONLY. If not specified, the default is to attach the disk in READ_WRITE mode. *)
    source : string option;
        (** The URL of the disk resource that is stateful and should be attached to the VM instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_delete:Preserved_state_preserved_disk_auto_delete.t ->
    ?mode:Preserved_state_preserved_disk_mode.t ->
    ?source:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** These stateful IPs will never be released during autohealing, update or VM instance recreate operations. This flag is used to configure if the IP reservation should be deleted after it is no longer used by the group, e.g. when the given instance or the whole group is deleted.

@canonical Gcloud_compute_v1.Preserved_state_preserved_network_ip_auto_delete *)
module Preserved_state_preserved_network_ip_auto_delete : sig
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

(** Type of the [ipAddress] member of {!Gcloud_compute_v1.Preserved_state_preserved_network_ip.t}.

@canonical Gcloud_compute_v1.Preserved_state_preserved_network_ip_ip_address *)
module Preserved_state_preserved_network_ip_ip_address : sig
  type t = {
    address : string option;
        (** The URL of the reservation for this IP address. *)
    literal : string option;
        (** An IPv4 internal network address to assign to the instance for this network interface. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?address:string -> ?literal:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [externalIPs] member of {!Gcloud_compute_v1.Preserved_state.t}.

@canonical Gcloud_compute_v1.Preserved_state_preserved_network_ip *)
module Preserved_state_preserved_network_ip : sig
  type t = {
    auto_delete : Preserved_state_preserved_network_ip_auto_delete.t option;
        (** These stateful IPs will never be released during autohealing, update or VM instance recreate operations. This flag is used to configure if the IP reservation should be deleted after it is no longer used by the group, e.g. when the given instance or the whole group is deleted. *)
    ip_address : Preserved_state_preserved_network_ip_ip_address.t option;
        (** Ip address representation *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_delete:Preserved_state_preserved_network_ip_auto_delete.t ->
    ?ip_address:Preserved_state_preserved_network_ip_ip_address.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Preserved state for a given instance.

@canonical Gcloud_compute_v1.Preserved_state *)
module Preserved_state : sig
  type t = {
    disks : Preserved_state_preserved_disk.t Gcloud_runtime.String_map.t option;
        (** Preserved disks defined for this instance. This map is keyed with the device names of the disks. *)
    external_i_ps :
      Preserved_state_preserved_network_ip.t Gcloud_runtime.String_map.t option;
        (** Preserved external IPs defined for this instance. This map is keyed with the name of the network interface. *)
    internal_i_ps :
      Preserved_state_preserved_network_ip.t Gcloud_runtime.String_map.t option;
        (** Preserved internal IPs defined for this instance. This map is keyed with the name of the network interface. *)
    metadata : string Gcloud_runtime.String_map.t option;
        (** Preserved metadata defined for this instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disks:Preserved_state_preserved_disk.t Gcloud_runtime.String_map.t ->
    ?external_i_ps:
      Preserved_state_preserved_network_ip.t Gcloud_runtime.String_map.t ->
    ?internal_i_ps:
      Preserved_state_preserved_network_ip.t Gcloud_runtime.String_map.t ->
    ?metadata:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The status of applying this per-instance configuration on the corresponding managed instance.

@canonical Gcloud_compute_v1.Per_instance_config_status *)
module Per_instance_config_status : sig
  type t =
    | APPLYING
        (** The per-instance configuration is being applied to the instance, but is not yet effective, possibly waiting for the instance to, for example,REFRESH. *)
    | DELETING
        (** The per-instance configuration deletion is being applied on the instance, possibly waiting for the instance to, for example, REFRESH. *)
    | EFFECTIVE
        (** The per-instance configuration is effective on the instance, meaning that all disks, ips and metadata specified in this configuration are attached or set on the instance. *)
    | NONE
        (** {e \[Default\]} The default status, when no per-instance configuration exists. *)
    | UNAPPLIED
        (** The per-instance configuration is set on an instance but not been applied yet. *)
    | UNAPPLIED_DELETION
        (** The per-instance configuration has been deleted, but the deletion is not yet applied. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [instances] member of {!Gcloud_compute_v1.Instance_group_manager_resize_request.t}.

@canonical Gcloud_compute_v1.Per_instance_config *)
module Per_instance_config : sig
  type t = {
    fingerprint : string option;
        (** Fingerprint of this per-instance config. This field can be used in optimistic locking. It is ignored when inserting a per-instance config. An up-to-date fingerprint must be provided in order to update an existing per-instance configuration or the field needs to be unset. *)
    name : string option;
        (** The name of a per-instance configuration and its corresponding instance. Serves as a merge key during UpdatePerInstanceConfigs operations, that is, if a per-instance configuration with the same name exists then it will be updated, otherwise a new one will be created for the VM instance with the same name. An attempt to create a per-instance configuration for a VM instance that either doesn't exist or is not part of the group will result in an error. *)
    preserved_state : Preserved_state.t option;
        (** The intended preserved state for the given instance. Does not contain preserved state generated from a stateful policy. *)
    status : Per_instance_config_status.t option;
        (** The status of applying this per-instance configuration on the corresponding managed instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?fingerprint:string ->
    ?name:string ->
    ?preserved_state:Preserved_state.t ->
    ?status:Per_instance_config_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

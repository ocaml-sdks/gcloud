(** Schemas (part 141): see {!Gcloud_compute_v1}. *)

(**/**)

module Metadata = Schemas_90.Metadata
module Quota = Schemas_142.Quota

(**/**)

(** Output only. \[Output Only\] The Cloud Armor tier for this project. It can be one of the following values: CA_STANDARD,CA_ENTERPRISE_PAYGO.

If this field is not specified, it is assumed to beCA_STANDARD.

@canonical Gcloud_compute_v1.Project_cloud_armor_tier *)
module Project_cloud_armor_tier : sig
  type t =
    | CA_ENTERPRISE_ANNUAL  (** Enterprise tier protection billed annually. *)
    | CA_ENTERPRISE_PAYGO  (** Enterprise tier protection billed monthly. *)
    | CA_STANDARD  (** Standard protection. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** This signifies the default network tier used for configuring resources of the project and can only take the following values:PREMIUM, STANDARD. Initially the default network tier is PREMIUM.

@canonical Gcloud_compute_v1.Project_default_network_tier *)
module Project_default_network_tier : sig
  type t =
    | FIXED_STANDARD  (** Public internet quality with fixed bandwidth. *)
    | PREMIUM
        (** High quality, Google-grade network tier, support for all networking products. *)
    | STANDARD
        (** Public internet quality, only limited support for other networking products. *)
    | STANDARD_OVERRIDES_FIXED_STANDARD
        (** (Output only) Temporary tier for FIXED_STANDARD when fixed standard tier is expired or not configured. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The location in Cloud Storage and naming method of the daily usage report. Contains bucket_name and report_name prefix.

@canonical Gcloud_compute_v1.Usage_export_location *)
module Usage_export_location : sig
  type t = {
    bucket_name : string option;
        (** The name of an existing bucket in Cloud Storage where the usage report object is stored. The Google Service Account is granted write access to this bucket. This can either be the bucket name by itself, such asexample-bucket, or the bucket name with gs:// or https://storage.googleapis.com/ in front of it, such as gs://example-bucket. *)
    report_name_prefix : string option;
        (** An optional prefix for the name of the usage report object stored inbucketName. If not supplied, defaults tousage_gce. The report is stored as a CSV file namedreport_name_prefix_gce_YYYYMMDD.csv whereYYYYMMDD is the day of the usage according to Pacific Time. If you supply a prefix, it should conform to Cloud Storageobject naming conventions. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?bucket_name:string -> ?report_name_prefix:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. \[Output Only\] Default internal DNS setting used by VMs running in this project.

@canonical Gcloud_compute_v1.Project_vm_dns_setting *)
module Project_vm_dns_setting : sig
  type t =
    | GLOBAL_DEFAULT
    | UNSPECIFIED_VM_DNS_SETTING
    | ZONAL_DEFAULT
    | ZONAL_ONLY
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] The role this project has in a shared VPC configuration. Currently, only projects with the host role, which is specified by the value HOST, are differentiated.

@canonical Gcloud_compute_v1.Project_xpn_project_status *)
module Project_xpn_project_status : sig
  type t =
    | HOST
    | UNSPECIFIED_XPN_PROJECT_STATUS
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a Project resource.

A project is used to organize resources in a Google Cloud Platform environment. For more information, read about the Resource Hierarchy.

@canonical Gcloud_compute_v1.Project *)
module Project : sig
  type t = {
    cloud_armor_tier : Project_cloud_armor_tier.t option;
        (** Output only. \[Output Only\] The Cloud Armor tier for this project. It can be one of the following values: CA_STANDARD,CA_ENTERPRISE_PAYGO.

If this field is not specified, it is assumed to beCA_STANDARD. *)
    common_instance_metadata : Metadata.t option;
        (** Metadata key/value pairs available to all instances contained in this project. See Custom metadata for more information. *)
    creation_timestamp : string option;
        (** \[Output Only\] Creation timestamp inRFC3339 text format. *)
    default_network_tier : Project_default_network_tier.t option;
        (** This signifies the default network tier used for configuring resources of the project and can only take the following values:PREMIUM, STANDARD. Initially the default network tier is PREMIUM. *)
    default_service_account : string option;
        (** \[Output Only\] Default service account used by VMs running in this project. *)
    description : string option;
        (** An optional textual description of the resource. *)
    enabled_features : string list option;
        (** An optional list of restricted features enabled for use on this project. *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. This is {e not} the project ID, and is just a unique ID used by Compute Engine to identify resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#project for projects. Default: [compute#project]. *)
    name : string option;
        (** The project ID. For example: my-example-project. Use the project ID to make requests to Compute Engine. *)
    quotas : Quota.t list option;
        (** \[Output Only\] Quotas assigned to this project. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    usage_export_location : Usage_export_location.t option;
        (** An optional naming prefix for daily usage reports and the Google Cloud Storage bucket where they are stored. *)
    vm_dns_setting : Project_vm_dns_setting.t option;
        (** Output only. \[Output Only\] Default internal DNS setting used by VMs running in this project. *)
    xpn_project_status : Project_xpn_project_status.t option;
        (** \[Output Only\] The role this project has in a shared VPC configuration. Currently, only projects with the host role, which is specified by the value HOST, are differentiated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cloud_armor_tier:Project_cloud_armor_tier.t ->
    ?common_instance_metadata:Metadata.t ->
    ?creation_timestamp:string ->
    ?default_network_tier:Project_default_network_tier.t ->
    ?default_service_account:string ->
    ?description:string ->
    ?enabled_features:string list ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?quotas:Quota.t list ->
    ?self_link:string ->
    ?usage_export_location:Usage_export_location.t ->
    ?vm_dns_setting:Project_vm_dns_setting.t ->
    ?xpn_project_status:Project_xpn_project_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

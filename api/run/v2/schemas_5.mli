(** Schemas (part 5): see {!Gcloud_run_v2}. *)

(**/**)

module Binary_authorization = Schemas_9.Binary_authorization
module Condition = Schemas_7.Condition
module Container = Schemas_7.Container
module Node_selector = Schemas_7.Node_selector
module Sandbox_configuration = Schemas_7.Sandbox_configuration
module Service_mesh = Schemas_19.Service_mesh
module Volume = Schemas_7.Volume
module Vpc_access = Schemas_7.Vpc_access

(**/**)

(** Represents CPU-related scaling settings.

@canonical Gcloud_run_v2.Cpu_scaling *)
module Cpu_scaling : sig
  type t = {
    cpu_utilization : float option;
        (** Optional. Determines a threshold for CPU utilization before scaling begins. Accepted values are between [0.1] and [0.90] (inclusive) or [0.0] to disable CPU utilization as threshold for scaling. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?cpu_utilization:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The allocation type for this instance split.

@canonical Gcloud_run_v2.Instance_split_type *)
module Instance_split_type : sig
  type t =
    | INSTANCE_SPLIT_ALLOCATION_TYPE_UNSPECIFIED
        (** Unspecified instance allocation type. *)
    | INSTANCE_SPLIT_ALLOCATION_TYPE_LATEST
        (** Allocates instances to the Service's latest ready Revision. *)
    | INSTANCE_SPLIT_ALLOCATION_TYPE_REVISION
        (** Allocates instances to a Revision by name. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Holds a single instance split entry for the Worker. Allocations can be done to a specific Revision name, or pointing to the latest Ready Revision.

@canonical Gcloud_run_v2.Instance_split *)
module Instance_split : sig
  type t = {
    percent : int option;
        (** Specifies percent of the instance split to this Revision. This defaults to zero if unspecified. *)
    revision : string option;
        (** Revision to which to assign this portion of instances, if split allocation is by revision. *)
    type_ : Instance_split_type.t option;
        (** The allocation type for this instance split. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?percent:int ->
    ?revision:string ->
    ?type_:Instance_split_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The allocation type for this instance split.

@canonical Gcloud_run_v2.Instance_split_status_type *)
module Instance_split_status_type : sig
  type t =
    | INSTANCE_SPLIT_ALLOCATION_TYPE_UNSPECIFIED
        (** Unspecified instance allocation type. *)
    | INSTANCE_SPLIT_ALLOCATION_TYPE_LATEST
        (** Allocates instances to the Service's latest ready Revision. *)
    | INSTANCE_SPLIT_ALLOCATION_TYPE_REVISION
        (** Allocates instances to a Revision by name. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents the observed state of a single [InstanceSplit] entry.

@canonical Gcloud_run_v2.Instance_split_status *)
module Instance_split_status : sig
  type t = {
    percent : int option;
        (** Specifies percent of the instance split to this Revision. *)
    revision : string option;
        (** Revision to which this instance split is assigned. *)
    type_ : Instance_split_status_type.t option;
        (** The allocation type for this instance split. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?percent:int ->
    ?revision:string ->
    ?type_:Instance_split_status_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The launch stage as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. If no value is specified, GA is assumed. Set the launch stage to a preview stage on input to allow use of preview features in that stage. On read (or output), describes whether the resource uses preview features. For example, if ALPHA is provided as input, but only BETA and GA-level features are used, this field will be BETA on output.

@canonical Gcloud_run_v2.Worker_pool_launch_stage *)
module Worker_pool_launch_stage : sig
  type t =
    | LAUNCH_STAGE_UNSPECIFIED  (** Do not use this default value. *)
    | UNIMPLEMENTED
        (** The feature is not yet implemented. Users can not use it. *)
    | PRELAUNCH
        (** Prelaunch features are hidden from users and are only visible internally. *)
    | EARLY_ACCESS
        (** Early Access features are limited to a closed group of testers. To use these features, you must sign up in advance and sign a Trusted Tester agreement (which includes confidentiality provisions). These features may be unstable, changed in backward-incompatible ways, and are not guaranteed to be released. *)
    | ALPHA
        (** Alpha is a limited availability test for releases before they are cleared for widespread use. By Alpha, all significant design issues are resolved and we are in the process of verifying functionality. Alpha customers need to apply for access, agree to applicable terms, and have their projects allowlisted. Alpha releases don't have to be feature complete, no SLAs are provided, and there are no technical support obligations, but they will be far enough along that customers can actually use them in test environments or for limited-use tests -- just like they would in normal production cases. *)
    | BETA
        (** Beta is the point at which we are ready to open a release for any customer to use. There are no SLA or technical support obligations in a Beta release. Products will be complete from a feature perspective, but may have some open outstanding issues. Beta releases are suitable for limited production use cases. *)
    | GA
        (** GA features are open to all developers and are considered stable and fully qualified for production use. *)
    | DEPRECATED
        [@ocaml.doc
          "Deprecated features are scheduled to be shut down and removed. For \
           more information, see the \"Deprecation Policy\" section of our \
           {{:https://cloud.google.com/terms/} Terms of Service} and the \
           {{:https://cloud.google.com/terms/deprecation} Google Cloud \
           Platform Subject to the Deprecation Policy} documentation."]
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. The scaling mode for the worker pool.

@canonical Gcloud_run_v2.Worker_pool_scaling_scaling_mode *)
module Worker_pool_scaling_scaling_mode : sig
  type t =
    | SCALING_MODE_UNSPECIFIED  (** Unspecified. *)
    | AUTOMATIC  (** Automatically scale between min and max instances. *)
    | MANUAL  (** Scale to manual instance count. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Worker pool scaling settings.

@canonical Gcloud_run_v2.Worker_pool_scaling *)
module Worker_pool_scaling : sig
  type t = {
    cpu_scaling : Cpu_scaling.t option;
        (** Optional. The CPU scaling settings for the worker pool. *)
    manual_instance_count : int option;
        (** Optional. The total number of instances in manual scaling mode. *)
    max_instance_count : int option;
        (** Optional. The maximum count of instances distributed among revisions based on the specified instance split percentages. *)
    min_instance_count : int option;
        (** Optional. The minimum count of instances distributed among revisions based on the specified instance split percentages. *)
    scaling_mode : Worker_pool_scaling_scaling_mode.t option;
        (** Optional. The scaling mode for the worker pool. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cpu_scaling:Cpu_scaling.t ->
    ?manual_instance_count:int ->
    ?max_instance_count:int ->
    ?min_instance_count:int ->
    ?scaling_mode:Worker_pool_scaling_scaling_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The action to take if the encryption key is revoked.

@canonical Gcloud_run_v2.Worker_pool_revision_template_encryption_key_revocation_action *)
module Worker_pool_revision_template_encryption_key_revocation_action : sig
  type t =
    | ENCRYPTION_KEY_REVOCATION_ACTION_UNSPECIFIED  (** Unspecified *)
    | PREVENT_NEW  (** Prevents the creation of new instances. *)
    | SHUTDOWN
        (** Shuts down existing instances, and prevents creation of new ones. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** WorkerPoolRevisionTemplate describes the data a worker pool revision should have when created from a template.

@canonical Gcloud_run_v2.Worker_pool_revision_template *)
module Worker_pool_revision_template : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Optional. Unstructured key value map that may be set by external tools to store and arbitrary metadata. They are not queryable and should be preserved when modifying objects. Cloud Run API v2 does not support annotations with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected. All system annotations in v1 now have a corresponding field in v2 WorkerPoolRevisionTemplate. This field follows Kubernetes annotations' namespacing, limits, and rules. *)
    client : string option;
        (** Optional. Arbitrary identifier for the API client. *)
    client_version : string option;
        (** Optional. Arbitrary version identifier for the API client. *)
    containers : Container.t list option;
        (** Holds list of the containers that defines the unit of execution for this Revision. *)
    encryption_key : string option;
        (** A reference to a customer managed encryption key (CMEK) to use to encrypt this container image. For more information, go to https://cloud.google.com/run/docs/securing/using-cmek *)
    encryption_key_revocation_action :
      Worker_pool_revision_template_encryption_key_revocation_action.t option;
        (** Optional. The action to take if the encryption key is revoked. *)
    encryption_key_shutdown_duration : string option;
        (** Optional. If encryption_key_revocation_action is SHUTDOWN, the duration before shutting down all instances. The minimum increment is 1 hour. *)
    gpu_zonal_redundancy_disabled : bool option;
        (** Optional. True if GPU zonal redundancy is disabled on this worker pool. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. Unstructured key value map that can be used to organize and categorize objects. User-provided labels are shared with Google's billing system, so they can be used to filter, or break down billing charges by team, component, environment, state, etc. For more information, visit https://cloud.google.com/resource-manager/docs/creating-managing-labels or https://cloud.google.com/run/docs/configuring/labels. Cloud Run API v2 does not support labels with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected. All system labels in v1 now have a corresponding field in v2 WorkerPoolRevisionTemplate. *)
    node_selector : Node_selector.t option;
        (** Optional. The node selector for the revision template. *)
    revision : string option;
        (** Optional. The unique name for the revision. If this field is omitted, it will be automatically generated based on the WorkerPool name. *)
    sandboxes : Sandbox_configuration.t option;
        (** Optional. Configuration for sandboxes. *)
    service_account : string option;
        (** Optional. Email address of the IAM service account associated with the revision of the service. The service account represents the identity of the running revision, and determines what permissions the revision has. If not provided, the revision will use the project's default service account. *)
    service_mesh : Service_mesh.t option;
        (** Optional. Enables service mesh connectivity. *)
    volumes : Volume.t list option;
        (** Optional. A list of Volumes to make available to containers. *)
    vpc_access : Vpc_access.t option;
        (** Optional. VPC Access configuration to use for this Revision. For more information, visit https://cloud.google.com/run/docs/configuring/connecting-vpc. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?client:string ->
    ?client_version:string ->
    ?containers:Container.t list ->
    ?encryption_key:string ->
    ?encryption_key_revocation_action:
      Worker_pool_revision_template_encryption_key_revocation_action.t ->
    ?encryption_key_shutdown_duration:string ->
    ?gpu_zonal_redundancy_disabled:bool ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?node_selector:Node_selector.t ->
    ?revision:string ->
    ?sandboxes:Sandbox_configuration.t ->
    ?service_account:string ->
    ?service_mesh:Service_mesh.t ->
    ?volumes:Volume.t list ->
    ?vpc_access:Vpc_access.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** WorkerPool acts as a top-level container that manages a set of configurations and revision templates which implement a pull-based workload. WorkerPool exists to provide a singular abstraction which can be access controlled, reasoned about, and which encapsulates software lifecycle decisions such as rollout policy and team resource ownership.

@canonical Gcloud_run_v2.Worker_pool *)
module Worker_pool : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Optional. Unstructured key value map that may be set by external tools to store and arbitrary metadata. They are not queryable and should be preserved when modifying objects. Cloud Run API v2 does not support annotations with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected in new resources. All system annotations in v1 now have a corresponding field in v2 WorkerPool. This field follows Kubernetes annotations' namespacing, limits, and rules. *)
    binary_authorization : Binary_authorization.t option;
        (** Optional. Settings for the Binary Authorization feature. *)
    client : string option;  (** Arbitrary identifier for the API client. *)
    client_version : string option;
        (** Arbitrary version identifier for the API client. *)
    conditions : Condition.t list option;
        (** Output only. The Conditions of all other associated sub-resources. They contain additional diagnostics information in case the WorkerPool does not reach its Serving state. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    create_time : string option;  (** Output only. The creation time. *)
    creator : string option;
        (** Output only. Email address of the authenticated creator. *)
    custom_audiences : string list option;
        (** Deprecated: Not supported, and ignored by Cloud Run.

{b Deprecated.} *)
    delete_time : string option;
        (** Output only. The deletion time. It is only populated as a response to a Delete request. *)
    description : string option;
        (** User-provided description of the WorkerPool. This field currently has a 512-character limit. *)
    etag : string option;
        (** Optional. A system-generated fingerprint for this version of the resource. May be used to detect modification conflict during updates. *)
    expire_time : string option;
        (** Output only. For a deleted resource, the time after which it will be permamently deleted. *)
    generation : int64 option;
        (** Output only. A number that monotonically increases every time the user modifies the desired state. Please note that unlike v1, this is an int64 value. As with most Google APIs, its JSON representation will be a [string] instead of an [integer]. *)
    instance_split_statuses : Instance_split_status.t list option;
        (** Output only. Detailed status information for corresponding instance splits. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    instance_splits : Instance_split.t list option;
        (** Optional. Specifies how to distribute instances over a collection of Revisions belonging to the WorkerPool. If instance split is empty or not provided, defaults to 100% instances assigned to the latest [Ready] Revision. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. Unstructured key value map that can be used to organize and categorize objects. User-provided labels are shared with Google's billing system, so they can be used to filter, or break down billing charges by team, component, environment, state, etc. For more information, visit https://cloud.google.com/resource-manager/docs/creating-managing-labels or https://cloud.google.com/run/docs/configuring/labels. Cloud Run API v2 does not support labels with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected. All system labels in v1 now have a corresponding field in v2 WorkerPool. *)
    last_modifier : string option;
        (** Output only. Email address of the last authenticated modifier. *)
    latest_created_revision : string option;
        (** Output only. Name of the last created revision. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    latest_ready_revision : string option;
        (** Output only. Name of the latest revision that is serving workloads. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    launch_stage : Worker_pool_launch_stage.t option;
        (** Optional. The launch stage as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. If no value is specified, GA is assumed. Set the launch stage to a preview stage on input to allow use of preview features in that stage. On read (or output), describes whether the resource uses preview features. For example, if ALPHA is provided as input, but only BETA and GA-level features are used, this field will be BETA on output. *)
    name : string option;
        (** The fully qualified name of this WorkerPool. In CreateWorkerPoolRequest, this field is ignored, and instead composed from CreateWorkerPoolRequest.parent and CreateWorkerPoolRequest.worker_id. Format: [projects/{project}/locations/{location}/workerPools/{worker_id}] *)
    observed_generation : int64 option;
        (** Output only. The generation of this WorkerPool currently serving workloads. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. Please note that unlike v1, this is an int64 value. As with most Google APIs, its JSON representation will be a [string] instead of an [integer]. *)
    reconciling : bool option;
        (** Output only. Returns true if the WorkerPool is currently being acted upon by the system to bring it into the desired state. When a new WorkerPool is created, or an existing one is updated, Cloud Run will asynchronously perform all necessary steps to bring the WorkerPool to the desired serving state. This process is called reconciliation. While reconciliation is in process, [observed_generation], [latest_ready_revison], [instance_split_statuses], and [uri] will have transient values that might mismatch the intended state: Once reconciliation is over (and this field is false), there are two possible outcomes: reconciliation succeeded and the serving state matches the WorkerPool, or there was an error, and reconciliation failed. This state can be found in [terminal_condition.state]. If reconciliation succeeded, the following fields will match: [instance_splits] and [instance_split_statuses], [observed_generation] and [generation], [latest_ready_revision] and [latest_created_revision]. If reconciliation failed, [instance_split_statuses], [observed_generation], and [latest_ready_revision] will have the state of the last serving revision, or empty for newly created WorkerPools. Additional information on the failure can be found in [terminal_condition] and [conditions]. *)
    satisfies_pzs : bool option;  (** Output only. Reserved for future use. *)
    scaling : Worker_pool_scaling.t option;
        (** Optional. Specifies worker-pool-level scaling settings *)
    template : Worker_pool_revision_template.t option;
        (** Required. The template used to create revisions for this WorkerPool. *)
    terminal_condition : Condition.t option;
        (** Output only. The Condition of this WorkerPool, containing its readiness status, and detailed error information in case it did not reach a serving state. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    threat_detection_enabled : bool option;
        (** Output only. Indicates whether Cloud Run Threat Detection monitoring is enabled for the parent project of this worker pool. *)
    uid : string option;
        (** Output only. Server assigned unique identifier for the trigger. The value is a UUID4 string and guaranteed to remain unchanged until the resource is deleted. *)
    update_time : string option;  (** Output only. The last-modified time. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?binary_authorization:Binary_authorization.t ->
    ?client:string ->
    ?client_version:string ->
    ?conditions:Condition.t list ->
    ?create_time:string ->
    ?creator:string ->
    ?custom_audiences:string list ->
    ?delete_time:string ->
    ?description:string ->
    ?etag:string ->
    ?expire_time:string ->
    ?generation:int64 ->
    ?instance_split_statuses:Instance_split_status.t list ->
    ?instance_splits:Instance_split.t list ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?last_modifier:string ->
    ?latest_created_revision:string ->
    ?latest_ready_revision:string ->
    ?launch_stage:Worker_pool_launch_stage.t ->
    ?name:string ->
    ?observed_generation:int64 ->
    ?reconciling:bool ->
    ?satisfies_pzs:bool ->
    ?scaling:Worker_pool_scaling.t ->
    ?template:Worker_pool_revision_template.t ->
    ?terminal_condition:Condition.t ->
    ?threat_detection_enabled:bool ->
    ?uid:string ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message containing a list of WorkerPools.

@canonical Gcloud_run_v2.List_worker_pools_response *)
module List_worker_pools_response : sig
  type t = {
    next_page_token : string option;
        (** A token indicating there are more items than page_size. Use it in the next ListWorkerPools request to continue. *)
    worker_pools : Worker_pool.t list option;
        (** The resulting list of WorkerPools. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string -> ?worker_pools:Worker_pool.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

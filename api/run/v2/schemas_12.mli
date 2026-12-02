(** Schemas (part 12): see {!Gcloud_run_v2}. *)

(**/**)

module Condition = Schemas_7.Condition
module Container = Schemas_7.Container
module Node_selector = Schemas_7.Node_selector
module Sandbox_configuration = Schemas_7.Sandbox_configuration
module Volume = Schemas_7.Volume
module Vpc_access = Schemas_7.Vpc_access
module Workload_identity_config = Schemas_13.Workload_identity_config

(**/**)

(** The least stable launch stage needed to create this resource, as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. Note that this value might not be what was used as input. For example, if ALPHA was provided as input in the parent resource, but only BETA and GA-level features are used, this field will be BETA.

@canonical Gcloud_run_v2.Execution_launch_stage *)
module Execution_launch_stage : sig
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

(** Optional. The execution environment being used to host this Task.

@canonical Gcloud_run_v2.Task_template_execution_environment *)
module Task_template_execution_environment : sig
  type t =
    | EXECUTION_ENVIRONMENT_UNSPECIFIED  (** Unspecified *)
    | EXECUTION_ENVIRONMENT_GEN1  (** Uses the First Generation environment. *)
    | EXECUTION_ENVIRONMENT_GEN2  (** Uses Second Generation environment. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** TaskTemplate describes the data a task should have when created from a template.

@canonical Gcloud_run_v2.Task_template *)
module Task_template : sig
  type t = {
    containers : Container.t list option;
        (** Holds the single container that defines the unit of execution for this task. *)
    encryption_key : string option;
        (** A reference to a customer managed encryption key (CMEK) to use to encrypt this container image. For more information, go to https://cloud.google.com/run/docs/securing/using-cmek *)
    execution_environment : Task_template_execution_environment.t option;
        (** Optional. The execution environment being used to host this Task. *)
    gpu_zonal_redundancy_disabled : bool option;
        (** Optional. True if GPU zonal redundancy is disabled on this task template. *)
    max_retries : int option;
        (** Number of retries allowed per Task, before marking this Task failed. Defaults to 3. *)
    node_selector : Node_selector.t option;
        (** Optional. The node selector for the task template. *)
    sandboxes : Sandbox_configuration.t option;
        (** Optional. Configuration for sandboxes. *)
    service_account : string option;
        (** Optional. Email address of the IAM service account associated with the Task of a Job. The service account represents the identity of the running task, and determines what permissions the task has. If not provided, the task will use the project's default service account. *)
    timeout : string option;
        (** Optional. Max allowed time duration the Task may be active before the system will actively try to mark it failed and kill associated containers. This applies per attempt of a task, meaning each retry can run for the full timeout. Defaults to 600 seconds. *)
    volumes : Volume.t list option;
        (** Optional. A list of Volumes to make available to containers. *)
    vpc_access : Vpc_access.t option;
        (** Optional. VPC Access configuration to use for this Task. For more information, visit https://cloud.google.com/run/docs/configuring/connecting-vpc. *)
    workload_identity_config : Workload_identity_config.t option;
        (** Optional. The Task's workload identity settings. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?containers:Container.t list ->
    ?encryption_key:string ->
    ?execution_environment:Task_template_execution_environment.t ->
    ?gpu_zonal_redundancy_disabled:bool ->
    ?max_retries:int ->
    ?node_selector:Node_selector.t ->
    ?sandboxes:Sandbox_configuration.t ->
    ?service_account:string ->
    ?timeout:string ->
    ?volumes:Volume.t list ->
    ?vpc_access:Vpc_access.t ->
    ?workload_identity_config:Workload_identity_config.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Execution represents the configuration of a single execution. A execution an immutable resource that references a container image which is run to completion.

@canonical Gcloud_run_v2.Execution *)
module Execution : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Output only. Unstructured key value map that may be set by external tools to store and arbitrary metadata. They are not queryable and should be preserved when modifying objects. *)
    cancelled_count : int option;
        (** Output only. The number of tasks which reached phase Cancelled. *)
    client : string option;
        (** Output only. Arbitrary identifier for the API client. *)
    client_version : string option;
        (** Output only. Arbitrary version identifier for the API client. *)
    completion_time : string option;
        (** Output only. Represents time when the execution was completed. It is not guaranteed to be set in happens-before order across separate operations. *)
    conditions : Condition.t list option;
        (** Output only. The Condition of this Execution, containing its readiness status, and detailed error information in case it did not reach the desired state. *)
    create_time : string option;
        (** Output only. Represents time when the execution was acknowledged by the execution controller. It is not guaranteed to be set in happens-before order across separate operations. *)
    creator : string option;
        (** Output only. Email address of the authenticated creator. *)
    delete_time : string option;
        (** Output only. For a deleted resource, the deletion time. It is only populated as a response to a Delete request. *)
    etag : string option;
        (** Output only. A system-generated fingerprint for this version of the resource. May be used to detect modification conflict during updates. *)
    expire_time : string option;
        (** Output only. For a deleted resource, the time after which it will be permamently deleted. It is only populated as a response to a Delete request. *)
    failed_count : int option;
        (** Output only. The number of tasks which reached phase Failed. *)
    generation : int64 option;
        (** Output only. A number that monotonically increases every time the user modifies the desired state. *)
    job : string option;  (** Output only. The name of the parent Job. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Output only. Unstructured key value map that can be used to organize and categorize objects. User-provided labels are shared with Google's billing system, so they can be used to filter, or break down billing charges by team, component, environment, state, etc. For more information, visit https://cloud.google.com/resource-manager/docs/creating-managing-labels or https://cloud.google.com/run/docs/configuring/labels *)
    launch_stage : Execution_launch_stage.t option;
        (** The least stable launch stage needed to create this resource, as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. Note that this value might not be what was used as input. For example, if ALPHA was provided as input in the parent resource, but only BETA and GA-level features are used, this field will be BETA. *)
    log_uri : string option;
        (** Output only. URI where logs for this execution can be found in Cloud Console. *)
    name : string option;
        (** Output only. The unique name of this Execution. *)
    observed_generation : int64 option;
        (** Output only. The generation of this Execution. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    parallelism : int option;
        (** Output only. Specifies the maximum desired number of tasks the execution should run at any given time. Must be <= task_count. The actual number of tasks running in steady state will be less than this number when ((.spec.task_count - .status.successful) < .spec.parallelism), i.e. when the work left to do is less than max parallelism. *)
    reconciling : bool option;
        (** Output only. Indicates whether the resource's reconciliation is still in progress. See comments in [Job.reconciling] for additional information on reconciliation process in Cloud Run. *)
    retried_count : int option;
        (** Output only. The number of tasks which have retried at least once. *)
    running_count : int option;
        (** Output only. The number of actively running tasks. *)
    satisfies_pzs : bool option;  (** Output only. Reserved for future use. *)
    start_time : string option;
        (** Output only. Represents time when the execution started to run. It is not guaranteed to be set in happens-before order across separate operations. *)
    succeeded_count : int option;
        (** Output only. The number of tasks which reached phase Succeeded. *)
    task_count : int option;
        (** Output only. Specifies the desired number of tasks the execution should run. Setting to 1 means that parallelism is limited to 1 and the success of that task signals the success of the execution. *)
    template : Task_template.t option;
        (** Output only. The template used to create tasks for this execution. *)
    uid : string option;
        (** Output only. Server assigned unique identifier for the Execution. The value is a UUID4 string and guaranteed to remain unchanged until the resource is deleted. *)
    update_time : string option;  (** Output only. The last-modified time. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?cancelled_count:int ->
    ?client:string ->
    ?client_version:string ->
    ?completion_time:string ->
    ?conditions:Condition.t list ->
    ?create_time:string ->
    ?creator:string ->
    ?delete_time:string ->
    ?etag:string ->
    ?expire_time:string ->
    ?failed_count:int ->
    ?generation:int64 ->
    ?job:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?launch_stage:Execution_launch_stage.t ->
    ?log_uri:string ->
    ?name:string ->
    ?observed_generation:int64 ->
    ?parallelism:int ->
    ?reconciling:bool ->
    ?retried_count:int ->
    ?running_count:int ->
    ?satisfies_pzs:bool ->
    ?start_time:string ->
    ?succeeded_count:int ->
    ?task_count:int ->
    ?template:Task_template.t ->
    ?uid:string ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

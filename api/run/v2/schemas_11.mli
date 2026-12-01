(** Schemas (part 11): see {!Gcloud_run_v2}. *)

(**/**)

module Binary_authorization = Schemas_9.Binary_authorization
module Condition = Schemas_7.Condition
module Env_var = Schemas_7.Env_var
module Task_template = Schemas_12.Task_template

(**/**)

(** Per-container override specification.

@canonical Gcloud_run_v2.Container_override *)
module Container_override : sig
  type t = {
    args : string list option;
        (** Optional. Arguments to the entrypoint. Will replace existing args for override. *)
    clear_args : bool option;
        (** Optional. True if the intention is to clear out existing args list. *)
    env : Env_var.t list option;
        (** List of environment variables to set in the container. Will be merged with existing env for override. *)
    name : string option;
        (** The name of the container specified as a DNS_LABEL. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?args:string list ->
    ?clear_args:bool ->
    ?env:Env_var.t list ->
    ?name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Status for the execution completion.

@canonical Gcloud_run_v2.Execution_reference_completion_status *)
module Execution_reference_completion_status : sig
  type t =
    | COMPLETION_STATUS_UNSPECIFIED
        (** The default value. This value is used if the state is omitted. *)
    | EXECUTION_SUCCEEDED  (** Job execution has succeeded. *)
    | EXECUTION_FAILED  (** Job execution has failed. *)
    | EXECUTION_RUNNING  (** Job execution is running normally. *)
    | EXECUTION_PENDING  (** Waiting for backing resources to be provisioned. *)
    | EXECUTION_CANCELLED  (** Job execution has been cancelled by the user. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Reference to an Execution. Use /Executions.GetExecution with the given name to get full execution including the latest status.

@canonical Gcloud_run_v2.Execution_reference *)
module Execution_reference : sig
  type t = {
    completion_status : Execution_reference_completion_status.t option;
        (** Status for the execution completion. *)
    completion_time : string option;
        (** Creation timestamp of the execution. *)
    create_time : string option;  (** Creation timestamp of the execution. *)
    delete_time : string option;
        (** The deletion time of the execution. It is only populated as a response to a Delete request. *)
    name : string option;  (** Name of the execution. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?completion_status:Execution_reference_completion_status.t ->
    ?completion_time:string ->
    ?create_time:string ->
    ?delete_time:string ->
    ?name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** ExecutionTemplate describes the data an execution should have when created from a template.

@canonical Gcloud_run_v2.Execution_template *)
module Execution_template : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Unstructured key value map that may be set by external tools to store and arbitrary metadata. They are not queryable and should be preserved when modifying objects. Cloud Run API v2 does not support annotations with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected. All system annotations in v1 now have a corresponding field in v2 ExecutionTemplate. This field follows Kubernetes annotations' namespacing, limits, and rules. *)
    client : string option;
        (** Optional. Arbitrary identifier for the API client. *)
    client_version : string option;
        (** Optional. Arbitrary version identifier for the API client. *)
    delay_execution : bool option;
        (** Optional. If true, the system will start the execution within the next 12 hours depending on available capacity. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Unstructured key value map that can be used to organize and categorize objects. User-provided labels are shared with Google's billing system, so they can be used to filter, or break down billing charges by team, component, environment, state, etc. For more information, visit https://cloud.google.com/resource-manager/docs/creating-managing-labels or https://cloud.google.com/run/docs/configuring/labels. Cloud Run API v2 does not support labels with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected. All system labels in v1 now have a corresponding field in v2 ExecutionTemplate. *)
    parallelism : int option;
        (** Optional. Specifies the maximum desired number of tasks the execution should run at given time. When the job is run, if this field is 0 or unset, the maximum possible value will be used for that execution. The actual number of tasks running in steady state will be less than this number when there are fewer tasks waiting to be completed remaining, i.e. when the work left to do is less than max parallelism. *)
    task_count : int option;
        (** Specifies the desired number of tasks the execution should run. Setting to 1 means that parallelism is limited to 1 and the success of that task signals the success of the execution. Defaults to 1. *)
    template : Task_template.t option;
        (** Required. Describes the task(s) that will be created when executing an execution. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?client:string ->
    ?client_version:string ->
    ?delay_execution:bool ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?parallelism:int ->
    ?task_count:int ->
    ?template:Task_template.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The functional type of the Job.

@canonical Gcloud_run_v2.Job_functional_type *)
module Job_functional_type : sig
  type t =
    | FUNCTIONAL_TYPE_UNSPECIFIED
        (** Specifies that the functional type is unspecified. *)
    | FUNCTIONAL_TYPE_AGENT  (** Represents an AGENT functional type. *)
    | FUNCTIONAL_TYPE_MCP_SERVER
        (** Represents an MCP_SERVER functional type. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The launch stage as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. If no value is specified, GA is assumed. Set the launch stage to a preview stage on input to allow use of preview features in that stage. On read (or output), describes whether the resource uses preview features. For example, if ALPHA is provided as input, but only BETA and GA-level features are used, this field will be BETA on output.

@canonical Gcloud_run_v2.Job_launch_stage *)
module Job_launch_stage : sig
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

(** Job represents the configuration of a single job, which references a container image that is run to completion.

@canonical Gcloud_run_v2.Job *)
module Job : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Unstructured key value map that may be set by external tools to store and arbitrary metadata. They are not queryable and should be preserved when modifying objects. Cloud Run API v2 does not support annotations with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected on new resources. All system annotations in v1 now have a corresponding field in v2 Job. This field follows Kubernetes annotations' namespacing, limits, and rules. *)
    binary_authorization : Binary_authorization.t option;
        (** Settings for the Binary Authorization feature. *)
    client : string option;  (** Arbitrary identifier for the API client. *)
    client_version : string option;
        (** Arbitrary version identifier for the API client. *)
    conditions : Condition.t list option;
        (** Output only. The Conditions of all other associated sub-resources. They contain additional diagnostics information in case the Job does not reach its desired state. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    create_time : string option;  (** Output only. The creation time. *)
    creator : string option;
        (** Output only. Email address of the authenticated creator. *)
    delete_time : string option;
        (** Output only. The deletion time. It is only populated as a response to a Delete request. *)
    etag : string option;
        (** Optional. A system-generated fingerprint for this version of the resource. May be used to detect modification conflict during updates. *)
    execution_count : int option;
        (** Output only. Number of executions created for this job. *)
    expire_time : string option;
        (** Output only. For a deleted resource, the time after which it will be permamently deleted. *)
    functional_type : Job_functional_type.t option;
        (** Optional. The functional type of the Job. *)
    generation : int64 option;
        (** Output only. A number that monotonically increases every time the user modifies the desired state. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Unstructured key value map that can be used to organize and categorize objects. User-provided labels are shared with Google's billing system, so they can be used to filter, or break down billing charges by team, component, environment, state, etc. For more information, visit https://cloud.google.com/resource-manager/docs/creating-managing-labels or https://cloud.google.com/run/docs/configuring/labels. Cloud Run API v2 does not support labels with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected. All system labels in v1 now have a corresponding field in v2 Job. *)
    last_modifier : string option;
        (** Output only. Email address of the last authenticated modifier. *)
    latest_created_execution : Execution_reference.t option;
        (** Output only. Name of the last created execution. *)
    launch_stage : Job_launch_stage.t option;
        (** The launch stage as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. If no value is specified, GA is assumed. Set the launch stage to a preview stage on input to allow use of preview features in that stage. On read (or output), describes whether the resource uses preview features. For example, if ALPHA is provided as input, but only BETA and GA-level features are used, this field will be BETA on output. *)
    name : string option;
        (** The fully qualified name of this Job. Format: projects/\{project\}/locations/\{location\}/jobs/\{job\} *)
    observed_generation : int64 option;
        (** Output only. The generation of this Job. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    reconciling : bool option;
        (** Output only. Returns true if the Job is currently being acted upon by the system to bring it into the desired state. When a new Job is created, or an existing one is updated, Cloud Run will asynchronously perform all necessary steps to bring the Job to the desired state. This process is called reconciliation. While reconciliation is in process, [observed_generation] and [latest_succeeded_execution], will have transient values that might mismatch the intended state: Once reconciliation is over (and this field is false), there are two possible outcomes: reconciliation succeeded and the state matches the Job, or there was an error, and reconciliation failed. This state can be found in [terminal_condition.state]. If reconciliation succeeded, the following fields will match: [observed_generation] and [generation], [latest_succeeded_execution] and [latest_created_execution]. If reconciliation failed, [observed_generation] and [latest_succeeded_execution] will have the state of the last succeeded execution or empty for newly created Job. Additional information on the failure can be found in [terminal_condition] and [conditions]. *)
    run_execution_token : string option;
        (** A unique string used as a suffix for creating a new execution. The Job will become ready when the execution is successfully completed. The sum of job name and token length must be fewer than 63 characters. *)
    satisfies_pzs : bool option;  (** Output only. Reserved for future use. *)
    start_execution_token : string option;
        (** A unique string used as a suffix creating a new execution. The Job will become ready when the execution is successfully started. The sum of job name and token length must be fewer than 63 characters. *)
    template : Execution_template.t option;
        (** Required. The template used to create executions for this Job. *)
    terminal_condition : Condition.t option;
        (** Output only. The Condition of this Job, containing its readiness status, and detailed error information in case it did not reach the desired state. *)
    uid : string option;
        (** Output only. Server assigned unique identifier for the Execution. The value is a UUID4 string and guaranteed to remain unchanged until the resource is deleted. *)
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
    ?delete_time:string ->
    ?etag:string ->
    ?execution_count:int ->
    ?expire_time:string ->
    ?functional_type:Job_functional_type.t ->
    ?generation:int64 ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?last_modifier:string ->
    ?latest_created_execution:Execution_reference.t ->
    ?launch_stage:Job_launch_stage.t ->
    ?name:string ->
    ?observed_generation:int64 ->
    ?reconciling:bool ->
    ?run_execution_token:string ->
    ?satisfies_pzs:bool ->
    ?start_execution_token:string ->
    ?template:Execution_template.t ->
    ?terminal_condition:Condition.t ->
    ?uid:string ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message containing a list of Jobs.

@canonical Gcloud_run_v2.List_jobs_response *)
module List_jobs_response : sig
  type t = {
    jobs : Job.t list option;  (** The resulting list of Jobs. *)
    next_page_token : string option;
        (** A token indicating there are more items than page_size. Use it in the next ListJobs request to continue. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?jobs:Job.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** RunJob Overrides that contains Execution fields to be overridden.

@canonical Gcloud_run_v2.Overrides *)
module Overrides : sig
  type t = {
    container_overrides : Container_override.t list option;
        (** Per container override specification. *)
    delay_execution : bool option;
        (** Optional. If true, the system will start the execution within the next 12 hours depending on available capacity. *)
    task_count : int option;
        (** Optional. The desired number of tasks the execution should run. Will replace existing task_count value. *)
    timeout : string option;
        (** Duration in seconds the task may be active before the system will actively try to mark it failed and kill associated containers. Will replace existing timeout_seconds value. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?container_overrides:Container_override.t list ->
    ?delay_execution:bool ->
    ?task_count:int ->
    ?timeout:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request message to create a new Execution of a Job.

@canonical Gcloud_run_v2.Run_job_request *)
module Run_job_request : sig
  type t = {
    etag : string option;
        (** A system-generated fingerprint for this version of the resource. May be used to detect modification conflict during updates. *)
    overrides : Overrides.t option;
        (** Overrides specification for a given execution of a job. If provided, overrides will be applied to update the execution or task spec. *)
    validate_only : bool option;
        (** Indicates that the request should be validated without actually deleting any resources. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string -> ?overrides:Overrides.t -> ?validate_only:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 16): see {!Gcloud_run_v2}. *)

(**/**)

module Condition = Schemas_7.Condition
module Container = Schemas_7.Container
module Node_selector = Schemas_7.Node_selector
module Sandbox_configuration = Schemas_7.Sandbox_configuration
module Status = Schemas_3.Status
module Volume = Schemas_7.Volume
module Vpc_access = Schemas_7.Vpc_access
module Workload_identity_config = Schemas_13.Workload_identity_config

(**/**)

(** The execution environment being used to host this Task.

@canonical Gcloud_run_v2.Task_execution_environment *)
module Task_execution_environment : sig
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

(** Result of a task attempt.

@canonical Gcloud_run_v2.Task_attempt_result *)
module Task_attempt_result : sig
  type t = {
    exit_code : int option;
        (** Output only. The exit code of this attempt. This may be unset if the container was unable to exit cleanly with a code due to some other failure. See status field for possible failure details. At most one of exit_code or term_signal will be set. *)
    status : Status.t option;
        (** Output only. The status of this attempt. If the status code is OK, then the attempt succeeded. *)
    term_signal : int option;
        (** Output only. Termination signal of the container. This is set to non-zero if the container is terminated by the system. At most one of exit_code or term_signal will be set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?exit_code:int -> ?status:Status.t -> ?term_signal:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Task represents a single run of a container to completion.

@canonical Gcloud_run_v2.Task *)
module Task : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Output only. Unstructured key value map that may be set by external tools to store and arbitrary metadata. They are not queryable and should be preserved when modifying objects. *)
    completion_time : string option;
        (** Output only. Represents time when the Task was completed. It is not guaranteed to be set in happens-before order across separate operations. *)
    conditions : Condition.t list option;
        (** Output only. The Condition of this Task, containing its readiness status, and detailed error information in case it did not reach the desired state. *)
    containers : Container.t list option;
        (** Holds the single container that defines the unit of execution for this task. *)
    create_time : string option;
        (** Output only. Represents time when the task was created by the system. It is not guaranteed to be set in happens-before order across separate operations. *)
    delete_time : string option;
        (** Output only. For a deleted resource, the deletion time. It is only populated as a response to a Delete request. *)
    encryption_key : string option;
        (** Output only. A reference to a customer managed encryption key (CMEK) to use to encrypt this container image. For more information, go to https://cloud.google.com/run/docs/securing/using-cmek *)
    etag : string option;
        (** Output only. A system-generated fingerprint for this version of the resource. May be used to detect modification conflict during updates. *)
    execution : string option;
        (** Output only. The name of the parent Execution. *)
    execution_environment : Task_execution_environment.t option;
        (** The execution environment being used to host this Task. *)
    expire_time : string option;
        (** Output only. For a deleted resource, the time after which it will be permamently deleted. It is only populated as a response to a Delete request. *)
    generation : int64 option;
        (** Output only. A number that monotonically increases every time the user modifies the desired state. *)
    gpu_zonal_redundancy_disabled : bool option;
        (** Optional. Output only. True if GPU zonal redundancy is disabled on this task. *)
    index : int option;
        (** Output only. Index of the Task, unique per execution, and beginning at 0. *)
    job : string option;  (** Output only. The name of the parent Job. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Output only. Unstructured key value map that can be used to organize and categorize objects. User-provided labels are shared with Google's billing system, so they can be used to filter, or break down billing charges by team, component, environment, state, etc. For more information, visit https://cloud.google.com/resource-manager/docs/creating-managing-labels or https://cloud.google.com/run/docs/configuring/labels *)
    last_attempt_result : Task_attempt_result.t option;
        (** Output only. Result of the last attempt of this Task. *)
    log_uri : string option;
        (** Output only. URI where logs for this execution can be found in Cloud Console. *)
    max_retries : int option;
        (** Number of retries allowed per Task, before marking this Task failed. *)
    name : string option;  (** Output only. The unique name of this Task. *)
    node_selector : Node_selector.t option;
        (** Output only. The node selector for the task. *)
    observed_generation : int64 option;
        (** Output only. The generation of this Task. See comments in [Job.reconciling] for additional information on reconciliation process in Cloud Run. *)
    reconciling : bool option;
        (** Output only. Indicates whether the resource's reconciliation is still in progress. See comments in [Job.reconciling] for additional information on reconciliation process in Cloud Run. *)
    retried : int option;
        (** Output only. The number of times this Task was retried. Tasks are retried when they fail up to the maxRetries limit. *)
    sandboxes : Sandbox_configuration.t option;
        (** Configuration for sandboxes. *)
    satisfies_pzs : bool option;  (** Output only. Reserved for future use. *)
    scheduled_time : string option;
        (** Output only. Represents time when the task was scheduled to run by the system. It is not guaranteed to be set in happens-before order across separate operations. *)
    service_account : string option;
        (** Email address of the IAM service account associated with the Task of a Job. The service account represents the identity of the running task, and determines what permissions the task has. If not provided, the task will use the project's default service account. *)
    start_time : string option;
        (** Output only. Represents time when the task started to run. It is not guaranteed to be set in happens-before order across separate operations. *)
    timeout : string option;
        (** Max allowed time duration the Task may be active before the system will actively try to mark it failed and kill associated containers. This applies per attempt of a task, meaning each retry can run for the full timeout. *)
    uid : string option;
        (** Output only. Server assigned unique identifier for the Task. The value is a UUID4 string and guaranteed to remain unchanged until the resource is deleted. *)
    update_time : string option;  (** Output only. The last-modified time. *)
    volumes : Volume.t list option;
        (** A list of Volumes to make available to containers. *)
    vpc_access : Vpc_access.t option;
        (** Output only. VPC Access configuration to use for this Task. For more information, visit https://cloud.google.com/run/docs/configuring/connecting-vpc. *)
    workload_identity_config : Workload_identity_config.t option;
        (** Optional. The Task's workload identity settings. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?completion_time:string ->
    ?conditions:Condition.t list ->
    ?containers:Container.t list ->
    ?create_time:string ->
    ?delete_time:string ->
    ?encryption_key:string ->
    ?etag:string ->
    ?execution:string ->
    ?execution_environment:Task_execution_environment.t ->
    ?expire_time:string ->
    ?generation:int64 ->
    ?gpu_zonal_redundancy_disabled:bool ->
    ?index:int ->
    ?job:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?last_attempt_result:Task_attempt_result.t ->
    ?log_uri:string ->
    ?max_retries:int ->
    ?name:string ->
    ?node_selector:Node_selector.t ->
    ?observed_generation:int64 ->
    ?reconciling:bool ->
    ?retried:int ->
    ?sandboxes:Sandbox_configuration.t ->
    ?satisfies_pzs:bool ->
    ?scheduled_time:string ->
    ?service_account:string ->
    ?start_time:string ->
    ?timeout:string ->
    ?uid:string ->
    ?update_time:string ->
    ?volumes:Volume.t list ->
    ?vpc_access:Vpc_access.t ->
    ?workload_identity_config:Workload_identity_config.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message containing a list of Tasks.

@canonical Gcloud_run_v2.List_tasks_response *)
module List_tasks_response : sig
  type t = {
    next_page_token : string option;
        (** A token indicating there are more items than page_size. Use it in the next ListTasks request to continue. *)
    tasks : Task.t list option;  (** The resulting list of Tasks. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?tasks:Task.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

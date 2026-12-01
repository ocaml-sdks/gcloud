(** Schemas (part 12): see {!Gcloud_run_v2}. *)

(**/**)

module Container = Schemas_7.Container
module Node_selector = Schemas_7.Node_selector
module Sandbox_configuration = Schemas_7.Sandbox_configuration
module Volume = Schemas_7.Volume
module Vpc_access = Schemas_7.Vpc_access
module Workload_identity_config = Schemas_13.Workload_identity_config

(**/**)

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

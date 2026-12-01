(** Schemas (part 21): see {!Gcloud_run_v2}. *)

(**/**)

module Ambient_networking = Schemas_20.Ambient_networking
module Condition = Schemas_7.Condition
module Container = Schemas_7.Container
module Container_status = Schemas_10.Container_status
module Node_selector = Schemas_7.Node_selector
module Revision_scaling = Schemas_20.Revision_scaling
module Sandbox_configuration = Schemas_7.Sandbox_configuration
module Service_mesh = Schemas_19.Service_mesh
module Volume = Schemas_7.Volume
module Vpc_access = Schemas_7.Vpc_access
module Workload_identity_config = Schemas_13.Workload_identity_config

(**/**)

(** The action to take if the encryption key is revoked.

@canonical Gcloud_run_v2.Revision_encryption_key_revocation_action *)
module Revision_encryption_key_revocation_action : sig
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

(** The execution environment being used to host this Revision.

@canonical Gcloud_run_v2.Revision_execution_environment *)
module Revision_execution_environment : sig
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

(** The least stable launch stage needed to create this resource, as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. Note that this value might not be what was used as input. For example, if ALPHA was provided as input in the parent resource, but only BETA and GA-level features are used, this field will be BETA.

@canonical Gcloud_run_v2.Revision_launch_stage *)
module Revision_launch_stage : sig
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

(** Effective settings for the current revision

@canonical Gcloud_run_v2.Revision_scaling_status *)
module Revision_scaling_status : sig
  type t = {
    desired_min_instance_count : int option;
        (** The current number of min instances provisioned for this revision. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?desired_min_instance_count:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A Revision is an immutable snapshot of code and configuration. A Revision references a container image. Revisions are only created by updates to its parent Service.

@canonical Gcloud_run_v2.Revision *)
module Revision : sig
  type t = {
    ambient_networking : Ambient_networking.t option;
        (** Output only. The ambient networking configuration for this revision. *)
    annotations : string Gcloud_runtime.String_map.t option;
        (** Output only. Unstructured key value map that may be set by external tools to store and arbitrary metadata. They are not queryable and should be preserved when modifying objects. *)
    client : string option;
        (** Output only. Arbitrary identifier for the API client. *)
    client_version : string option;
        (** Output only. Arbitrary version identifier for the API client. *)
    conditions : Condition.t list option;
        (** Output only. The Condition of this Revision, containing its readiness status, and detailed error information in case it did not reach a serving state. *)
    container_statuses : Container_status.t list option;
        (** Output only. Status information for each of the specified containers. The status includes the resolved digest for specified images. *)
    containers : Container.t list option;
        (** Holds the list which define the units of execution for this Revision. *)
    create_time : string option;  (** Output only. The creation time. *)
    creator : string option;
        (** Output only. Email address of the authenticated creator. *)
    delete_time : string option;
        (** Output only. For a deleted resource, the deletion time. It is only populated as a response to a Delete request. *)
    encryption_key : string option;
        (** A reference to a customer managed encryption key (CMEK) to use to encrypt this container image. For more information, go to https://cloud.google.com/run/docs/securing/using-cmek *)
    encryption_key_revocation_action :
      Revision_encryption_key_revocation_action.t option;
        (** The action to take if the encryption key is revoked. *)
    encryption_key_shutdown_duration : string option;
        (** If encryption_key_revocation_action is SHUTDOWN, the duration before shutting down all instances. The minimum increment is 1 hour. *)
    etag : string option;
        (** Output only. A system-generated fingerprint for this version of the resource. May be used to detect modification conflict during updates. *)
    execution_environment : Revision_execution_environment.t option;
        (** The execution environment being used to host this Revision. *)
    expire_time : string option;
        (** Output only. For a deleted resource, the time after which it will be permamently deleted. It is only populated as a response to a Delete request. *)
    generation : int64 option;
        (** Output only. A number that monotonically increases every time the user modifies the desired state. *)
    gpu_zonal_redundancy_disabled : bool option;
        (** Optional. Output only. True if GPU zonal redundancy is disabled on this revision. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Output only. Unstructured key value map that can be used to organize and categorize objects. User-provided labels are shared with Google's billing system, so they can be used to filter, or break down billing charges by team, component, environment, state, etc. For more information, visit https://cloud.google.com/resource-manager/docs/creating-managing-labels or https://cloud.google.com/run/docs/configuring/labels. *)
    launch_stage : Revision_launch_stage.t option;
        (** The least stable launch stage needed to create this resource, as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. Note that this value might not be what was used as input. For example, if ALPHA was provided as input in the parent resource, but only BETA and GA-level features are used, this field will be BETA. *)
    log_uri : string option;
        (** Output only. The Google Console URI to obtain logs for the Revision. *)
    max_instance_request_concurrency : int option;
        (** Sets the maximum number of requests that each serving instance can receive. *)
    name : string option;  (** Output only. The unique name of this Revision. *)
    node_selector : Node_selector.t option;
        (** The node selector for the revision. *)
    observed_generation : int64 option;
        (** Output only. The generation of this Revision currently serving traffic. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    reconciling : bool option;
        (** Output only. Indicates whether the resource's reconciliation is still in progress. See comments in [Service.reconciling] for additional information on reconciliation process in Cloud Run. *)
    sandboxes : Sandbox_configuration.t option;
        (** Output only. Configuration for sandboxes. *)
    satisfies_pzs : bool option;  (** Output only. Reserved for future use. *)
    scaling : Revision_scaling.t option;
        (** Scaling settings for this revision. *)
    scaling_status : Revision_scaling_status.t option;
        (** Output only. The current effective scaling settings for the revision. *)
    service : string option;
        (** Output only. The name of the parent service. *)
    service_account : string option;
        (** Email address of the IAM service account associated with the revision of the service. The service account represents the identity of the running revision, and determines what permissions the revision has. *)
    service_mesh : Service_mesh.t option;
        (** Enables service mesh connectivity. *)
    session_affinity : bool option;  (** Enable session affinity. *)
    timeout : string option;
        (** Max allowed time for an instance to respond to a request. *)
    uid : string option;
        (** Output only. Server assigned unique identifier for the Revision. The value is a UUID4 string and guaranteed to remain unchanged until the resource is deleted. *)
    update_time : string option;  (** Output only. The last-modified time. *)
    volumes : Volume.t list option;
        (** A list of Volumes to make available to containers. *)
    vpc_access : Vpc_access.t option;
        (** VPC Access configuration for this Revision. For more information, visit https://cloud.google.com/run/docs/configuring/connecting-vpc. *)
    workload_identity_config : Workload_identity_config.t option;
        (** Optional. The Revision's workload identity settings. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ambient_networking:Ambient_networking.t ->
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?client:string ->
    ?client_version:string ->
    ?conditions:Condition.t list ->
    ?container_statuses:Container_status.t list ->
    ?containers:Container.t list ->
    ?create_time:string ->
    ?creator:string ->
    ?delete_time:string ->
    ?encryption_key:string ->
    ?encryption_key_revocation_action:
      Revision_encryption_key_revocation_action.t ->
    ?encryption_key_shutdown_duration:string ->
    ?etag:string ->
    ?execution_environment:Revision_execution_environment.t ->
    ?expire_time:string ->
    ?generation:int64 ->
    ?gpu_zonal_redundancy_disabled:bool ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?launch_stage:Revision_launch_stage.t ->
    ?log_uri:string ->
    ?max_instance_request_concurrency:int ->
    ?name:string ->
    ?node_selector:Node_selector.t ->
    ?observed_generation:int64 ->
    ?reconciling:bool ->
    ?sandboxes:Sandbox_configuration.t ->
    ?satisfies_pzs:bool ->
    ?scaling:Revision_scaling.t ->
    ?scaling_status:Revision_scaling_status.t ->
    ?service:string ->
    ?service_account:string ->
    ?service_mesh:Service_mesh.t ->
    ?session_affinity:bool ->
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

(** Response message containing a list of Revisions.

@canonical Gcloud_run_v2.List_revisions_response *)
module List_revisions_response : sig
  type t = {
    next_page_token : string option;
        (** A token indicating there are more items than page_size. Use it in the next ListRevisions request to continue. *)
    revisions : Revision.t list option;  (** The resulting list of Revisions. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?revisions:Revision.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

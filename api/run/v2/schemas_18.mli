(** Schemas (part 18): see {!Gcloud_run_v2}. *)

(**/**)

module Ambient_networking = Schemas_20.Ambient_networking
module Binary_authorization = Schemas_9.Binary_authorization
module Condition = Schemas_7.Condition
module Container = Schemas_7.Container
module Node_selector = Schemas_7.Node_selector
module Revision_scaling = Schemas_20.Revision_scaling
module Sandbox_configuration = Schemas_7.Sandbox_configuration
module Service_mesh = Schemas_19.Service_mesh
module Volume = Schemas_7.Volume
module Vpc_access = Schemas_7.Vpc_access
module Workload_identity_config = Schemas_13.Workload_identity_config

(**/**)

(** Describes the Build step of the function that builds a container from the given source.

@canonical Gcloud_run_v2.Build_config *)
module Build_config : sig
  type t = {
    base_image : string option;
        (** Optional. The base image used to build the function. *)
    enable_automatic_updates : bool option;
        (** Optional. Sets whether the function will receive automatic base image updates. *)
    environment_variables : string Gcloud_runtime.String_map.t option;
        (** Optional. User-provided build-time environment variables for the function *)
    function_target : string option;
        [@ocaml.doc
          "Optional. The name of the function (as defined in source code) that \
           will be executed. Defaults to the resource name suffix, if not \
           specified. For backward compatibility, if function with given name \
           is not found, then the system will try to use function named \
           \"function\"."]
    image_uri : string option;
        (** Optional. Artifact Registry URI to store the built image. *)
    name : string option;
        (** Output only. The Cloud Build name of the latest successful deployment of the function. *)
    service_account : string option;
        (** Optional. Service account to be used for building the container. The format of this field is [projects/{projectId}/serviceAccounts/{serviceAccountEmail}]. *)
    source_location : string option;
        (** The Cloud Storage bucket URI where the function source code is located. *)
    worker_pool : string option;
        (** Optional. Name of the Cloud Build private pool that should be used to build the Cloud Run function. The format of this field is [projects/{project}/locations/{region}/workerPools/{workerPool}] where [{project}] and [{region}] are the project id and region respectively where the worker pool is defined and [{workerPool}] is the short name of the worker pool. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base_image:string ->
    ?enable_automatic_updates:bool ->
    ?environment_variables:string Gcloud_runtime.String_map.t ->
    ?function_target:string ->
    ?image_uri:string ->
    ?name:string ->
    ?service_account:string ->
    ?source_location:string ->
    ?worker_pool:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The functional type of the Service.

@canonical Gcloud_run_v2.Service_functional_type *)
module Service_functional_type : sig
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

(** Optional. Provides the ingress settings for this Service. On output, returns the currently observed ingress settings, or INGRESS_TRAFFIC_UNSPECIFIED if no revision is active.

@canonical Gcloud_run_v2.Service_ingress *)
module Service_ingress : sig
  type t =
    | INGRESS_TRAFFIC_UNSPECIFIED  (** Unspecified *)
    | INGRESS_TRAFFIC_ALL  (** All inbound traffic is allowed. *)
    | INGRESS_TRAFFIC_INTERNAL_ONLY  (** Only internal traffic is allowed. *)
    | INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER
        (** Both internal and Google Cloud Load Balancer traffic is allowed. *)
    | INGRESS_TRAFFIC_NONE  (** No ingress traffic is allowed. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. The launch stage as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. If no value is specified, GA is assumed. Set the launch stage to a preview stage on input to allow use of preview features in that stage. On read (or output), describes whether the resource uses preview features. For example, if ALPHA is provided as input, but only BETA and GA-level features are used, this field will be BETA on output.

@canonical Gcloud_run_v2.Service_launch_stage *)
module Service_launch_stage : sig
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

(** Settings for multi-region deployment.

@canonical Gcloud_run_v2.Multi_region_settings *)
module Multi_region_settings : sig
  type t = {
    multi_region_id : string option;
        (** Optional. System-generated unique id for the multi-region Service. *)
    regions : string list option;
        (** Required. List of regions to deploy to, including primary region. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?multi_region_id:string -> ?regions:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The scaling mode for the service.

@canonical Gcloud_run_v2.Service_scaling_scaling_mode *)
module Service_scaling_scaling_mode : sig
  type t =
    | SCALING_MODE_UNSPECIFIED  (** Unspecified. *)
    | AUTOMATIC  (** Scale based on traffic between min and max instances. *)
    | MANUAL  (** Scale to exactly min instances and ignore max instances. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Scaling settings applied at the service level rather than at the revision level.

@canonical Gcloud_run_v2.Service_scaling *)
module Service_scaling : sig
  type t = {
    manual_instance_count : int option;
        (** Optional. total instance count for the service in manual scaling mode. This number of instances is divided among all revisions with specified traffic based on the percent of traffic they are receiving. *)
    max_instance_count : int option;
        (** Optional. total max instances for the service. This number of instances is divided among all revisions with specified traffic based on the percent of traffic they are receiving. *)
    min_instance_count : int option;
        (** Optional. total min instances for the service. This number of instances is divided among all revisions with specified traffic based on the percent of traffic they are receiving. *)
    scaling_mode : Service_scaling_scaling_mode.t option;
        (** Optional. The scaling mode for the service. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?manual_instance_count:int ->
    ?max_instance_count:int ->
    ?min_instance_count:int ->
    ?scaling_mode:Service_scaling_scaling_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The action to take if the encryption key is revoked.

@canonical Gcloud_run_v2.Revision_template_encryption_key_revocation_action *)
module Revision_template_encryption_key_revocation_action : sig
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

(** Optional. The sandbox environment to host this Revision.

@canonical Gcloud_run_v2.Revision_template_execution_environment *)
module Revision_template_execution_environment : sig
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

(** RevisionTemplate describes the data a revision should have when created from a template.

@canonical Gcloud_run_v2.Revision_template *)
module Revision_template : sig
  type t = {
    ambient_networking : Ambient_networking.t option;
        (** Optional. The ambient networking configuration for this revision. *)
    annotations : string Gcloud_runtime.String_map.t option;
        (** Optional. Unstructured key value map that may be set by external tools to store and arbitrary metadata. They are not queryable and should be preserved when modifying objects. Cloud Run API v2 does not support annotations with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected. All system annotations in v1 now have a corresponding field in v2 RevisionTemplate. This field follows Kubernetes annotations' namespacing, limits, and rules. *)
    client : string option;
        (** Optional. Arbitrary identifier for the API client. *)
    client_version : string option;
        (** Optional. Arbitrary version identifier for the API client. *)
    containers : Container.t list option;
        (** Holds the list which define the units of execution for this Revision. *)
    encryption_key : string option;
        (** A reference to a customer managed encryption key (CMEK) to use to encrypt this container image. For more information, go to https://cloud.google.com/run/docs/securing/using-cmek *)
    encryption_key_revocation_action :
      Revision_template_encryption_key_revocation_action.t option;
        (** Optional. The action to take if the encryption key is revoked. *)
    encryption_key_shutdown_duration : string option;
        (** Optional. If encryption_key_revocation_action is SHUTDOWN, the duration before shutting down all instances. The minimum increment is 1 hour. *)
    execution_environment : Revision_template_execution_environment.t option;
        (** Optional. The sandbox environment to host this Revision. *)
    gpu_zonal_redundancy_disabled : bool option;
        (** Optional. True if GPU zonal redundancy is disabled on this revision. *)
    health_check_disabled : bool option;
        (** Optional. Disables health checking containers during deployment. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. Unstructured key value map that can be used to organize and categorize objects. User-provided labels are shared with Google's billing system, so they can be used to filter, or break down billing charges by team, component, environment, state, etc. For more information, visit https://cloud.google.com/resource-manager/docs/creating-managing-labels or https://cloud.google.com/run/docs/configuring/labels. Cloud Run API v2 does not support labels with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected. All system labels in v1 now have a corresponding field in v2 RevisionTemplate. *)
    max_instance_request_concurrency : int option;
        (** Optional. Sets the maximum number of requests that each serving instance can receive. If not specified or 0, concurrency defaults to 80 when requested [CPU >= 1] and defaults to 1 when requested [CPU < 1]. *)
    node_selector : Node_selector.t option;
        (** Optional. The node selector for the revision template. *)
    revision : string option;
        (** Optional. The unique name for the revision. If this field is omitted, it will be automatically generated based on the Service name. *)
    sandboxes : Sandbox_configuration.t option;
        (** Optional. Configuration for sandboxes. *)
    scaling : Revision_scaling.t option;
        (** Optional. Scaling settings for this Revision. *)
    service_account : string option;
        (** Optional. Email address of the IAM service account associated with the revision of the service. The service account represents the identity of the running revision, and determines what permissions the revision has. If not provided, the revision will use the project's default service account. *)
    service_mesh : Service_mesh.t option;
        (** Optional. Enables service mesh connectivity. *)
    session_affinity : bool option;  (** Optional. Enable session affinity. *)
    timeout : string option;
        (** Optional. Max allowed time for an instance to respond to a request. *)
    volumes : Volume.t list option;
        (** Optional. A list of Volumes to make available to containers. *)
    vpc_access : Vpc_access.t option;
        (** Optional. VPC Access configuration to use for this Revision. For more information, visit https://cloud.google.com/run/docs/configuring/connecting-vpc. *)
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
    ?containers:Container.t list ->
    ?encryption_key:string ->
    ?encryption_key_revocation_action:
      Revision_template_encryption_key_revocation_action.t ->
    ?encryption_key_shutdown_duration:string ->
    ?execution_environment:Revision_template_execution_environment.t ->
    ?gpu_zonal_redundancy_disabled:bool ->
    ?health_check_disabled:bool ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?max_instance_request_concurrency:int ->
    ?node_selector:Node_selector.t ->
    ?revision:string ->
    ?sandboxes:Sandbox_configuration.t ->
    ?scaling:Revision_scaling.t ->
    ?service_account:string ->
    ?service_mesh:Service_mesh.t ->
    ?session_affinity:bool ->
    ?timeout:string ->
    ?volumes:Volume.t list ->
    ?vpc_access:Vpc_access.t ->
    ?workload_identity_config:Workload_identity_config.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The allocation type for this traffic target.

@canonical Gcloud_run_v2.Traffic_target_type *)
module Traffic_target_type : sig
  type t =
    | TRAFFIC_TARGET_ALLOCATION_TYPE_UNSPECIFIED
        (** Unspecified instance allocation type. *)
    | TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST
        (** Allocates instances to the Service's latest ready Revision. *)
    | TRAFFIC_TARGET_ALLOCATION_TYPE_REVISION
        (** Allocates instances to a Revision by name. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Holds a single traffic routing entry for the Service. Allocations can be done to a specific Revision name, or pointing to the latest Ready Revision.

@canonical Gcloud_run_v2.Traffic_target *)
module Traffic_target : sig
  type t = {
    percent : int option;
        (** Specifies percent of the traffic to this Revision. This defaults to zero if unspecified. *)
    revision : string option;
        (** Revision to which to send this portion of traffic, if traffic allocation is by revision. *)
    tag : string option;
        (** Indicates a string to be part of the URI to exclusively reference this target. *)
    type_ : Traffic_target_type.t option;
        (** The allocation type for this traffic target. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?percent:int ->
    ?revision:string ->
    ?tag:string ->
    ?type_:Traffic_target_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The allocation type for this traffic target.

@canonical Gcloud_run_v2.Traffic_target_status_type *)
module Traffic_target_status_type : sig
  type t =
    | TRAFFIC_TARGET_ALLOCATION_TYPE_UNSPECIFIED
        (** Unspecified instance allocation type. *)
    | TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST
        (** Allocates instances to the Service's latest ready Revision. *)
    | TRAFFIC_TARGET_ALLOCATION_TYPE_REVISION
        (** Allocates instances to a Revision by name. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents the observed state of a single [TrafficTarget] entry.

@canonical Gcloud_run_v2.Traffic_target_status *)
module Traffic_target_status : sig
  type t = {
    percent : int option;
        (** Specifies percent of the traffic to this Revision. *)
    revision : string option;  (** Revision to which this traffic is sent. *)
    tag : string option;
        (** Indicates the string used in the URI to exclusively reference this target. *)
    type_ : Traffic_target_status_type.t option;
        (** The allocation type for this traffic target. *)
    uri : string option;  (** Displays the target URI. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?percent:int ->
    ?revision:string ->
    ?tag:string ->
    ?type_:Traffic_target_status_type.t ->
    ?uri:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Service acts as a top-level container that manages a set of configurations and revision templates which implement a network service. Service exists to provide a singular abstraction which can be access controlled, reasoned about, and which encapsulates software lifecycle decisions such as rollout policy and team resource ownership.

@canonical Gcloud_run_v2.Service *)
module Service : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Optional. Unstructured key value map that may be set by external tools to store and arbitrary metadata. They are not queryable and should be preserved when modifying objects. Cloud Run API v2 does not support annotations with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected in new resources. All system annotations in v1 now have a corresponding field in v2 Service. This field follows Kubernetes annotations' namespacing, limits, and rules. *)
    binary_authorization : Binary_authorization.t option;
        (** Optional. Settings for the Binary Authorization feature. *)
    build_config : Build_config.t option;
        (** Optional. Configuration for building a Cloud Run function. *)
    client : string option;  (** Arbitrary identifier for the API client. *)
    client_version : string option;
        (** Arbitrary version identifier for the API client. *)
    conditions : Condition.t list option;
        (** Output only. The Conditions of all other associated sub-resources. They contain additional diagnostics information in case the Service does not reach its Serving state. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    create_time : string option;  (** Output only. The creation time. *)
    creator : string option;
        (** Output only. Email address of the authenticated creator. *)
    custom_audiences : string list option;
        (** One or more custom audiences that you want this service to support. Specify each custom audience as the full URL in a string. The custom audiences are encoded in the token and used to authenticate requests. For more information, see https://cloud.google.com/run/docs/configuring/custom-audiences. *)
    default_uri_disabled : bool option;
        (** Optional. Disables public resolution of the default URI of this service. *)
    delete_time : string option;
        (** Output only. The deletion time. It is only populated as a response to a Delete request. *)
    description : string option;
        (** User-provided description of the Service. This field currently has a 512-character limit. *)
    etag : string option;
        (** Optional. A system-generated fingerprint for this version of the resource. May be used to detect modification conflict during updates. *)
    expire_time : string option;
        (** Output only. For a deleted resource, the time after which it will be permanently deleted. *)
    functional_type : Service_functional_type.t option;
        (** Optional. The functional type of the Service. *)
    generation : int64 option;
        (** Output only. A number that monotonically increases every time the user modifies the desired state. Please note that unlike v1, this is an int64 value. As with most Google APIs, its JSON representation will be a [string] instead of an [integer]. *)
    iap_enabled : bool option;  (** Optional. IAP settings on the Service. *)
    ingress : Service_ingress.t option;
        (** Optional. Provides the ingress settings for this Service. On output, returns the currently observed ingress settings, or INGRESS_TRAFFIC_UNSPECIFIED if no revision is active. *)
    invoker_iam_disabled : bool option;
        (** Optional. Disables IAM permission check for run.routes.invoke for callers of this service. For more information, visit https://cloud.google.com/run/docs/securing/managing-access#invoker_check. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Optional. Unstructured key value map that can be used to organize and categorize objects. User-provided labels are shared with Google's billing system, so they can be used to filter, or break down billing charges by team, component, environment, state, etc. For more information, visit https://cloud.google.com/resource-manager/docs/creating-managing-labels or https://cloud.google.com/run/docs/configuring/labels. Cloud Run API v2 does not support labels with [run.googleapis.com], [cloud.googleapis.com], [serving.knative.dev], or [autoscaling.knative.dev] namespaces, and they will be rejected. All system labels in v1 now have a corresponding field in v2 Service. *)
    last_modifier : string option;
        (** Output only. Email address of the last authenticated modifier. *)
    latest_created_revision : string option;
        (** Output only. Name of the last created revision. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    latest_ready_revision : string option;
        (** Output only. Name of the latest revision that is serving traffic. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    launch_stage : Service_launch_stage.t option;
        (** Optional. The launch stage as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. If no value is specified, GA is assumed. Set the launch stage to a preview stage on input to allow use of preview features in that stage. On read (or output), describes whether the resource uses preview features. For example, if ALPHA is provided as input, but only BETA and GA-level features are used, this field will be BETA on output. *)
    multi_region_settings : Multi_region_settings.t option;
        (** Optional. Settings for multi-region deployment. *)
    name : string option;
        (** Identifier. The fully qualified name of this Service. In CreateServiceRequest, this field is ignored, and instead composed from CreateServiceRequest.parent and CreateServiceRequest.service_id. Format: projects/\{project\}/locations/\{location\}/services/\{service_id\} *)
    observed_generation : int64 option;
        (** Output only. The generation of this Service currently serving traffic. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. Please note that unlike v1, this is an int64 value. As with most Google APIs, its JSON representation will be a [string] instead of an [integer]. *)
    reconciling : bool option;
        (** Output only. Returns true if the Service is currently being acted upon by the system to bring it into the desired state. When a new Service is created, or an existing one is updated, Cloud Run will asynchronously perform all necessary steps to bring the Service to the desired serving state. This process is called reconciliation. While reconciliation is in process, [observed_generation], [latest_ready_revision], [traffic_statuses], and [uri] will have transient values that might mismatch the intended state: Once reconciliation is over (and this field is false), there are two possible outcomes: reconciliation succeeded and the serving state matches the Service, or there was an error, and reconciliation failed. This state can be found in [terminal_condition.state]. If reconciliation succeeded, the following fields will match: [traffic] and [traffic_statuses], [observed_generation] and [generation], [latest_ready_revision] and [latest_created_revision]. If reconciliation failed, [traffic_statuses], [observed_generation], and [latest_ready_revision] will have the state of the last serving revision, or empty for newly created Services. Additional information on the failure can be found in [terminal_condition] and [conditions]. *)
    satisfies_pzs : bool option;  (** Output only. Reserved for future use. *)
    scaling : Service_scaling.t option;
        (** Optional. Specifies service-level scaling settings *)
    ssh_enabled : bool option;
        (** Optional. Enables SSH access to the Service. *)
    template : Revision_template.t option;
        (** Required. The template used to create revisions for this Service. *)
    terminal_condition : Condition.t option;
        (** Output only. The Condition of this Service, containing its readiness status, and detailed error information in case it did not reach a serving state. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    threat_detection_enabled : bool option;
        (** Output only. True if Cloud Run Threat Detection monitoring is enabled for the parent project of this Service. *)
    traffic : Traffic_target.t list option;
        (** Optional. Specifies how to distribute traffic over a collection of Revisions belonging to the Service. If traffic is empty or not provided, defaults to 100% traffic to the latest [Ready] Revision. *)
    traffic_statuses : Traffic_target_status.t list option;
        (** Output only. Detailed status information for corresponding traffic targets. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    uid : string option;
        (** Output only. Server assigned unique identifier for the trigger. The value is a UUID4 string and guaranteed to remain unchanged until the resource is deleted. *)
    update_time : string option;  (** Output only. The last-modified time. *)
    uri : string option;
        (** Output only. The main URI in which this Service is serving traffic. *)
    urls : string list option;
        (** Output only. All URLs serving traffic for this Service. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?binary_authorization:Binary_authorization.t ->
    ?build_config:Build_config.t ->
    ?client:string ->
    ?client_version:string ->
    ?conditions:Condition.t list ->
    ?create_time:string ->
    ?creator:string ->
    ?custom_audiences:string list ->
    ?default_uri_disabled:bool ->
    ?delete_time:string ->
    ?description:string ->
    ?etag:string ->
    ?expire_time:string ->
    ?functional_type:Service_functional_type.t ->
    ?generation:int64 ->
    ?iap_enabled:bool ->
    ?ingress:Service_ingress.t ->
    ?invoker_iam_disabled:bool ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?last_modifier:string ->
    ?latest_created_revision:string ->
    ?latest_ready_revision:string ->
    ?launch_stage:Service_launch_stage.t ->
    ?multi_region_settings:Multi_region_settings.t ->
    ?name:string ->
    ?observed_generation:int64 ->
    ?reconciling:bool ->
    ?satisfies_pzs:bool ->
    ?scaling:Service_scaling.t ->
    ?ssh_enabled:bool ->
    ?template:Revision_template.t ->
    ?terminal_condition:Condition.t ->
    ?threat_detection_enabled:bool ->
    ?traffic:Traffic_target.t list ->
    ?traffic_statuses:Traffic_target_status.t list ->
    ?uid:string ->
    ?update_time:string ->
    ?uri:string ->
    ?urls:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message containing a list of Services.

@canonical Gcloud_run_v2.List_services_response *)
module List_services_response : sig
  type t = {
    next_page_token : string option;
        (** A token indicating there are more items than page_size. Use it in the next ListServices request to continue. *)
    services : Service.t list option;  (** The resulting list of Services. *)
    unreachable : string list option;
        (** Output only. For global requests, returns the list of regions that could not be reached within the deadline. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?services:Service.t list ->
    ?unreachable:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

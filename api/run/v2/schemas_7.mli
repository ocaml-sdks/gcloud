(** Schemas (part 7): see {!Gcloud_run_v2}. *)

(**/**)

module Cloud_storage_source = Schemas_8.Cloud_storage_source

(**/**)

(** Buildpacks build configuration.

@canonical Gcloud_run_v2.Build_configuration_buildpacks_build *)
module Build_configuration_buildpacks_build : sig
  type t = {
    build_base_image_uri : string option;
        (** Optional. Specify base image other than the default. *)
    cache_image_uri : string option;  (** Optional. Cache image URI. *)
    environment_variables : string Gcloud_runtime.String_map.t option;
        (** Optional. Deprecated: Use environment_variables in BuildConfiguration instead.

{b Deprecated.} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?build_base_image_uri:string ->
    ?cache_image_uri:string ->
    ?environment_variables:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Docker build configuration.

@canonical Gcloud_run_v2.Build_configuration_docker_build *)
module Build_configuration_docker_build : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** SecretEnvVarSource represents a source for the value of an EnvVar.

@canonical Gcloud_run_v2.Secret_key_selector *)
module Secret_key_selector : sig
  type t = {
    secret : string option;
        (** Required. The name of the secret in Cloud Secret Manager. Format: \{secret_name\} if the secret is in the same project. projects/\{project\}/secrets/\{secret_name\} if the secret is in a different project. *)
    version : string option;
        (** The Cloud Secret Manager secret version. Can be 'latest' for the latest version, an integer for a specific version, or a version alias. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?secret:string -> ?version:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** EnvVarSource represents a source for the value of an EnvVar.

@canonical Gcloud_run_v2.Env_var_source *)
module Env_var_source : sig
  type t = {
    secret_key_ref : Secret_key_selector.t option;
        (** Selects a secret and a specific version from Cloud Secret Manager. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?secret_key_ref:Secret_key_selector.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** EnvVar represents an environment variable present in a Container.

@canonical Gcloud_run_v2.Env_var *)
module Env_var : sig
  type t = {
    name : string option;
        (** Required. Name of the environment variable. Must not exceed 32768 characters. *)
    value : string option;
        [@ocaml.doc
          "Literal value of the environment variable. Defaults to \"\", and \
           the maximum length is 32768 bytes. Variable references are not \
           supported in Cloud Run."]
    value_source : Env_var_source.t option;
        (** Source for the environment variable's value. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string -> ?value:string -> ?value_source:Env_var_source.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for Cloud Build worker.

@canonical Gcloud_run_v2.Cloud_build_worker_configuration *)
module Cloud_build_worker_configuration : sig
  type t = {
    machine_type : string option;
        (** Optional. The machine type for the Cloud Build worker. *)
    worker_pool : string option;
        (** Optional. The name of the Cloud Build worker pool. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?machine_type:string -> ?worker_pool:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for the worker.

@canonical Gcloud_run_v2.Worker_configuration *)
module Worker_configuration : sig
  type t = {
    cloud_build_worker_configuration : Cloud_build_worker_configuration.t option;
        (** Optional. Cloud Build worker configuration. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cloud_build_worker_configuration:Cloud_build_worker_configuration.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Build configuration for a container.

@canonical Gcloud_run_v2.Build_configuration *)
module Build_configuration : sig
  type t = {
    buildpacks_build : Build_configuration_buildpacks_build.t option;
        (** Optional. Builds the source using Buildpacks. *)
    docker_build : Build_configuration_docker_build.t option;
        (** Optional. Builds the source using Docker. *)
    environment_variables : Env_var.t list option;
        (** Optional. Environment variables for the build. *)
    image_repository_uri : string option;
        (** Optional. Stores the built image in the given Artifact Registry repository. When not specified, Cloud Run will generate an Artifact Registry repository. The user is responsible for managing the repository, cleaning up images, and setting deletion policy. *)
    service_account : string option;
        (** Optional. The service account to use for the build. Its resource name in the format [projects/{project}/serviceAccounts/{email}]. *)
    tags : string list option;  (** Optional. Tags to add to the build. *)
    worker_configuration : Worker_configuration.t option;
        (** Optional. Configuration for the worker. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?buildpacks_build:Build_configuration_buildpacks_build.t ->
    ?docker_build:Build_configuration_docker_build.t ->
    ?environment_variables:Env_var.t list ->
    ?image_repository_uri:string ->
    ?service_account:string ->
    ?tags:string list ->
    ?worker_configuration:Worker_configuration.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Build information of the image.

@canonical Gcloud_run_v2.Build_info *)
module Build_info : sig
  type t = {
    function_target : string option;
        (** Output only. Entry point of the function when the image is a Cloud Run function. *)
    source_location : string option;
        (** Output only. Source code location of the image. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?function_target:string -> ?source_location:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a set of Cloud SQL instances. Each one will be available under /cloudsql/\[instance\]. Visit https://cloud.google.com/sql/docs/mysql/connect-run for more information on how to connect Cloud SQL and Cloud Run.

@canonical Gcloud_run_v2.Cloud_sql_instance *)
module Cloud_sql_instance : sig
  type t = {
    instances : string list option;
        (** A list of Cloud SQL instance connection names. Cloud Run uses these to establish connections to the specified Cloud SQL instances. While the SQL instance name itself is unique within a project, the full connection name requires the location for proper routing. Format: [{project}:{location}:{instance}] Example: [my-project:us-central1:my-instance] You can find this value on the instance's {b Overview} page in the Google Cloud console or by using the following [gcloud] command: [sh gcloud sql instances describe INSTANCE_NAME \\ --format='value(connectionName)' ] Visit https://cloud.google.com/sql/docs/mysql/connect-run for more information on how to connect Cloud SQL and Cloud Run. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instances:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. A reason for the execution condition.

@canonical Gcloud_run_v2.Condition_execution_reason *)
module Condition_execution_reason : sig
  type t =
    | EXECUTION_REASON_UNDEFINED  (** Default value. *)
    | JOB_STATUS_SERVICE_POLLING_ERROR
        (** Internal system error getting execution status. System will retry. *)
    | NON_ZERO_EXIT_CODE
        (** A task reached its retry limit and the last attempt failed due to the user container exiting with a non-zero exit code. *)
    | CANCELLED  (** The execution was cancelled by users. *)
    | CANCELLING  (** The execution is in the process of being cancelled. *)
    | DELETED  (** The execution was deleted. *)
    | DELAYED_START_PENDING
        (** A delayed execution is waiting for a start time. *)
    | DELAYED_EXECUTION_EXCEEDING_DURATION_LIMIT
        (** A delayed execution exceeded the maximum runtime duration. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. A reason for the instance condition.

@canonical Gcloud_run_v2.Condition_instance_reason *)
module Condition_instance_reason : sig
  type t =
    | INSTANCE_REASON_UNSPECIFIED  (** Default value. *)
    | INSTANCE_DELETED  (** Instance deleted. *)
    | INSTANCE_STOPPED  (** Instance stopped. *)
    | INSTANCE_STOPPING  (** Instance stopping. *)
    | INSTANCE_NON_ZERO_EXIT_CODE
        (** Instance exited with a non-zero exit code. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. A common (service-level) reason for this condition.

@canonical Gcloud_run_v2.Condition_reason *)
module Condition_reason : sig
  type t =
    | COMMON_REASON_UNDEFINED  (** Default value. *)
    | UNKNOWN  (** Reason unknown. Further details will be in message. *)
    | REVISION_FAILED  (** Revision creation process failed. *)
    | PROGRESS_DEADLINE_EXCEEDED  (** Timed out waiting for completion. *)
    | CONTAINER_MISSING  (** The container image path is incorrect. *)
    | CONTAINER_PERMISSION_DENIED
        (** Insufficient permissions on the container image. *)
    | CONTAINER_IMAGE_UNAUTHORIZED
        (** Container image is not authorized by policy. *)
    | CONTAINER_IMAGE_AUTHORIZATION_CHECK_FAILED
        (** Container image policy authorization check failed. *)
    | ENCRYPTION_KEY_PERMISSION_DENIED
        (** Insufficient permissions on encryption key. *)
    | ENCRYPTION_KEY_CHECK_FAILED
        (** Permission check on encryption key failed. *)
    | SECRETS_ACCESS_CHECK_FAILED
        (** At least one Access check on secrets failed. *)
    | WAITING_FOR_OPERATION  (** Waiting for operation to complete. *)
    | IMMEDIATE_RETRY  (** System will retry immediately. *)
    | POSTPONED_RETRY  (** System will retry later; current attempt failed. *)
    | INTERNAL
        (** An internal error occurred. Further information may be in the message. *)
    | VPC_NETWORK_NOT_FOUND  (** User-provided VPC network was not found. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. A reason for the revision condition.

@canonical Gcloud_run_v2.Condition_revision_reason *)
module Condition_revision_reason : sig
  type t =
    | REVISION_REASON_UNDEFINED  (** Default value. *)
    | PENDING  (** Revision in Pending state. *)
    | RESERVE  (** Revision is in Reserve state. *)
    | RETIRED  (** Revision is Retired. *)
    | RETIRING  (** Revision is being retired. *)
    | RECREATING  (** Revision is being recreated. *)
    | HEALTH_CHECK_CONTAINER_ERROR  (** There was a health check error. *)
    | CUSTOMIZED_PATH_RESPONSE_PENDING
        (** Health check failed due to user error from customized path of the container. System will retry. *)
    | MIN_INSTANCES_NOT_PROVISIONED
        (** A revision with min_instance_count > 0 was created and is reserved, but it was not configured to serve traffic, so it's not live. This can also happen momentarily during traffic migration. *)
    | ACTIVE_REVISION_LIMIT_REACHED
        (** The maximum allowed number of active revisions has been reached. *)
    | NO_DEPLOYMENT
        (** There was no deployment defined. This value is no longer used, but Services created in older versions of the API might contain this value. *)
    | HEALTH_CHECK_SKIPPED
        (** A revision's container has no port specified since the revision is of a manually scaled service with 0 instance count *)
    | MIN_INSTANCES_WARMING
        (** A revision with min_instance_count > 0 was created and is waiting for enough instances to begin a traffic migration. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. How to interpret failures of this condition, one of Error, Warning, Info

@canonical Gcloud_run_v2.Condition_severity *)
module Condition_severity : sig
  type t =
    | SEVERITY_UNSPECIFIED  (** Unspecified severity *)
    | ERROR  (** Error severity. *)
    | WARNING  (** Warning severity. *)
    | INFO  (** Info severity. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. State of the condition.

@canonical Gcloud_run_v2.Condition_state *)
module Condition_state : sig
  type t =
    | STATE_UNSPECIFIED
        (** The default value. This value is used if the state is omitted. *)
    | CONDITION_PENDING
        (** Transient state: Reconciliation has not started yet. *)
    | CONDITION_RECONCILING
        (** Transient state: reconciliation is still in progress. *)
    | CONDITION_FAILED  (** Terminal state: Reconciliation did not succeed. *)
    | CONDITION_SUCCEEDED
        (** Terminal state: Reconciliation completed successfully. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines a status condition for a resource.

@canonical Gcloud_run_v2.Condition *)
module Condition : sig
  type t = {
    execution_reason : Condition_execution_reason.t option;
        (** Output only. A reason for the execution condition. *)
    instance_reason : Condition_instance_reason.t option;
        (** Output only. A reason for the instance condition. *)
    last_transition_time : string option;
        (** Output only. Last time the condition transitioned from one status to another. *)
    message : string option;
        (** Output only. Human readable message indicating details about the current status. *)
    reason : Condition_reason.t option;
        (** Output only. A common (service-level) reason for this condition. *)
    revision_reason : Condition_revision_reason.t option;
        (** Output only. A reason for the revision condition. *)
    severity : Condition_severity.t option;
        (** Output only. How to interpret failures of this condition, one of Error, Warning, Info *)
    state : Condition_state.t option;
        (** Output only. State of the condition. *)
    type_ : string option;
        [@ocaml.doc
          "Output only. type is used to communicate the status of the \
           reconciliation process. See also: \
           https://github.com/knative/serving/blob/main/docs/spec/errors.md#error-conditions-and-reporting \
           Types common to all resources include: * \"Ready\": True when the \
           Resource is ready."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?execution_reason:Condition_execution_reason.t ->
    ?instance_reason:Condition_instance_reason.t ->
    ?last_transition_time:string ->
    ?message:string ->
    ?reason:Condition_reason.t ->
    ?revision_reason:Condition_revision_reason.t ->
    ?severity:Condition_severity.t ->
    ?state:Condition_state.t ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** GRPCAction describes an action involving a GRPC port.

@canonical Gcloud_run_v2.Grpc_action *)
module Grpc_action : sig
  type t = {
    port : int option;
        (** Optional. Port number of the gRPC service. Number must be in the range 1 to 65535. If not specified, defaults to the exposed port of the container, which is the value of container.ports\[0\].containerPort. *)
    service : string option;
        (** Optional. Service is the name of the service to place in the gRPC HealthCheckRequest (see https://github.com/grpc/grpc/blob/master/doc/health-checking.md ). If this is not specified, the default behavior is defined by gRPC. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?port:int -> ?service:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** HTTPHeader describes a custom header to be used in HTTP probes

@canonical Gcloud_run_v2.Http_header *)
module Http_header : sig
  type t = {
    name : string option;  (** Required. The header field name *)
    value : string option;  (** Optional. The header field value *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** HTTPGetAction describes an action based on HTTP Get requests.

@canonical Gcloud_run_v2.Http_get_action *)
module Http_get_action : sig
  type t = {
    http_headers : Http_header.t list option;
        (** Optional. Custom headers to set in the request. HTTP allows repeated headers. *)
    path : string option;
        (** Optional. Path to access on the HTTP server. Defaults to '/'. *)
    port : int option;
        (** Optional. Port number to access on the container. Must be in the range 1 to 65535. If not specified, defaults to the exposed port of the container, which is the value of container.ports\[0\].containerPort. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?http_headers:Http_header.t list -> ?path:string -> ?port:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** TCPSocketAction describes an action based on opening a socket

@canonical Gcloud_run_v2.Tcp_socket_action *)
module Tcp_socket_action : sig
  type t = {
    port : int option;
        (** Optional. Port number to access on the container. Must be in the range 1 to 65535. If not specified, defaults to the exposed port of the container, which is the value of container.ports\[0\].containerPort. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?port:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Probe describes a health check to be performed against a container to determine whether it is alive or ready to receive traffic.

@canonical Gcloud_run_v2.Probe *)
module Probe : sig
  type t = {
    failure_threshold : int option;
        (** Optional. Minimum consecutive failures for the probe to be considered failed after having succeeded. Defaults to 3. Minimum value is 1. *)
    grpc : Grpc_action.t option;
        (** Optional. GRPC specifies an action involving a gRPC port. Exactly one of httpGet, tcpSocket, or grpc must be specified. *)
    http_get : Http_get_action.t option;
        (** Optional. HTTPGet specifies the http request to perform. Exactly one of httpGet, tcpSocket, or grpc must be specified. *)
    initial_delay_seconds : int option;
        (** Optional. Number of seconds after the container has started before the probe is initiated. Defaults to 0 seconds. Minimum value is 0. Maximum value for liveness probe is 3600. Maximum value for startup probe is 240. *)
    period_seconds : int option;
        (** Optional. How often (in seconds) to perform the probe. Default to 10 seconds. Minimum value is 1. Maximum value for liveness probe is 3600. Maximum value for startup probe is 240. Must be greater or equal than timeout_seconds. *)
    tcp_socket : Tcp_socket_action.t option;
        (** Optional. TCPSocket specifies an action involving a TCP port. Exactly one of httpGet, tcpSocket, or grpc must be specified. *)
    timeout_seconds : int option;
        (** Optional. Number of seconds after which the probe times out. Defaults to 1 second. Minimum value is 1. Maximum value is 3600. Must be smaller than period_seconds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?failure_threshold:int ->
    ?grpc:Grpc_action.t ->
    ?http_get:Http_get_action.t ->
    ?initial_delay_seconds:int ->
    ?period_seconds:int ->
    ?tcp_socket:Tcp_socket_action.t ->
    ?timeout_seconds:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** ContainerPort represents a network port in a single container.

@canonical Gcloud_run_v2.Container_port *)
module Container_port : sig
  type t = {
    container_port : int option;
        (** Port number the container listens on. This must be a valid TCP port number, 0 < container_port < 65536. *)
    name : string option;
        [@ocaml.doc
          "If specified, used to specify which protocol to use. Allowed values \
           are \"http1\" and \"h2c\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?container_port:int -> ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** ResourceRequirements describes the compute resource requirements.

@canonical Gcloud_run_v2.Resource_requirements *)
module Resource_requirements : sig
  type t = {
    cpu_idle : bool option;
        (** Determines whether CPU is only allocated during requests (true by default). However, if ResourceRequirements is set, the caller must explicitly set this field to true to preserve the default behavior. *)
    limits : string Gcloud_runtime.String_map.t option;
        (** Only [memory], [cpu] and [nvidia.com/gpu] keys in the map are supported. Notes: * The only supported values for CPU are '1', '2', '4', and '8'. Setting 4 CPU requires at least 2Gi of memory. For more information, go to https://cloud.google.com/run/docs/configuring/cpu. * For supported 'memory' values and syntax, go to https://cloud.google.com/run/docs/configuring/memory-limits * The only supported 'nvidia.com/gpu' value is '1'. *)
    startup_cpu_boost : bool option;
        (** Determines whether CPU should be boosted on startup of a new container instance above the requested CPU threshold, this can help reduce cold-start latency. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cpu_idle:bool ->
    ?limits:string Gcloud_runtime.String_map.t ->
    ?startup_cpu_boost:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Source file.

@canonical Gcloud_run_v2.Source_file *)
module Source_file : sig
  type t = {
    content : string option;
        (** Required. Input only. Represents the exact, literal, and complete source code of the file. Placeholders like [...] or comments such as [# [rest of code]] should NEVER be used as omission. Every character in this field will be built into the final container. Any omission will result in a broken application. *)
    filename : string option;
        [@ocaml.doc
          "Required. Input only. The file name for the source code. e.g., \
           [\"index.js\"] or [\"node_modules/dependency.js\"]. The filename \
           must be less than 255 characters and cannot contain [..], [./], \
           [//], or end with a [/]. Cloud Run will place the files in the \
           container subdirectories, please use relative path to access the \
           file."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?content:string -> ?filename:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Inlined source.

@canonical Gcloud_run_v2.Inlined_source *)
module Inlined_source : sig
  type t = {
    sources : Source_file.t list option;
        (** Required. Input only. The source code. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?sources:Source_file.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Source type for the container.

@canonical Gcloud_run_v2.Source_code *)
module Source_code : sig
  type t = {
    cloud_storage_source : Cloud_storage_source.t option;
        (** The source is a Cloud Storage bucket. *)
    inlined_source : Inlined_source.t option;
        (** Optional. Input only. Source code inlined in the request. Cloud Run will store the inlined_source to Cloud Storage and replace the field with cloud_storage_source. This field is only supported in Cloud Run Service. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cloud_storage_source:Cloud_storage_source.t ->
    ?inlined_source:Inlined_source.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** VolumeMount describes a mounting of a Volume within a container.

@canonical Gcloud_run_v2.Volume_mount *)
module Volume_mount : sig
  type t = {
    mount_path : string option;
        (** Required. Path within the container at which the volume should be mounted. Must not contain ':'. For Cloud SQL volumes, it can be left empty, or must otherwise be [/cloudsql]. All instances defined in the Volume will be available as [/cloudsql/[instance]]. For more information on Cloud SQL volumes, visit https://cloud.google.com/sql/docs/mysql/connect-run *)
    name : string option;
        (** Required. This must match the Name of a Volume. *)
    sub_path : string option;
        [@ocaml.doc
          "Optional. Path within the volume from which the container's volume \
           should be mounted. Defaults to \"\" (volume's root). This field is \
           currently rejected in Secret volume mounts."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?mount_path:string -> ?name:string -> ?sub_path:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A single application container. This specifies both the container to run, the command to run in the container and the arguments to supply to it. Note that additional arguments can be supplied by the system to the container at runtime.

@canonical Gcloud_run_v2.Container *)
module Container : sig
  type t = {
    args : string list option;
        (** Arguments to the entrypoint. The docker image's CMD is used if this is not provided. *)
    base_image_uri : string option;
        (** Base image for this container. Only supported for services. If set, it indicates that the service is enrolled into automatic base image update. *)
    build_config : Build_configuration.t option;
        (** Optional. The build configuration for the container image. *)
    build_info : Build_info.t option;
        (** Output only. The build info of the container image. *)
    command : string list option;
        (** Entrypoint array. Not executed within a shell. The docker image's ENTRYPOINT is used if this is not provided. *)
    depends_on : string list option;
        (** Names of the containers that must start before this container. *)
    env : Env_var.t list option;
        (** List of environment variables to set in the container. *)
    image : string option;
        (** Required. Name of the container image in Dockerhub, Google Artifact Registry, or Google Container Registry. If the host is not provided, Dockerhub is assumed. *)
    liveness_probe : Probe.t option;
        (** Periodic probe of container liveness. Container will be restarted if the probe fails. *)
    name : string option;
        (** Name of the container specified as a DNS_LABEL (RFC 1123). *)
    ports : Container_port.t list option;
        (** List of ports to expose from the container. Only a single port can be specified. The specified ports must be listening on all interfaces (0.0.0.0) within the container to be accessible. If omitted, a port number will be chosen and passed to the container through the PORT environment variable for the container to listen on. *)
    readiness_probe : Probe.t option;
        (** Readiness probe to be used for health checks. *)
    resources : Resource_requirements.t option;
        (** Compute Resource requirements by this container. *)
    sandbox_launcher : bool option;
        (** Optional. Indicates that this container can act as a sandbox supervisor and launch sandboxes. *)
    source_code : Source_code.t option;
        (** Optional. Location of the source. This field is only supported in Cloud Run Service. *)
    startup_probe : Probe.t option;
        (** Startup probe of application within the container. All other probes are disabled if a startup probe is provided, until it succeeds. Container will not be added to service endpoints if the probe fails. *)
    volume_mounts : Volume_mount.t list option;
        (** Volume to mount into the container's filesystem. *)
    working_dir : string option;
        (** Container's working directory. If not specified, the container runtime's default will be used, which might be configured in the container image. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?args:string list ->
    ?base_image_uri:string ->
    ?build_config:Build_configuration.t ->
    ?build_info:Build_info.t ->
    ?command:string list ->
    ?depends_on:string list ->
    ?env:Env_var.t list ->
    ?image:string ->
    ?liveness_probe:Probe.t ->
    ?name:string ->
    ?ports:Container_port.t list ->
    ?readiness_probe:Probe.t ->
    ?resources:Resource_requirements.t ->
    ?sandbox_launcher:bool ->
    ?source_code:Source_code.t ->
    ?startup_probe:Probe.t ->
    ?volume_mounts:Volume_mount.t list ->
    ?working_dir:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The medium on which the data is stored. Acceptable values are [MEMORY], [DISK], or unset ([MEDIUM_UNSPECIFIED]). When unset, the default is currently memory-backed but could change over time.

@canonical Gcloud_run_v2.Empty_dir_volume_source_medium *)
module Empty_dir_volume_source_medium : sig
  type t =
    | MEDIUM_UNSPECIFIED
        (** When not specified, falls back to the default implementation which is currently in memory (this may change over time). *)
    | MEMORY  (** Explicitly set the EmptyDir to be in memory. Uses tmpfs. *)
    | DISK  (** Explicitly sets the EmptyDir to be a disk. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents in-memory (tmpfs) or disk-backed ephemeral storage. It is ephemeral in the sense that when the sandbox is taken down, the data is destroyed with it (it does not persist across sandbox runs).

@canonical Gcloud_run_v2.Empty_dir_volume_source *)
module Empty_dir_volume_source : sig
  type t = {
    medium : Empty_dir_volume_source_medium.t option;
        (** The medium on which the data is stored. Acceptable values are [MEMORY], [DISK], or unset ([MEDIUM_UNSPECIFIED]). When unset, the default is currently memory-backed but could change over time. *)
    size_limit : string option;
        (** Limit on the storage usable by this EmptyDir volume. The size limit is also applicable for memory medium. The maximum usage on memory medium EmptyDir would be the minimum value between the SizeLimit specified here and the sum of memory limits of all containers. The default is nil which means that the limit is undefined. For more information, see {{:https://cloud.google.com/run/docs/configuring/in-memory-volumes#configure-volume} Configure in-memory volume mounts} and the {{:https://kubernetes.io/docs/concepts/storage/volumes/#emptydir} Kubernetes [emptyDir] volume documentation}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?medium:Empty_dir_volume_source_medium.t -> ?size_limit:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Hardware constraints configuration.

@canonical Gcloud_run_v2.Node_selector *)
module Node_selector : sig
  type t = {
    accelerator : string option;
        (** Required. GPU accelerator type to attach to an instance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?accelerator:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Template for a single sandbox.

@canonical Gcloud_run_v2.Sandbox_template *)
module Sandbox_template : sig
  type t = {
    args : string list option;
        (** Optional. Arguments to the entrypoint. The docker image's CMD is used if this is not provided. *)
    command : string list option;
        (** Optional. Entrypoint array. Not executed within a shell. The docker image's ENTRYPOINT is used if this is not provided. *)
    env : Env_var.t list option;
        (** Optional. List of environment variables to set in the sandbox. *)
    image : string option;
        (** Required. Name of the container image in Dockerhub or Artifact Registry. If the host is not provided, Dockerhub is assumed. *)
    name : string option;
        (** Required. Name of the sandbox specified as a DNS_LABEL (RFC 1123). *)
    volume_mounts : Volume_mount.t list option;
        (** Optional. Volume to mount into the container's filesystem. *)
    working_dir : string option;
        (** Optional. Container's working directory. If not specified, the container runtime's default will be used, which might be configured in the container image. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?args:string list ->
    ?command:string list ->
    ?env:Env_var.t list ->
    ?image:string ->
    ?name:string ->
    ?volume_mounts:Volume_mount.t list ->
    ?working_dir:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for sandboxes.

@canonical Gcloud_run_v2.Sandbox_configuration *)
module Sandbox_configuration : sig
  type t = {
    templates : Sandbox_template.t list option;
        (** Required. Sandbox templates that can be launched through the [sandbox] CLI. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?templates:Sandbox_template.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a volume backed by a Cloud Storage bucket (mounted via Cloud Storage FUSE or as a block device disk).

@canonical Gcloud_run_v2.Gcs_volume_source *)
module Gcs_volume_source : sig
  type t = {
    bucket : string option;  (** Cloud Storage Bucket name. *)
    mount_options : string list option;
        [@ocaml.doc
          "A list of additional flags to pass to the gcsfuse CLI. Options \
           should be specified without the leading \"--\"."]
    read_only : bool option;
        (** If true, the volume will be mounted as read only for all mounts. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket:string -> ?mount_options:string list -> ?read_only:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents an NFS mount.

@canonical Gcloud_run_v2.Nfs_volume_source *)
module Nfs_volume_source : sig
  type t = {
    path : string option;  (** Path that is exported by the NFS server. *)
    read_only : bool option;
        (** If true, the volume will be mounted as read only for all mounts. *)
    server : string option;  (** Hostname or IP address of the NFS server *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?path:string -> ?read_only:bool -> ?server:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** VersionToPath maps a specific version of a secret to a relative file to mount to, relative to VolumeMount's mount_path.

@canonical Gcloud_run_v2.Version_to_path *)
module Version_to_path : sig
  type t = {
    mode : int option;
        (** Integer octal mode bits to use on this file, must be a value between 01 and 0777 (octal). If 0 or not set, the Volume's default mode will be used. Notes * Internally, a umask of 0222 will be applied to any non-zero value. * This is an integer representation of the mode bits. So, the octal integer value should look exactly as the chmod numeric notation with a leading zero. Some examples: for chmod 640 (u=rw,g=r), set to 0640 (octal) or 416 (base-10). For chmod 755 (u=rwx,g=rx,o=rx), set to 0755 (octal) or 493 (base-10). * This might be in conflict with other options that affect the file mode, like fsGroup, and the result can be other mode bits set. *)
    path : string option;
        (** Required. The relative path of the secret in the container. *)
    version : string option;
        (** The Cloud Secret Manager secret version. Can be 'latest' for the latest value, or an integer or a secret alias for a specific version. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?mode:int -> ?path:string -> ?version:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The secret's value will be presented as the content of a file whose name is defined in the item path. If no items are defined, the name of the file is the secret.

@canonical Gcloud_run_v2.Secret_volume_source *)
module Secret_volume_source : sig
  type t = {
    default_mode : int option;
        (** Integer representation of mode bits to use on created files by default. Must be a value between 0000 and 0777 (octal), defaulting to 0444. Directories within the path are not affected by this setting. Notes * Internally, a umask of 0222 will be applied to any non-zero value. * This is an integer representation of the mode bits. So, the octal integer value should look exactly as the chmod numeric notation with a leading zero. Some examples: for chmod 640 (u=rw,g=r), set to 0640 (octal) or 416 (base-10). For chmod 755 (u=rwx,g=rx,o=rx), set to 0755 (octal) or 493 (base-10). * This might be in conflict with other options that affect the file mode, like fsGroup, and the result can be other mode bits set. This might be in conflict with other options that affect the file mode, like fsGroup, and as a result, other mode bits could be set. *)
    items : Version_to_path.t list option;
        (** If unspecified, the volume will expose a file whose name is the secret, relative to VolumeMount.mount_path + VolumeMount.sub_path. If specified, the key will be used as the version to fetch from Cloud Secret Manager and the path will be the name of the file exposed in the volume. When items are defined, they must specify a path and a version. *)
    secret : string option;
        (** Required. The name of the secret in Cloud Secret Manager. Format: \{secret\} if the secret is in the same project. projects/\{project\}/secrets/\{secret\} if the secret is in a different project. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?default_mode:int ->
    ?items:Version_to_path.t list ->
    ?secret:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Volume represents a named volume in a container.

@canonical Gcloud_run_v2.Volume *)
module Volume : sig
  type t = {
    cloud_sql_instance : Cloud_sql_instance.t option;
        (** For Cloud SQL volumes, contains the specific instances that should be mounted. Visit https://cloud.google.com/sql/docs/mysql/connect-run for more information on how to connect Cloud SQL and Cloud Run. *)
    empty_dir : Empty_dir_volume_source.t option;
        (** Ephemeral storage used as a shared volume. *)
    gcs : Gcs_volume_source.t option;
        (** Persistent storage backed by a Google Cloud Storage bucket. *)
    name : string option;  (** Required. Volume's name. *)
    nfs : Nfs_volume_source.t option;
        (** For NFS Voumes, contains the path to the nfs Volume *)
    secret : Secret_volume_source.t option;
        (** Secret represents a secret that should populate this volume. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cloud_sql_instance:Cloud_sql_instance.t ->
    ?empty_dir:Empty_dir_volume_source.t ->
    ?gcs:Gcs_volume_source.t ->
    ?name:string ->
    ?nfs:Nfs_volume_source.t ->
    ?secret:Secret_volume_source.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Traffic VPC egress settings. If not provided, it defaults to PRIVATE_RANGES_ONLY.

@canonical Gcloud_run_v2.Vpc_access_egress *)
module Vpc_access_egress : sig
  type t =
    | VPC_EGRESS_UNSPECIFIED  (** Unspecified *)
    | ALL_TRAFFIC
        (** All outbound traffic is routed through the VPC connector. *)
    | PRIVATE_RANGES_ONLY
        (** Only private IP ranges are routed through the VPC connector. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Direct VPC egress settings.

@canonical Gcloud_run_v2.Network_interface *)
module Network_interface : sig
  type t = {
    network : string option;
        (** Optional. The VPC network that the Cloud Run resource will be able to send traffic to. At least one of network or subnetwork must be specified. If both network and subnetwork are specified, the given VPC subnetwork must belong to the given VPC network. If network is not specified, it will be looked up from the subnetwork. *)
    subnetwork : string option;
        (** Optional. The VPC subnetwork that the Cloud Run resource will get IPs from. At least one of network or subnetwork must be specified. If both network and subnetwork are specified, the given VPC subnetwork must belong to the given VPC network. If subnetwork is not specified, the subnetwork with the same name with the network will be used. *)
    tags : string list option;
        (** Optional. Network tags applied to this Cloud Run resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?network:string -> ?subnetwork:string -> ?tags:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** VPC Access settings. For more information on sending traffic to a VPC network, visit https://cloud.google.com/run/docs/configuring/connecting-vpc.

@canonical Gcloud_run_v2.Vpc_access *)
module Vpc_access : sig
  type t = {
    connector : string option;
        (** VPC Access connector name. Format: [projects/{project}/locations/{location}/connectors/{connector}], where [{project}] can be project id or number. For more information on sending traffic to a VPC network via a connector, visit https://cloud.google.com/run/docs/configuring/vpc-connectors. *)
    egress : Vpc_access_egress.t option;
        (** Optional. Traffic VPC egress settings. If not provided, it defaults to PRIVATE_RANGES_ONLY. *)
    network_interfaces : Network_interface.t list option;
        (** Optional. Direct VPC egress settings. Currently only single network interface is supported. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?connector:string ->
    ?egress:Vpc_access_egress.t ->
    ?network_interfaces:Network_interface.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

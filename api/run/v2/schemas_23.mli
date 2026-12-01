(** Schemas (part 23): see {!Gcloud_run_v2}. *)

(** ApprovalConfig describes configuration for manual approval of a build.

@canonical Gcloud_run_v2.Approval_config *)
module Approval_config : sig
  type t = {
    approval_required : bool option;
        (** Whether or not approval is needed. If this is set on a build, it will become pending when created, and will need to be explicitly approved to start. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?approval_required:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Required. The decision of this manual approval.

@canonical Gcloud_run_v2.Approval_result_decision *)
module Approval_result_decision : sig
  type t =
    | DECISION_UNSPECIFIED  (** Default enum type. This should not be used. *)
    | APPROVED  (** Build is approved. *)
    | REJECTED  (** Build is rejected. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** ApprovalResult describes the decision and associated metadata of a manual approval of a build.

@canonical Gcloud_run_v2.Approval_result *)
module Approval_result : sig
  type t = {
    approval_time : string option;
        (** Output only. The time when the approval decision was made. *)
    approver_account : string option;
        (** Output only. Email of the user that called the ApproveBuild API to approve or reject a build at the time that the API was called. *)
    comment : string option;
        (** Optional. An optional comment for this manual approval result. *)
    decision : Approval_result_decision.t option;
        (** Required. The decision of this manual approval. *)
    url : string option;
        (** Optional. An optional URL tied to this manual approval result. This field is essentially the same as comment, except that it will be rendered by the UI differently. An example use case is a link to an external job that approved this Build. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?approval_time:string ->
    ?approver_account:string ->
    ?comment:string ->
    ?decision:Approval_result_decision.t ->
    ?url:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Start and end times for a build execution phase.

@canonical Gcloud_run_v2.Time_span *)
module Time_span : sig
  type t = {
    end_time : string option;  (** End of time span. *)
    start_time : string option;  (** Start of time span. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?end_time:string -> ?start_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Files in the workspace to upload to Cloud Storage upon successful completion of all build steps.

@canonical Gcloud_run_v2.Artifact_objects *)
module Artifact_objects : sig
  type t = {
    location : string option;
        [@ocaml.doc
          "Cloud Storage bucket and optional object path, in the form \
           \"gs://bucket/path/to/somewhere/\". (see \
           {{:https://cloud.google.com/storage/docs/bucket-naming#requirements} \
           Bucket Name Requirements}). Files in the workspace matching any \
           path pattern will be uploaded to Cloud Storage with this location \
           as a prefix."]
    paths : string list option;
        (** Path globs used to match files in the build's workspace. *)
    timing : Time_span.t option;
        (** Output only. Stores timing information for pushing all artifact objects. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?location:string -> ?paths:string list -> ?timing:Time_span.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Generic artifact to upload to Artifact Registry upon successful completion of all build steps.

@canonical Gcloud_run_v2.Generic_artifact *)
module Generic_artifact : sig
  type t = {
    folder : string option;
        (** Required. Path to the generic artifact in the build's workspace to be uploaded to Artifact Registry. *)
    registry_path : string option;
        (** Required. Registry path to upload the generic artifact to, in the form projects/[PROJECT/locations/]LOCATION/repositories/[REPO/packages/]PACKAGE/versions/$VERSION *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?folder:string -> ?registry_path:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Go module to upload to Artifact Registry upon successful completion of all build steps. A module refers to all dependencies in a go.mod file.

@canonical Gcloud_run_v2.Go_module *)
module Go_module : sig
  type t = {
    module_path : string option;
        [@ocaml.doc
          "Optional. The Go module's \"module path\". e.g. example.com/foo/v2"]
    module_version : string option;
        (** Optional. The Go module's semantic version in the form vX.Y.Z. e.g. v0.1.1 Pre-release identifiers can also be added by appending a dash and dot separated ASCII alphanumeric characters and hyphens. e.g. v0.2.3-alpha.x.12m.5 *)
    repository_location : string option;
        (** Optional. Location of the Artifact Registry repository. i.e. us-east1 Defaults to the build’s location. *)
    repository_name : string option;
        (** Optional. Artifact Registry repository name. Specified Go modules will be zipped and uploaded to Artifact Registry with this location as a prefix. e.g. my-go-repo *)
    repository_project_id : string option;
        (** Optional. Project ID of the Artifact Registry repository. Defaults to the build project. *)
    source_path : string option;
        (** Optional. Source path of the go.mod file in the build's workspace. If not specified, this will default to the current directory. e.g. ~/code/go/mypackage *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?module_path:string ->
    ?module_version:string ->
    ?repository_location:string ->
    ?repository_name:string ->
    ?repository_project_id:string ->
    ?source_path:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A Maven artifact to upload to Artifact Registry upon successful completion of all build steps.

@canonical Gcloud_run_v2.Maven_artifact *)
module Maven_artifact : sig
  type t = {
    artifact_id : string option;
        (** Maven [artifactId] value used when uploading the artifact to Artifact Registry. *)
    deploy_folder : string option;
        (** Optional. Path to a folder containing the files to upload to Artifact Registry. This can be either an absolute path, e.g. [/workspace/my-app/target/], or a relative path from /workspace, e.g. [my-app/target/]. This field is mutually exclusive with the [path] field. *)
    group_id : string option;
        (** Maven [groupId] value used when uploading the artifact to Artifact Registry. *)
    path : string option;
        (** Optional. Path to an artifact in the build's workspace to be uploaded to Artifact Registry. This can be either an absolute path, e.g. /workspace/my-app/target/my-app-1.0.SNAPSHOT.jar or a relative path from /workspace, e.g. my-app/target/my-app-1.0.SNAPSHOT.jar. *)
    repository : string option;
        [@ocaml.doc
          "Artifact Registry repository, in the form \
           \"https://[REGION-maven.pkg.dev/]PROJECT/$REPOSITORY\" Artifact in \
           the workspace specified by path will be uploaded to Artifact \
           Registry with this location as a prefix."]
    version : string option;
        (** Maven [version] value used when uploading the artifact to Artifact Registry. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?artifact_id:string ->
    ?deploy_folder:string ->
    ?group_id:string ->
    ?path:string ->
    ?repository:string ->
    ?version:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Npm package to upload to Artifact Registry upon successful completion of all build steps.

@canonical Gcloud_run_v2.Npm_package *)
module Npm_package : sig
  type t = {
    package_path : string option;
        (** Optional. Path to the package.json. e.g. workspace/path/to/package Only one of [archive] or [package_path] can be specified. *)
    repository : string option;
        [@ocaml.doc
          "Artifact Registry repository, in the form \
           \"https://[REGION-npm.pkg.dev/]PROJECT/$REPOSITORY\" Npm package in \
           the workspace specified by path will be zipped and uploaded to \
           Artifact Registry with this location as a prefix."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?package_path:string -> ?repository:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** OCI image to upload to Artifact Registry upon successful completion of all build steps.

@canonical Gcloud_run_v2.Oci *)
module Oci : sig
  type t = {
    file : string option;
        (** Required. Path on the local file system where to find the container to upload. e.g. /workspace/my-image.tar *)
    registry_path : string option;
        (** Required. Registry path to upload the container to. e.g. us-east1-docker.pkg.dev/my-project/my-repo/my-image *)
    tags : string list option;
        (** Optional. Tags to apply to the uploaded image. e.g. latest, 1.0.0 *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?file:string -> ?registry_path:string -> ?tags:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Python package to upload to Artifact Registry upon successful completion of all build steps. A package can encapsulate multiple objects to be uploaded to a single repository.

@canonical Gcloud_run_v2.Python_package *)
module Python_package : sig
  type t = {
    paths : string list option;
        (** Path globs used to match files in the build's workspace. For Python/ Twine, this is usually [dist/*], and sometimes additionally an [.asc] file. *)
    repository : string option;
        [@ocaml.doc
          "Artifact Registry repository, in the form \
           \"https://[REGION-python.pkg.dev/]PROJECT/$REPOSITORY\" Files in \
           the workspace matching any path pattern will be uploaded to \
           Artifact Registry with this location as a prefix."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?paths:string list -> ?repository:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Artifacts produced by a build that should be uploaded upon successful completion of all build steps.

@canonical Gcloud_run_v2.Artifacts *)
module Artifacts : sig
  type t = {
    generic_artifacts : Generic_artifact.t list option;
        (** Optional. A list of generic artifacts to be uploaded to Artifact Registry upon successful completion of all build steps. If any artifacts fail to be pushed, the build is marked FAILURE. *)
    go_modules : Go_module.t list option;
        (** Optional. A list of Go modules to be uploaded to Artifact Registry upon successful completion of all build steps. If any objects fail to be pushed, the build is marked FAILURE. *)
    images : string list option;
        (** A list of images to be pushed upon the successful completion of all build steps. The images will be pushed using the builder service account's credentials. The digests of the pushed images will be stored in the Build resource's results field. If any of the images fail to be pushed, the build is marked FAILURE. *)
    maven_artifacts : Maven_artifact.t list option;
        (** A list of Maven artifacts to be uploaded to Artifact Registry upon successful completion of all build steps. Artifacts in the workspace matching specified paths globs will be uploaded to the specified Artifact Registry repository using the builder service account's credentials. If any artifacts fail to be pushed, the build is marked FAILURE. *)
    npm_packages : Npm_package.t list option;
        (** A list of npm packages to be uploaded to Artifact Registry upon successful completion of all build steps. Npm packages in the specified paths will be uploaded to the specified Artifact Registry repository using the builder service account's credentials. If any packages fail to be pushed, the build is marked FAILURE. *)
    objects : Artifact_objects.t option;
        (** A list of objects to be uploaded to Cloud Storage upon successful completion of all build steps. Files in the workspace matching specified paths globs will be uploaded to the specified Cloud Storage location using the builder service account's credentials. The location and generation of the uploaded objects will be stored in the Build resource's results field. If any objects fail to be pushed, the build is marked FAILURE. *)
    oci : Oci.t list option;
        (** Optional. A list of OCI images to be uploaded to Artifact Registry upon successful completion of all build steps. OCI images in the specified paths will be uploaded to the specified Artifact Registry repository using the builder service account's credentials. If any images fail to be pushed, the build is marked FAILURE. *)
    python_packages : Python_package.t list option;
        (** A list of Python packages to be uploaded to Artifact Registry upon successful completion of all build steps. The build service account credentials will be used to perform the upload. If any objects fail to be pushed, the build is marked FAILURE. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?generic_artifacts:Generic_artifact.t list ->
    ?go_modules:Go_module.t list ->
    ?images:string list ->
    ?maven_artifacts:Maven_artifact.t list ->
    ?npm_packages:Npm_package.t list ->
    ?objects:Artifact_objects.t ->
    ?oci:Oci.t list ->
    ?python_packages:Python_package.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The state of this build's approval.

@canonical Gcloud_run_v2.Build_approval_state *)
module Build_approval_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default enum type. This should not be used. *)
    | PENDING  (** Build approval is pending. *)
    | APPROVED  (** Build approval has been approved. *)
    | REJECTED  (** Build approval has been rejected. *)
    | CANCELLED  (** Build was cancelled while it was still pending approval. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** BuildApproval describes a build's approval configuration, state, and result.

@canonical Gcloud_run_v2.Build_approval *)
module Build_approval : sig
  type t = {
    config : Approval_config.t option;
        (** Output only. Configuration for manual approval of this build. *)
    result : Approval_result.t option;
        (** Output only. Result of manual approval for this Build. *)
    state : Build_approval_state.t option;
        (** Output only. The state of this build's approval. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?config:Approval_config.t ->
    ?result:Approval_result.t ->
    ?state:Build_approval_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Pairs a set of secret environment variables mapped to encrypted values with the Cloud KMS key to use to decrypt the value.

@canonical Gcloud_run_v2.Inline_secret *)
module Inline_secret : sig
  type t = {
    env_map : string Gcloud_runtime.String_map.t option;
        (** Map of environment variable name to its encrypted value. Secret environment variables must be unique across all of a build's secrets, and must be used by at least one build step. Values can be at most 64 KB in size. There can be at most 100 secret values across all of a build's secrets. *)
    kms_key_name : string option;
        (** Resource name of Cloud KMS crypto key to decrypt the encrypted value. In format: projects/{e /locations/}/keyRings/{e /cryptoKeys/} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?env_map:string Gcloud_runtime.String_map.t ->
    ?kms_key_name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Pairs a secret environment variable with a SecretVersion in Secret Manager.

@canonical Gcloud_run_v2.Secret_manager_secret *)
module Secret_manager_secret : sig
  type t = {
    env : string option;
        (** Environment variable name to associate with the secret. Secret environment variables must be unique across all of a build's secrets, and must be used by at least one build step. *)
    version_name : string option;
        [@ocaml.doc
          "Resource name of the SecretVersion. In format: projects/{e \
           /secrets/}/versions/*"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?env:string -> ?version_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Secrets and secret environment variables.

@canonical Gcloud_run_v2.Secrets *)
module Secrets : sig
  type t = {
    inline : Inline_secret.t list option;
        (** Secrets encrypted with KMS key and the associated secret environment variable. *)
    secret_manager : Secret_manager_secret.t list option;
        (** Secrets in Secret Manager and associated secret environment variable. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?inline:Inline_secret.t list ->
    ?secret_manager:Secret_manager_secret.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a generic artifact as a build dependency.

@canonical Gcloud_run_v2.Generic_artifact_dependency *)
module Generic_artifact_dependency : sig
  type t = {
    dest_path : string option;
        (** Optional. Where the artifact files should be placed on the worker. Required when specified in [Build.dependencies]. *)
    resource : string option;
        (** Required. The location to download the artifact files from. Ex: projects/p1/locations/us/repositories/r1/packages/p1/versions/v1 *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?dest_path:string -> ?resource:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A repository for a git source.

@canonical Gcloud_run_v2.Git_source_repository *)
module Git_source_repository : sig
  type t = {
    developer_connect : string option;
        (** The Developer Connect Git repository link formatted as [projects/*/locations/*/connections/*/gitRepositoryLink/*] *)
    url : string option;  (** Location of the Git repository. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?developer_connect:string -> ?url:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a git repository as a build dependency.

@canonical Gcloud_run_v2.Git_source_dependency *)
module Git_source_dependency : sig
  type t = {
    depth : int64 option;
        (** Optional. How much history should be fetched for the build (default 1, -1 for all history). *)
    dest_path : string option;
        (** Required. Where should the files be placed on the worker. *)
    fetch_tags : bool option;
        (** Optional. True if remote tags should be fetched too (default false). Note: when depth is 1 (default), git fetch only retrieves tags pointing to commits within the shallow boundary. Set depth to -1 to fetch all historical tags. *)
    recurse_submodules : bool option;
        (** Optional. True if submodules should be fetched too (default false). *)
    repository : Git_source_repository.t option;
        (** Required. The kind of repo (url or dev connect). *)
    revision : string option;
        (** Required. The revision that we will fetch the repo at. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?depth:int64 ->
    ?dest_path:string ->
    ?fetch_tags:bool ->
    ?recurse_submodules:bool ->
    ?repository:Git_source_repository.t ->
    ?revision:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A dependency that the Cloud Build worker will fetch before executing user steps.

@canonical Gcloud_run_v2.Dependency *)
module Dependency : sig
  type t = {
    empty : bool option;
        (** If set to true disable all dependency fetching (ignoring the default source as well). *)
    generic_artifact : Generic_artifact_dependency.t option;
        (** Represents a generic artifact as a build dependency. *)
    git_source : Git_source_dependency.t option;
        (** Represents a git repository as a build dependency. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?empty:bool ->
    ?generic_artifact:Generic_artifact_dependency.t ->
    ?git_source:Git_source_dependency.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The name of the failure.

@canonical Gcloud_run_v2.Failure_info_type *)
module Failure_info_type : sig
  type t =
    | FAILURE_TYPE_UNSPECIFIED  (** Type unspecified *)
    | PUSH_FAILED  (** Unable to push the image to the repository. *)
    | PUSH_IMAGE_NOT_FOUND  (** Final image not found. *)
    | PUSH_NOT_AUTHORIZED  (** Unauthorized push of the final image. *)
    | LOGGING_FAILURE  (** Backend logging failures. Should retry. *)
    | USER_BUILD_STEP  (** A build step has failed. *)
    | FETCH_SOURCE_FAILED  (** The source fetching has failed. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A fatal problem encountered during the execution of the build.

@canonical Gcloud_run_v2.Failure_info *)
module Failure_info : sig
  type t = {
    detail : string option;
        (** Explains the failure issue in more detail using hard-coded text. *)
    type_ : Failure_info_type.t option;  (** The name of the failure. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?detail:string -> ?type_:Failure_info_type.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** HttpConfig is a configuration for HTTP related git operations.

@canonical Gcloud_run_v2.Http_config *)
module Http_config : sig
  type t = {
    proxy_secret_version_name : string option;
        (** SecretVersion resource of the HTTP proxy URL. The Service Account used in the build (either the default Service Account or user-specified Service Account) should have [secretmanager.versions.access] permissions on this secret. The proxy URL should be in format [protocol://@\]proxyhost[:port]]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?proxy_secret_version_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** GitConfig is a configuration for git operations.

@canonical Gcloud_run_v2.Git_config *)
module Git_config : sig
  type t = {
    http : Http_config.t option;
        (** Configuration for HTTP related git operations. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?http:Http_config.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Option to specify how default logs buckets are setup.

@canonical Gcloud_run_v2.Build_options_default_logs_bucket_behavior *)
module Build_options_default_logs_bucket_behavior : sig
  type t =
    | DEFAULT_LOGS_BUCKET_BEHAVIOR_UNSPECIFIED  (** Unspecified. *)
    | REGIONAL_USER_OWNED_BUCKET
        (** Bucket is located in user-owned project in the same region as the build. The builder service account must have access to create and write to Cloud Storage buckets in the build project. *)
    | LEGACY_BUCKET
        (** Deprecated: Use [REGIONAL_USER_OWNED_BUCKET] instead. Bucket is located in a Google-owned project and is not regionalized.

{b Deprecated.} *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Option to define build log streaming behavior to Cloud Storage.

@canonical Gcloud_run_v2.Build_options_log_streaming_option *)
module Build_options_log_streaming_option : sig
  type t =
    | STREAM_DEFAULT
        (** Service may automatically determine build log streaming behavior. *)
    | STREAM_ON  (** Build logs should be streamed to Cloud Storage. *)
    | STREAM_OFF
        (** Build logs should not be streamed to Cloud Storage; they will be written when the build is completed. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Option to specify the logging mode, which determines if and where build logs are stored.

@canonical Gcloud_run_v2.Build_options_logging *)
module Build_options_logging : sig
  type t =
    | LOGGING_UNSPECIFIED
        (** The service determines the logging mode. The default is [LEGACY]. Do not rely on the default logging behavior as it may change in the future. *)
    | LEGACY  (** Build logs are stored in Cloud Logging and Cloud Storage. *)
    | GCS_ONLY  (** Build logs are stored in Cloud Storage. *)
    | STACKDRIVER_ONLY
        (** This option is the same as CLOUD_LOGGING_ONLY.

{b Deprecated.} *)
    | CLOUD_LOGGING_ONLY
        (** Build logs are stored in Cloud Logging. Selecting this option will not allow {{:https://cloud.google.com/sdk/gcloud/reference/builds/log} logs streaming}. *)
    | NONE  (** Turn off all logging. No build logs will be captured. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Compute Engine machine type on which to run the build.

@canonical Gcloud_run_v2.Build_options_machine_type *)
module Build_options_machine_type : sig
  type t =
    | UNSPECIFIED  (** Standard machine type. *)
    | N1_HIGHCPU_8  (** Highcpu machine with 8 CPUs.

{b Deprecated.} *)
    | N1_HIGHCPU_32  (** Highcpu machine with 32 CPUs.

{b Deprecated.} *)
    | E2_HIGHCPU_8  (** Highcpu e2 machine with 8 CPUs. *)
    | E2_HIGHCPU_32  (** Highcpu e2 machine with 32 CPUs. *)
    | E2_MEDIUM  (** E2 machine with 1 CPU. *)
    | E2_STANDARD_2  (** E2 machine with 2 CPUs. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Details about how a build should be executed on a [WorkerPool]. See {{:https://cloud.google.com/build/docs/private-pools/run-builds-in-private-pool} running builds in a private pool} for more information.

@canonical Gcloud_run_v2.Pool_option *)
module Pool_option : sig
  type t = {
    name : string option;
        (** The [WorkerPool] resource to execute the build on. You must have [cloudbuild.workerpools.use] on the project hosting the WorkerPool. Format projects/\{project\}/locations/\{location\}/workerPools/\{workerPoolId\} *)
    resolved_worker_release : string option;
        (** Output only. OUTPUT_ONLY. Worker release resolved from the release channel. *)
    worker_release : string option;
        (** Output only. OUTPUT_ONLY. The release or release channel used to run the Build. This is set to the same value as [PrivatePoolV1Config.WorkerConfig.worker_release] for the UI to easily access. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string ->
    ?resolved_worker_release:string ->
    ?worker_release:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [rankedMachineSeries] member of {!Gcloud_run_v2.Build_options.t}.

@canonical Gcloud_run_v2.Build_options_ranked_machine_series_item *)
module Build_options_ranked_machine_series_item : sig
  type t =
    | MACHINE_SERIES_UNSPECIFIED  (** Should not be used. *)
    | MACHINE_SERIES_E  (** Cost-optimized machines such as E2. *)
    | MACHINE_SERIES_N  (** General-purpose machines such as N4. *)
    | MACHINE_SERIES_C  (** Performance-optimized machines such as C4. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Requested verifiability options.

@canonical Gcloud_run_v2.Build_options_requested_verify_option *)
module Build_options_requested_verify_option : sig
  type t =
    | NOT_VERIFIED  (** Not a verifiable build (the default). *)
    | VERIFIED  (** Build must be verified. *)
    | BEST_EFFORT
        (** Build verification is best effort. If provenance generation fails, the build will still succeed. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [sourceProvenanceHash] member of {!Gcloud_run_v2.Build_options.t}.

@canonical Gcloud_run_v2.Build_options_source_provenance_hash_item *)
module Build_options_source_provenance_hash_item : sig
  type t =
    | NONE  (** No hash requested. *)
    | SHA256  (** Use a sha256 hash. *)
    | MD5  (** Use a md5 hash. *)
    | GO_MODULE_H1
        (** Dirhash of a Go module's source code which is then hex-encoded. *)
    | SHA512  (** Use a sha512 hash. *)
    | DIRSUM_SHA256  (** Use a dirsum_sha256 hash. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Option to specify behavior when there is an error in the substitution checks. NOTE: this is always set to ALLOW_LOOSE for triggered builds and cannot be overridden in the build configuration file.

@canonical Gcloud_run_v2.Build_options_substitution_option *)
module Build_options_substitution_option : sig
  type t =
    | MUST_MATCH
        (** Fails the build if error in substitutions checks, like missing a substitution in the template or in the map. *)
    | ALLOW_LOOSE
        (** Do not fail the build if error in substitutions checks. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Volume describes a Docker container volume which is mounted into build steps in order to persist files across build step execution.

@canonical Gcloud_run_v2.Volume_devtools_cloudbuild_v1 *)
module Volume_devtools_cloudbuild_v1 : sig
  type t = {
    name : string option;
        (** Name of the volume to mount. Volume names must be unique per build step and must be valid names for Docker volumes. Each named volume must be used by at least two build steps. *)
    path : string option;
        (** Path at which to mount the volume. Paths must be absolute and cannot conflict with other volume paths on the same build step or with certain reserved volume paths. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?path:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional arguments to enable specific features of builds.

@canonical Gcloud_run_v2.Build_options *)
module Build_options : sig
  type t = {
    automap_substitutions : bool option;
        (** Option to include built-in and custom substitutions as env variables for all build steps. *)
    default_logs_bucket_behavior :
      Build_options_default_logs_bucket_behavior.t option;
        (** Optional. Option to specify how default logs buckets are setup. *)
    disk_size_gb : int64 option;
        [@ocaml.doc
          "Requested disk size for the VM that runs the build. Note that this \
           is {e NOT} \"disk free\"; some of the space will be used by the \
           operating system and build utilities. Also note that this is the \
           minimum disk size that will be allocated for the build -- the build \
           may run with a larger disk than requested. At present, the maximum \
           disk size is 4000GB; builds that request more than the maximum are \
           rejected with an error."]
    dynamic_substitutions : bool option;
        (** Option to specify whether or not to apply bash style string operations to the substitutions. NOTE: this is always enabled for triggered builds and cannot be overridden in the build configuration file. *)
    enable_structured_logging : bool option;
        (** Optional. Option to specify whether structured logging is enabled. If true, JSON-formatted logs are parsed as structured logs. *)
    env : string list option;
        [@ocaml.doc
          "A list of global environment variable definitions that will exist \
           for all build steps in this build. If a variable is defined in both \
           globally and in a build step, the variable will use the build step \
           value. The elements are of the form \"KEY=VALUE\" for the \
           environment variable \"KEY\" being given the value \"VALUE\"."]
    log_streaming_option : Build_options_log_streaming_option.t option;
        (** Option to define build log streaming behavior to Cloud Storage. *)
    logging : Build_options_logging.t option;
        (** Option to specify the logging mode, which determines if and where build logs are stored. *)
    machine_type : Build_options_machine_type.t option;
        (** Compute Engine machine type on which to run the build. *)
    pool : Pool_option.t option;
        (** Optional. Specification for execution on a [WorkerPool]. See {{:https://cloud.google.com/build/docs/private-pools/run-builds-in-private-pool} running builds in a private pool} for more information. *)
    pubsub_topic : string option;
        (** Optional. Option to specify the Pub/Sub topic to receive build status updates. *)
    ranked_machine_series :
      Build_options_ranked_machine_series_item.t list option;
        (** Optional. Deprecated: Use PrivatePoolV1Config.WorkerConfig.ranked_machine_series instead. This field has no effect.

{b Deprecated.} *)
    requested_verify_option : Build_options_requested_verify_option.t option;
        (** Requested verifiability options. *)
    resolved_worker_release : string option;
        (** Output only. Worker release resolved from the release channel. *)
    secret_env : string list option;
        (** A list of global environment variables, which are encrypted using a Cloud Key Management Service crypto key. These values must be specified in the build's [Secret]. These variables will be available to all build steps in this build. *)
    source_provenance_hash :
      Build_options_source_provenance_hash_item.t list option;
        (** Requested hash for SourceProvenance. *)
    substitution_option : Build_options_substitution_option.t option;
        (** Option to specify behavior when there is an error in the substitution checks. NOTE: this is always set to ALLOW_LOOSE for triggered builds and cannot be overridden in the build configuration file. *)
    volumes : Volume_devtools_cloudbuild_v1.t list option;
        (** Global list of volumes to mount for ALL build steps Each volume is created as an empty volume prior to starting the build process. Upon completion of the build, volumes and their contents are discarded. Global volume names and paths cannot conflict with the volumes defined a build step. Using a global volume in a build with only one step is not valid as it is indicative of a build request with an incorrect configuration. *)
    worker_pool : string option;
        (** This field deprecated; please use [pool.name] instead.

{b Deprecated.} *)
    worker_release : string option;
        (** Optional. Option to specify which release or release channel (rapid|regular|stable) to use to run this build. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?automap_substitutions:bool ->
    ?default_logs_bucket_behavior:Build_options_default_logs_bucket_behavior.t ->
    ?disk_size_gb:int64 ->
    ?dynamic_substitutions:bool ->
    ?enable_structured_logging:bool ->
    ?env:string list ->
    ?log_streaming_option:Build_options_log_streaming_option.t ->
    ?logging:Build_options_logging.t ->
    ?machine_type:Build_options_machine_type.t ->
    ?pool:Pool_option.t ->
    ?pubsub_topic:string ->
    ?ranked_machine_series:Build_options_ranked_machine_series_item.t list ->
    ?requested_verify_option:Build_options_requested_verify_option.t ->
    ?resolved_worker_release:string ->
    ?secret_env:string list ->
    ?source_provenance_hash:Build_options_source_provenance_hash_item.t list ->
    ?substitution_option:Build_options_substitution_option.t ->
    ?volumes:Volume_devtools_cloudbuild_v1.t list ->
    ?worker_pool:string ->
    ?worker_release:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Results for a build step.

@canonical Gcloud_run_v2.Build_step_results *)
module Build_step_results : sig
  type t = {
    results : string Gcloud_runtime.String_map.t option;
        (** Results for a build step. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?results:string Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The type of hash that was performed.

@canonical Gcloud_run_v2.Hash_type *)
module Hash_type : sig
  type t =
    | NONE  (** No hash requested. *)
    | SHA256  (** Use a sha256 hash. *)
    | MD5  (** Use a md5 hash. *)
    | GO_MODULE_H1
        (** Dirhash of a Go module's source code which is then hex-encoded. *)
    | SHA512  (** Use a sha512 hash. *)
    | DIRSUM_SHA256  (** Use a dirsum_sha256 hash. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Container message for hash values.

@canonical Gcloud_run_v2.Hash *)
module Hash : sig
  type t = {
    type_ : Hash_type.t option;  (** The type of hash that was performed. *)
    value : string option;  (** The hash value. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?type_:Hash_type.t -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Container message for hashes of byte content of files, used in SourceProvenance messages to verify integrity of source input to the build.

@canonical Gcloud_run_v2.File_hashes *)
module File_hashes : sig
  type t = { file_hash : Hash.t list option  (** Collection of file hashes. *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?file_hash:Hash.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A generic artifact uploaded to Artifact Registry using the GenericArtifact directive.

@canonical Gcloud_run_v2.Uploaded_generic_artifact *)
module Uploaded_generic_artifact : sig
  type t = {
    artifact_fingerprint : File_hashes.t option;
        (** Output only. The hash of the whole artifact. *)
    artifact_registry_package : string option;
        (** Output only. Path to the artifact in Artifact Registry. *)
    file_hashes : File_hashes.t Gcloud_runtime.String_map.t option;
        (** Output only. The file hashes that make up the generic artifact. *)
    push_timing : Time_span.t option;
        (** Output only. Stores timing information for pushing the specified artifact. *)
    uri : string option;
        (** Output only. URI of the uploaded artifact. Ex: projects/p1/locations/us/repositories/r1/packages/p1/versions/v1 *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?artifact_fingerprint:File_hashes.t ->
    ?artifact_registry_package:string ->
    ?file_hashes:File_hashes.t Gcloud_runtime.String_map.t ->
    ?push_timing:Time_span.t ->
    ?uri:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A Go module artifact uploaded to Artifact Registry using the GoModule directive.

@canonical Gcloud_run_v2.Uploaded_go_module *)
module Uploaded_go_module : sig
  type t = {
    artifact_registry_package : string option;
        (** Output only. Path to the artifact in Artifact Registry. *)
    file_hashes : File_hashes.t option;
        (** Hash types and values of the Go Module Artifact. *)
    push_timing : Time_span.t option;
        (** Output only. Stores timing information for pushing the specified artifact. *)
    uri : string option;  (** URI of the uploaded artifact. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?artifact_registry_package:string ->
    ?file_hashes:File_hashes.t ->
    ?push_timing:Time_span.t ->
    ?uri:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The OCI media type of the artifact. Non-OCI images, such as Docker images, will have an unspecified value.

@canonical Gcloud_run_v2.Built_image_oci_media_type *)
module Built_image_oci_media_type : sig
  type t =
    | OCI_MEDIA_TYPE_UNSPECIFIED  (** Default value. *)
    | IMAGE_MANIFEST
        (** The artifact is an image manifest, which represents a single image with all its layers. *)
    | IMAGE_INDEX
        (** The artifact is an image index, which can contain a list of image manifests. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** An image built by the pipeline.

@canonical Gcloud_run_v2.Built_image *)
module Built_image : sig
  type t = {
    artifact_registry_package : string option;
        (** Output only. Path to the artifact in Artifact Registry. *)
    digest : string option;  (** Docker Registry 2.0 digest. *)
    name : string option;
        (** Name used to push the container image to Google Container Registry, as presented to [docker push]. *)
    oci_media_type : Built_image_oci_media_type.t option;
        (** Output only. The OCI media type of the artifact. Non-OCI images, such as Docker images, will have an unspecified value. *)
    push_timing : Time_span.t option;
        (** Output only. Stores timing information for pushing the specified image. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?artifact_registry_package:string ->
    ?digest:string ->
    ?name:string ->
    ?oci_media_type:Built_image_oci_media_type.t ->
    ?push_timing:Time_span.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A Maven artifact uploaded using the MavenArtifact directive.

@canonical Gcloud_run_v2.Uploaded_maven_artifact *)
module Uploaded_maven_artifact : sig
  type t = {
    artifact_registry_package : string option;
        (** Output only. Path to the artifact in Artifact Registry. *)
    file_hashes : File_hashes.t option;
        (** Hash types and values of the Maven Artifact. *)
    push_timing : Time_span.t option;
        (** Output only. Stores timing information for pushing the specified artifact. *)
    uri : string option;  (** URI of the uploaded artifact. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?artifact_registry_package:string ->
    ?file_hashes:File_hashes.t ->
    ?push_timing:Time_span.t ->
    ?uri:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** An npm package uploaded to Artifact Registry using the NpmPackage directive.

@canonical Gcloud_run_v2.Uploaded_npm_package *)
module Uploaded_npm_package : sig
  type t = {
    artifact_registry_package : string option;
        (** Output only. Path to the artifact in Artifact Registry. *)
    file_hashes : File_hashes.t option;
        (** Hash types and values of the npm package. *)
    push_timing : Time_span.t option;
        (** Output only. Stores timing information for pushing the specified artifact. *)
    uri : string option;  (** URI of the uploaded npm package. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?artifact_registry_package:string ->
    ?file_hashes:File_hashes.t ->
    ?push_timing:Time_span.t ->
    ?uri:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Artifact uploaded using the PythonPackage directive.

@canonical Gcloud_run_v2.Uploaded_python_package *)
module Uploaded_python_package : sig
  type t = {
    artifact_registry_package : string option;
        (** Output only. Path to the artifact in Artifact Registry. *)
    file_hashes : File_hashes.t option;
        (** Hash types and values of the Python Artifact. *)
    push_timing : Time_span.t option;
        (** Output only. Stores timing information for pushing the specified artifact. *)
    uri : string option;  (** URI of the uploaded artifact. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?artifact_registry_package:string ->
    ?file_hashes:File_hashes.t ->
    ?push_timing:Time_span.t ->
    ?uri:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Aggregated/summary metrics over the entire build lifecycle.

@canonical Gcloud_run_v2.Build_resource_usage *)
module Build_resource_usage : sig
  type t = {
    average_cpu_utilization : float option;
        (** Output only. The average CPU utilization ratio across all vCPUs over the duration of the build, expressed as a fraction in the range \[0.0, 1.0\]. *)
    average_memory_utilization : float option;
        (** Output only. The average memory utilization ratio over the duration of the build, expressed as a fraction in the range \[0.0, 1.0\]. *)
    peak_cpu_utilization : float option;
        (** Output only. The highest CPU utilization ratio across all vCPUs observed over the duration of the build, expressed as a fraction in the range \[0.0, 1.0\]. *)
    peak_memory_utilization : float option;
        (** Output only. The highest memory utilization ratio observed over the duration of the build, expressed as a fraction in the range \[0.0, 1.0\]. *)
    total_cpu_duration : string option;
        (** Output only. Total CPU execution time consumed across all cores during build execution. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?average_cpu_utilization:float ->
    ?average_memory_utilization:float ->
    ?peak_cpu_utilization:float ->
    ?peak_memory_utilization:float ->
    ?total_cpu_duration:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Artifacts created by the build pipeline.

@canonical Gcloud_run_v2.Results *)
module Results : sig
  type t = {
    artifact_manifest : string option;
        (** Path to the artifact manifest for non-container artifacts uploaded to Cloud Storage. Only populated when artifacts are uploaded to Cloud Storage. *)
    artifact_timing : Time_span.t option;
        (** Time to push all non-container artifacts to Cloud Storage. *)
    build_step_images : string list option;
        (** List of build step digests, in the order corresponding to build step indices. *)
    build_step_outputs : string list option;
        (** List of build step outputs, produced by builder images, in the order corresponding to build step indices. {{:https://cloud.google.com/cloud-build/docs/cloud-builders} Cloud Builders} can produce this output by writing to [$BUILDER_OUTPUT/output]. Only the first 50KB of data is stored. Note that the [$BUILDER_OUTPUT] variable is read-only and can't be substituted. *)
    build_step_results :
      Build_step_results.t Gcloud_runtime.String_map.t option;
        (** Results for build steps. step_id -> *)
    generic_artifacts : Uploaded_generic_artifact.t list option;
        (** Output only. Generic artifacts uploaded to Artifact Registry at the end of the build. *)
    go_modules : Uploaded_go_module.t list option;
        (** Optional. Go module artifacts uploaded to Artifact Registry at the end of the build. *)
    images : Built_image.t list option;
        (** Container images that were built as a part of the build. *)
    maven_artifacts : Uploaded_maven_artifact.t list option;
        (** Maven artifacts uploaded to Artifact Registry at the end of the build. *)
    npm_packages : Uploaded_npm_package.t list option;
        (** Npm packages uploaded to Artifact Registry at the end of the build. *)
    num_artifacts : int64 option;
        (** Number of non-container artifacts uploaded to Cloud Storage. Only populated when artifacts are uploaded to Cloud Storage. *)
    python_packages : Uploaded_python_package.t list option;
        (** Python artifacts uploaded to Artifact Registry at the end of the build. *)
    resource_usage : Build_resource_usage.t option;
        (** Output only. Aggregated metrics for the build. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?artifact_manifest:string ->
    ?artifact_timing:Time_span.t ->
    ?build_step_images:string list ->
    ?build_step_outputs:string list ->
    ?build_step_results:Build_step_results.t Gcloud_runtime.String_map.t ->
    ?generic_artifacts:Uploaded_generic_artifact.t list ->
    ?go_modules:Uploaded_go_module.t list ->
    ?images:Built_image.t list ->
    ?maven_artifacts:Uploaded_maven_artifact.t list ->
    ?npm_packages:Uploaded_npm_package.t list ->
    ?num_artifacts:int64 ->
    ?python_packages:Uploaded_python_package.t list ->
    ?resource_usage:Build_resource_usage.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Pairs a set of secret environment variables containing encrypted values with the Cloud KMS key to use to decrypt the value. Note: Use [kmsKeyName] with [available_secrets] instead of using [kmsKeyName] with [secret]. For instructions see: https://cloud.google.com/cloud-build/docs/securing-builds/use-encrypted-credentials.

@canonical Gcloud_run_v2.Secret *)
module Secret : sig
  type t = {
    kms_key_name : string option;
        (** Cloud KMS key name to use to decrypt these envs. *)
    secret_env : string Gcloud_runtime.String_map.t option;
        (** Map of environment variable name to its encrypted value. Secret environment variables must be unique across all of a build's secrets, and must be used by at least one build step. Values can be at most 64 KB in size. There can be at most 100 secret values across all of a build's secrets. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?kms_key_name:string ->
    ?secret_env:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Location of the source in a 2nd-gen Google Cloud Build repository resource.

@canonical Gcloud_run_v2.Connected_repository *)
module Connected_repository : sig
  type t = {
    dir : string option;
        (** Optional. Directory, relative to the source root, in which to run the build. *)
    repository : string option;
        (** Required. Name of the Google Cloud Build repository, formatted as [projects/*/locations/*/connections/*/repositories/*]. *)
    revision : string option;
        (** Required. The revision to fetch from the Git repository such as a branch, a tag, a commit SHA, or any Git ref. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?dir:string -> ?repository:string -> ?revision:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** This config defines the location of a source through Developer Connect.

@canonical Gcloud_run_v2.Developer_connect_config *)
module Developer_connect_config : sig
  type t = {
    dir : string option;
        (** Required. Directory, relative to the source root, in which to run the build. *)
    git_repository_link : string option;
        (** Required. The Developer Connect Git repository link, formatted as [projects/*/locations/*/connections/*/gitRepositoryLink/*]. *)
    revision : string option;
        (** Required. The revision to fetch from the Git repository such as a branch, a tag, a commit SHA, or any Git ref. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dir:string -> ?git_repository_link:string -> ?revision:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Location of the source in any accessible Git repository.

@canonical Gcloud_run_v2.Git_source *)
module Git_source : sig
  type t = {
    dir : string option;
        (** Optional. Directory, relative to the source root, in which to run the build. This must be a relative path. If a step's [dir] is specified and is an absolute path, this value is ignored for that step's execution. *)
    revision : string option;
        (** Optional. The revision to fetch from the Git repository such as a branch, a tag, a commit SHA, or any Git ref. Cloud Build uses [git fetch] to fetch the revision from the Git repository; therefore make sure that the string you provide for [revision] is parsable by the command. For information on string values accepted by [git fetch], see https://git-scm.com/docs/gitrevisions#_specifying_revisions. For information on [git fetch], see https://git-scm.com/docs/git-fetch. *)
    url : string option;
        (** Required. Location of the Git repo to build. This will be used as a [git remote], see https://git-scm.com/docs/git-remote. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?dir:string -> ?revision:string -> ?url:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Location of the source in a Google Cloud Source Repository.

@canonical Gcloud_run_v2.Repo_source *)
module Repo_source : sig
  type t = {
    branch_name : string option;
        (** Regex matching branches to build. The syntax of the regular expressions accepted is the syntax accepted by RE2 and described at https://github.com/google/re2/wiki/Syntax *)
    commit_sha : string option;  (** Explicit commit SHA to build. *)
    dir : string option;
        (** Optional. Directory, relative to the source root, in which to run the build. This must be a relative path. If a step's [dir] is specified and is an absolute path, this value is ignored for that step's execution. *)
    invert_regex : bool option;
        (** Optional. Only trigger a build if the revision regex does NOT match the revision regex. *)
    project_id : string option;
        (** Optional. ID of the project that owns the Cloud Source Repository. If omitted, the project ID requesting the build is assumed. *)
    repo_name : string option;
        (** Required. Name of the Cloud Source Repository. *)
    substitutions : string Gcloud_runtime.String_map.t option;
        (** Optional. Substitutions to use in a triggered build. Should only be used with RunBuildTrigger *)
    tag_name : string option;
        (** Regex matching tags to build. The syntax of the regular expressions accepted is the syntax accepted by RE2 and described at https://github.com/google/re2/wiki/Syntax *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?branch_name:string ->
    ?commit_sha:string ->
    ?dir:string ->
    ?invert_regex:bool ->
    ?project_id:string ->
    ?repo_name:string ->
    ?substitutions:string Gcloud_runtime.String_map.t ->
    ?tag_name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Option to specify the tool to fetch the source file for the build.

@canonical Gcloud_run_v2.Storage_source_devtools_cloudbuild_v1_source_fetcher *)
module Storage_source_devtools_cloudbuild_v1_source_fetcher : sig
  type t =
    | SOURCE_FETCHER_UNSPECIFIED  (** Unspecified defaults to GSUTIL. *)
    | GSUTIL [@ocaml.doc "Use the \"gsutil\" tool to download the source file."]
    | GCS_FETCHER
        (** Use the Cloud Storage Fetcher tool to download the source file. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Location of the source in an archive file in Cloud Storage.

@canonical Gcloud_run_v2.Storage_source_devtools_cloudbuild_v1 *)
module Storage_source_devtools_cloudbuild_v1 : sig
  type t = {
    bucket : string option;
        (** Cloud Storage bucket containing the source (see {{:https://cloud.google.com/storage/docs/bucket-naming#requirements} Bucket Name Requirements}). *)
    generation : int64 option;
        (** Optional. Cloud Storage generation for the object. If the generation is omitted, the latest generation will be used. *)
    object_ : string option;
        (** Required. Cloud Storage object containing the source. This object must be a zipped ([.zip]) or gzipped archive file ([.tar.gz]) containing source to build. *)
    source_fetcher :
      Storage_source_devtools_cloudbuild_v1_source_fetcher.t option;
        (** Optional. Option to specify the tool to fetch the source file for the build. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket:string ->
    ?generation:int64 ->
    ?object_:string ->
    ?source_fetcher:Storage_source_devtools_cloudbuild_v1_source_fetcher.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Location of the source manifest in Cloud Storage. This feature is in Preview; see description {{:https://github.com/GoogleCloudPlatform/cloud-builders/tree/master/gcs-fetcher} here}.

@canonical Gcloud_run_v2.Storage_source_manifest *)
module Storage_source_manifest : sig
  type t = {
    bucket : string option;
        (** Required. Cloud Storage bucket containing the source manifest (see {{:https://cloud.google.com/storage/docs/bucket-naming#requirements} Bucket Name Requirements}). *)
    generation : int64 option;
        (** Cloud Storage generation for the object. If the generation is omitted, the latest generation will be used. *)
    object_ : string option;
        (** Required. Cloud Storage object containing the source manifest. This object must be a JSON file. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?bucket:string -> ?generation:int64 -> ?object_:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Location of the source in a supported storage service.

@canonical Gcloud_run_v2.Source *)
module Source : sig
  type t = {
    connected_repository : Connected_repository.t option;
        (** Optional. If provided, get the source from this 2nd-gen Google Cloud Build repository resource. *)
    developer_connect_config : Developer_connect_config.t option;
        (** If provided, get the source from this Developer Connect config. *)
    git_source : Git_source.t option;
        (** If provided, get the source from this Git repository. *)
    repo_source : Repo_source.t option;
        (** If provided, get the source from this location in a Cloud Source Repository. *)
    storage_source : Storage_source_devtools_cloudbuild_v1.t option;
        (** If provided, get the source from this location in Cloud Storage. *)
    storage_source_manifest : Storage_source_manifest.t option;
        (** If provided, get the source from this manifest in Cloud Storage. This feature is in Preview; see description {{:https://github.com/GoogleCloudPlatform/cloud-builders/tree/master/gcs-fetcher} here}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?connected_repository:Connected_repository.t ->
    ?developer_connect_config:Developer_connect_config.t ->
    ?git_source:Git_source.t ->
    ?repo_source:Repo_source.t ->
    ?storage_source:Storage_source_devtools_cloudbuild_v1.t ->
    ?storage_source_manifest:Storage_source_manifest.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Provenance of the source. Ways to find the original source, or verify that some source was used for this build.

@canonical Gcloud_run_v2.Source_provenance *)
module Source_provenance : sig
  type t = {
    file_hashes : File_hashes.t Gcloud_runtime.String_map.t option;
        (** Output only. Hash(es) of the build source, which can be used to verify that the original source integrity was maintained in the build. Note that [FileHashes] will only be populated if [BuildOptions] has requested a [SourceProvenanceHash]. The keys to this map are file paths used as build source and the values contain the hash values for those files. If the build source came in a single package such as a gzipped tarfile ([.tar.gz]), the [FileHash] will be for the single path to that file. *)
    resolved_connected_repository : Connected_repository.t option;
        (** Output only. A copy of the build's [source.connected_repository], if exists, with any revisions resolved. *)
    resolved_git_source : Git_source.t option;
        (** Output only. A copy of the build's [source.git_source], if exists, with any revisions resolved. *)
    resolved_repo_source : Repo_source.t option;
        (** A copy of the build's [source.repo_source], if exists, with any revisions resolved. *)
    resolved_storage_source : Storage_source_devtools_cloudbuild_v1.t option;
        (** A copy of the build's [source.storage_source], if exists, with any generations resolved. *)
    resolved_storage_source_manifest : Storage_source_manifest.t option;
        (** A copy of the build's [source.storage_source_manifest], if exists, with any revisions resolved. This feature is in Preview. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?file_hashes:File_hashes.t Gcloud_runtime.String_map.t ->
    ?resolved_connected_repository:Connected_repository.t ->
    ?resolved_git_source:Git_source.t ->
    ?resolved_repo_source:Repo_source.t ->
    ?resolved_storage_source:Storage_source_devtools_cloudbuild_v1.t ->
    ?resolved_storage_source_manifest:Storage_source_manifest.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Status of the build.

@canonical Gcloud_run_v2.Build_status2 *)
module Build_status2 : sig
  type t =
    | STATUS_UNKNOWN  (** Status of the build is unknown. *)
    | PENDING
        (** Build has been created and is pending execution and queuing. It has not been queued. *)
    | QUEUED  (** Build or step is queued; work has not yet begun. *)
    | WORKING  (** Build or step is being executed. *)
    | SUCCESS  (** Build or step finished successfully. *)
    | FAILURE  (** Build or step failed to complete successfully. *)
    | INTERNAL_ERROR  (** Build or step failed due to an internal cause. *)
    | TIMEOUT  (** Build or step took longer than was allowed. *)
    | CANCELLED  (** Build or step was canceled by a user. *)
    | EXPIRED
        (** Build was enqueued for longer than the value of [queue_ttl]. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** StepResult is the declaration of a result for a build step.

@canonical Gcloud_run_v2.Step_result *)
module Step_result : sig
  type t = {
    attestation_content : string option;
        (** Optional. The content of the attestation to be generated. *)
    attestation_type : string option;
        (** Optional. The type of attestation to be generated. *)
    name : string option;  (** Required. The name of the result. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attestation_content:string ->
    ?attestation_type:string ->
    ?name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Status of the build step. At this time, build step status is only updated on build completion; step status is not updated in real-time as the build progresses.

@canonical Gcloud_run_v2.Build_step_status *)
module Build_step_status : sig
  type t =
    | STATUS_UNKNOWN  (** Status of the build is unknown. *)
    | PENDING
        (** Build has been created and is pending execution and queuing. It has not been queued. *)
    | QUEUED  (** Build or step is queued; work has not yet begun. *)
    | WORKING  (** Build or step is being executed. *)
    | SUCCESS  (** Build or step finished successfully. *)
    | FAILURE  (** Build or step failed to complete successfully. *)
    | INTERNAL_ERROR  (** Build or step failed due to an internal cause. *)
    | TIMEOUT  (** Build or step took longer than was allowed. *)
    | CANCELLED  (** Build or step was canceled by a user. *)
    | EXPIRED
        (** Build was enqueued for longer than the value of [queue_ttl]. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A step in the build pipeline.

@canonical Gcloud_run_v2.Build_step *)
module Build_step : sig
  type t = {
    allow_exit_codes : int list option;
        (** Allow this build step to fail without failing the entire build if and only if the exit code is one of the specified codes. If allow_failure is also specified, this field will take precedence. *)
    allow_failure : bool option;
        (** Allow this build step to fail without failing the entire build. If false, the entire build will fail if this step fails. Otherwise, the build will succeed, but this step will still have a failure status. Error information will be reported in the failure_detail field. *)
    args : string list option;
        (** A list of arguments that will be presented to the step when it is started. If the image used to run the step's container has an entrypoint, the [args] are used as arguments to that entrypoint. If the image does not define an entrypoint, the first element in args is used as the entrypoint, and the remainder will be used as arguments. *)
    automap_substitutions : bool option;
        (** Option to include built-in and custom substitutions as env variables for this build step. This option will override the global option in BuildOption. *)
    dir : string option;
        (** Working directory to use when running this step's container. If this value is a relative path, it is relative to the build's working directory. If this value is absolute, it may be outside the build's working directory, in which case the contents of the path may not be persisted across build step executions, unless a [volume] for that path is specified. If the build specifies a [RepoSource] with [dir] and a step with a [dir], which specifies an absolute path, the [RepoSource] [dir] is ignored for the step's execution. *)
    entrypoint : string option;
        (** Entrypoint to be used instead of the build step image's default entrypoint. If unset, the image's default entrypoint is used. *)
    env : string list option;
        [@ocaml.doc
          "A list of environment variable definitions to be used when running \
           a step. The elements are of the form \"KEY=VALUE\" for the \
           environment variable \"KEY\" being given the value \"VALUE\"."]
    exit_code : int option;
        (** Output only. Return code from running the step. *)
    id : string option;
        (** Unique identifier for this build step, used in [wait_for] to reference this build step as a dependency. *)
    name : string option;
        [@ocaml.doc
          "Required. The name of the container image that will run this \
           particular build step. If the image is available in the host's \
           Docker daemon's cache, it will be run directly. If not, the host \
           will attempt to pull the image first, using the builder service \
           account's credentials if necessary. The Docker daemon's cache will \
           already have the latest versions of all of the officially supported \
           build steps \
           ({{:https://github.com/GoogleCloudPlatform/cloud-builders} \
           https://github.com/GoogleCloudPlatform/cloud-builders}). The Docker \
           daemon will also have cached many of the layers for some popular \
           images, like \"ubuntu\", \"debian\", but they will be refreshed at \
           the time you attempt to use them. If you built an image in a \
           previous build step, it will be stored in the host's Docker \
           daemon's cache and is available to use as the name for a later \
           build step."]
    pull_timing : Time_span.t option;
        (** Output only. Stores timing information for pulling this build step's builder image only. *)
    results : Step_result.t list option;
        (** Declaration of results for this build step. *)
    script : string option;
        (** A shell script to be executed in the step. When script is provided, the user cannot specify the entrypoint or args. *)
    secret_env : string list option;
        (** A list of environment variables which are encrypted using a Cloud Key Management Service crypto key. These values must be specified in the build's [Secret]. *)
    status : Build_step_status.t option;
        (** Output only. Status of the build step. At this time, build step status is only updated on build completion; step status is not updated in real-time as the build progresses. *)
    timeout : string option;
        (** Time limit for executing this build step. If not defined, the step has no time limit and will be allowed to continue to run until either it completes or the build itself times out. *)
    timing : Time_span.t option;
        (** Output only. Stores timing information for executing this build step. *)
    volumes : Volume_devtools_cloudbuild_v1.t list option;
        (** List of volumes to mount into the build step. Each volume is created as an empty volume prior to execution of the build step. Upon completion of the build, volumes and their contents are discarded. Using a named volume in only one step is not valid as it is indicative of a build request with an incorrect configuration. *)
    wait_for : string list option;
        (** The ID(s) of the step(s) that this build step depends on. This build step will not start until all the build steps in [wait_for] have completed successfully. If [wait_for] is empty, this build step will start when all previous build steps in the [Build.Steps] list have completed successfully. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allow_exit_codes:int list ->
    ?allow_failure:bool ->
    ?args:string list ->
    ?automap_substitutions:bool ->
    ?dir:string ->
    ?entrypoint:string ->
    ?env:string list ->
    ?exit_code:int ->
    ?id:string ->
    ?name:string ->
    ?pull_timing:Time_span.t ->
    ?results:Step_result.t list ->
    ?script:string ->
    ?secret_env:string list ->
    ?status:Build_step_status.t ->
    ?timeout:string ->
    ?timing:Time_span.t ->
    ?volumes:Volume_devtools_cloudbuild_v1.t list ->
    ?wait_for:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The priority for this warning.

@canonical Gcloud_run_v2.Warning_priority *)
module Warning_priority : sig
  type t =
    | PRIORITY_UNSPECIFIED  (** Should not be used. *)
    | INFO  (** e.g. deprecation warnings and alternative feature highlights. *)
    | WARNING
        (** e.g. automated detection of possible issues with the build. *)
    | ALERT
        (** e.g. alerts that a feature used in the build is pending removal *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A non-fatal problem encountered during the execution of the build.

@canonical Gcloud_run_v2.Warning *)
module Warning : sig
  type t = {
    priority : Warning_priority.t option;  (** The priority for this warning. *)
    text : string option;  (** Explanation of the warning generated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?priority:Warning_priority.t -> ?text:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A build resource in the Cloud Build API. At a high level, a [Build] describes where to find source code, how to build it (for example, the builder image to run on the source), and where to store the built artifacts. Fields can include the following variables, which will be expanded when the build is created: - $PROJECT_ID: the project ID of the build. - $PROJECT_NUMBER: the project number of the build. - $LOCATION: the location/region of the build. - $BUILD_ID: the autogenerated ID of the build. - $REPO_NAME: the source repository name specified by RepoSource. - $BRANCH_NAME: the branch name specified by RepoSource. - $TAG_NAME: the tag name specified by RepoSource. - $REVISION_ID or $COMMIT_SHA: the commit SHA specified by RepoSource or resolved from the specified branch or tag. - $SHORT_SHA: first 7 characters of $REVISION_ID or $COMMIT_SHA.

@canonical Gcloud_run_v2.Build *)
module Build : sig
  type t = {
    approval : Build_approval.t option;
        (** Output only. Describes this build's approval configuration, status, and result. *)
    artifacts : Artifacts.t option;
        (** Artifacts produced by the build that should be uploaded upon successful completion of all build steps. *)
    available_secrets : Secrets.t option;
        (** Secrets and secret environment variables. *)
    build_trigger_id : string option;
        (** Output only. The ID of the [BuildTrigger] that triggered this build, if it was triggered automatically. *)
    create_time : string option;
        (** Output only. Time at which the request to create the build was received. *)
    dependencies : Dependency.t list option;
        (** Optional. Dependencies that the Cloud Build worker will fetch before executing user steps. *)
    failure_info : Failure_info.t option;
        (** Output only. Contains information about the build when status=FAILURE. *)
    finish_time : string option;
        (** Output only. Time at which execution of the build was finished. The difference between finish_time and start_time is the duration of the build's execution. *)
    git_config : Git_config.t option;
        (** Optional. Configuration for git operations. *)
    id : string option;  (** Output only. Unique identifier of the build. *)
    images : string list option;
        (** A list of images to be pushed upon the successful completion of all build steps. The images are pushed using the builder service account's credentials. The digests of the pushed images will be stored in the [Build] resource's results field. If any of the images fail to be pushed, the build status is marked [FAILURE]. *)
    log_url : string option;
        (** Output only. URL to logs for this build in Google Cloud Console. *)
    logs_bucket : string option;
        (** Cloud Storage bucket where logs should be written (see {{:https://cloud.google.com/storage/docs/bucket-naming#requirements} Bucket Name Requirements}). Logs file names will be of the format [${logs_bucket}/log-${build_id}.txt]. *)
    name : string option;
        (** Output only. The 'Build' name with format: [projects/{project}/locations/{location}/builds/{build}], where \{build\} is a unique identifier generated by the service. *)
    options : Build_options.t option;  (** Special options for this build. *)
    project_id : string option;  (** Output only. ID of the project. *)
    queue_ttl : string option;
        (** TTL in queue for this build. If provided and the build is enqueued longer than this value, the build will expire and the build status will be [EXPIRED]. The TTL starts ticking from create_time. *)
    results : Results.t option;  (** Output only. Results of the build. *)
    secrets : Secret.t list option;
        (** Secrets to decrypt using Cloud Key Management Service. Note: Secret Manager is the recommended technique for managing sensitive data with Cloud Build. Use [available_secrets] to configure builds to access secrets from Secret Manager. For instructions, see: https://cloud.google.com/cloud-build/docs/securing-builds/use-secrets *)
    service_account : string option;
        (** IAM service account whose credentials will be used at build runtime. Must be of the format [projects/{PROJECT_ID}/serviceAccounts/{ACCOUNT}]. ACCOUNT can be email address or uniqueId of the service account. *)
    source : Source.t option;
        (** Optional. The location of the source files to build. *)
    source_provenance : Source_provenance.t option;
        (** Output only. A permanent fixed identifier for source. *)
    start_time : string option;
        (** Output only. Time at which execution of the build was started. *)
    status : Build_status2.t option;  (** Output only. Status of the build. *)
    status_detail : string option;
        (** Output only. Customer-readable message about the current status. *)
    steps : Build_step.t list option;
        (** Required. The operations to be performed on the workspace. *)
    substitutions : string Gcloud_runtime.String_map.t option;
        (** Substitutions data for [Build] resource. *)
    tags : string list option;
        (** Tags for annotation of a [Build]. These are not docker tags. *)
    timeout : string option;
        (** Amount of time that this build should be allowed to run, to second granularity. If this amount of time elapses, work on the build will cease and the build status will be [TIMEOUT]. [timeout] starts ticking from [startTime]. Default time is 60 minutes. *)
    timing : Time_span.t Gcloud_runtime.String_map.t option;
        (** Output only. Stores timing information for phases of the build. Valid keys are: * BUILD: time to execute all build steps. * PUSH: time to push all artifacts including docker images and non docker artifacts. * FETCHSOURCE: time to fetch source. * SETUPBUILD: time to set up build. If the build does not specify source or images, these keys will not be included. *)
    warnings : Warning.t list option;
        (** Output only. Non-fatal problems encountered during the execution of the build. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?approval:Build_approval.t ->
    ?artifacts:Artifacts.t ->
    ?available_secrets:Secrets.t ->
    ?build_trigger_id:string ->
    ?create_time:string ->
    ?dependencies:Dependency.t list ->
    ?failure_info:Failure_info.t ->
    ?finish_time:string ->
    ?git_config:Git_config.t ->
    ?id:string ->
    ?images:string list ->
    ?log_url:string ->
    ?logs_bucket:string ->
    ?name:string ->
    ?options:Build_options.t ->
    ?project_id:string ->
    ?queue_ttl:string ->
    ?results:Results.t ->
    ?secrets:Secret.t list ->
    ?service_account:string ->
    ?source:Source.t ->
    ?source_provenance:Source_provenance.t ->
    ?start_time:string ->
    ?status:Build_status2.t ->
    ?status_detail:string ->
    ?steps:Build_step.t list ->
    ?substitutions:string Gcloud_runtime.String_map.t ->
    ?tags:string list ->
    ?timeout:string ->
    ?timing:Time_span.t Gcloud_runtime.String_map.t ->
    ?warnings:Warning.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Metadata for build operations.

@canonical Gcloud_run_v2.Build_operation_metadata *)
module Build_operation_metadata : sig
  type t = {
    build : Build.t option;  (** The build that the operation is tracking. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?build:Build.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

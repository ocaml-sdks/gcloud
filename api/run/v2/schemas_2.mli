(** Schemas (part 2): see {!Gcloud_run_v2}. *)

(**/**)

module Operation = Schemas_4.Operation

(**/**)

(** Build the source using Buildpacks.

@canonical Gcloud_run_v2.Buildpacks_build *)
module Buildpacks_build : sig
  type t = {
    base_image : string option;
        (** Optional. The base image to use for the build. *)
    cache_image_uri : string option;
        (** Optional. cache_image_uri is the GCR/AR URL where the cache image will be stored. cache_image_uri is optional and omitting it will disable caching. This URL must be stable across builds. It is used to derive a build-specific temporary URL by substituting the tag with the build ID. The build will clean up the temporary image on a best-effort basis. *)
    enable_automatic_updates : bool option;
        (** Optional. Whether or not the application container will be enrolled in automatic base image updates. When true, the application will be built on a scratch base image, so the base layers can be appended at run time. *)
    environment_variables : string Gcloud_runtime.String_map.t option;
        (** Optional. User-provided build-time environment variables. *)
    function_target : string option;
        (** Optional. Name of the function target if the source is a function source. Required for function builds. *)
    project_descriptor : string option;
        (** Optional. project_descriptor stores the path to the project descriptor file. When empty, it means that there is no project descriptor file in the source. *)
    runtime : string option;
        (** The runtime name, e.g. 'go113'. Leave blank for generic builds.

{b Deprecated.} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base_image:string ->
    ?cache_image_uri:string ->
    ?enable_automatic_updates:bool ->
    ?environment_variables:string Gcloud_runtime.String_map.t ->
    ?function_target:string ->
    ?project_descriptor:string ->
    ?runtime:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Build the source using Docker. This means the source has a Dockerfile.

@canonical Gcloud_run_v2.Docker_build *)
module Docker_build : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Location of the source in an archive file in Google Cloud Storage.

@canonical Gcloud_run_v2.Storage_source *)
module Storage_source : sig
  type t = {
    bucket : string option;
        (** Required. Google Cloud Storage bucket containing the source (see {{:https://cloud.google.com/storage/docs/bucket-naming#requirements} Bucket Name Requirements}). *)
    generation : int64 option;
        (** Optional. Google Cloud Storage generation for the object. If the generation is omitted, the latest generation will be used. *)
    object_ : string option;
        (** Required. Google Cloud Storage object containing the source. This object must be a gzipped archive file ([.tar.gz]) containing source to build. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?bucket:string -> ?generation:int64 -> ?object_:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The release track of the client that initiated the build request.

@canonical Gcloud_run_v2.Submit_build_request_release_track *)
module Submit_build_request_release_track : sig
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

(** Request message for submitting a Build.

@canonical Gcloud_run_v2.Submit_build_request *)
module Submit_build_request : sig
  type t = {
    buildpack_build : Buildpacks_build.t option;
        (** Build the source using Buildpacks. *)
    client : string option;
        (** Optional. The client that initiated the build request. *)
    docker_build : Docker_build.t option;
        (** Build the source using Docker. This means the source has a Dockerfile. *)
    image_uri : string option;
        (** Required. Artifact Registry URI to store the built image. *)
    machine_type : string option;
        (** Optional. The machine type from default pool to use for the build. If left blank, cloudbuild will use a sensible default. Currently only E2_HIGHCPU_8 is supported. If worker_pool is set, this field will be ignored. *)
    release_track : Submit_build_request_release_track.t option;
        (** Optional. The release track of the client that initiated the build request. *)
    service_account : string option;
        (** Optional. The service account to use for the build. If not set, the default Cloud Build service account for the project will be used. *)
    storage_source : Storage_source.t option;
        (** Required. Source for the build. *)
    tags : string list option;
        (** Optional. Additional tags to annotate the build. *)
    worker_pool : string option;
        (** Optional. Name of the Cloud Build private pool that should be used to build the function. The format of this field is [projects/{project}/locations/{region}/workerPools/{workerPool}] where [{project}] and [{region}] are the project id and region respectively where the worker pool is defined and [{workerPool}] is the short name of the worker pool. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?buildpack_build:Buildpacks_build.t ->
    ?client:string ->
    ?docker_build:Docker_build.t ->
    ?image_uri:string ->
    ?machine_type:string ->
    ?release_track:Submit_build_request_release_track.t ->
    ?service_account:string ->
    ?storage_source:Storage_source.t ->
    ?tags:string list ->
    ?worker_pool:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for submitting a Build.

@canonical Gcloud_run_v2.Submit_build_response *)
module Submit_build_response : sig
  type t = {
    base_image_uri : string option;
        (** URI of the base builder image in Artifact Registry being used in the build. Used to opt into automatic base image updates. *)
    base_image_warning : string option;
        (** Warning message for the base image. *)
    build_operation : Operation.t option;
        (** Cloud Build operation to be polled via CloudBuild API. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base_image_uri:string ->
    ?base_image_warning:string ->
    ?build_operation:Operation.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 6): see {!Gcloud_run_v2}. *)

(**/**)

module Binary_authorization = Schemas_9.Binary_authorization
module Condition = Schemas_7.Condition
module Container = Schemas_7.Container
module Container_status = Schemas_10.Container_status
module Node_selector = Schemas_7.Node_selector
module Sandbox_configuration = Schemas_7.Sandbox_configuration
module Volume = Schemas_7.Volume
module Vpc_access = Schemas_7.Vpc_access

(**/**)

(** The action to take if the encryption key is revoked.

@canonical Gcloud_run_v2.Instance_encryption_key_revocation_action *)
module Instance_encryption_key_revocation_action : sig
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

(** Optional. Provides the ingress settings for this Instance. On output, returns the currently observed ingress settings, or [INGRESS_TRAFFIC_UNSPECIFIED] if no revision is active.

@canonical Gcloud_run_v2.Instance_ingress *)
module Instance_ingress : sig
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

(** The launch stage as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. If no value is specified, [GA] is assumed. Set the launch stage to a preview stage on input to allow use of preview features in that stage. On read (or output), describes whether the resource uses preview features. For example, if [ALPHA] is provided as input, but only [BETA] and [GA]-level features are used, this field will be [BETA] on output.

@canonical Gcloud_run_v2.Instance_launch_stage *)
module Instance_launch_stage : sig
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

(** Optional. Restart policy for the Instance.

@canonical Gcloud_run_v2.Instance_restart_policy *)
module Instance_restart_policy : sig
  type t =
    | RESTART_POLICY_UNSPECIFIED  (** Unspecified restart policy. *)
    | ALWAYS  (** Always restart the instance. *)
    | ON_FAILURE
        (** Restart if the instance terminates with non-zero exit code. *)
    | NEVER  (** Never restart the instance. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A Cloud Run Instance represents a single group of containers running in a region.

@canonical Gcloud_run_v2.Instance *)
module Instance : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
    binary_authorization : Binary_authorization.t option;
        (** Settings for the Binary Authorization feature. *)
    client : string option;  (** Arbitrary identifier for the API client. *)
    client_version : string option;
        (** Arbitrary version identifier for the API client. *)
    conditions : Condition.t list option;
        (** Output only. The Conditions of all other associated sub-resources. They contain additional diagnostics information in case the Instance does not reach its Serving state. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    container_statuses : Container_status.t list option;
        (** Output only. Status information for each of the specified containers. The status includes the resolved digest for specified images. *)
    containers : Container.t list option;
        (** Required. Holds the single container that defines the unit of execution for this Instance. *)
    create_time : string option;  (** Output only. The creation time. *)
    creator : string option;
        (** Output only. Email address of the authenticated creator. *)
    default_uri_disabled : bool option;
        (** Optional. Disables public resolution of the default URI of this Instance. *)
    delete_time : string option;  (** Output only. The deletion time. *)
    description : string option;
        (** User-provided description of the Instance. This field currently has a 512-character limit. *)
    encryption_key : string option;
        (** A reference to a customer managed encryption key (CMEK) to use to encrypt this container image. For more information, go to https://cloud.google.com/run/docs/securing/using-cmek *)
    encryption_key_revocation_action :
      Instance_encryption_key_revocation_action.t option;
        (** The action to take if the encryption key is revoked. *)
    encryption_key_shutdown_duration : string option;
        (** If [encryption_key_revocation_action] is [SHUTDOWN], the duration before shutting down all instances. The minimum increment is 1 hour. *)
    etag : string option;
        (** Optional. A system-generated fingerprint for this version of the resource. May be used to detect modification conflict during updates. *)
    expire_time : string option;
        (** Output only. For a deleted resource, the time after which it will be permamently deleted. *)
    generation : int64 option;
        (** Output only. A number that monotonically increases every time the user modifies the desired state. Please note that unlike v1, this is an [int64] value. As with most Google APIs, its JSON representation will be a [string] instead of an [integer]. *)
    gpu_zonal_redundancy_disabled : bool option;
        (** Optional. True if GPU zonal redundancy is disabled on this instance. *)
    iap_enabled : bool option;  (** Optional. IAP settings on the Instance. *)
    ingress : Instance_ingress.t option;
        (** Optional. Provides the ingress settings for this Instance. On output, returns the currently observed ingress settings, or [INGRESS_TRAFFIC_UNSPECIFIED] if no revision is active. *)
    invoker_iam_disabled : bool option;
        (** Optional. Disables IAM permission check for [run.routes.invoke] for callers of this Instance. For more information, visit https://cloud.google.com/run/docs/securing/managing-access#invoker_check. *)
    labels : string Gcloud_runtime.String_map.t option;
    last_modifier : string option;
        (** Output only. Email address of the last authenticated modifier. *)
    launch_stage : Instance_launch_stage.t option;
        (** The launch stage as defined by {{:https://cloud.google.com/terms/launch-stages} Google Cloud Platform Launch Stages}. Cloud Run supports [ALPHA], [BETA], and [GA]. If no value is specified, [GA] is assumed. Set the launch stage to a preview stage on input to allow use of preview features in that stage. On read (or output), describes whether the resource uses preview features. For example, if [ALPHA] is provided as input, but only [BETA] and [GA]-level features are used, this field will be [BETA] on output. *)
    log_uri : string option;
        (** Output only. The Google Console URI to obtain logs for the Instance. *)
    name : string option;
        (** The fully qualified name of this Instance. In [CreateInstanceRequest], this field is ignored, and instead composed from [CreateInstanceRequest.parent] and [CreateInstanceRequest.instance_id]. *)
    node_selector : Node_selector.t option;
        (** Optional. The node selector for the instance. *)
    observed_generation : int64 option;
        (** Output only. The generation of this Instance currently serving traffic. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. Please note that unlike v1, this is an [int64] value. As with most Google APIs, its JSON representation will be a [string] instead of an [integer]. *)
    reconciling : bool option;
        (** Output only. Returns [true] if the Instance is currently being acted upon by the system to bring it into the desired state. When a new Instance is created, or an existing one is updated, Cloud Run will asynchronously perform all necessary steps to bring the Instance to the desired serving state. This process is called reconciliation. While reconciliation is in process, [observed_generation] will have a transient value that might mismatch the intended state. Once reconciliation is over (and this field is [false]), there are two possible outcomes: reconciliation succeeded and the serving state matches the Instance, or there was an error, and reconciliation failed. This state can be found in [terminal_condition.state]. *)
    restart_policy : Instance_restart_policy.t option;
        (** Optional. Restart policy for the Instance. *)
    sandboxes : Sandbox_configuration.t option;
        (** Optional. Configuration for sandboxes. *)
    satisfies_pzs : bool option;  (** Output only. Reserved for future use. *)
    service_account : string option;
    ssh_enabled : bool option;
        (** Optional. Enables SSH access to the Instance. *)
    terminal_condition : Condition.t option;
        (** Output only. The Condition of this Instance, containing its readiness status, and detailed error information in case it did not reach a serving state. See comments in [reconciling] for additional information on reconciliation process in Cloud Run. *)
    uid : string option;
        (** Output only. Server assigned unique identifier for the trigger. The value is a UUID4 string and guaranteed to remain unchanged until the resource is deleted. *)
    update_time : string option;  (** Output only. The last-modified time. *)
    urls : string list option;
        (** Output only. All URLs serving traffic for this Instance. *)
    volumes : Volume.t list option;
        (** A list of Volumes to make available to containers. *)
    vpc_access : Vpc_access.t option;
        (** Optional. VPC Access configuration to use for this Revision. For more information, visit https://cloud.google.com/run/docs/configuring/connecting-vpc. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?binary_authorization:Binary_authorization.t ->
    ?client:string ->
    ?client_version:string ->
    ?conditions:Condition.t list ->
    ?container_statuses:Container_status.t list ->
    ?containers:Container.t list ->
    ?create_time:string ->
    ?creator:string ->
    ?default_uri_disabled:bool ->
    ?delete_time:string ->
    ?description:string ->
    ?encryption_key:string ->
    ?encryption_key_revocation_action:
      Instance_encryption_key_revocation_action.t ->
    ?encryption_key_shutdown_duration:string ->
    ?etag:string ->
    ?expire_time:string ->
    ?generation:int64 ->
    ?gpu_zonal_redundancy_disabled:bool ->
    ?iap_enabled:bool ->
    ?ingress:Instance_ingress.t ->
    ?invoker_iam_disabled:bool ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?last_modifier:string ->
    ?launch_stage:Instance_launch_stage.t ->
    ?log_uri:string ->
    ?name:string ->
    ?node_selector:Node_selector.t ->
    ?observed_generation:int64 ->
    ?reconciling:bool ->
    ?restart_policy:Instance_restart_policy.t ->
    ?sandboxes:Sandbox_configuration.t ->
    ?satisfies_pzs:bool ->
    ?service_account:string ->
    ?ssh_enabled:bool ->
    ?terminal_condition:Condition.t ->
    ?uid:string ->
    ?update_time:string ->
    ?urls:string list ->
    ?volumes:Volume.t list ->
    ?vpc_access:Vpc_access.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message containing a list of Instances.

@canonical Gcloud_run_v2.List_instances_response *)
module List_instances_response : sig
  type t = {
    instances : Instance.t list option;  (** The resulting list of Instances. *)
    next_page_token : string option;
        (** A token indicating there are more items than page_size. Use it in the next ListInstances request to continue. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?instances:Instance.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request message for starting an Instance.

@canonical Gcloud_run_v2.Start_instance_request *)
module Start_instance_request : sig
  type t = {
    etag : string option;
        (** Optional. A system-generated fingerprint for this version of the resource. This may be used to detect modification conflict during updates. *)
    validate_only : bool option;
        (** Optional. Indicates that the request should be validated without actually stopping any resources. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?etag:string -> ?validate_only:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request message for deleting an Instance.

@canonical Gcloud_run_v2.Stop_instance_request *)
module Stop_instance_request : sig
  type t = {
    etag : string option;
        (** Optional. A system-generated fingerprint for this version of the resource. This may be used to detect modification conflict during updates. *)
    validate_only : bool option;
        (** Optional. Indicates that the request should be validated without actually stopping any resources. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?etag:string -> ?validate_only:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

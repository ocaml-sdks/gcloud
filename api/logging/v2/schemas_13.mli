(** Schemas (part 13): see {!Gcloud_logging_v2}. *)

(**/**)

module Label_descriptor = Schemas_14.Label_descriptor

(**/**)

(** Optional. The launch stage of the monitored resource definition.

@canonical Gcloud_logging_v2.Monitored_resource_descriptor_launch_stage *)
module Monitored_resource_descriptor_launch_stage : sig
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
           Terms of Service (https://cloud.google.com/terms/) and the Google \
           Cloud Platform Subject to the Deprecation Policy \
           (https://cloud.google.com/terms/deprecation) documentation."]
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

module Monitored_resource_descriptor : sig
  type t = {
    description : string option;
        (** Optional. A detailed description of the monitored resource type that might be used in documentation. *)
    display_name : string option;
        [@ocaml.doc
          "Optional. A concise name for the monitored resource type that might \
           be displayed in user interfaces. It should be a Title Cased Noun \
           Phrase, without any article or other determiners. For example, \
           \"Google Cloud SQL Database\"."]
    labels : Label_descriptor.t list option;
        [@ocaml.doc
          "Required. A set of labels used to describe instances of this \
           monitored resource type. For example, an individual Google Cloud \
           SQL database is identified by values for the labels \"database_id\" \
           and \"zone\"."]
    launch_stage : Monitored_resource_descriptor_launch_stage.t option;
        (** Optional. The launch stage of the monitored resource definition. *)
    name : string option;
        [@ocaml.doc
          "Optional. The resource name of the monitored resource descriptor: \
           \"projects/\\{project_id\\}/monitoredResourceDescriptors/\\{type\\}\" \
           where \\{type\\} is the value of the type field in this object and \
           \\{project_id\\} is a project ID that provides API-specific context \
           for accessing the type. APIs that do not use project information \
           can use the resource name format \
           \"monitoredResourceDescriptors/\\{type\\}\"."]
    type_ : string option;
        [@ocaml.doc
          "Required. The monitored resource type. For example, the type \
           \"cloudsql_database\" represents databases in Google Cloud SQL. For \
           a list of types, see Monitored resource types \
           (https://cloud.google.com/monitoring/api/resources) and Logging \
           resource types \
           (https://cloud.google.com/logging/docs/api/v2/resource-list)."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?display_name:string ->
    ?labels:Label_descriptor.t list ->
    ?launch_stage:Monitored_resource_descriptor_launch_stage.t ->
    ?name:string ->
    ?type_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "An object that describes the schema of a MonitoredResource object using a \
   type name and a set of labels. For example, the monitored resource \
   descriptor for Google Compute Engine VM instances has a type of \
   \"gce_instance\" and specifies the use of the labels \"instance_id\" and \
   \"zone\" to identify particular VM instances.Different APIs can support \
   different monitored resource types. APIs generally provide a list method \
   that returns the monitored resource descriptors used by the API.\n\n\
   @canonical Gcloud_logging_v2.Monitored_resource_descriptor"]

(** Result returned from ListMonitoredResourceDescriptors.

@canonical Gcloud_logging_v2.List_monitored_resource_descriptors_response *)
module List_monitored_resource_descriptors_response : sig
  type t = {
    next_page_token : string option;
        (** If there might be more results than those appearing in this response, then nextPageToken is included. To get the next set of results, call this method again using the value of nextPageToken as pageToken. *)
    resource_descriptors : Monitored_resource_descriptor.t list option;
        (** A list of resource descriptors. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?resource_descriptors:Monitored_resource_descriptor.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

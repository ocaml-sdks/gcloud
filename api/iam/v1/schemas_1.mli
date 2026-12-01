(** Schemas (part 1): see {!Gcloud_iam_v1}. *)

(**/**)

module Expr = Schemas_2.Expr

(**/**)

(** Contains information about an auditable service.

@canonical Gcloud_iam_v1.Auditable_service *)
module Auditable_service : sig
  type t = {
    name : string option;
        (** Public name of the service. For example, the service name for IAM is 'iam.googleapis.com'. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The request to lint an IAM policy object.

@canonical Gcloud_iam_v1.Lint_policy_request *)
module Lint_policy_request : sig
  type t = {
    condition : Expr.t option;
        (** google.iam.v1.Binding.condition object to be linted. *)
    full_resource_name : string option;
        (** The full resource name of the policy this lint request is about. The name follows the Google Cloud format for full resource names. For example, a Google Cloud project with ID [my-project] will be named [//cloudresourcemanager.googleapis.com/projects/my-project]. The resource name is not used to read a policy from IAM. Only the data in the request object is linted. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?condition:Expr.t -> ?full_resource_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The validation unit level.

@canonical Gcloud_iam_v1.Lint_result_level *)
module Lint_result_level : sig
  type t =
    | LEVEL_UNSPECIFIED  (** Level is unspecified. *)
    | CONDITION
        (** A validation unit which operates on an individual condition within a binding. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The validation unit severity.

@canonical Gcloud_iam_v1.Lint_result_severity *)
module Lint_result_severity : sig
  type t =
    | SEVERITY_UNSPECIFIED  (** Severity is unspecified. *)
    | ERROR
        (** A validation unit returns an error only for critical issues. If an attempt is made to set the problematic policy without rectifying the critical issue, it causes the [setPolicy] operation to fail. *)
    | WARNING
        (** Any issue which is severe enough but does not cause an error. For example, suspicious constructs in the input object will not necessarily fail [setPolicy], but there is a high likelihood that they won't behave as expected during policy evaluation in [checkPolicy]. This includes the following common scenarios: - Unsatisfiable condition: Expired timestamp in date/time condition. - Ineffective condition: Condition on a pair which is granted unconditionally in another binding of the same policy. *)
    | NOTICE
        (** Reserved for the issues that are not severe as [ERROR]/[WARNING], but need special handling. For instance, messages about skipped validation units are issued as [NOTICE]. *)
    | INFO
        (** Any informative statement which is not severe enough to raise [ERROR]/[WARNING]/[NOTICE], like auto-correction recommendations on the input content. Note that current version of the linter does not utilize [INFO]. *)
    | DEPRECATED  (** Deprecated severity level. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Structured response of a single validation unit.

@canonical Gcloud_iam_v1.Lint_result *)
module Lint_result : sig
  type t = {
    debug_message : string option;
        (** Human readable debug message associated with the issue. *)
    field_name : string option;
        (** The name of the field for which this lint result is about. For nested messages [field_name] consists of names of the embedded fields separated by period character. The top-level qualifier is the input object to lint in the request. For example, the [field_name] value [condition.expression] identifies a lint result for the [expression] field of the provided condition. *)
    level : Lint_result_level.t option;  (** The validation unit level. *)
    location_offset : int option;
        (** 0-based character position of problematic construct within the object identified by [field_name]. Currently, this is populated only for condition expression. *)
    severity : Lint_result_severity.t option;
        (** The validation unit severity. *)
    validation_unit_name : string option;
        [@ocaml.doc
          "The validation unit name, for instance \
           \"lintValidationUnits/ConditionComplexityCheck\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?debug_message:string ->
    ?field_name:string ->
    ?level:Lint_result_level.t ->
    ?location_offset:int ->
    ?severity:Lint_result_severity.t ->
    ?validation_unit_name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response of a lint operation. An empty response indicates the operation was able to fully execute and no lint issue was found.

@canonical Gcloud_iam_v1.Lint_policy_response *)
module Lint_policy_response : sig
  type t = {
    lint_results : Lint_result.t list option;
        (** List of lint results sorted by [severity] in descending order. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?lint_results:Lint_result.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A request to get the list of auditable services for a resource.

@canonical Gcloud_iam_v1.Query_auditable_services_request *)
module Query_auditable_services_request : sig
  type t = {
    full_resource_name : string option;
        (** Required. The full resource name to query from the list of auditable services. The name follows the Google Cloud Platform resource format. For example, a Cloud Platform project with id [my-project] will be named [//cloudresourcemanager.googleapis.com/projects/my-project]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?full_resource_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A response containing a list of auditable services for a resource.

@canonical Gcloud_iam_v1.Query_auditable_services_response *)
module Query_auditable_services_response : sig
  type t = {
    services : Auditable_service.t list option;
        (** The auditable services for a resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?services:Auditable_service.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

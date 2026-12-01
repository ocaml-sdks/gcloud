(** Schemas (part 4): see {!Gcloud_sts_v1}. *)

module Expr : sig
  type t = {
    description : string option;
        (** Optional. Description of the expression. This is a longer text which describes the expression, e.g. when hovered over it in a UI. *)
    expression : string option;
        (** Textual representation of an expression in Common Expression Language syntax. *)
    location : string option;
        (** Optional. String indicating the location of the expression for error reporting, e.g. a file name and a position in the file. *)
    title : string option;
        (** Optional. Title for the expression, i.e. a short string describing its purpose. This can be used e.g. in UIs which allow to enter the expression. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?expression:string ->
    ?location:string ->
    ?title:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Represents a textual expression in the Common Expression Language (CEL) \
   syntax. CEL is a C-like expression language. The syntax and semantics of \
   CEL are documented at https://github.com/google/cel-spec. Example \
   (Comparison): title: \"Summary size limit\" description: \"Determines if a \
   summary is less than 100 chars\" expression: \"document.summary.size() < \
   100\" Example (Equality): title: \"Requestor is owner\" description: \
   \"Determines if requestor is the document owner\" expression: \
   \"document.owner == request.auth.claims.email\" Example (Logic): title: \
   \"Public documents\" description: \"Determine whether the document should \
   be publicly visible\" expression: \"document.type != 'private' && \
   document.type != 'internal'\" Example (Data Manipulation): title: \
   \"Notification string\" description: \"Create a notification string with a \
   timestamp.\" expression: \"'New message received at ' + \
   string(document.create_time)\" The exact variables and functions that may \
   be referenced within an expression are determined by the service that \
   evaluates it. See the service documentation for additional information.\n\n\
   @canonical Gcloud_sts_v1.Expr"]

(** Associates [members], or principals, with a [role].

@canonical Gcloud_sts_v1.Binding *)
module Binding : sig
  type t = {
    condition : Expr.t option;
        (** The condition that is associated with this binding. If the condition evaluates to [true], then this binding applies to the current request. If the condition evaluates to [false], then this binding does not apply to the current request. However, a different role binding might grant the same role to one or more of the principals in this binding. To learn which resources support conditions in their IAM policies, see the {{:https://cloud.google.com/iam/help/conditions/resource-policies} IAM documentation}. *)
    members : string list option;
        (** Specifies the principals requesting access for a Google Cloud resource. [members] can have the following values: * [allUsers]: A special identifier that represents anyone who is on the internet; with or without a Google account. * [allAuthenticatedUsers]: A special identifier that represents anyone who is authenticated with a Google account or a service account. Does not include identities that come from external identity providers (IdPs) through identity federation. * [user:{emailid}]: An email address that represents a specific Google account. For example, [alice@example.com] . * [serviceAccount:{emailid}]: An email address that represents a Google service account. For example, [my-other-app@appspot.gserviceaccount.com]. * [serviceAccount:{projectid}.svc.id.goog[{namespace}/{kubernetes-sa}]]: An identifier for a {{:https://cloud.google.com/kubernetes-engine/docs/how-to/kubernetes-service-accounts} Kubernetes service account}. For example, [my-project.svc.id.goog[my-namespace/my-kubernetes-sa]]. * [group:{emailid}]: An email address that represents a Google group. For example, [admins@example.com]. * [domain:{domain}]: The G Suite domain (primary) that represents all the users of that domain. For example, [google.com] or [example.com]. * [principal://iam.googleapis.com/locations/global/workforcePools/{pool_id}/subject/{subject_attribute_value}]: A single identity in a workforce identity pool. * [principalSet://iam.googleapis.com/locations/global/workforcePools/{pool_id}/group/{group_id}]: All workforce identities in a group. * [principalSet://iam.googleapis.com/locations/global/workforcePools/{pool_id}/attribute.{attribute_name}/{attribute_value}]: All workforce identities with a specific attribute value. * [principalSet://iam.googleapis.com/locations/global/workforcePools/{pool_id}/*]: All identities in a workforce identity pool. * [principal://iam.googleapis.com/projects/{project_number}/locations/global/workloadIdentityPools/{pool_id}/subject/{subject_attribute_value}]: A single identity in a workload identity pool. * [principalSet://iam.googleapis.com/projects/{project_number}/locations/global/workloadIdentityPools/{pool_id}/group/{group_id}]: A workload identity pool group. * [principalSet://iam.googleapis.com/projects/{project_number}/locations/global/workloadIdentityPools/{pool_id}/attribute.{attribute_name}/{attribute_value}]: All identities in a workload identity pool with a certain attribute. * [principalSet://iam.googleapis.com/projects/{project_number}/locations/global/workloadIdentityPools/{pool_id}/*]: All identities in a workload identity pool. * [deleted:user:{emailid}?uid={uniqueid}]: An email address (plus unique identifier) representing a user that has been recently deleted. For example, [alice@example.com?uid=123456789012345678901]. If the user is recovered, this value reverts to [user:{emailid}] and the recovered user retains the role in the binding. * [deleted:serviceAccount:{emailid}?uid={uniqueid}]: An email address (plus unique identifier) representing a service account that has been recently deleted. For example, [my-other-app@appspot.gserviceaccount.com?uid=123456789012345678901]. If the service account is undeleted, this value reverts to [serviceAccount:{emailid}] and the undeleted service account retains the role in the binding. * [deleted:group:{emailid}?uid={uniqueid}]: An email address (plus unique identifier) representing a Google group that has been recently deleted. For example, [admins@example.com?uid=123456789012345678901]. If the group is recovered, this value reverts to [group:{emailid}] and the recovered group retains the role in the binding. * [deleted:principal://iam.googleapis.com/locations/global/workforcePools/{pool_id}/subject/{subject_attribute_value}]: Deleted single identity in a workforce identity pool. For example, [deleted:principal://iam.googleapis.com/locations/global/workforcePools/my-pool-id/subject/my-subject-attribute-value]. *)
    role : string option;
        (** Role that is assigned to the list of [members], or principals. For example, [roles/viewer], [roles/editor], or [roles/owner]. For an overview of the IAM roles and permissions, see the {{:https://cloud.google.com/iam/docs/roles-overview} IAM documentation}. For a list of the available pre-defined roles, see {{:https://cloud.google.com/iam/docs/understanding-roles} here}. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?condition:Expr.t -> ?members:string list -> ?role:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An access boundary rule defines an upper bound of IAM permissions on a single resource.

@canonical Gcloud_sts_v1.Access_boundary_rule *)
module Access_boundary_rule : sig
  type t = {
    availability_condition : Expr.t option;
        (** The availability condition further constrains the access allowed by the access boundary rule. If the condition evaluates to [true], then this access boundary rule will provide access to the specified resource, assuming the principal has the required permissions for the resource. If the condition does not evaluate to [true], then access to the specified resource will not be available. Note that all access boundary rules in an access boundary are evaluated together as a union. As such, another access boundary rule may allow access to the resource, even if this access boundary rule does not allow access. To learn which resources support conditions in their IAM policies, see the {{:https://cloud.google.com/iam/help/conditions/resource-policies} IAM documentation}. The maximum length of the [expression] field is 2048 characters. *)
    available_permissions : string list option;
        (** A list of permissions that may be allowed for use on the specified resource. The only supported values in the list are IAM roles, following the format of google.iam.v1.Binding.role. Example value: [inRole:roles/logging.viewer] for predefined roles and [inRole:organizations/{ORGANIZATION_ID}/roles/logging.viewer] for custom roles. *)
    available_resource : string option;
        (** The full resource name of a Google Cloud resource entity. The format definition is at https://cloud.google.com/apis/design/resource_names. Example value: [//cloudresourcemanager.googleapis.com/projects/my-project]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?availability_condition:Expr.t ->
    ?available_permissions:string list ->
    ?available_resource:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** An access boundary defines the upper bound of what a principal may access. It includes a list of access boundary rules that each defines the resource that may be allowed as well as permissions that may be used on those resources.

@canonical Gcloud_sts_v1.Access_boundary *)
module Access_boundary : sig
  type t = {
    access_boundary_rules : Access_boundary_rule.t list option;
        (** A list of access boundary rules which defines the upper bound of the permission a principal may carry. If multiple rules are specified, the effective access boundary is the union of all the access boundary rules attached. One access boundary can contain at most 10 rules. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?access_boundary_rules:Access_boundary_rule.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An [Options] object configures features that the Security Token Service supports, but that are not supported by standard OAuth 2.0 token exchange endpoints, as defined in https://tools.ietf.org/html/rfc8693.

@canonical Gcloud_sts_v1.Options *)
module Options : sig
  type t = {
    access_boundary : Access_boundary.t option;
        (** An access boundary that defines the upper bound of permissions the credential may have. The value should be a JSON object of AccessBoundary. The access boundary can include up to 10 rules. The size of the parameter value should not exceed 2048 characters. *)
    bind_cert_fingerprint : string option;
        (** The unpadded, URL-escaped, base64-encoded SHA-256 hash of the certificate's DER encoding. It must be 43 characters long. The resulting token will be bound to this value. *)
    user_project : string option;
        (** A Google project used for quota and billing purposes when the credential is used to access Google APIs. The provided project overrides the project bound to the credential. The value must be a project number or a project ID. Example: [my-sample-project-191923]. The maximum length is 32 characters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access_boundary:Access_boundary.t ->
    ?bind_cert_fingerprint:string ->
    ?user_project:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** An access boundary rule defines an upper bound of IAM permissions on a single resource.

@canonical Gcloud_sts_v1.Access_boundary_rule_v1beta *)
module Access_boundary_rule_v1beta : sig
  type t = {
    availability_condition : Expr.t option;
        (** The availability condition further constrains the access allowed by the access boundary rule. If the condition evaluates to [true], then this access boundary rule will provide access to the specified resource, assuming the principal has the required permissions for the resource. If the condition does not evaluate to [true], then access to the specified resource will not be available. Note that all access boundary rules in an access boundary are evaluated together as a union. As such, another access boundary rule may allow access to the resource, even if this access boundary rule does not allow access. To learn which resources support conditions in their IAM policies, see the {{:https://cloud.google.com/iam/help/conditions/resource-policies} IAM documentation}. The maximum length of the [expression] field is 2048 characters. *)
    available_permissions : string list option;
        (** A list of permissions that may be allowed for use on the specified resource. The only supported values in the list are IAM roles, following the format of google.iam.v1.Binding.role. Example value: [inRole:roles/logging.viewer] for predefined roles and [inRole:organizations/{ORGANIZATION_ID}/roles/logging.viewer] for custom roles. *)
    available_resource : string option;
        (** The full resource name of a Google Cloud resource entity. The format definition is at https://cloud.google.com/apis/design/resource_names. Example value: [//cloudresourcemanager.googleapis.com/projects/my-project]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?availability_condition:Expr.t ->
    ?available_permissions:string list ->
    ?available_resource:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** An access boundary defines the upper bound of what a principal may access. It includes a list of access boundary rules that each defines the resource that may be allowed as well as permissions that may be used on those resources.

@canonical Gcloud_sts_v1.Access_boundary_v1beta *)
module Access_boundary_v1beta : sig
  type t = {
    access_boundary_rules : Access_boundary_rule_v1beta.t list option;
        (** A list of access boundary rules which defines the upper bound of the permission a principal may carry. If multiple rules are specified, the effective access boundary is the union of all the access boundary rules attached. One access boundary can contain at most 10 rules. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access_boundary_rules:Access_boundary_rule_v1beta.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An [Options] object configures features that the Security Token Service supports, but that are not supported by standard OAuth 2.0 token exchange endpoints, as defined in https://tools.ietf.org/html/rfc8693.

@canonical Gcloud_sts_v1.Options_v1beta *)
module Options_v1beta : sig
  type t = {
    access_boundary : Access_boundary_v1beta.t option;
        (** An access boundary that defines the upper bound of permissions the credential may have. The value should be a JSON object of AccessBoundary. The access boundary can include up to 10 rules. The size of the parameter value should not exceed 2048 characters. *)
    user_project : string option;
        (** A Google project used for quota and billing purposes when the credential is used to access Google APIs. The provided project overrides the project bound to the credential. The value must be a project number or a project ID. Example: [my-sample-project-191923]. The maximum length is 32 characters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?access_boundary:Access_boundary_v1beta.t ->
    ?user_project:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

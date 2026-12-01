(** Schemas (part 10): see {!Gcloud_storage_v1}. *)

module Expr : sig
  type t = {
    description : string option;
        (** An optional description of the expression. This is a longer text which describes the expression, e.g. when hovered over it in a UI. *)
    expression : string option;
        (** Textual representation of an expression in Common Expression Language syntax. The application context of the containing message determines which well-known feature set of CEL is supported. *)
    location : string option;
        (** An optional string indicating the location of the expression for error reporting, e.g. a file name and a position in the file. *)
    title : string option;
        (** An optional title for the expression, i.e. a short string describing its purpose. This can be used e.g. in UIs which allow to enter the expression. *)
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
  "Represents an expression text. Example: title: \"User account presence\" \
   description: \"Determines whether the request has a user account\" \
   expression: \"size(request.user) > 0\"\n\n\
   @canonical Gcloud_storage_v1.Expr"]

(** Type of the [bindings] member of {!Gcloud_storage_v1.Policy.t}.

@canonical Gcloud_storage_v1.Policy_bindings_item *)
module Policy_bindings_item : sig
  type t = {
    condition : Expr.t option;
        (** The condition that is associated with this binding. NOTE: an unsatisfied condition will not allow user access via current binding. Different bindings, including their conditions, are examined independently. *)
    members : string list option;
        (** A collection of identifiers for members who may assume the provided role. Recognized identifiers are as follows:

{ul
{- allUsers - A special identifier that represents anyone on the internet; with or without a Google account.}
{- allAuthenticatedUsers - A special identifier that represents anyone who is authenticated with a Google account or a service account.}
{- user:emailid - An email address that represents a specific account. For example, user:alice\@gmail.com or user:joe\@example.com.}
{- serviceAccount:emailid - An email address that represents a service account. For example,  serviceAccount:my-other-app\@appspot.gserviceaccount.com .}
{- group:emailid - An email address that represents a Google group. For example, group:admins\@example.com.}
{- domain:domain - A Google Apps domain name that represents all the users of that domain. For example, domain:google.com or domain:example.com.}
{- projectOwner:projectid - Owners of the given project. For example, projectOwner:my-example-project}
{- projectEditor:projectid - Editors of the given project. For example, projectEditor:my-example-project}
{- projectViewer:projectid - Viewers of the given project. For example, projectViewer:my-example-project}} *)
    role : string option;
        (** The role to which members belong. Two types of roles are supported: new IAM roles, which grant permissions that do not map directly to those provided by ACLs, and legacy IAM roles, which do map directly to ACL permissions. All roles are of the format roles/storage.specificRole. The new IAM roles are:

{ul
{- roles/storage.admin - Full control of Google Cloud Storage resources.}
{- roles/storage.objectViewer - Read-Only access to Google Cloud Storage objects.}
{- roles/storage.objectCreator - Access to create objects in Google Cloud Storage.}
{- roles/storage.objectAdmin - Full control of Google Cloud Storage objects.   The legacy IAM roles are:}
{- roles/storage.legacyObjectReader - Read-only access to objects without listing. Equivalent to an ACL entry on an object with the READER role.}
{- roles/storage.legacyObjectOwner - Read/write access to existing objects without listing. Equivalent to an ACL entry on an object with the OWNER role.}
{- roles/storage.legacyBucketReader - Read access to buckets with object listing. Equivalent to an ACL entry on a bucket with the READER role.}
{- roles/storage.legacyBucketWriter - Read access to buckets with object listing/creation/deletion. Equivalent to an ACL entry on a bucket with the WRITER role.}
{- roles/storage.legacyBucketOwner - Read and write access to existing buckets with object listing/creation/deletion. Equivalent to an ACL entry on a bucket with the OWNER role.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?condition:Expr.t -> ?members:string list -> ?role:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A bucket/object/managedFolder IAM policy.

@canonical Gcloud_storage_v1.Policy *)
module Policy : sig
  type t = {
    bindings : Policy_bindings_item.t list option;
        (** An association between a role, which comes with a set of permissions, and members who may assume that role. *)
    etag : string option;  (** HTTP 1.1  Entity tag for the policy. *)
    kind : string option;
        (** The kind of item this is. For policies, this is always storage#policy. This field is ignored on input. Default: [storage#policy]. *)
    resource_id : string option;
        (** The ID of the resource to which this policy belongs. Will be of the form projects/{e /buckets/bucket for buckets, projects/}/buckets/bucket/objects/object for objects, and projects/{e /buckets/bucket/managedFolders/managedFolder. A specific generation may be specified by appending #generationNumber to the end of the object name, e.g. projects/}/buckets/my-bucket/objects/data.txt#17. The current generation can be denoted with #0. This field is ignored on input. *)
    version : int option;  (** The IAM policy format version. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bindings:Policy_bindings_item.t list ->
    ?etag:string ->
    ?kind:string ->
    ?resource_id:string ->
    ?version:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A storage.(buckets|objects|managedFolders).testIamPermissions response.

@canonical Gcloud_storage_v1.Test_iam_permissions_response *)
module Test_iam_permissions_response : sig
  type t = {
    kind : string option;
        (** The kind of item this is. Default: [storage#testIamPermissionsResponse]. *)
    permissions : string list option;
        (** The permissions held by the caller. Permissions are always of the format storage.resource.capability, where resource is one of buckets, objects, or managedFolders. The supported permissions are as follows:

{ul
{- storage.buckets.delete - Delete bucket.}
{- storage.buckets.get - Read bucket metadata.}
{- storage.buckets.getIamPolicy - Read bucket IAM policy.}
{- storage.buckets.create - Create bucket.}
{- storage.buckets.list - List buckets.}
{- storage.buckets.setIamPolicy - Update bucket IAM policy.}
{- storage.buckets.update - Update bucket metadata.}
{- storage.objects.delete - Delete object.}
{- storage.objects.get - Read object data and metadata.}
{- storage.objects.getIamPolicy - Read object IAM policy.}
{- storage.objects.create - Create object.}
{- storage.objects.list - List objects.}
{- storage.objects.setIamPolicy - Update object IAM policy.}
{- storage.objects.update - Update object metadata.}
{- storage.managedFolders.delete - Delete managed folder.}
{- storage.managedFolders.get - Read managed folder metadata.}
{- storage.managedFolders.getIamPolicy - Read managed folder IAM policy.}
{- storage.managedFolders.create - Create managed folder.}
{- storage.managedFolders.list - List managed folders.}
{- storage.managedFolders.setIamPolicy - Update managed folder IAM policy.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?kind:string -> ?permissions:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 20): see {!Gcloud_iam_v1}. *)

(** An IAM service account. A service account is an account for an application or a virtual machine (VM) instance, not a person. You can use a service account to call Google APIs. To learn more, read the {{:https://cloud.google.com/iam/help/service-accounts/overview} overview of service accounts}. When you create a service account, you specify the project ID that owns the service account, as well as a name that must be unique within the project. IAM uses these values to create an email address that identifies the service account. //

@canonical Gcloud_iam_v1.Service_account *)
module Service_account : sig
  type t = {
    description : string option;
        (** Optional. A user-specified, human-readable description of the service account. The maximum length is 256 UTF-8 bytes. *)
    disabled : bool option;
        (** Output only. Whether the service account is disabled. *)
    display_name : string option;
        (** Optional. A user-specified, human-readable name for the service account. The maximum length is 100 UTF-8 bytes. *)
    email : string option;
        (** Output only. The email address of the service account. *)
    etag : string option;  (** Deprecated. Do not use.

{b Deprecated.} *)
    name : string option;
        (** The resource name of the service account. Use one of the following formats: * [projects/{PROJECT_ID}/serviceAccounts/{EMAIL_ADDRESS}] * [projects/{PROJECT_ID}/serviceAccounts/{UNIQUE_ID}] As an alternative, you can use the [-] wildcard character instead of the project ID: * [projects/-/serviceAccounts/{EMAIL_ADDRESS}] * [projects/-/serviceAccounts/{UNIQUE_ID}] When possible, avoid using the [-] wildcard character, because it can cause response messages to contain misleading error codes. For example, if you try to access the service account [projects/-/serviceAccounts/fake@example.com], which does not exist, the response contains an HTTP [403 Forbidden] error instead of a [404 Not Found] error. *)
    oauth2_client_id : string option;
        (** Output only. The OAuth 2.0 client ID for the service account. *)
    project_id : string option;
        (** Output only. The ID of the project that owns the service account. *)
    unique_id : string option;
        (** Output only. The unique, stable numeric ID for the service account. Each service account retains its unique ID even if you delete the service account. For example, if you delete a service account, then create a new service account with the same name, the new service account has a different unique ID than the deleted service account. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?disabled:bool ->
    ?display_name:string ->
    ?email:string ->
    ?etag:string ->
    ?name:string ->
    ?oauth2_client_id:string ->
    ?project_id:string ->
    ?unique_id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The service account create request.

@canonical Gcloud_iam_v1.Create_service_account_request *)
module Create_service_account_request : sig
  type t = {
    account_id : string option;
        (** Required. The account id that is used to generate the service account email address and a stable unique id. It is unique within a project, must be 6-30 characters long, and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])] to comply with RFC1035. *)
    service_account : Service_account.t option;
        (** The ServiceAccount resource to create. Currently, only the following values are user assignable: [display_name] and [description]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?account_id:string -> ?service_account:Service_account.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The service account disable request.

@canonical Gcloud_iam_v1.Disable_service_account_request *)
module Disable_service_account_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The service account enable request.

@canonical Gcloud_iam_v1.Enable_service_account_request *)
module Enable_service_account_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The service account list response.

@canonical Gcloud_iam_v1.List_service_accounts_response *)
module List_service_accounts_response : sig
  type t = {
    accounts : Service_account.t list option;
        (** The list of matching service accounts. *)
    next_page_token : string option;
        (** To retrieve the next page of results, set ListServiceAccountsRequest.page_token to this value. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accounts:Service_account.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The service account patch request. You can patch only the [display_name] and [description] fields. You must use the [update_mask] field to specify which of these fields you want to patch. Only the fields specified in the request are guaranteed to be returned in the response. Other fields may be empty in the response.

@canonical Gcloud_iam_v1.Patch_service_account_request *)
module Patch_service_account_request : sig
  type t = {
    service_account : Service_account.t option;
        (** An IAM service account. A service account is an account for an application or a virtual machine (VM) instance, not a person. You can use a service account to call Google APIs. To learn more, read the {{:https://cloud.google.com/iam/help/service-accounts/overview} overview of service accounts}. When you create a service account, you specify the project ID that owns the service account, as well as a name that must be unique within the project. IAM uses these values to create an email address that identifies the service account. // *)
    update_mask : string option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?service_account:Service_account.t -> ?update_mask:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Deprecated. {{:https://cloud.google.com/iam/help/credentials/migrate-api} Migrate to Service Account Credentials API}. The service account sign blob request.

@canonical Gcloud_iam_v1.Sign_blob_request *)
module Sign_blob_request : sig
  type t = {
    bytes_to_sign : string option;
        (** Required. Deprecated. {{:https://cloud.google.com/iam/help/credentials/migrate-api} Migrate to Service Account Credentials API}. The bytes to sign.

{b Deprecated.} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?bytes_to_sign:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Deprecated. {{:https://cloud.google.com/iam/help/credentials/migrate-api} Migrate to Service Account Credentials API}. The service account sign blob response.

@canonical Gcloud_iam_v1.Sign_blob_response *)
module Sign_blob_response : sig
  type t = {
    key_id : string option;
        (** Deprecated. {{:https://cloud.google.com/iam/help/credentials/migrate-api} Migrate to Service Account Credentials API}. The id of the key used to sign the blob.

{b Deprecated.} *)
    signature : string option;
        (** Deprecated. {{:https://cloud.google.com/iam/help/credentials/migrate-api} Migrate to Service Account Credentials API}. The signed blob.

{b Deprecated.} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key_id:string -> ?signature:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Deprecated. {{:https://cloud.google.com/iam/help/credentials/migrate-api} Migrate to Service Account Credentials API}. The service account sign JWT request.

@canonical Gcloud_iam_v1.Sign_jwt_request *)
module Sign_jwt_request : sig
  type t = {
    payload : string option;
        [@ocaml.doc
          "Required. Deprecated. \
           {{:https://cloud.google.com/iam/help/credentials/migrate-api} \
           Migrate to Service Account Credentials API}. The JWT payload to \
           sign. Must be a serialized JSON object that contains a JWT Claims \
           Set. For example: [{\"sub\": \"user@example.com\", \"iat\": \
           313435}] If the JWT Claims Set contains an expiration time ([exp]) \
           claim, it must be an integer timestamp that is not in the past and \
           no more than 12 hours in the future. If the JWT Claims Set does not \
           contain an expiration time ([exp]) claim, this claim is added \
           automatically, with a timestamp that is 1 hour in the future.\n\n\
           {b Deprecated.}"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?payload:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Deprecated. {{:https://cloud.google.com/iam/help/credentials/migrate-api} Migrate to Service Account Credentials API}. The service account sign JWT response.

@canonical Gcloud_iam_v1.Sign_jwt_response *)
module Sign_jwt_response : sig
  type t = {
    key_id : string option;
        (** Deprecated. {{:https://cloud.google.com/iam/help/credentials/migrate-api} Migrate to Service Account Credentials API}. The id of the key used to sign the JWT.

{b Deprecated.} *)
    signed_jwt : string option;
        (** Deprecated. {{:https://cloud.google.com/iam/help/credentials/migrate-api} Migrate to Service Account Credentials API}. The signed JWT.

{b Deprecated.} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key_id:string -> ?signed_jwt:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The service account undelete request.

@canonical Gcloud_iam_v1.Undelete_service_account_request *)
module Undelete_service_account_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** @canonical Gcloud_iam_v1.Undelete_service_account_response *)
module Undelete_service_account_response : sig
  type t = {
    restored_account : Service_account.t option;
        (** Metadata for the restored service account. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?restored_account:Service_account.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

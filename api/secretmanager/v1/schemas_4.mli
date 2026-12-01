(** Schemas (part 4): see {!Gcloud_secretmanager_v1}. *)

(**/**)

module Secret_payload = Schemas_2.Secret_payload
module Secret_version = Schemas_2.Secret_version

(**/**)

(** Response message for SecretManagerService.AccessSecretVersion.

@canonical Gcloud_secretmanager_v1.Access_secret_version_response *)
module Access_secret_version_response : sig
  type t = {
    name : string option;
        (** The resource name of the SecretVersion in the format [projects/*/secrets/*/versions/*] or [projects/*/locations/*/secrets/*/versions/*]. *)
    payload : Secret_payload.t option;  (** Secret payload *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?payload:Secret_payload.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request message for SecretManagerService.DestroySecretVersion.

@canonical Gcloud_secretmanager_v1.Destroy_secret_version_request *)
module Destroy_secret_version_request : sig
  type t = {
    etag : string option;
        (** Optional. Etag of the SecretVersion. The request succeeds if it matches the etag of the currently stored secret version object. If the etag is omitted, the request succeeds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?etag:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request message for SecretManagerService.DisableSecretVersion.

@canonical Gcloud_secretmanager_v1.Disable_secret_version_request *)
module Disable_secret_version_request : sig
  type t = {
    etag : string option;
        (** Optional. Etag of the SecretVersion. The request succeeds if it matches the etag of the currently stored secret version object. If the etag is omitted, the request succeeds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?etag:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request message for SecretManagerService.EnableSecretVersion.

@canonical Gcloud_secretmanager_v1.Enable_secret_version_request *)
module Enable_secret_version_request : sig
  type t = {
    etag : string option;
        (** Optional. Etag of the SecretVersion. The request succeeds if it matches the etag of the currently stored secret version object. If the etag is omitted, the request succeeds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?etag:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response message for SecretManagerService.ListSecretVersions.

@canonical Gcloud_secretmanager_v1.List_secret_versions_response *)
module List_secret_versions_response : sig
  type t = {
    next_page_token : string option;
        (** A token to retrieve the next page of results. Pass this value in ListSecretVersionsRequest.page_token to retrieve the next page. *)
    total_size : int option;
        (** The total number of SecretVersions but 0 when the ListSecretsRequest.filter field is set. *)
    versions : Secret_version.t list option;
        (** The list of SecretVersions sorted in reverse by create_time (newest first). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?total_size:int ->
    ?versions:Secret_version.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

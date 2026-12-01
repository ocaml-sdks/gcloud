(** Schemas (part 11): see {!Gcloud_iam_v1}. *)

(** Represents an OauthClientCredential. Used to authenticate an OauthClient while accessing Google Cloud resources on behalf of a user by using OAuth 2.0 Protocol.

@canonical Gcloud_iam_v1.Oauth_client_credential *)
module Oauth_client_credential : sig
  type t = {
    client_secret : string option;
        (** Output only. The system-generated OAuth client secret. The client secret must be stored securely. If the client secret is leaked, you must delete and re-create the client credential. To learn more, see {{:https://cloud.google.com/iam/docs/workforce-oauth-app#security} OAuth client and credential security risks and mitigations} *)
    disabled : bool option;
        (** Optional. Whether the OauthClientCredential is disabled. You cannot use a disabled OauthClientCredential. *)
    display_name : string option;
        (** Optional. A user-specified display name of the OauthClientCredential. Cannot exceed 32 characters. *)
    name : string option;
        (** Immutable. Identifier. The resource name of the OauthClientCredential. Format: [projects/{project}/locations/{location}/oauthClients/{oauth_client}/credentials/{credential}] *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?client_secret:string ->
    ?disabled:bool ->
    ?display_name:string ->
    ?name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListOauthClientCredentials.

@canonical Gcloud_iam_v1.List_oauth_client_credentials_response *)
module List_oauth_client_credentials_response : sig
  type t = {
    oauth_client_credentials : Oauth_client_credential.t list option;
        (** A list of OauthClientCredentials. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?oauth_client_credentials:Oauth_client_credential.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

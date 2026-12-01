(** Schemas (part 10): see {!Gcloud_iam_v1}. *)

(** Type of the [allowedGrantTypes] member of {!Gcloud_iam_v1.Oauth_client.t}.

@canonical Gcloud_iam_v1.Oauth_client_allowed_grant_types_item *)
module Oauth_client_allowed_grant_types_item : sig
  type t =
    | GRANT_TYPE_UNSPECIFIED  (** Should not be used. *)
    | AUTHORIZATION_CODE_GRANT  (** Authorization code grant. *)
    | REFRESH_TOKEN_GRANT  (** Refresh token grant. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Immutable. The type of OauthClient. Either public or private. For private clients, the client secret can be managed using the dedicated OauthClientCredential resource.

@canonical Gcloud_iam_v1.Oauth_client_client_type *)
module Oauth_client_client_type : sig
  type t =
    | CLIENT_TYPE_UNSPECIFIED  (** Should not be used. *)
    | PUBLIC_CLIENT  (** Public client has no secret. *)
    | CONFIDENTIAL_CLIENT  (** Private client. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. The state of the OauthClient.

@canonical Gcloud_iam_v1.Oauth_client_state *)
module Oauth_client_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Default value. This value is unused. *)
    | ACTIVE  (** The OauthClient is active. *)
    | DELETED
        (** The OauthClient is soft-deleted. Soft-deleted OauthClient is permanently deleted after approximately 30 days unless restored via [UndeleteOauthClient]. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents an OauthClient. Used to access Google Cloud resources on behalf of a Workforce Identity Federation user by using OAuth 2.0 Protocol to obtain an access token from Google Cloud.

@canonical Gcloud_iam_v1.Oauth_client *)
module Oauth_client : sig
  type t = {
    allowed_grant_types : Oauth_client_allowed_grant_types_item.t list option;
        (** Optional. The list of OAuth grant types is allowed for the OauthClient. *)
    allowed_redirect_uris : string list option;
        (** Required. The list of redirect uris that is allowed to redirect back when authorization process is completed. *)
    allowed_scopes : string list option;
        (** Required. The list of scopes that the OauthClient is allowed to request during OAuth flows. The following scopes are supported: * [https://www.googleapis.com/auth/cloud-platform]: See, edit, configure, and delete your Google Cloud data and see the email address for your Google Account. *)
    client_id : string option;
        (** Output only. The system-generated OauthClient id. *)
    client_type : Oauth_client_client_type.t option;
        (** Immutable. The type of OauthClient. Either public or private. For private clients, the client secret can be managed using the dedicated OauthClientCredential resource. *)
    description : string option;
        (** Optional. A user-specified description of the OauthClient. Cannot exceed 256 characters. *)
    disabled : bool option;
        (** Optional. Whether the OauthClient is disabled. You cannot use a disabled OAuth client. *)
    display_name : string option;
        (** Optional. A user-specified display name of the OauthClient. Cannot exceed 32 characters. *)
    expire_time : string option;
        (** Output only. Time after which the OauthClient will be permanently purged and cannot be recovered. *)
    name : string option;
        (** Immutable. Identifier. The resource name of the OauthClient. Format:[projects/{project}/locations/{location}/oauthClients/{oauth_client}]. *)
    state : Oauth_client_state.t option;
        (** Output only. The state of the OauthClient. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?allowed_grant_types:Oauth_client_allowed_grant_types_item.t list ->
    ?allowed_redirect_uris:string list ->
    ?allowed_scopes:string list ->
    ?client_id:string ->
    ?client_type:Oauth_client_client_type.t ->
    ?description:string ->
    ?disabled:bool ->
    ?display_name:string ->
    ?expire_time:string ->
    ?name:string ->
    ?state:Oauth_client_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for ListOauthClients.

@canonical Gcloud_iam_v1.List_oauth_clients_response *)
module List_oauth_clients_response : sig
  type t = {
    next_page_token : string option;
        (** Optional. A token, which can be sent as [page_token] to retrieve the next page. If this field is omitted, there are no subsequent pages. *)
    oauth_clients : Oauth_client.t list option;  (** A list of OauthClients. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string -> ?oauth_clients:Oauth_client.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request message for UndeleteOauthClient.

@canonical Gcloud_iam_v1.Undelete_oauth_client_request *)
module Undelete_oauth_client_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

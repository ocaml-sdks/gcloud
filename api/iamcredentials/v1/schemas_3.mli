(** Schemas (part 3): see {!Gcloud_iamcredentials_v1}. *)

(** @canonical Gcloud_iamcredentials_v1.Generate_access_token_request *)
module Generate_access_token_request : sig
  type t = {
    delegates : string list option;
        (** The sequence of service accounts in a delegation chain. This field is required for {{:https://cloud.google.com/iam/help/credentials/delegated-request} delegated requests}. For {{:https://cloud.google.com/iam/help/credentials/direct-request} direct requests}, which are more common, do not specify this field. Each service account must be granted the [roles/iam.serviceAccountTokenCreator] role on its next service account in the chain. The last service account in the chain must be granted the [roles/iam.serviceAccountTokenCreator] role on the service account that is specified in the [name] field of the request. The delegates must have the following format: [projects/-/serviceAccounts/{ACCOUNT_EMAIL_OR_UNIQUEID}]. The [-] wildcard character is required; replacing it with a project ID is invalid. *)
    lifetime : string option;
        (** The desired lifetime duration of the access token in seconds. By default, the maximum allowed value is 1 hour. To set a lifetime of up to 12 hours, you can add the service account as an allowed value in an Organization Policy that enforces the [constraints/iam.allowServiceAccountCredentialLifetimeExtension] constraint. See detailed instructions at https://cloud.google.com/iam/help/credentials/lifetime If a value is not specified, the token's lifetime will be set to a default value of 1 hour. *)
    scope : string list option;
        (** Required. Code to identify the scopes to be included in the OAuth 2.0 access token. See https://developers.google.com/identity/protocols/googlescopes for more information. At least one value required. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?delegates:string list ->
    ?lifetime:string ->
    ?scope:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_iamcredentials_v1.Generate_access_token_response *)
module Generate_access_token_response : sig
  type t = {
    access_token : string option;  (** The OAuth 2.0 access token. *)
    expire_time : string option;
        (** Token expiration time. The expiration time is always set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?access_token:string -> ?expire_time:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_iamcredentials_v1.Generate_id_token_request *)
module Generate_id_token_request : sig
  type t = {
    audience : string option;
        (** Required. The audience for the token, such as the API or account that this token grants access to. *)
    delegates : string list option;
        (** The sequence of service accounts in a delegation chain. Each service account must be granted the [roles/iam.serviceAccountTokenCreator] role on its next service account in the chain. The last service account in the chain must be granted the [roles/iam.serviceAccountTokenCreator] role on the service account that is specified in the [name] field of the request. The delegates must have the following format: [projects/-/serviceAccounts/{ACCOUNT_EMAIL_OR_UNIQUEID}]. The [-] wildcard character is required; replacing it with a project ID is invalid. *)
    include_email : bool option;
        (** Include the service account email in the token. If set to [true], the token will contain [email] and [email_verified] claims. *)
    organization_number_included : bool option;
        (** Include the organization number of the service account in the token. If set to [true], the token will contain a [google.organization_number] claim. The value of the claim will be [null] if the service account isn't associated with an organization. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?audience:string ->
    ?delegates:string list ->
    ?include_email:bool ->
    ?organization_number_included:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_iamcredentials_v1.Generate_id_token_response *)
module Generate_id_token_response : sig
  type t = {
    token : string option;
        [@ocaml.doc
          "The OpenId Connect ID token. The token is a JSON Web Token (JWT) \
           that contains a payload with claims. See the \
           {{:https://tools.ietf.org/html/rfc7519} JSON Web Token spec} for \
           more information. Here is an example of a decoded JWT payload: [{ \
           \"iss\": \"https://accounts.google.com\", \"iat\": 1496953245, \
           \"exp\": 1496953245, \"aud\": \"https://www.example.com\", \"sub\": \
           \"107517467455664443765\", \"azp\": \"107517467455664443765\", \
           \"email\": \"my-iam-account@my-project.iam.gserviceaccount.com\", \
           \"email_verified\": true, \"google\": { \"organization_number\": \
           123456 } }]"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a list of allowed locations for given service account.

@canonical Gcloud_iamcredentials_v1.Service_account_allowed_locations *)
module Service_account_allowed_locations : sig
  type t = {
    encoded_locations : string option;
        (** Output only. The hex encoded bitmap of the trust boundary locations *)
    locations : string list option;
        [@ocaml.doc
          "Output only. The human readable trust boundary locations. For \
           example, \\[\"us-central1\", \"europe-west1\"\\]"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?encoded_locations:string -> ?locations:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_iamcredentials_v1.Sign_blob_request *)
module Sign_blob_request : sig
  type t = {
    delegates : string list option;
        (** The sequence of service accounts in a delegation chain. Each service account must be granted the [roles/iam.serviceAccountTokenCreator] role on its next service account in the chain. The last service account in the chain must be granted the [roles/iam.serviceAccountTokenCreator] role on the service account that is specified in the [name] field of the request. The delegates must have the following format: [projects/-/serviceAccounts/{ACCOUNT_EMAIL_OR_UNIQUEID}]. The [-] wildcard character is required; replacing it with a project ID is invalid. *)
    payload : string option;  (** Required. The bytes to sign. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?delegates:string list -> ?payload:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_iamcredentials_v1.Sign_blob_response *)
module Sign_blob_response : sig
  type t = {
    key_id : string option;
        (** The ID of the key used to sign the blob. The key used for signing will remain valid for at least 12 hours after the blob is signed. To verify the signature, you can retrieve the public key in several formats from the following endpoints: - RSA public key wrapped in an X.509 v3 certificate: [https://www.googleapis.com/service_accounts/v1/metadata/x509/{ACCOUNT_EMAIL}] - Raw key in JSON format: [https://www.googleapis.com/service_accounts/v1/metadata/raw/{ACCOUNT_EMAIL}] - JSON Web Key (JWK): [https://www.googleapis.com/service_accounts/v1/metadata/jwk/{ACCOUNT_EMAIL}] *)
    signed_blob : string option;
        (** The signature for the blob. Does not include the original blob. After the key pair referenced by the [key_id] response field expires, Google no longer exposes the public key that can be used to verify the blob. As a result, the receiver can no longer verify the signature. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key_id:string -> ?signed_blob:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_iamcredentials_v1.Sign_jwt_request *)
module Sign_jwt_request : sig
  type t = {
    delegates : string list option;
        (** The sequence of service accounts in a delegation chain. Each service account must be granted the [roles/iam.serviceAccountTokenCreator] role on its next service account in the chain. The last service account in the chain must be granted the [roles/iam.serviceAccountTokenCreator] role on the service account that is specified in the [name] field of the request. The delegates must have the following format: [projects/-/serviceAccounts/{ACCOUNT_EMAIL_OR_UNIQUEID}]. The [-] wildcard character is required; replacing it with a project ID is invalid. *)
    payload : string option;
        [@ocaml.doc
          "Required. The JWT payload to sign. Must be a serialized JSON object \
           that contains a JWT Claims Set. For example: [{\"sub\": \
           \"user@example.com\", \"iat\": 313435}] If the JWT Claims Set \
           contains an expiration time ([exp]) claim, it must be an integer \
           timestamp that is not in the past and no more than 12 hours in the \
           future."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?delegates:string list -> ?payload:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_iamcredentials_v1.Sign_jwt_response *)
module Sign_jwt_response : sig
  type t = {
    key_id : string option;
        (** The ID of the key used to sign the JWT. The key used for signing will remain valid for at least 12 hours after the JWT is signed. To verify the signature, you can retrieve the public key in several formats from the following endpoints: - RSA public key wrapped in an X.509 v3 certificate: [https://www.googleapis.com/service_accounts/v1/metadata/x509/{ACCOUNT_EMAIL}] - Raw key in JSON format: [https://www.googleapis.com/service_accounts/v1/metadata/raw/{ACCOUNT_EMAIL}] - JSON Web Key (JWK): [https://www.googleapis.com/service_accounts/v1/metadata/jwk/{ACCOUNT_EMAIL}] *)
    signed_jwt : string option;
        (** The signed JWT. Contains the automatically generated header; the client-supplied payload; and the signature, which is generated using the key referenced by the [kid] field in the header. After the key pair referenced by the [key_id] response field expires, Google no longer exposes the public key that can be used to verify the JWT. As a result, the receiver can no longer verify the signature. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key_id:string -> ?signed_jwt:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 21): see {!Gcloud_iam_v1}. *)

(** Which type of key and algorithm to use for the key. The default is currently a 2K RSA key. However this may change in the future.

@canonical Gcloud_iam_v1.Create_service_account_key_request_key_algorithm *)
module Create_service_account_key_request_key_algorithm : sig
  type t =
    | KEY_ALG_UNSPECIFIED  (** An unspecified key algorithm. *)
    | KEY_ALG_RSA_1024  (** 1k RSA Key. *)
    | KEY_ALG_RSA_2048  (** 2k RSA Key. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The output format of the private key. The default value is [TYPE_GOOGLE_CREDENTIALS_FILE], which is the Google Credentials File format.

@canonical Gcloud_iam_v1.Create_service_account_key_request_private_key_type *)
module Create_service_account_key_request_private_key_type : sig
  type t =
    | TYPE_UNSPECIFIED
        (** Unspecified. Equivalent to [TYPE_GOOGLE_CREDENTIALS_FILE]. *)
    | TYPE_PKCS12_FILE
        (** PKCS12 format. The password for the PKCS12 file is [notasecret]. For more information, see https://tools.ietf.org/html/rfc7292. *)
    | TYPE_GOOGLE_CREDENTIALS_FILE  (** Google Credentials File format. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The service account key create request.

@canonical Gcloud_iam_v1.Create_service_account_key_request *)
module Create_service_account_key_request : sig
  type t = {
    key_algorithm : Create_service_account_key_request_key_algorithm.t option;
        (** Which type of key and algorithm to use for the key. The default is currently a 2K RSA key. However this may change in the future. *)
    private_key_type :
      Create_service_account_key_request_private_key_type.t option;
        (** The output format of the private key. The default value is [TYPE_GOOGLE_CREDENTIALS_FILE], which is the Google Credentials File format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?key_algorithm:Create_service_account_key_request_key_algorithm.t ->
    ?private_key_type:Create_service_account_key_request_private_key_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The service account key disable request.

@canonical Gcloud_iam_v1.Disable_service_account_key_request *)
module Disable_service_account_key_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The service account key enable request.

@canonical Gcloud_iam_v1.Enable_service_account_key_request *)
module Enable_service_account_key_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The key for this extended status.

@canonical Gcloud_iam_v1.Extended_status_key *)
module Extended_status_key : sig
  type t =
    | SERVICE_ACCOUNT_KEY_EXTENDED_STATUS_KEY_UNSPECIFIED
        (** Unspecified extended status, should not be used. *)
    | SERVICE_ACCOUNT_KEY_EXTENDED_STATUS_KEY_EXPOSED
        (** This key has been detected as exposed. extended_status_value may contain information about the exposure (public GitHub repo, open internet, etc.) *)
    | SERVICE_ACCOUNT_KEY_EXTENDED_STATUS_KEY_COMPROMISE_DETECTED
        (** This key was implicated in a compromise or other attack. extended_status_value may contain information about the abuse perpetrated. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Extended status can store additional metadata. For example, for keys disabled due to their private key data being expoesed we may include a message with more information about the exposure.

@canonical Gcloud_iam_v1.Extended_status *)
module Extended_status : sig
  type t = {
    key : Extended_status_key.t option;
        (** The key for this extended status. *)
    value : string option;  (** The value for the extended status. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key:Extended_status_key.t -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. optional. If the key is disabled, it may have a DisableReason describing why it was disabled.

@canonical Gcloud_iam_v1.Service_account_key_disable_reason *)
module Service_account_key_disable_reason : sig
  type t =
    | SERVICE_ACCOUNT_KEY_DISABLE_REASON_UNSPECIFIED
        (** Unspecified disable reason *)
    | SERVICE_ACCOUNT_KEY_DISABLE_REASON_USER_INITIATED
        (** Disabled by the user *)
    | SERVICE_ACCOUNT_KEY_DISABLE_REASON_EXPOSED
        (** Google detected this Service Account external key's private key data as exposed, typically in a public repository on GitHub or similar. *)
    | SERVICE_ACCOUNT_KEY_DISABLE_REASON_COMPROMISE_DETECTED
        (** This service account external key was detected as compromised and used by an attacker. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the algorithm (and possibly key size) for the key.

@canonical Gcloud_iam_v1.Service_account_key_key_algorithm *)
module Service_account_key_key_algorithm : sig
  type t =
    | KEY_ALG_UNSPECIFIED  (** An unspecified key algorithm. *)
    | KEY_ALG_RSA_1024  (** 1k RSA Key. *)
    | KEY_ALG_RSA_2048  (** 2k RSA Key. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The key origin.

@canonical Gcloud_iam_v1.Service_account_key_key_origin *)
module Service_account_key_key_origin : sig
  type t =
    | ORIGIN_UNSPECIFIED  (** Unspecified key origin. *)
    | USER_PROVIDED  (** Key is provided by user. *)
    | GOOGLE_PROVIDED  (** Key is provided by Google. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The key type.

@canonical Gcloud_iam_v1.Service_account_key_key_type *)
module Service_account_key_key_type : sig
  type t =
    | KEY_TYPE_UNSPECIFIED
        (** Unspecified key type. The presence of this in the message will immediately result in an error. *)
    | USER_MANAGED  (** User-managed keys (managed and rotated by the user). *)
    | SYSTEM_MANAGED
        (** System-managed keys (managed and rotated by Google). *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The output format for the private key. Only provided in [CreateServiceAccountKey] responses, not in [GetServiceAccountKey] or [ListServiceAccountKey] responses. Google never exposes system-managed private keys, and never retains user-managed private keys.

@canonical Gcloud_iam_v1.Service_account_key_private_key_type *)
module Service_account_key_private_key_type : sig
  type t =
    | TYPE_UNSPECIFIED
        (** Unspecified. Equivalent to [TYPE_GOOGLE_CREDENTIALS_FILE]. *)
    | TYPE_PKCS12_FILE
        (** PKCS12 format. The password for the PKCS12 file is [notasecret]. For more information, see https://tools.ietf.org/html/rfc7292. *)
    | TYPE_GOOGLE_CREDENTIALS_FILE  (** Google Credentials File format. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a service account key. A service account has two sets of key-pairs: user-managed and system-managed. System-managed keys are also called {e Google-owned and managed keys}. User-managed key-pairs can be created and deleted by users. Users are responsible for rotating these keys periodically to ensure security of their service accounts. Users retain the private key of these key-pairs, and Google retains ONLY the public key. System-managed keys that are actively used for signing are rotated regularly according to {{:https://docs.cloud.google.com/iam/docs/key-rotation#timing} security best practices}. The rotation process is probabilistic, and usage of the new key will gradually ramp up and down over the key's lifetime. If you cache the public key set for a service account, we recommend that you update the cache every 15 minutes. User-managed keys can be added and removed at any time, so it is important to update the cache frequently. For Google-managed keys, Google will publish a key at least 6 hours before it is first used for signing and will keep publishing it for at least 6 hours after it was last used for signing. Public keys for all service accounts are also published at the OAuth2 Service Account API.

@canonical Gcloud_iam_v1.Service_account_key *)
module Service_account_key : sig
  type t = {
    disable_reason : Service_account_key_disable_reason.t option;
        (** Output only. optional. If the key is disabled, it may have a DisableReason describing why it was disabled. *)
    disabled : bool option;  (** The key status. *)
    extended_status : Extended_status.t list option;
        (** Output only. Extended Status provides permanent information about a service account key. For example, if this key was detected as exposed or compromised, that information will remain for the lifetime of the key in the extended_status. *)
    key_algorithm : Service_account_key_key_algorithm.t option;
        (** Specifies the algorithm (and possibly key size) for the key. *)
    key_origin : Service_account_key_key_origin.t option;
        (** The key origin. *)
    key_type : Service_account_key_key_type.t option;  (** The key type. *)
    name : string option;
        (** The resource name of the service account key in the following format [projects/{PROJECT_ID}/serviceAccounts/{ACCOUNT}/keys/{key}]. *)
    private_key_data : string option;
        (** The private key data. Only provided in [CreateServiceAccountKey] responses. Make sure to keep the private key data secure because it allows for the assertion of the service account identity. When base64 decoded, the private key data can be used to authenticate with Google API client libraries and with gcloud auth activate-service-account. *)
    private_key_type : Service_account_key_private_key_type.t option;
        (** The output format for the private key. Only provided in [CreateServiceAccountKey] responses, not in [GetServiceAccountKey] or [ListServiceAccountKey] responses. Google never exposes system-managed private keys, and never retains user-managed private keys. *)
    public_key_data : string option;
        (** The public key data. Only provided in [GetServiceAccountKey] responses. *)
    valid_after_time : string option;
        (** The key can be used after this timestamp. *)
    valid_before_time : string option;
        (** The key can be used before this timestamp. For system-managed key pairs, this timestamp is the end time for the private key signing operation. The public key could still be used for verification for a few hours after this time. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disable_reason:Service_account_key_disable_reason.t ->
    ?disabled:bool ->
    ?extended_status:Extended_status.t list ->
    ?key_algorithm:Service_account_key_key_algorithm.t ->
    ?key_origin:Service_account_key_key_origin.t ->
    ?key_type:Service_account_key_key_type.t ->
    ?name:string ->
    ?private_key_data:string ->
    ?private_key_type:Service_account_key_private_key_type.t ->
    ?public_key_data:string ->
    ?valid_after_time:string ->
    ?valid_before_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The service account keys list response.

@canonical Gcloud_iam_v1.List_service_account_keys_response *)
module List_service_account_keys_response : sig
  type t = {
    keys : Service_account_key.t list option;
        (** The public keys for the service account. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?keys:Service_account_key.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The service account key upload request.

@canonical Gcloud_iam_v1.Upload_service_account_key_request *)
module Upload_service_account_key_request : sig
  type t = {
    public_key_data : string option;
        (** The public key to associate with the service account. Must be an RSA public key that is wrapped in an X.509 v3 certificate. Include the first line, [-----BEGIN CERTIFICATE-----], and the last line, [-----END CERTIFICATE-----]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?public_key_data:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

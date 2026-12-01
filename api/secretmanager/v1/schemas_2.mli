(** Schemas (part 2): see {!Gcloud_secretmanager_v1}. *)

(** A secret payload resource in the Secret Manager API. This contains the sensitive secret payload that is associated with a SecretVersion.

@canonical Gcloud_secretmanager_v1.Secret_payload *)
module Secret_payload : sig
  type t = {
    data : string option;  (** The secret data. Must be no larger than 64KiB. *)
    data_crc32c : int64 option;
        (** Optional. If specified, SecretManagerService will verify the integrity of the received data on SecretManagerService.AddSecretVersion calls using the crc32c checksum and store it to include in future SecretManagerService.AccessSecretVersion responses. If a checksum is not provided in the SecretManagerService.AddSecretVersion request, the SecretManagerService will generate and store one for you. The CRC32C value is encoded as a Int64 for compatibility, and can be safely downconverted to uint32 in languages that support this type. https://cloud.google.com/apis/design/design_patterns#integer_types *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?data:string -> ?data_crc32c:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Describes the status of customer-managed encryption.

@canonical Gcloud_secretmanager_v1.Customer_managed_encryption_status *)
module Customer_managed_encryption_status : sig
  type t = {
    kms_key_version_name : string option;
        (** Required. The resource name of the Cloud KMS CryptoKeyVersion used to encrypt the secret payload, in the following format: [projects/*/locations/*/keyRings/*/cryptoKeys/*/versions/*]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?kms_key_version_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The replication status of a SecretVersion using automatic replication. Only populated if the parent Secret has an automatic replication policy.

@canonical Gcloud_secretmanager_v1.Automatic_status *)
module Automatic_status : sig
  type t = {
    customer_managed_encryption : Customer_managed_encryption_status.t option;
        (** Output only. The customer-managed encryption status of the SecretVersion. Only populated if customer-managed encryption is used. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?customer_managed_encryption:Customer_managed_encryption_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Describes the status of a user-managed replica for the SecretVersion.

@canonical Gcloud_secretmanager_v1.Replica_status *)
module Replica_status : sig
  type t = {
    customer_managed_encryption : Customer_managed_encryption_status.t option;
        (** Output only. The customer-managed encryption status of the SecretVersion. Only populated if customer-managed encryption is used. *)
    location : string option;
        [@ocaml.doc
          "Output only. The canonical ID of the replica location. For example: \
           [\"us-east1\"]."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?customer_managed_encryption:Customer_managed_encryption_status.t ->
    ?location:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The replication status of a SecretVersion using user-managed replication. Only populated if the parent Secret has a user-managed replication policy.

@canonical Gcloud_secretmanager_v1.User_managed_status *)
module User_managed_status : sig
  type t = {
    replicas : Replica_status.t list option;
        (** Output only. The list of replica statuses for the SecretVersion. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?replicas:Replica_status.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The replication status of a SecretVersion.

@canonical Gcloud_secretmanager_v1.Replication_status *)
module Replication_status : sig
  type t = {
    automatic : Automatic_status.t option;
        (** Describes the replication status of a SecretVersion with automatic replication. Only populated if the parent Secret has an automatic replication policy. *)
    user_managed : User_managed_status.t option;
        (** Describes the replication status of a SecretVersion with user-managed replication. Only populated if the parent Secret has a user-managed replication policy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?automatic:Automatic_status.t ->
    ?user_managed:User_managed_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The current state of the SecretVersion.

@canonical Gcloud_secretmanager_v1.Secret_version_state *)
module Secret_version_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Not specified. This value is unused and invalid. *)
    | ENABLED  (** The SecretVersion may be accessed. *)
    | DISABLED
        (** The SecretVersion may not be accessed, but the secret data is still available and can be placed back into the ENABLED state. *)
    | DESTROYED
        (** The SecretVersion is destroyed and the secret data is no longer stored. A version may not leave this state once entered. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A secret version resource in the Secret Manager API.

@canonical Gcloud_secretmanager_v1.Secret_version *)
module Secret_version : sig
  type t = {
    client_specified_payload_checksum : bool option;
        (** Output only. True if payload checksum specified in SecretPayload object has been received by SecretManagerService on SecretManagerService.AddSecretVersion. *)
    create_time : string option;
        (** Output only. The time at which the SecretVersion was created. *)
    customer_managed_encryption : Customer_managed_encryption_status.t option;
        (** Output only. The customer-managed encryption status of the SecretVersion. Only populated if customer-managed encryption is used and Secret is a regionalized secret. *)
    destroy_time : string option;
        (** Output only. The time this SecretVersion was destroyed. Only present if state is DESTROYED. *)
    etag : string option;
        (** Output only. Etag of the currently stored SecretVersion. *)
    name : string option;
        (** Output only. The resource name of the SecretVersion in the format [projects/*/secrets/*/versions/*]. SecretVersion IDs in a Secret start at 1 and are incremented for each subsequent version of the secret. *)
    replication_status : Replication_status.t option;
        (** The replication status of the SecretVersion. *)
    scheduled_destroy_time : string option;
        (** Optional. Output only. Scheduled destroy time for secret version. This is a part of the Delayed secret version destroy feature. For a Secret with a valid version destroy TTL, when a secert version is destroyed, version is moved to disabled state and it is scheduled for destruction Version is destroyed only after the scheduled_destroy_time. *)
    state : Secret_version_state.t option;
        (** Output only. The current state of the SecretVersion. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?client_specified_payload_checksum:bool ->
    ?create_time:string ->
    ?customer_managed_encryption:Customer_managed_encryption_status.t ->
    ?destroy_time:string ->
    ?etag:string ->
    ?name:string ->
    ?replication_status:Replication_status.t ->
    ?scheduled_destroy_time:string ->
    ?state:Secret_version_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 162): see {!Gcloud_compute_v1}. *)

(** Type of the [sourceImageEncryptionKey] member of {!Gcloud_compute_v1.Attached_disk_initialize_params.t}.

@canonical Gcloud_compute_v1.Customer_encryption_key *)
module Customer_encryption_key : sig
  type t = {
    kms_key_name : string option;
        [@ocaml.doc
          "The name of the encryption key that is stored in Google Cloud KMS. \
           For example:\n\n\
           \"kmsKeyName\": \
           \"projects/kms_project_id/locations/region/keyRings/ \
           key_region/cryptoKeys/key\n\n\
           The fully-qualifed key name may be returned for resource GET \
           requests. For example:\n\n\
           \"kmsKeyName\": \
           \"projects/kms_project_id/locations/region/keyRings/ \
           key_region/cryptoKeys/key /cryptoKeyVersions/1"]
    kms_key_service_account : string option;
        [@ocaml.doc
          "The service account being used for the encryption request for the \
           given KMS key. If absent, the Compute Engine default service \
           account is used. For example:\n\n\
           \"kmsKeyServiceAccount\": \
           \"name\\@project_id.iam.gserviceaccount.com/"]
    raw_key : string option;
        [@ocaml.doc
          "\\[DEPRECATED\\] CSEK is no longer supported. Use CMEK instead. \
           Specifies a 256-bit customer-supplied encryption key, encoded in \
           RFC 4648 base64 to either encrypt or decrypt this resource. You can \
           provide either the rawKey or thersaEncryptedKey. For example:\n\n\
           \"rawKey\": \"SGVsbG8gZnJvbSBHb29nbGUgQ2xvdWQgUGxhdGZvcm0=\"\n\n\
           {b Deprecated.}"]
    rsa_encrypted_key : string option;
        [@ocaml.doc
          "\\[DEPRECATED\\] CSEK is no longer supported. Use CMEK instead. \
           Specifies an RFC 4648 base64 encoded, RSA-wrapped 2048-bit \
           customer-supplied encryption key to either encrypt or decrypt this \
           resource. You can provide either the rawKey or thersaEncryptedKey. \
           For example:\n\n\
           \"rsaEncryptedKey\": \
           \"ieCx/NcW06PcT7Ep1X6LUTc/hLvUDYyzSZPPVCVPTVEohpeHASqC8uw5TzyO9U+Fka9JFH \
           z0mBibXUInrC/jEk014kCK/NPjYgEMOyssZ4ZINPKxlUh2zn1bV+MCaTICrdmuSBTWlUUiFoD \
           D6PYznLwh8ZNdaheCeZ8ewEXgFQ8V+sDroLaN3Xs3MDTXQEMMoNUXMCZEIpg9Vtp9x2oe==\"\n\n\
           The key must meet the following requirements before you can provide \
           it to Compute Engine:\n\n\
           {ol\n\
           {- The key is wrapped using a RSA public key certificate provided \
           by Google.}\n\
           {- After being wrapped, the key must be encoded in RFC 4648 base64 \
           encoding.}}\n\n\
           Gets the RSA public key certificate provided by Google at:\n\n\
           https://cloud-certs.storage.googleapis.com/google-cloud-csek-ingress.pem\n\n\
           {b Deprecated.}"]
    sha256 : string option;
        (** \[DEPRECATED\] CSEK is no longer supported. Use CMEK instead. \[Output only\] TheRFC 4648 base64 encoded SHA-256 hash of the customer-supplied encryption key that protects this resource.

{b Deprecated.} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?kms_key_name:string ->
    ?kms_key_service_account:string ->
    ?raw_key:string ->
    ?rsa_encrypted_key:string ->
    ?sha256:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The ID of a supported feature. To add multiple values, use commas to separate values. Set to one or more of the following values:

{ul
{- VIRTIO_SCSI_MULTIQUEUE}
{- WINDOWS}
{- MULTI_IP_SUBNET}
{- UEFI_COMPATIBLE}
{- GVNIC}
{- SEV_CAPABLE}
{- SUSPEND_RESUME_COMPATIBLE}
{- SEV_LIVE_MIGRATABLE_V2}
{- SEV_SNP_CAPABLE}
{- TDX_CAPABLE}
{- IDPF}
{- SNP_SVSM_CAPABLE}
{- CCA_CAPABLE}
{- SUSPEND_SAFE_FPR}}

For more information, see Enabling guest operating system features.

@canonical Gcloud_compute_v1.Guest_os_feature_type *)
module Guest_os_feature_type : sig
  type t =
    | BARE_METAL_LINUX_COMPATIBLE
    | BMSAI_CAPABLE
        (** Indicates the guest OS is capable of Bare Metal Secure AI (BMSAI) confidential computing. *)
    | CCA_CAPABLE
    | FEATURE_TYPE_UNSPECIFIED
    | GVNIC
    | IDPF
    | MULTI_IP_SUBNET
    | SECURE_BOOT
    | SEV_CAPABLE
    | SEV_LIVE_MIGRATABLE
    | SEV_LIVE_MIGRATABLE_V2
    | SEV_SNP_CAPABLE
    | SNP_SVSM_CAPABLE
    | SUSPEND_SAFE_FPR
        (** Indicates the guest OS is safe for free page reporting (FPR) during suspend. *)
    | TDX_CAPABLE
    | UEFI_COMPATIBLE
    | VIRTIO_SCSI_MULTIQUEUE
    | WINDOWS
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Guest OS features.

@canonical Gcloud_compute_v1.Guest_os_feature *)
module Guest_os_feature : sig
  type t = {
    type_ : Guest_os_feature_type.t option;
        (** The ID of a supported feature. To add multiple values, use commas to separate values. Set to one or more of the following values:

{ul
{- VIRTIO_SCSI_MULTIQUEUE}
{- WINDOWS}
{- MULTI_IP_SUBNET}
{- UEFI_COMPATIBLE}
{- GVNIC}
{- SEV_CAPABLE}
{- SUSPEND_RESUME_COMPATIBLE}
{- SEV_LIVE_MIGRATABLE_V2}
{- SEV_SNP_CAPABLE}
{- TDX_CAPABLE}
{- IDPF}
{- SNP_SVSM_CAPABLE}
{- CCA_CAPABLE}
{- SUSPEND_SAFE_FPR}}

For more information, see Enabling guest operating system features. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?type_:Guest_os_feature_type.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

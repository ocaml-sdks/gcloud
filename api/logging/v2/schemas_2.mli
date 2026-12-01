(** Schemas (part 2): see {!Gcloud_logging_v2}. *)

(**/**)

module Log_exclusion = Schemas_1.Log_exclusion

(**/**)

(** Required. Determines the behavior to apply to the built-in _Default sink inclusion filter.Exclusions are always appended, as built-in _Default sinks have no exclusions.

@canonical Gcloud_logging_v2.Default_sink_config_mode *)
module Default_sink_config_mode : sig
  type t =
    | FILTER_WRITE_MODE_UNSPECIFIED
        (** The filter's write mode is unspecified. This mode must not be used. *)
    | APPEND
        (** The contents of filter will be appended to the built-in _Default sink filter. Using the append mode with an empty filter will keep the sink inclusion filter unchanged. *)
    | OVERWRITE
        (** The contents of filter will overwrite the built-in _Default sink filter. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Describes the custom _Default sink configuration that is used to override the built-in _Default sink configuration in newly created resource containers, such as projects or folders.

@canonical Gcloud_logging_v2.Default_sink_config *)
module Default_sink_config : sig
  type t = {
    exclusions : Log_exclusion.t list option;
        (** Optional. Specifies the set of exclusions to be added to the _Default sink in newly created resource containers. *)
    filter : string option;
        [@ocaml.doc
          "Optional. An advanced logs filter \
           (https://docs.cloud.google.com/logging/docs/view/building-queries#queries-by-expression). \
           The only exported log entries are those that are in the resource \
           owning the sink and that match the filter.For \
           example:logName=\"projects/\\[PROJECT_ID\\]/logs/\\[LOG_ID\\]\" AND \
           severity>=ERRORTo match all logs, don't add exclusions and use the \
           following line as the value of filter:logName:*Cannot be empty or \
           unset when the value of mode is OVERWRITE."]
    mode : Default_sink_config_mode.t option;
        (** Required. Determines the behavior to apply to the built-in _Default sink inclusion filter.Exclusions are always appended, as built-in _Default sinks have no exclusions. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?exclusions:Log_exclusion.t list ->
    ?filter:string ->
    ?mode:Default_sink_config_mode.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Describes the settings associated with a project, folder, organization, or billing account.

@canonical Gcloud_logging_v2.Settings *)
module Settings : sig
  type t = {
    default_sink_config : Default_sink_config.t option;
        (** Optional. Overrides the built-in configuration for _Default sink. *)
    disable_default_sink : bool option;
        (** Optional. If set to true, the _Default sink in newly created projects and folders will created in a disabled state. This can be used to automatically disable log storage if there is already an aggregated sink configured in the hierarchy. The _Default sink can be re-enabled manually if needed. *)
    kms_key_name : string option;
        [@ocaml.doc
          "Optional. The resource name for the configured Cloud KMS key.KMS \
           key name format: \
           \"projects/\\[PROJECT_ID\\]/locations/\\[LOCATION\\]/keyRings/\\[KEYRING\\]/cryptoKeys/\\[KEY\\]\" \
           For \
           example:\"projects/my-project/locations/us-central1/keyRings/my-ring/cryptoKeys/my-key\"To \
           enable CMEK, set this field to a valid kms_key_name for which the \
           associated service account has the required \
           roles/cloudkms.cryptoKeyEncrypterDecrypter role assigned for the \
           key.The Cloud KMS key used by the Log Router can be updated by \
           changing the kms_key_name to a new valid key name.To disable CMEK \
           for the Log Router, set this field to an empty string.See Configure \
           CMEK for Cloud Logging \
           (https://docs.cloud.google.com/logging/docs/routing/managed-encryption) \
           for more information."]
    kms_service_account_id : string option;
        (** Output only. The service account that will be used by the Log Router to access your Cloud KMS key.Before enabling CMEK, you must first assign the role roles/cloudkms.cryptoKeyEncrypterDecrypter to the service account that will be used to access your Cloud KMS key. Use GetSettings to obtain the service account ID.See Configure CMEK for Cloud Logging (https://docs.cloud.google.com/logging/docs/routing/managed-encryption) for more information. *)
    logging_service_account_id : string option;
        (** Output only. The service account for the given resource container, such as project or folder. Log sinks use this service account as their writer_identity if no custom service account is provided in the request when calling the create sink method. *)
    name : string option;
        (** Output only. The resource name of the settings. *)
    storage_location : string option;
        (** Optional. The storage location for the _Default and _Required log buckets of newly created projects and folders, unless the storage location is explicitly provided.Example value: europe-west1.Note: this setting does not affect the location of resources where a location is explicitly provided when created, such as custom log buckets. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?default_sink_config:Default_sink_config.t ->
    ?disable_default_sink:bool ->
    ?kms_key_name:string ->
    ?kms_service_account_id:string ->
    ?logging_service_account_id:string ->
    ?name:string ->
    ?storage_location:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

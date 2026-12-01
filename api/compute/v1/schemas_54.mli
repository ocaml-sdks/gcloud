(** Schemas (part 54): see {!Gcloud_compute_v1}. *)

(**/**)

module Operation = Schemas_7.Operation

(**/**)

(** Customer-settable bundle type.

@canonical Gcloud_compute_v1.Global_frontend_settings_schema_bundle_type *)
module Global_frontend_settings_schema_bundle_type : sig
  type t =
    | BUNDLE_TYPE_UNSPECIFIED  (** Bundling is not active. *)
    | GLOBAL_FRONT_END  (** Standard Global Frontend bundle. *)
    | INDIVIDUAL  (** Ala Carte mode. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents the Global Frontend Bundle settings for a single project.

@canonical Gcloud_compute_v1.Global_frontend_settings_schema *)
module Global_frontend_settings_schema : sig
  type t = {
    bundle_type : Global_frontend_settings_schema_bundle_type.t option;
        (** Customer-settable bundle type. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp in RFC3339 text format. *)
    description : string option;
        (** Output only. \[Output Only\] An optional description of this resource. *)
    etag : string option;  (** Output only. For optimistic locking. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    name : string option;
        (** Output only. OUTPUT_ONLY fields \[Output Only\] Name of the resource. Must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bundle_type:Global_frontend_settings_schema_bundle_type.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?etag:string ->
    ?id:int64 ->
    ?name:string ->
    ?self_link:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response to an UpdateGlobalFrontendSettingsRequest.

@canonical Gcloud_compute_v1.Global_frontend_settings_patch_response *)
module Global_frontend_settings_patch_response : sig
  type t = {
    operation : Operation.t option;
        (** The Operation resource for this long-running operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?operation:Operation.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 51): see {!Gcloud_compute_v1}. *)

(** Config for each project in the share settings.

@canonical Gcloud_compute_v1.Share_settings_project_config *)
module Share_settings_project_config : sig
  type t = {
    project_id : string option;
        (** The project ID, should be same as the key of this project config in the parent map. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?project_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of sharing for this shared-reservation

@canonical Gcloud_compute_v1.Share_settings_share_type *)
module Share_settings_share_type : sig
  type t =
    | LOCAL  (** Default value. *)
    | ORGANIZATION  (** Shared-reservation is open to entire Organization *)
    | SHARE_TYPE_UNSPECIFIED  (** Default value. This value is unused. *)
    | SPECIFIC_PROJECTS  (** Shared-reservation is open to specific projects *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The share setting for reservations and sole tenancy node groups.

@canonical Gcloud_compute_v1.Share_settings *)
module Share_settings : sig
  type t = {
    project_map :
      Share_settings_project_config.t Gcloud_runtime.String_map.t option;
        (** A map of project id and project config. This is only valid when share_type's value is SPECIFIC_PROJECTS. *)
    share_type : Share_settings_share_type.t option;
        (** Type of sharing for this shared-reservation *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?project_map:Share_settings_project_config.t Gcloud_runtime.String_map.t ->
    ?share_type:Share_settings_share_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

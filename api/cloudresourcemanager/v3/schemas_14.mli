(** Schemas (part 14): see {!Gcloud_cloudresourcemanager_v3}. *)

(** Output only. The lifecycle state of the CapabilityConfig.

@canonical Gcloud_cloudresourcemanager_v3.Capability_config_state *)
module Capability_config_state : sig
  type t =
    | STATE_UNSPECIFIED  (** Unspecified state. *)
    | ACTIVE
        (** CapabilityConfig is operational, and the management project is fully active. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [types] member of {!Gcloud_cloudresourcemanager_v3.Capability_config.t}.

@canonical Gcloud_cloudresourcemanager_v3.Capability_config_types_item *)
module Capability_config_types_item : sig
  type t =
    | TYPE_UNSPECIFIED  (** Unspecified type. *)
    | APP_MANAGEMENT  (** For AppHub applications. *)
    | AGENT_MANAGEMENT  (** For Agent Registry. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A CapabilityConfig allows managing experiences like applications and agents on a logical administrative perimeter of Projects (Boundary).

@canonical Gcloud_cloudresourcemanager_v3.Capability_config *)
module Capability_config : sig
  type t = {
    boundaries : string list option;
        (** Optional. The list of Boundaries associated with this CapabilityConfig. Format: [organizations/{organization}/boundaries/{boundary}] or, [folders/{folder}/boundaries/{boundary}] or, [projects/{project}/boundaries/{boundary}] *)
    create_time : string option;
        (** Output only. The creation time of the CapabilityConfig. *)
    display_name : string option;
        (** Optional. Human-readable non-unique display name of the CapabilityConfig. When present it must be between 4 to 30 characters. Allowed characters are: lowercase and uppercase letters, numbers, hyphen, single-quote, double-quote, space, and exclamation point. Example: [My CapabilityConfig] *)
    etag : string option;
        (** This checksum is computed by the server based on the value of other fields, and may be sent on update and delete requests to ensure the client has an up-to-date value before proceeding. *)
    management_project : string option;
        (** Optional. Immutable. The Management Project associated with this CapabilityConfig. If not provided during creation, a management project will be automatically created. Cannot be modified after creation. Format: [projects/{project_number}] Example: [projects/123456789012] *)
    name : string option;
        (** Identifier. The unique resource name of the CapabilityConfig. Format: [organizations/{organization}/capabilityConfigs/{capabilityConfig}] or, [folders/{folder}/capabilityConfigs/{capabilityConfig}] or, [projects/{project}/capabilityConfigs/{capabilityConfig}] *)
    state : Capability_config_state.t option;
        (** Output only. The lifecycle state of the CapabilityConfig. *)
    types : Capability_config_types_item.t list option;
        (** Required. The CapabilityConfig types. *)
    update_time : string option;
        (** Output only. The most recent time this CapabilityConfig was modified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?boundaries:string list ->
    ?create_time:string ->
    ?display_name:string ->
    ?etag:string ->
    ?management_project:string ->
    ?name:string ->
    ?state:Capability_config_state.t ->
    ?types:Capability_config_types_item.t list ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A page of the response received from the ListCapabilityConfigs method. A paginated response where more pages are available has [next_page_token] set. This token can be used in a subsequent request to retrieve the next page. NOTE: A response may contain fewer elements than the request [page_size] and still have a [next_page_token].

@canonical Gcloud_cloudresourcemanager_v3.List_capability_configs_response *)
module List_capability_configs_response : sig
  type t = {
    capability_configs : Capability_config.t list option;
        (** The list of CapabilityConfigs under the parent. This list can be paginated. *)
    next_page_token : string option;
        (** Pagination token. If the result set is too large to fit in a single response, this token is returned. It encodes the position of the current result cursor. Feeding this value into a new list request with the [page_token] parameter gives the next page of the results. When [next_page_token] is not filled in, there is no next page and the list returned is the last page in the result set. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?capability_configs:Capability_config.t list ->
    ?next_page_token:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

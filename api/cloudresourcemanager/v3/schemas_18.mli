(** Schemas (part 18): see {!Gcloud_cloudresourcemanager_v3}. *)

(** Output only. The organization's current lifecycle state.

@canonical Gcloud_cloudresourcemanager_v3.Organization_state *)
module Organization_state : sig
  type t =
    | STATE_UNSPECIFIED
        (** Unspecified state. This is only useful for distinguishing unset values. *)
    | ACTIVE  (** The normal and active state. *)
    | DELETE_REQUESTED
        (** The organization has been marked for deletion by the user. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The root node in the resource hierarchy to which a particular entity's (a company, for example) resources belong.

@canonical Gcloud_cloudresourcemanager_v3.Organization *)
module Organization : sig
  type t = {
    create_time : string option;
        (** Output only. Timestamp when the Organization was created. *)
    delete_time : string option;
        (** Output only. Timestamp when the Organization was requested for deletion. *)
    directory_customer_id : string option;
        (** Immutable. The G Suite / Workspace customer id used in the Directory API. *)
    display_name : string option;
        [@ocaml.doc
          "Output only. A human-readable string that refers to the \
           organization in the Google Cloud Console. This string is set by the \
           server and cannot be changed. The string will be set to the primary \
           domain (for example, \"google.com\") of the Google Workspace \
           customer that owns the organization."]
    etag : string option;
        (** Output only. A checksum computed by the server based on the current value of the Organization resource. This may be sent on update and delete requests to ensure the client has an up-to-date value before proceeding. *)
    name : string option;
        [@ocaml.doc
          "Output only. The resource name of the organization. This is the \
           organization's relative path in the API. Its format is \
           \"organizations/\\[organization_id\\]\". For example, \
           \"organizations/1234\"."]
    state : Organization_state.t option;
        (** Output only. The organization's current lifecycle state. *)
    update_time : string option;
        (** Output only. Timestamp when the Organization was last modified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_time:string ->
    ?delete_time:string ->
    ?directory_customer_id:string ->
    ?display_name:string ->
    ?etag:string ->
    ?name:string ->
    ?state:Organization_state.t ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response returned from the [SearchOrganizations] method.

@canonical Gcloud_cloudresourcemanager_v3.Search_organizations_response *)
module Search_organizations_response : sig
  type t = {
    next_page_token : string option;
        (** A pagination token to be used to retrieve the next page of results. If the result is too large to fit within the page size specified in the request, this field will be set with a token that can be used to fetch the next page of results. If this field is empty, it indicates that this response contains the last page of results. *)
    organizations : Organization.t list option;
        (** The list of Organizations that matched the search query, possibly paginated. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string -> ?organizations:Organization.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

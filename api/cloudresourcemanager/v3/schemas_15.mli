(** Schemas (part 15): see {!Gcloud_cloudresourcemanager_v3}. *)

(** A generic empty message that you can re-use to avoid defining duplicated empty messages in your APIs. A typical example is to use it as the request or the response type of an API method. For instance: service Foo \{ rpc Bar(google.protobuf.Empty) returns (google.protobuf.Empty); \}

@canonical Gcloud_cloudresourcemanager_v3.Empty *)
module Empty : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A Lien represents an encumbrance on the actions that can be performed on a resource.

@canonical Gcloud_cloudresourcemanager_v3.Lien *)
module Lien : sig
  type t = {
    create_time : string option;  (** The creation time of this Lien. *)
    name : string option;
        (** A system-generated unique identifier for this Lien. Example: [liens/1234abcd] *)
    origin : string option;
        (** A stable, user-visible/meaningful string identifying the origin of the Lien, intended to be inspected programmatically. Maximum length of 200 characters. Example: 'compute.googleapis.com' *)
    parent : string option;
        (** A reference to the resource this Lien is attached to. The server will validate the parent against those for which Liens are supported. Example: [projects/1234] *)
    reason : string option;
        (** Concise user-visible strings indicating why an action cannot be performed on a resource. Maximum length of 200 characters. Example: 'Holds production API key' *)
    restrictions : string list option;
        (** The types of operations which should be blocked as a result of this Lien. Each value should correspond to an IAM permission. The server will validate the permissions against those for which Liens are supported. An empty list is meaningless and will be rejected. Example: \['resourcemanager.projects.delete'\] *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?create_time:string ->
    ?name:string ->
    ?origin:string ->
    ?parent:string ->
    ?reason:string ->
    ?restrictions:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response message for Liens.ListLiens.

@canonical Gcloud_cloudresourcemanager_v3.List_liens_response *)
module List_liens_response : sig
  type t = {
    liens : Lien.t list option;  (** A list of Liens. *)
    next_page_token : string option;
        (** Token to retrieve the next page of results, or empty if there are no more results in the list. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?liens:Lien.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

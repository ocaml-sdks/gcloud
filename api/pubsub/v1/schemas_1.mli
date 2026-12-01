(** Schemas (part 1): see {!Gcloud_pubsub_v1}. *)

(** Configuration specific to compiled Protocol Buffer schemas.

@canonical Gcloud_pubsub_v1.Compiled_proto_schema *)
module Compiled_proto_schema : sig
  type t = {
    compiled_bytes : string option;
        (** Required. The compiled FileDescriptorSet binary. *)
    root_message : string option;
        (** Required. The name of the root message type in the schema. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?compiled_bytes:string -> ?root_message:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The type of the schema definition.

@canonical Gcloud_pubsub_v1.Schema_type *)
module Schema_type : sig
  type t =
    | TYPE_UNSPECIFIED  (** Default value. This value is unused. *)
    | PROTOCOL_BUFFER  (** A Protocol Buffer schema definition. *)
    | AVRO  (** An Avro schema definition. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A schema resource.

@canonical Gcloud_pubsub_v1.Schema *)
module Schema : sig
  type t = {
    compiled_proto_schema : Compiled_proto_schema.t option;
        (** Optional. Configuration for a schema provided as a pre-compiled Protocol Buffer FileDescriptorSet. The [type] field above must be set to PROTOCOL_BUFFER. *)
    definition : string option;
        (** The definition of the schema. This should contain a string representing the full definition of the schema that is a valid schema definition of the type specified in [type]. *)
    name : string option;
        (** Required. Name of the schema. Format is [projects/{project}/schemas/{schema}]. *)
    revision_create_time : string option;
        (** Output only. The timestamp that the revision was created. *)
    revision_id : string option;
        (** Output only. Immutable. The revision ID of the schema. *)
    type_ : Schema_type.t option;  (** The type of the schema definition. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?compiled_proto_schema:Compiled_proto_schema.t ->
    ?definition:string ->
    ?name:string ->
    ?revision_create_time:string ->
    ?revision_id:string ->
    ?type_:Schema_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Request for CommitSchema method.

@canonical Gcloud_pubsub_v1.Commit_schema_request *)
module Commit_schema_request : sig
  type t = {
    schema : Schema.t option;  (** Required. The schema revision to commit. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?schema:Schema.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response for the [ListSchemaRevisions] method.

@canonical Gcloud_pubsub_v1.List_schema_revisions_response *)
module List_schema_revisions_response : sig
  type t = {
    next_page_token : string option;
        (** A token that can be sent as [page_token] to retrieve the next page. If this field is empty, there are no subsequent pages. *)
    schemas : Schema.t list option;  (** The revisions of the schema. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?schemas:Schema.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response for the [ListSchemas] method.

@canonical Gcloud_pubsub_v1.List_schemas_response *)
module List_schemas_response : sig
  type t = {
    next_page_token : string option;
        (** If not empty, indicates that there may be more schemas that match the request; this value should be passed in a new [ListSchemasRequest]. *)
    schemas : Schema.t list option;  (** The resulting schemas. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?schemas:Schema.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Request for the [RollbackSchema] method.

@canonical Gcloud_pubsub_v1.Rollback_schema_request *)
module Rollback_schema_request : sig
  type t = {
    revision_id : string option;
        (** Required. The revision ID to roll back to. It must be a revision of the same schema. Example: c7cfa2a8 *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?revision_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The encoding expected for messages

@canonical Gcloud_pubsub_v1.Validate_message_request_encoding *)
module Validate_message_request_encoding : sig
  type t =
    | ENCODING_UNSPECIFIED  (** Unspecified *)
    | JSON  (** JSON encoding *)
    | BINARY
        (** Binary encoding, as defined by the schema type. For some schema types, binary encoding may not be available. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Request for the [ValidateMessage] method.

@canonical Gcloud_pubsub_v1.Validate_message_request *)
module Validate_message_request : sig
  type t = {
    encoding : Validate_message_request_encoding.t option;
        (** The encoding expected for messages *)
    message : string option;
        (** Message to validate against the provided [schema_spec]. *)
    name : string option;
        (** Name of the schema against which to validate. Format is [projects/{project}/schemas/{schema}]. *)
    schema : Schema.t option;  (** Ad-hoc schema against which to validate *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?encoding:Validate_message_request_encoding.t ->
    ?message:string ->
    ?name:string ->
    ?schema:Schema.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response for the [ValidateMessage] method. Empty for now.

@canonical Gcloud_pubsub_v1.Validate_message_response *)
module Validate_message_response : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Request for the [ValidateSchema] method.

@canonical Gcloud_pubsub_v1.Validate_schema_request *)
module Validate_schema_request : sig
  type t = {
    schema : Schema.t option;  (** Required. The schema object to validate. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?schema:Schema.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response for the [ValidateSchema] method. Empty for now.

@canonical Gcloud_pubsub_v1.Validate_schema_response *)
module Validate_schema_response : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

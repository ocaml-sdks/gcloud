(** Schemas (part 2): see {!Gcloud_storage_v1}. *)

module Status : sig
  type t = {
    code : int option;
        (** The status code, which should be an enum value of google.rpc.Code. *)
    details : Jsont.json Gcloud_runtime.String_map.t list option;
        (** A list of messages that carry the error details. There is a common set of message types for APIs to use. *)
    message : string option;
        (** A developer-facing error message, which should be in English. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:int ->
    ?details:Jsont.json Gcloud_runtime.String_map.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "The \"Status\" type defines a logical error model that is suitable for \
   different programming environments, including REST APIs and RPC APIs. It is \
   used by {{:https://github.com/grpc} gRPC}. Each \"Status\" message contains \
   three pieces of data: error code, error message, and error details. You can \
   find out more about this error model and how to work with it in the \
   {{:https://cloud.google.com/apis/design/errors} API Design Guide}.\n\n\
   @canonical Gcloud_storage_v1.Status"]

(** This resource represents a long-running operation that is the result of a network API call.

@canonical Gcloud_storage_v1.Operation *)
module Operation : sig
  type t = {
    done_ : bool option;
        [@ocaml.doc
          "If the value is \"false\", it means the operation is still in \
           progress. If \"true\", the operation is completed, and either \
           \"error\" or \"response\" is available."]
    error : Status.t option;
        (** The error result of the operation in case of failure or cancellation. *)
    kind : string option;
        (** The kind of item this is. For operations, this is always storage#operation. Default: [storage#operation]. *)
    metadata : Jsont.json Gcloud_runtime.String_map.t option;
        (** Service-specific metadata associated with the operation. It typically contains progress information and common metadata such as create time. Some services might not provide such metadata. Any method that returns a long-running operation should document the metadata type, if any. *)
    name : string option;
        [@ocaml.doc
          "The server-assigned name, which is only unique within the same \
           service that originally returns it. If you use the default HTTP \
           mapping, the \"name\" should be a resource name ending with \
           \"operations/\\{operationId\\}\"."]
    response : Jsont.json Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "The normal response of the operation in case of success. If the \
           original method returns no data on success, such as \"Delete\", the \
           response is google.protobuf.Empty. If the original method is \
           standard Get/Create/Update, the response should be the resource. \
           For other methods, the response should have the type \
           \"XxxResponse\", where \"Xxx\" is the original method name. For \
           example, if the original method name is \"TakeSnapshot()\", the \
           inferred response type is \"TakeSnapshotResponse\"."]
    self_link : string option;  (** The link to this long running operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?done_:bool ->
    ?error:Status.t ->
    ?kind:string ->
    ?metadata:Jsont.json Gcloud_runtime.String_map.t ->
    ?name:string ->
    ?response:Jsont.json Gcloud_runtime.String_map.t ->
    ?self_link:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

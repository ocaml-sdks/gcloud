(** Schemas (part 5): see {!Gcloud_secretmanager_v1}. *)

(**/**)

module Status = Schemas_3.Status

(**/**)

(** This resource represents a long-running operation that is the result of a network API call.

@canonical Gcloud_secretmanager_v1.Operation *)
module Operation : sig
  type t = {
    done_ : bool option;
        (** If the value is [false], it means the operation is still in progress. If [true], the operation is completed, and either [error] or [response] is available. *)
    error : Status.t option;
        (** The error result of the operation in case of failure or cancellation. *)
    metadata : Jsont.json Gcloud_runtime.String_map.t option;
        (** Service-specific metadata associated with the operation. It typically contains progress information and common metadata such as create time. Some services might not provide such metadata. Any method that returns a long-running operation should document the metadata type, if any. *)
    name : string option;
        (** The server-assigned name, which is only unique within the same service that originally returns it. If you use the default HTTP mapping, the [name] should be a resource name ending with [operations/{unique_id}]. *)
    response : Jsont.json Gcloud_runtime.String_map.t option;
        (** The normal, successful response of the operation. If the original method returns no data on success, such as [Delete], the response is [google.protobuf.Empty]. If the original method is standard [Get]/[Create]/[Update], the response should be the resource. For other methods, the response should have the type [XxxResponse], where [Xxx] is the original method name. For example, if the original method name is [TakeSnapshot()], the inferred response type is [TakeSnapshotResponse]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?done_:bool ->
    ?error:Status.t ->
    ?metadata:Jsont.json Gcloud_runtime.String_map.t ->
    ?name:string ->
    ?response:Jsont.json Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents progress information for operations involving multiple secret versions.

@canonical Gcloud_secretmanager_v1.Progress *)
module Progress : sig
  type t = {
    completed_version_count : int option;
        (** Output only. Number of secret versions that have been successfully processed so far. *)
    failed_version_count : int option;
        (** Output only. Number of secret versions that failed to process. *)
    total_version_count : int option;
        (** Output only. Provides the total number of secret versions to be processed by the operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?completed_version_count:int ->
    ?failed_version_count:int ->
    ?total_version_count:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents the metadata of the long-running operation.

@canonical Gcloud_secretmanager_v1.Operation_metadata *)
module Operation_metadata : sig
  type t = {
    api_version : string option;
        (** Output only. API version used to start the operation. *)
    create_time : string option;
        (** Output only. Time the operation was created. *)
    end_time : string option;
        (** Output only. Time the operation finished running. *)
    progress : Progress.t option;
        (** Output only. Represents the progress of the operation. This field is populated for operations that involve processing multiple secret versions. *)
    requested_cancellation : bool option;
        (** Output only. Identifies whether the user has requested cancellation of the operation. Operations that have been cancelled successfully have google.longrunning.Operation.error value with a google.rpc.Status.code of [1], corresponding to [Code.CANCELLED]. *)
    status_message : string option;
        (** Output only. Human-readable status of the operation, if any. *)
    target : string option;
        (** Output only. Server-defined resource path for the target of the operation. *)
    verb : string option;
        (** Output only. Name of the verb executed by the operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?api_version:string ->
    ?create_time:string ->
    ?end_time:string ->
    ?progress:Progress.t ->
    ?requested_cancellation:bool ->
    ?status_message:string ->
    ?target:string ->
    ?verb:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

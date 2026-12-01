(** Schemas (part 19): see {!Gcloud_logging_v2}. *)

(**/**)

module Operation = Schemas_12.Operation

(**/**)

(** The request message for Operations.CancelOperation.

@canonical Gcloud_logging_v2.Cancel_operation_request *)
module Cancel_operation_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The response message for Operations.ListOperations.

@canonical Gcloud_logging_v2.List_operations_response *)
module List_operations_response : sig
  type t = {
    next_page_token : string option;  (** The standard List next-page token. *)
    operations : Operation.t list option;
        (** A list of operations that matches the specified filter in the request. *)
    unreachable : string list option;
        (** Unordered list. Unreachable resources. Populated when the request sets ListOperationsRequest.return_partial_success and reads across collections. For example, when attempting to list all resources across all supported locations. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?operations:Operation.t list ->
    ?unreachable:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

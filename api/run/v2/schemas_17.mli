(** Schemas (part 17): see {!Gcloud_run_v2}. *)

(**/**)

module Operation = Schemas_4.Operation

(**/**)

(** The response message for Operations.ListOperations.

@canonical Gcloud_run_v2.List_operations_response *)
module List_operations_response : sig
  type t = {
    next_page_token : string option;  (** The standard List next-page token. *)
    operations : Operation.t list option;
        (** A list of operations that matches the specified filter in the request. *)
    unreachable : string list option;
        (** Unordered list. Unreachable resources. Populated when the request sets [ListOperationsRequest.return_partial_success] and reads across collections. For example, when attempting to list all resources across all supported locations. *)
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

(** The request message for Operations.WaitOperation.

@canonical Gcloud_run_v2.Wait_operation_request *)
module Wait_operation_request : sig
  type t = {
    timeout : string option;
        (** The maximum duration to wait before timing out. If left blank, the wait will be at most the time permitted by the underlying HTTP/RPC protocol. If RPC context deadline is also specified, the shorter one will be used. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?timeout:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A generic empty message that you can re-use to avoid defining duplicated empty messages in your APIs. A typical example is to use it as the request or the response type of an API method. For instance: service Foo \{ rpc Bar(google.protobuf.Empty) returns (google.protobuf.Empty); \}

@canonical Gcloud_run_v2.Empty *)
module Empty : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

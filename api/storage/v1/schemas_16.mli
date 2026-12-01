(** Schemas (part 16): see {!Gcloud_storage_v1}. *)

(**/**)

module Operation = Schemas_2.Operation

(**/**)

(** An AdvanceRelocateBucketOperation request.

@canonical Gcloud_storage_v1.Advance_relocate_bucket_operation_request *)
module Advance_relocate_bucket_operation_request : sig
  type t = {
    expire_time : string option;
        (** Specifies the time when the relocation will revert to the sync stage if the relocation hasn't succeeded. *)
    ttl : string option;
        (** Specifies the duration after which the relocation will revert to the sync stage if the relocation hasn't succeeded. Optional, if not supplied, a default value of 12h will be used. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?expire_time:string -> ?ttl:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The response message for storage.buckets.operations.list.

@canonical Gcloud_storage_v1.List_operations_response *)
module List_operations_response : sig
  type t = {
    kind : string option;
        (** The kind of item this is. For lists of operations, this is always storage#operations. Default: [storage#operations]. *)
    next_page_token : string option;
        (** The continuation token, used to page through large result sets. Provide this value in a subsequent request to return the next page of results. *)
    operations : Operation.t list option;
        (** A list of operations that matches the specified filter in the request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?kind:string ->
    ?next_page_token:string ->
    ?operations:Operation.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

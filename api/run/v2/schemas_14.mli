(** Schemas (part 14): see {!Gcloud_run_v2}. *)

(**/**)

module Execution = Schemas_12.Execution

(**/**)

(** Request message for deleting an Execution.

@canonical Gcloud_run_v2.Cancel_execution_request *)
module Cancel_execution_request : sig
  type t = {
    etag : string option;
        (** A system-generated fingerprint for this version of the resource. This may be used to detect modification conflict during updates. *)
    validate_only : bool option;
        (** Indicates that the request should be validated without actually cancelling any resources. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?etag:string -> ?validate_only:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Response message containing a list of Executions.

@canonical Gcloud_run_v2.List_executions_response *)
module List_executions_response : sig
  type t = {
    executions : Execution.t list option;
        (** The resulting list of Executions. *)
    next_page_token : string option;
        (** A token indicating there are more items than page_size. Use it in the next ListExecutions request to continue. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?executions:Execution.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 8): see {!Gcloud_run_v2}. *)

(** Cloud Storage source.

@canonical Gcloud_run_v2.Cloud_storage_source *)
module Cloud_storage_source : sig
  type t = {
    bucket : string option;  (** Required. The Cloud Storage bucket name. *)
    generation : int64 option;
        (** Optional. The Cloud Storage object generation. *)
    object_ : string option;  (** Required. The Cloud Storage object name. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?bucket:string -> ?generation:int64 -> ?object_:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

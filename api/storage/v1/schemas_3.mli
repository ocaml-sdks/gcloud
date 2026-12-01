(** Schemas (part 3): see {!Gcloud_storage_v1}. *)

(**/**)

module Bucket_access_control = Schemas_4.Bucket_access_control

(**/**)

(** An access-control list.

@canonical Gcloud_storage_v1.Bucket_access_controls_schema *)
module Bucket_access_controls_schema : sig
  type t = {
    items : Bucket_access_control.t list option;  (** The list of items. *)
    kind : string option;
        (** The kind of item this is. For lists of bucket access control entries, this is always storage#bucketAccessControls. Default: [storage#bucketAccessControls]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?items:Bucket_access_control.t list -> ?kind:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

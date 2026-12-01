(** Schemas (part 11): see {!Gcloud_storage_v1}. *)

(**/**)

module Object_access_control = Schemas_9.Object_access_control

(**/**)

(** An access-control list.

@canonical Gcloud_storage_v1.Object_access_controls_schema *)
module Object_access_controls_schema : sig
  type t = {
    items : Object_access_control.t list option;  (** The list of items. *)
    kind : string option;
        (** The kind of item this is. For lists of object access control entries, this is always storage#objectAccessControls. Default: [storage#objectAccessControls]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?items:Object_access_control.t list -> ?kind:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 6): see {!Gcloud_storage_v1}. *)

(** A subscription to receive Google PubSub notifications.

@canonical Gcloud_storage_v1.Service_account *)
module Service_account : sig
  type t = {
    email_address : string option;  (** The ID of the notification. *)
    kind : string option;
        (** The kind of item this is. For notifications, this is always storage#notification. Default: [storage#serviceAccount]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?email_address:string -> ?kind:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

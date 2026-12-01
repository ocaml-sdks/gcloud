(** Schemas (part 8): see {!Gcloud_compute_v1}. *)

(** @canonical Gcloud_compute_v1.Test_permissions_request *)
module Test_permissions_request : sig
  type t = {
    permissions : string list option;
        (** The set of permissions to check for the 'resource'. Permissions with wildcards (such as '{e ' or 'storage.}') are not allowed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?permissions:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Test_permissions_response *)
module Test_permissions_response : sig
  type t = {
    permissions : string list option;
        (** A subset of [TestPermissionsRequest.permissions] that the caller is allowed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?permissions:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

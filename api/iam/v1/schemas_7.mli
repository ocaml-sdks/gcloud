(** Schemas (part 7): see {!Gcloud_iam_v1}. *)

(**/**)

module Role = Schemas_8.Role

(**/**)

(** The request to create a new role.

@canonical Gcloud_iam_v1.Create_role_request *)
module Create_role_request : sig
  type t = {
    role : Role.t option;  (** The Role resource to create. *)
    role_id : string option;
        (** The role ID to use for this role. A role ID may contain alphanumeric characters, underscores ([_]), and periods ([.]). It must contain a minimum of 3 characters and a maximum of 64 characters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?role:Role.t -> ?role_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The request to undelete an existing role.

@canonical Gcloud_iam_v1.Undelete_role_request *)
module Undelete_role_request : sig
  type t = {
    etag : string option;  (** Used to perform a consistent read-modify-write. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?etag:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

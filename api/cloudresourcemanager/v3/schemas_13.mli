(** Schemas (part 13): see {!Gcloud_cloudresourcemanager_v3}. *)

(** Representation of a Capability.

@canonical Gcloud_cloudresourcemanager_v3.Capability *)
module Capability : sig
  type t = {
    name : string option;
        (** Immutable. Identifier. The resource name of the capability. Must be in the following form: * [folders/{folder_id}/capabilities/{capability_name}] For example, [folders/123/capabilities/app-management] Following are the allowed \{capability_name\} values: * [app-management] *)
    value : bool option;
        (** Required. The configured value of the capability at the given parent resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?value:bool -> unit -> t
  (** A {!type-t}, from its fields. *)
end

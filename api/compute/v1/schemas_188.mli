(** Schemas (part 188): see {!Gcloud_compute_v1}. *)

(**/**)

module Binding = Schemas_109.Binding
module Policy = Schemas_109.Policy

(**/**)

(** @canonical Gcloud_compute_v1.Zone_set_nested_policy_request *)
module Zone_set_nested_policy_request : sig
  type t = {
    bindings : Binding.t list option;
        (** Flatten Policy to create a backwacd compatible wire-format. Deprecated. Use 'policy' to specify bindings. *)
    etag : string option;
        (** Flatten Policy to create a backward compatible wire-format. Deprecated. Use 'policy' to specify the etag. *)
    policy : Policy.t option;
        (** REQUIRED: The complete policy to be applied to the 'resource'. The size of the policy is limited to a few 10s of KB. An empty policy is in general a valid policy but certain services (like Projects) might reject them. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bindings:Binding.t list -> ?etag:string -> ?policy:Policy.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

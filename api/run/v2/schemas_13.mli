(** Schemas (part 13): see {!Gcloud_run_v2}. *)

(** Optional. The type of identity to use.

@canonical Gcloud_run_v2.Workload_identity_config_identity_type *)
module Workload_identity_config_identity_type : sig
  type t =
    | IDENTITY_TYPE_UNSPECIFIED  (** Unspecified *)
    | IDENTITY_TYPE_SERVICE_ACCOUNT  (** Service account identity. *)
    | IDENTITY_TYPE_AGENT_IDENTITY  (** Agent identity. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Workload identity settings.

@canonical Gcloud_run_v2.Workload_identity_config *)
module Workload_identity_config : sig
  type t = {
    identity : string option;
        (** Optional. The Revision's SPIFFE workload identity. Enables provisioning of SPIFFE workload certificates. *)
    identity_certificate_enabled : bool option;
        (** Optional. Controls whether an instance receives a MWLID certificate. Corresponds to the intention of the original --\[no-\]identity-certificate flag. *)
    identity_type : Workload_identity_config_identity_type.t option;
        (** Optional. The type of identity to use. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?identity:string ->
    ?identity_certificate_enabled:bool ->
    ?identity_type:Workload_identity_config_identity_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

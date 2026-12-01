(** Schemas (part 3): see {!Gcloud_compute_v1}. *)

(** The deprecation state of this resource. This can be ACTIVE,DEPRECATED, OBSOLETE, or DELETED. Operations which communicate the end of life date for an image, can useACTIVE. Operations which create a new resource using aDEPRECATED resource will return successfully, but with a warning indicating the deprecated resource and recommending its replacement. Operations which use OBSOLETE orDELETED resources will be rejected and result in an error.

@canonical Gcloud_compute_v1.Deprecation_status_state *)
module Deprecation_status_state : sig
  type t =
    | ACTIVE
    | DELETED
    | DEPRECATED
    | OBSOLETE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Deprecation status for a public resource.

@canonical Gcloud_compute_v1.Deprecation_status *)
module Deprecation_status : sig
  type t = {
    deleted : string option;
        (** An optional RFC3339 timestamp on or after which the state of this resource is intended to change to DELETED. This is only informational and the status will not change unless the client explicitly changes it. *)
    deprecated : string option;
        (** An optional RFC3339 timestamp on or after which the state of this resource is intended to change to DEPRECATED. This is only informational and the status will not change unless the client explicitly changes it. *)
    obsolete : string option;
        (** An optional RFC3339 timestamp on or after which the state of this resource is intended to change to OBSOLETE. This is only informational and the status will not change unless the client explicitly changes it. *)
    replacement : string option;
        (** The URL of the suggested replacement for a deprecated resource. The suggested replacement resource must be the same kind of resource as the deprecated resource. *)
    state : Deprecation_status_state.t option;
        (** The deprecation state of this resource. This can be ACTIVE,DEPRECATED, OBSOLETE, or DELETED. Operations which communicate the end of life date for an image, can useACTIVE. Operations which create a new resource using aDEPRECATED resource will return successfully, but with a warning indicating the deprecated resource and recommending its replacement. Operations which use OBSOLETE orDELETED resources will be rejected and result in an error. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?deleted:string ->
    ?deprecated:string ->
    ?obsolete:string ->
    ?replacement:string ->
    ?state:Deprecation_status_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

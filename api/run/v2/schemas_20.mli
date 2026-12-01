(** Schemas (part 20): see {!Gcloud_run_v2}. *)

(** The ambient networking scope of the instance.

@canonical Gcloud_run_v2.Ambient_networking_ambient_scope *)
module Ambient_networking_ambient_scope : sig
  type t =
    | AMBIENT_SCOPE_UNSPECIFIED  (** Unspecified. *)
    | AMBIENT_SCOPE_REGIONAL  (** Regional ambient networking. *)
    | AMBIENT_SCOPE_GLOBAL  (** Global ambient networking. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration for Ambient Networking.

@canonical Gcloud_run_v2.Ambient_networking *)
module Ambient_networking : sig
  type t = {
    ambient_scope : Ambient_networking_ambient_scope.t option;
        (** The ambient networking scope of the instance. *)
    enabled : bool option;
        (** Optional. Whether ambient networking is enabled. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ambient_scope:Ambient_networking_ambient_scope.t ->
    ?enabled:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Settings for revision-level scaling settings.

@canonical Gcloud_run_v2.Revision_scaling *)
module Revision_scaling : sig
  type t = {
    concurrency_utilization : float option;
        (** Optional. Determines a threshold for concurrency utilization before scaling begins. Accepted values are between [0.1] and [0.95] (inclusive) or [0.0] to disable concurrency utilization as threshold for scaling. CPU and concurrency scaling cannot both be disabled. *)
    cpu_utilization : float option;
        (** Optional. Determines a threshold for CPU utilization before scaling begins. Accepted values are between [0.1] and [0.90] (inclusive) or [0.0] to disable CPU utilization as threshold for scaling. CPU and concurrency scaling cannot both be disabled. *)
    max_instance_count : int option;
        (** Optional. Maximum number of serving instances that this resource should have. When unspecified, the field is set to the server default value of 100. For more information see https://cloud.google.com/run/docs/configuring/max-instances *)
    min_instance_count : int option;
        (** Optional. Minimum number of serving instances that this resource should have. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?concurrency_utilization:float ->
    ?cpu_utilization:float ->
    ?max_instance_count:int ->
    ?min_instance_count:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 167): see {!Gcloud_compute_v1}. *)

(**/**)

module Network_endpoint = Schemas_56.Network_endpoint

(**/**)

(** @canonical Gcloud_compute_v1.Region_network_endpoint_groups_attach_endpoints_request *)
module Region_network_endpoint_groups_attach_endpoints_request : sig
  type t = {
    network_endpoints : Network_endpoint.t list option;
        (** The list of network endpoints to be attached. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?network_endpoints:Network_endpoint.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Region_network_endpoint_groups_detach_endpoints_request *)
module Region_network_endpoint_groups_detach_endpoints_request : sig
  type t = {
    network_endpoints : Network_endpoint.t list option;
        (** The list of network endpoints to be detached. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?network_endpoints:Network_endpoint.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

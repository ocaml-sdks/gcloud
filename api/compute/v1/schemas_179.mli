(** Schemas (part 179): see {!Gcloud_compute_v1}. *)

(** @canonical Gcloud_compute_v1.Region_target_https_proxies_set_ssl_certificates_request *)
module Region_target_https_proxies_set_ssl_certificates_request : sig
  type t = {
    ssl_certificates : string list option;
        (** New set of SslCertificate resources to associate with this TargetHttpsProxy resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ssl_certificates:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

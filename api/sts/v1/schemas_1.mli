(** Schemas (part 1): see {!Gcloud_sts_v1}. *)

(** A JSON web key set (JWK) See also https://datatracker.ietf.org/doc/html/rfc7517 and https://github.com/spiffe/spiffe/blob/main/standards/JWT-SVID.md#6-representation-in-the-spiffe-bundle.

@canonical Gcloud_sts_v1.Jwk *)
module Jwk : sig
  type t = {
    alg : string option;
        [@ocaml.doc
          "Algorithm intended for use with the key. Currently \"RS256\"."]
    e : string option; [@ocaml.doc "Exponent value for kty=\"RSA\"."]
    kid : string option;  (** Key ID. *)
    kty : string option; [@ocaml.doc "Key type. Currently \"RSA\"."]
    n : string option; [@ocaml.doc "Modulus value for kty=\"RSA\"."]
    use : string option; [@ocaml.doc "Public key use. Currently \"sig\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?alg:string ->
    ?e:string ->
    ?kid:string ->
    ?kty:string ->
    ?n:string ->
    ?use:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for GetJwks.

@canonical Gcloud_sts_v1.Jwks *)
module Jwks : sig
  type t = { keys : Jwk.t list option  (** The JWKs for this OP. *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?keys:Jwk.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Schemas (part 1): see {!Gcloud_iamcredentials_v1}. *)

(** Represents a list of allowed locations for given workforce pool.

@canonical Gcloud_iamcredentials_v1.Workforce_pool_allowed_locations *)
module Workforce_pool_allowed_locations : sig
  type t = {
    encoded_locations : string option;
        (** Output only. The hex encoded bitmap of the trust boundary locations *)
    locations : string list option;
        [@ocaml.doc
          "Output only. The human readable trust boundary locations. For \
           example, \\[\"us-central1\", \"europe-west1\"\\]"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?encoded_locations:string -> ?locations:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

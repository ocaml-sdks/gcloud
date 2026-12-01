(** Schemas (part 82): see {!Gcloud_compute_v1}. *)

module Named_port : sig
  type t = {
    name : string option;
        (** The name for this named port. The name must be 1-63 characters long, and comply withRFC1035. *)
    port : int option;
        (** The port number, which can be a value between 1 and 65535. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?port:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "The named port. For example: <\"http\", 80>.\n\n\
   @canonical Gcloud_compute_v1.Named_port"]

(** Schemas (part 53): see {!Gcloud_compute_v1}. *)

(** @canonical Gcloud_compute_v1.Global_addresses_move_request *)
module Global_addresses_move_request : sig
  type t = {
    description : string option;
        (** An optional destination address description if intended to be different from the source. *)
    destination_address : string option;
        (** The URL of the destination address to move to. This can be a full or partial URL. For example, the following are all valid URLs to a address:

{ul
{- https://www.googleapis.com/compute/v1/projects/project/global/addresses/address}
{- projects/project/global/addresses/address}}

Note that destination project must be different from the source project. So/global/addresses/address is not valid partial url. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?description:string -> ?destination_address:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

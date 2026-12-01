(** Schemas (part 171): see {!Gcloud_compute_v1}. *)

(** @canonical Gcloud_compute_v1.Region_snapshot_update_kms_key_request *)
module Region_snapshot_update_kms_key_request : sig
  type t = {
    kms_key_name : string option;
        (** Optional. The new KMS key to replace the current one on the snapshot. If empty, the snapshot will be re-encrypted using the primary version of the snapshot's current KMS key.

The KMS key can be provided in the following formats:

{[
 - projects/project_id/locations/region/keyRings/region/cryptoKeys/key
]} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?kms_key_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

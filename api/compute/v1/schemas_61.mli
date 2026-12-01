(** Schemas (part 61): see {!Gcloud_compute_v1}. *)

(** A specification of the type and number of accelerator cards attached to the instance.

@canonical Gcloud_compute_v1.Accelerator_config *)
module Accelerator_config : sig
  type t = {
    accelerator_count : int option;
        (** The number of the guest accelerator cards exposed to this instance. *)
    accelerator_type : string option;
        (** Full or partial URL of the accelerator type resource to attach to this instance. For example:projects/my-project/zones/us-central1-c/acceleratorTypes/nvidia-tesla-p100 If you are creating an instance template, specify only the accelerator name. See GPUs on Compute Engine for a full list of accelerator types. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?accelerator_count:int -> ?accelerator_type:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

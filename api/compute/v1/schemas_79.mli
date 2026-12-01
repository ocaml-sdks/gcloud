(** Schemas (part 79): see {!Gcloud_compute_v1}. *)

(** Encapsulates numeric value that can be either absolute or relative.

@canonical Gcloud_compute_v1.Fixed_or_percent *)
module Fixed_or_percent : sig
  type t = {
    calculated : int option;
        (** Output only. Absolute value of VM instances calculated based on the specific mode.

{[
- If the value is fixed, then the calculated
 value is equal to the fixed value.
- If the value is a percent, then the
calculated
 value is percent/100 * targetSize. For example,
 the calculated value of a 80% of a managed instance group
 with 150 instances would be (80/100 * 150) = 120 VM instances. If there
 is a remainder, the number is rounded.
]} *)
    fixed : int option;
        (** Specifies a fixed number of VM instances. This must be a positive integer. *)
    percent : int option;
        (** Specifies a percentage of instances between 0 to 100%, inclusive. For example, specify 80 for 80%. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?calculated:int -> ?fixed:int -> ?percent:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

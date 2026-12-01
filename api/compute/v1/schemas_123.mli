(** Schemas (part 123): see {!Gcloud_compute_v1}. *)

module Duration : sig
  type t = {
    nanos : int option;
        (** Span of time that's a fraction of a second at nanosecond resolution. Durations less than one second are represented with a 0 [seconds] field and a positive [nanos] field. Must be from 0 to 999,999,999 inclusive. *)
    seconds : int64 option;
        (** Span of time at a resolution of a second. Must be from 0 to 315,576,000,000 inclusive. Note: these bounds are computed from: 60 sec/min * 60 min/hr * 24 hr/day * 365.25 days/year * 10000 years *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?nanos:int -> ?seconds:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "A Duration represents a fixed-length span of time represented as a count of \
   seconds and fractions of seconds at nanosecond resolution. It is \
   independent of any calendar and concepts like \"day\" or \"month\". Range \
   is approximately 10,000 years.\n\n\
   @canonical Gcloud_compute_v1.Duration"]

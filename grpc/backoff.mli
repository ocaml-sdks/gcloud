(** The delay before reconnecting after failed attempts, as a state
    machine (gRPC's [connection-backoff.md]): the first retry after
    [initial] seconds, each next one [multiplier] times later, at most
    [max], each randomised by ± [jitter]; back to [initial] once a
    connection succeeds. *)

type config = {
  initial : float;
  multiplier : float;
  jitter : float;  (** A fraction: 0.2 is ± 20 %. *)
  max : float;
}

val default_config : config
(** gRPC's: 1 s, × 1.6, ± 20 %, at most 120 s. *)

type t

val create : config -> t

val failed : t -> random:float -> float
(** An attempt failed: the delay before the next one, [random] in
    \[0, 1) choosing the jitter. *)

val succeeded : t -> unit
(** A connection succeeded: the next failure waits [initial] again. *)

val failures : t -> int
(** Attempts failed in a row. *)

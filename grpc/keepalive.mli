(** Keepalive PINGs as a state machine, time given by the caller.

    After [interval] seconds without anything received, a PING is sent;
    if no acknowledgement comes within [timeout] seconds, the connection
    is taken as dead (its calls end [UNAVAILABLE]). Without open calls,
    no PING is sent unless [without_calls]: servers may answer PINGs on
    idle connections with GOAWAY [ENHANCE_YOUR_CALM]. *)

type config = { interval : float; timeout : float; without_calls : bool }

val default_config : config
(** A PING after 30 s without input (what Pub/Sub's documentation
    recommends for [StreamingPull]), 20 s to answer, only with calls
    open. *)

type t

val create : config -> now:float -> t

val activity : t -> now:float -> unit
(** Bytes were received: the next PING is [interval] from now. *)

val next_deadline : t -> float
(** When {!tick} has something to do next. *)

val tick : t -> now:float -> calls:int -> [ `Ping | `Dead | `Nothing ]
(** [`Ping]: send a PING now (then {!acked} when it is acknowledged);
    [`Dead]: a PING was not acknowledged in time. *)

val acked : t -> now:float -> unit
val outstanding : t -> bool

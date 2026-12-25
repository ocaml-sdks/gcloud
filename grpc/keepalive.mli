(** Keepalive PINGs: after [interval] seconds without anything received
    while calls are open, a PING is sent (not for a call whose queue is
    full: {!Client}); if no
    acknowledgement comes within [timeout] seconds, the connection is taken
    as dead (its calls end [UNAVAILABLE]). Without open calls, no PING is
    sent unless [without_calls]: servers may answer PINGs on idle
    connections with GOAWAY [ENHANCE_YOUR_CALM]. *)

type config = { interval : float; timeout : float; without_calls : bool }

val default_config : config
(** A PING after 30 s without input, 20 s to answer, only with calls
    open. *)

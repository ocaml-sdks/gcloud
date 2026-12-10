(** [grpc-timeout]: the time a call has left, sent to the server, which
    ends the call [DEADLINE_EXCEEDED] once it has passed. *)

val to_header : float -> string
(** A positive number of seconds as gRPC writes it: at most 8 digits and a
    unit ([n], [u], [m], [S], [M], [H]), the finest unit that fits, rounded
    up; at least one unit (a time of 0 or less is [1n]), at most
    [99999999H]. *)

val of_header : string -> float option
(** The seconds of a [grpc-timeout] value; [None] if malformed. *)

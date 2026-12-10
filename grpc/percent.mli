(** Percent-encoding, as gRPC and Google's request parameters use it. *)

val encode_message : string -> string
(** [grpc-message]'s encoding: bytes outside [0x20–0x7E], and [%], as
    [%XX] (gRPC's [PROTOCOL-HTTP2.md]). *)

val encode_param : string -> string
(** A value of [x-goog-request-params]: all but the unreserved characters
    of RFC 3986 ([A–Z a–z 0–9 - _ . ~]) as [%XX], so that
    [projects/p/subscriptions/s] is [projects%2Fp%2Fsubscriptions%2Fs]. *)

val decode : string -> string
(** [%XX] escapes decoded (either case); a malformed escape is kept as it
    is, as gRPC requires of [grpc-message]. *)

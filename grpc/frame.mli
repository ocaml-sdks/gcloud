(** gRPC's length-prefixed messages: a flag byte (compressed or not), a
    4-byte big-endian length, the message. No compression is negotiated:
    messages are sent uncompressed, and a compressed one received is an
    error. *)

val encode : string -> string
(** The message with its 5-byte prefix. *)

type error =
  | Compressed  (** The flag of a received message says compressed. *)
  | Too_large of { size : int; max : int }
      (** A message announced larger than the decoder's maximum. *)

val error_to_string : error -> string

(** {1 Decoding}

    Bytes arrive in pieces of any size (DATA frames): a message may span
    several, a piece hold several. *)

type decoder

val decoder : max_size:int -> decoder
(** A decoder of messages of at most [max_size] bytes: the length is
    checked as soon as the prefix arrives, before the message's bytes are
    buffered, so that memory stays within [max_size] (plus 5). *)

val feed :
  decoder -> Bigstringaf.t -> off:int -> len:int -> (string list, error) result
(** The messages that these bytes complete, in order. Once it has failed, a
    decoder keeps failing. *)

val feed_string : decoder -> string -> (string list, error) result

val pending : decoder -> int
(** Bytes of a message not complete yet (its prefix included): not zero at
    the end of a stream means a truncated message. *)

val max_size : decoder -> int

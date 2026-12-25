(** HTTP/2 frames written and read by hand, for what h2's server does not
    do or say: RST_STREAM and GOAWAY frames sent as they are, and the
    client's frames as they arrive (RFC 9113, section 4.1). *)

type t = {
  typ : int;
  flags : int;
  stream : int;
  length : int;
  code : int option;
      (** The error code of a RST_STREAM or GOAWAY frame, the increment of
          a WINDOW_UPDATE. *)
}

val rst_stream : stream:int -> code:int -> string
val goaway : ?debug:string -> last_stream:int -> code:int -> unit -> string

val parse : string -> t list * int
(** The whole frames at the start of a string, in order, and the bytes
    they take. *)

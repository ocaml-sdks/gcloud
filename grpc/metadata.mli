(** Custom metadata: the headers a call sends and receives beyond gRPC's
    own.

    Names are case-insensitive and kept in lowercase; they are made of
    [0-9 a-z _ - .]. A name ending in [-bin] holds bytes, sent in base64
    (no padding) and decoded when received; any other holds printable
    ASCII ([0x20–0x7E]). gRPC's own headers ([grpc-*], [content-type],
    [te], [user-agent], pseudo-headers) and the connection-specific ones
    of HTTP/1 are not metadata, and neither are credentials
    ([authorization], [x-goog-user-project], [x-goog-api-key]), which
    come from the channel: {!add} refuses them. *)

type t

val empty : t

val add : string -> string -> t -> t
(** [add name value t]: [t] with [name: value] after its entries ([value]
    the bytes, for a [-bin] name). Raises [Invalid_argument] for a name
    that is malformed or reserved, or an ASCII value with a byte outside
    [0x20–0x7E]. *)

val of_list : (string * string) list -> t
(** {!add} of each, in order. *)

val to_list : t -> (string * string) list
(** The entries in order, names in lowercase, [-bin] values as bytes. *)

val find : string -> t -> string option
(** The first value of a name (case-insensitive). *)

val find_all : string -> t -> string list

val is_reserved : string -> bool
(** Whether a name (in any case) is one {!add} refuses as reserved. *)

val to_headers : t -> (string * string) list
(** The headers to send: [-bin] values in base64 without padding. *)

val of_headers : (string * string) list -> t
(** Response metadata from headers or trailers: all but pseudo-headers
    and gRPC's own ([grpc-status], [grpc-message],
    [grpc-status-details-bin], [content-type]...), names in lowercase,
    [-bin] values decoded (one that is not base64 is left out). No check
    otherwise: this is what the server sent. *)

val pp : Format.formatter -> t -> unit
(** For logs: [-bin] values as their length, credentials never (there are
    none). *)

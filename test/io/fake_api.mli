(** A local HTTP/1.1 server standing for Google APIs in tests: one
    connection at a time, each closed after its response, on an ephemeral
    port of 127.0.0.1, in a thread of its own (so that it serves Lwt, Eio
    and Async clients alike, on OCaml 4.14 too). The handler sees requests in the order received. *)

type request = {
  meth : string;
  target : string;  (** Path and query, as sent. *)
  headers : (string * string) list;  (** Names in lowercase. *)
  body : string;
}

type response = {
  status : int;
  headers : (string * string) list;
  body : string;
}

type t

val start : unit -> t
val stop : t -> unit

val base_url : t -> string
(** [http://127.0.0.1:PORT]. *)

val set_handler : t -> (request -> response) -> unit
(** Called in the server's thread (default: 404). *)

val requests : t -> request list
(** Received since the last {!clear}, in order. *)

val clear : t -> unit

val refusing : unit -> string * (unit -> unit)
(** [refusing ()] is [(url, free)]: the base URL of a port of 127.0.0.1
    bound but not listening, whose connections are refused (no byte of a
    request leaves the machine) until [free ()] releases the port. *)

val silent : unit -> string * (unit -> unit)
(** [silent ()] is [(url, free)]: the base URL of a port of 127.0.0.1
    listening, whose connections the system opens and nobody accepts or
    reads, until [free ()] closes it (and resets them). Over HTTP/2 without
    TLS, a connection to it waits for the server's settings, which never
    come: no request goes out. *)

val json : ?status:int -> ?headers:(string * string) list -> string -> response

(** {1 Bodies sent in pieces} *)

type gate
(** Where a chunked body stops until the client says so. *)

val gate : unit -> gate

val open_gate : gate -> unit
(** Let the server go on. *)

val passed : gate -> bool
(** Whether the server went past the gate (opened, or after 5 s). *)

val opened : gate -> bool
(** Whether the gate was opened (by {!open_gate}, or for {!Until_closed}
    by the client closing the connection). *)

type part =
  | Data of string  (** A chunk, written at once. *)
  | Wait of gate  (** Wait until the gate is opened, at most 5 s. *)
  | Until_closed of gate
      (** Wait until the client closes the connection (or resets it), at
          most 5 s: the gate is then opened if it did, and passed in any
          case. A client that releases a transfer early is seen here. *)
  | Sleep of float  (** Wait so many seconds. *)
  | Cut
      (** The connection closed there, without the body's last chunk: a
          body broken off. The parts after it are not sent. *)

val set_streaming :
  t -> (request -> (int * (string * string) list * part list) option) -> unit
(** Consulted before the handler, in the server's thread: [Some (status,
    headers, parts)] answers with a chunked body ([Transfer-Encoding:
    chunked]), each [Data] as a chunk, written as the parts come (default:
    [None], the handler's answer). *)

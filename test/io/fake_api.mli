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
val json : ?status:int -> ?headers:(string * string) list -> string -> response

(** {!Client.S} over the fork of h2 ({!Connection}) and TCP sockets, for
    the runners that do not use httpc's driver. *)

module type RUNNER = sig
  include Client.RUNNER

  type socket

  val connect : scope -> host:string -> port:int -> socket io
  (** A TCP connection. *)

  val read : socket -> Bigstringaf.t -> off:int -> len:int -> int io
  (** At most [len] bytes; 0 at the end of the input. *)

  val write : socket -> string list -> unit io

  val close : socket -> unit
  (** Shuts the socket down (a [read] in progress returns 0), and closes
      it. *)
end

module Make (R : RUNNER) :
  Client.S with type 'a io = 'a R.io and type scope = R.scope

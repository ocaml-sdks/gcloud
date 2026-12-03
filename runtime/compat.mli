(* What differs between OCaml 5 and OCaml 4.14 (dune copies compat.ocaml5.ml
   or compat.ocaml4.ml by the compiler's version), as openapi-runtime's own
   Compat, which it does not export. *)

(* A lock around [f]: a mutex on OCaml 5. None on OCaml 4.14, where Mutex
   belongs to the threads library, which js_of_ocaml programs cannot link.
   What it protects (the endpoint registry) is written when the generated
   libraries are initialised, before any thread starts. *)
type lock

val lock : unit -> lock
val locked : lock -> (unit -> 'a) -> 'a

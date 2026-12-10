(* Callbacks waiting for an event, each removable. *)

type t = { mutable next : int; mutable waiting : (int * (unit -> unit)) list }

let create () = { next = 0; waiting = [] }

let add t k =
  let id = t.next in
  t.next <- id + 1;
  t.waiting <- (id, k) :: t.waiting;
  id

let remove t id = t.waiting <- List.filter (fun (i, _) -> i <> id) t.waiting

let wake t =
  let w = t.waiting in
  t.waiting <- [];
  List.iter (fun (_, k) -> k ()) (List.rev w)

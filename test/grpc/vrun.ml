(* A deterministic runner for Gcloud_grpc.Client.Make: promises run by a
   loop, a virtual clock, and sockets connected in memory to fake servers.
   Everything is bounded: [run] fails after too many steps or too much
   virtual time. *)

module Fake = Gcloud_grpc_fake

type 'a state =
  | Pending of (('a, exn) result -> unit) list
  | Done of ('a, exn) result

type 'a io = { mutable st : 'a state }

let ready : (unit -> unit) Queue.t = Queue.create ()
let clock = ref 0.

(* Timers: time, sequence number, function. *)
let timers : (float * int * (unit -> unit)) list ref = ref []
let seq = ref 0

let resolve p r =
  match p.st with
  | Done _ -> ()
  | Pending ks ->
      p.st <- Done r;
      List.iter (fun k -> Queue.push (fun () -> k r) ready) (List.rev ks)

let on_done p k =
  match p.st with
  | Done r -> Queue.push (fun () -> k r) ready
  | Pending ks -> p.st <- Pending (k :: ks)

let return x = { st = Done (Ok x) }
let fail e = { st = Done (Error e) }

let bind p f =
  let q = { st = Pending [] } in
  on_done p (function
    | Error e -> resolve q (Error e)
    | Ok x -> (
        match f x with
        | r -> on_done r (resolve q)
        | exception e -> resolve q (Error e)));
  q

let catch f h =
  let q = { st = Pending [] } in
  let handle e =
    match h e with
    | r -> on_done r (resolve q)
    | exception e -> resolve q (Error e)
  in
  (match f () with
  | p -> on_done p (function Ok x -> resolve q (Ok x) | Error e -> handle e)
  | exception e -> handle e);
  q

let wait register =
  let p = { st = Pending [] } in
  ignore (register (fun v -> resolve p (Ok v)));
  p

let now () = !clock

type scope = unit

let spawn () f =
  Queue.push
    (fun () ->
      match f () with
      | p -> on_done p (function Ok () -> () | Error e -> raise e)
      | exception e -> raise e)
    ready

let timer () d f =
  incr seq;
  let id = !seq in
  timers := (!clock +. Float.max 0. d, id, f) :: !timers;
  fun () -> timers := List.filter (fun (_, i, _) -> i <> id) !timers

(* Sockets *)

type socket = {
  server : Fake.t;
  mutable pending : string; (* the server's output not read yet *)
  mutable closed : bool;
  mutable reader : (Bigstringaf.t * int * int * int io) option;
  mutable stalled : bool; (* nothing goes through *)
}

let sockets : socket list ref = ref []

(* What [connect] does: a server, or a failure. *)
let connector : (unit -> Fake.t) ref = ref (fun () -> failwith "no server")
let stall_new = ref false (* new sockets are stalled *)
let connects = ref [] (* the times of connection attempts, newest first *)

let connect () ~host:_ ~port:_ =
  connects := !clock :: !connects;
  match !connector () with
  | server ->
      let s =
        {
          server;
          pending = "";
          closed = false;
          reader = None;
          stalled = !stall_new;
        }
      in
      sockets := s :: !sockets;
      return s
  | exception e -> fail e

let poll s =
  if not s.stalled then s.pending <- s.pending ^ Fake.output s.server;
  match s.reader with
  | None -> false
  | Some (buf, off, len, p) ->
      if s.closed then (
        s.reader <- None;
        resolve p (Ok 0);
        true)
      else if (not s.stalled) && s.pending <> "" then (
        let n = min len (String.length s.pending) in
        Bigstringaf.blit_from_string s.pending ~src_off:0 buf ~dst_off:off
          ~len:n;
        s.pending <- String.sub s.pending n (String.length s.pending - n);
        s.reader <- None;
        resolve p (Ok n);
        true)
      else if (not s.stalled) && Fake.is_closed s.server then (
        s.reader <- None;
        resolve p (Ok 0);
        true)
      else false

let read s buf ~off ~len =
  let p = { st = Pending [] } in
  s.reader <- Some (buf, off, len, p);
  ignore (poll s);
  p

let write s strings =
  if s.closed then fail (Failure "write: socket closed")
  else (
    if not s.stalled then List.iter (Fake.input s.server) strings;
    return ())

let close s =
  if not s.closed then (
    s.closed <- true;
    ignore (poll s);
    Fake.input_eof s.server)

(* The loop *)

exception Stuck of string

let max_steps = 2_000_000

let reset () =
  Queue.clear ready;
  timers := [];
  clock := 0.;
  sockets := [];
  connects := [];
  stall_new := false

(* Runs until [p] is resolved; virtual time advances when nothing else can
   happen, up to [limit] seconds from now. *)
let run ?(limit = 3600.) p =
  let deadline = !clock +. limit in
  let steps = ref 0 in
  let rec loop () =
    match p.st with
    | Done (Ok x) -> x
    | Done (Error e) -> raise e
    | Pending _ -> (
        incr steps;
        if !steps > max_steps then raise (Stuck "too many steps");
        if not (Queue.is_empty ready) then (
          (Queue.pop ready) ();
          loop ())
        else if List.exists poll !sockets then loop ()
        else
          match List.sort compare !timers with
          | [] -> raise (Stuck "nothing to run, no timer")
          | (t, id, f) :: _ ->
              if t > deadline then
                raise (Stuck (Printf.sprintf "past %g s" limit));
              clock := Float.max !clock t;
              timers := List.filter (fun (_, i, _) -> i <> id) !timers;
              f ();
              loop ())
  in
  loop ()

(* Runs what can run without advancing the clock past [until]. *)
let settle ?(until = !clock) () =
  let steps = ref 0 in
  let rec loop () =
    incr steps;
    if !steps > max_steps then raise (Stuck "too many steps");
    if not (Queue.is_empty ready) then (
      (Queue.pop ready) ();
      loop ())
    else if List.exists poll !sockets then loop ()
    else
      match List.sort compare !timers with
      | (t, id, f) :: _ when t <= until ->
          clock := Float.max !clock t;
          timers := List.filter (fun (_, i, _) -> i <> id) !timers;
          f ();
          loop ()
      | _ -> clock := Float.max !clock until
  in
  loop ()

let is_done p = match p.st with Done _ -> true | Pending _ -> false
let result p = match p.st with Done r -> Some r | Pending _ -> None

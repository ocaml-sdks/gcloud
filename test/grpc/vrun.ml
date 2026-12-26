(* A deterministic runner: promises run by a loop, which can be cancelled
   as Lwt's can, a virtual clock, sockets connected in memory to fake
   servers, and httpc over them ([Http]). Everything is bounded: [run]
   fails after too many steps or too much virtual time. *)

module Fake = Gcloud_grpc_fake

exception Cancelled

type 'a state =
  | Pending of (('a, exn) result -> unit) list
  | Done of ('a, exn) result

type 'a io = { mutable st : 'a state; mutable cancel : unit -> unit }

let ready : (unit -> unit) Queue.t = Queue.create ()
let paused : (unit -> unit) Queue.t = Queue.create ()
let clock = ref 0.

(* Timers: time, sequence number, function. *)
let timers : (float * int * (unit -> unit)) list ref = ref []
let seq = ref 0

let resolve p r =
  match p.st with
  | Done _ -> ()
  | Pending ks ->
      p.st <- Done r;
      p.cancel <- ignore;
      List.iter (fun k -> Queue.push (fun () -> k r) ready) (List.rev ks)

let on_done p k =
  match p.st with
  | Done r -> Queue.push (fun () -> k r) ready
  | Pending ks -> p.st <- Pending (k :: ks)

let pending () = { st = Pending []; cancel = ignore }
let return x = { st = Done (Ok x); cancel = ignore }
let fail e = { st = Done (Error e); cancel = ignore }

let bind p f =
  let q = pending () in
  q.cancel <- (fun () -> p.cancel ());
  on_done p (function
    | Error e -> resolve q (Error e)
    | Ok x -> (
        match f x with
        | r ->
            q.cancel <- (fun () -> r.cancel ());
            on_done r (resolve q)
        | exception e -> resolve q (Error e)));
  q

let catch f h =
  let q = pending () in
  let handle e =
    match h e with
    | r ->
        q.cancel <- (fun () -> r.cancel ());
        on_done r (resolve q)
    | exception e -> resolve q (Error e)
  in
  (match f () with
  | p ->
      q.cancel <- (fun () -> p.cancel ());
      on_done p (function Ok x -> resolve q (Ok x) | Error e -> handle e)
  | exception e -> handle e);
  q

let catch_all = catch

let protect f ~finally =
  let once = ref false in
  let run_finally () =
    if not !once then (
      once := true;
      finally ())
  in
  let q = pending () in
  (match f () with
  | p ->
      q.cancel <-
        (fun () ->
          p.cancel ();
          run_finally ());
      on_done p (fun r ->
          run_finally ();
          resolve q r)
  | exception e ->
      run_finally ();
      resolve q (Error e));
  q

let wait register =
  let p = pending () in
  let undo = register (fun v -> resolve p (Ok v)) in
  (match p.st with
  | Pending _ ->
      p.cancel <-
        (fun () ->
          resolve p (Error Cancelled);
          undo ())
  | Done _ -> ());
  p

(* Cancels what [p] waits for, as [Lwt.cancel] does. *)
let cancel p = p.cancel ()
let now () = !clock

let yield () =
  let p = pending () in
  Queue.push (fun () -> resolve p (Ok ())) paused;
  p

let some_ready () =
  if Queue.is_empty ready then Queue.transfer paused ready;
  not (Queue.is_empty ready)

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

let with_timeout () d f =
  let q = pending () in
  let cancel_timer = ref ignore in
  let work = try f () with e -> fail e in
  let done_ = ref false in
  let finish r =
    if not !done_ then (
      done_ := true;
      !cancel_timer ();
      resolve q r)
  in
  q.cancel <-
    (fun () ->
      if not !done_ then (
        done_ := true;
        !cancel_timer ();
        work.cancel ();
        resolve q (Error Cancelled)));
  on_done work (function
    | Ok v -> finish (Ok (`Ok v))
    | Error e -> finish (Error e));
  (match work.st with
  | Done _ -> ()
  | Pending _ ->
      cancel_timer :=
        timer () d (fun () ->
            if not !done_ then (
              done_ := true;
              work.cancel ();
              resolve q (Ok `Timeout))));
  q

(* Sockets *)

type socket = {
  server : Fake.t;
  mutable pending : string; (* the server's output not read yet *)
  mutable closed : bool;
  mutable reader : (Bigstringaf.t * int * int * int io) option;
  mutable stalled : bool; (* nothing goes through *)
  mutable eof_sent : bool; (* the server has read the end *)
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
          eof_sent = false;
        }
      in
      sockets := s :: !sockets;
      return s
  | exception e -> fail e

(* NAV_FRAMES=1: the server's RST_STREAM and GOAWAY frames, printed (one
   socket at a time). *)
let trace_frames = Sys.getenv_opt "NAV_FRAMES" = Some "1"
let trace_buf = Buffer.create 1024

let trace_output out =
  Buffer.add_string trace_buf out;
  let b = Buffer.contents trace_buf in
  let rec go i =
    if String.length b - i >= 9 then
      let len =
        (Char.code b.[i] lsl 16)
        lor (Char.code b.[i + 1] lsl 8)
        lor Char.code b.[i + 2]
      in
      if String.length b - i >= 9 + len then (
        let typ = Char.code b.[i + 3] in
        let id = Int32.to_int (String.get_int32_be b (i + 5)) land 0x7fffffff in
        if typ = 3 || typ = 7 then
          Printf.printf "server frame type %d stream %d payload %S\n%!" typ id
            (String.sub b (i + 9) (min len 8));
        go (i + 9 + len))
      else i
    else i
  in
  let i = go 0 in
  Buffer.clear trace_buf;
  Buffer.add_string trace_buf (String.sub b i (String.length b - i))

let poll s =
  if not s.stalled then (
    let out = Fake.output s.server in
    if trace_frames && out <> "" then trace_output out;
    s.pending <- s.pending ^ out);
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
  let p = pending () in
  s.reader <- Some (buf, off, len, p);
  p.cancel <-
    (fun () ->
      (match s.reader with
      | Some (_, _, _, q) when q == p -> s.reader <- None
      | _ -> ());
      resolve p (Error Cancelled));
  ignore (poll s);
  p

let write s strings =
  if s.closed then fail (Failure "write: socket closed")
  else (
    if not s.stalled then List.iter (Fake.input s.server) strings;
    return ())

let send_eof s =
  if not s.eof_sent then (
    s.eof_sent <- true;
    Fake.input_eof s.server)

let close s =
  if not s.closed then (
    s.closed <- true;
    ignore (poll s);
    send_eof s)

(* The loop *)

exception Stuck of string

let max_steps = 2_000_000

let reset () =
  Queue.clear ready;
  Queue.clear paused;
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
        if some_ready () then (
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
    if some_ready () then (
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

(* httpc's runner over the same promises and sockets. *)
module Http_runner = struct
  type nonrec 'a io = 'a io

  let return = return
  let bind = bind
  let fail = fail
  let catch = catch
  let catch_all = catch_all
  let protect = protect
  let wait = wait
  let now = now
  let yield = yield

  type nonrec scope = scope

  let spawn = spawn
  let timer = timer
  let with_timeout = with_timeout

  type nonrec socket = socket

  let read = read
  let write = write

  let write_iovecs s iovecs =
    write s
      (List.map
         (fun ({ buffer; off; len } : Bigstringaf.t Navette_httpun.IOVec.t) ->
           Bigstringaf.substring buffer ~off ~len)
         iovecs)

  let write_last = write

  let shutdown_write s =
    send_eof s;
    return ()

  let close = close
  let connect () ~host ~port ~local_only:_ ~on_cancel:_ = connect () ~host ~port
  let resolve () _ = return [ Ipaddr.V4 Ipaddr.V4.localhost ]
  let start_tls () _ ~host:_ ~port:_ ~alpn:_ = fail (Failure "no runner TLS")
end

module H = Httpc.Client.Make (Http_runner)

(* What Gcloud_grpc.Client.Make takes. *)
module Http = struct
  type nonrec 'a io = 'a io
  type nonrec scope = scope

  module H = H

  let create () ~tls ~on_event config = H.create ~tls ~config ~on_event ()

  let cancellable () register f =
    let p = f () in
    register (fun () -> cancel p);
    p
end

(* Set, the gRPC client's [spawn] and [timer] raise, as Eio's do on a
   switch that has ended; httpc's ([Http_runner]) are not affected. *)
let refuse_forks = ref false

let spawn sc f =
  if !refuse_forks then invalid_arg "Vrun.spawn: refused" else spawn sc f

let timer sc d f =
  if !refuse_forks then invalid_arg "Vrun.timer: refused" else timer sc d f

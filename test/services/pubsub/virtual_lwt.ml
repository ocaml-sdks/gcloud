(* The scenarios with Gcloud_pubsub.Make over Lwt on a virtual clock: the
   pending sleeps in a list, the earliest woken when nothing else can
   run. *)

let now = ref 0.
let seq = ref 0
let timers : (float * int * unit Lwt.u) list ref = ref []

let sleep d =
  let p, r = Lwt.wait () in
  incr seq;
  let t = (!now +. Float.max 0. d, !seq, r) in
  timers := List.merge compare !timers [ t ];
  p

let rec drive p =
  match Lwt.state p with
  | Lwt.Return v -> v
  | Lwt.Fail e -> raise e
  | Lwt.Sleep -> (
      match !timers with
      | [] -> failwith "deadlock: nothing to wake"
      | (t, _, r) :: rest ->
          timers := rest;
          now := Float.max !now t;
          Lwt.wakeup_later r ();
          drive p)

module Base = struct
  type 'a io = 'a Lwt.t

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch

  let protect ~finally f =
    Lwt.finalize f (fun () ->
        finally ();
        Lwt.return_unit)

  let sleep = sleep
  let now () = !now

  type 'a promise = 'a Lwt.t
  type 'a resolver = 'a Lwt.u

  let promise = Lwt.wait

  let resolve r v =
    try Lwt.wakeup_later_result r v with Invalid_argument _ -> ()

  let await p = p

  type scope = unit
  type 'a scoped = 'a

  let scoped f = f ()
  let spawn () f = Lwt.async f
  let spawn_daemon = spawn
end

module P = Gcloud_pubsub.Make (Ps_scenarios.Harness.Runner (Base))

module S = Ps_scenarios.Scenarios.Make (struct
  include P

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch
  let sleep = sleep
  let now () = !now
  let use x = x
  let spawn f = Lwt.async f
end)

let () =
  List.iter
    (fun (_, f) ->
      timers := [];
      drive (f ()))
    S.all

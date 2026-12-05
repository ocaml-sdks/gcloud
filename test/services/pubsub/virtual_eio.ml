(* The scenarios with Gcloud_pubsub.Make over Eio, on Eio_mock's clock,
   which advances when every fiber waits. Each scenario in a switch of its
   own. *)

let clock = ref None
let sw = ref None
let get r = Option.get !r

module Base = struct
  type 'a io = 'a

  let return x = x
  let bind x f = f x
  let fail = raise

  let catch f h =
    match f () with
    | v -> v
    | exception (Eio.Cancel.Cancelled _ as e) -> raise e
    | exception e -> h e

  let protect ~finally f = Fun.protect ~finally f
  let sleep d = Eio.Time.sleep (get clock) d
  let now () = Eio.Time.now (get clock)

  type 'a promise = 'a Eio.Promise.or_exn
  type 'a resolver = ('a, exn) result Eio.Promise.u

  let promise () = Eio.Promise.create ()
  let resolve r v = ignore (Eio.Promise.try_resolve r v : bool)
  let await = Eio.Promise.await_exn

  type scope = Eio.Switch.t
  type 'a scoped = sw:Eio.Switch.t -> 'a

  let scoped f ~sw = f sw
  let spawn sw f = Eio.Fiber.fork ~sw f

  let spawn_daemon sw f =
    Eio.Fiber.fork_daemon ~sw (fun () ->
        f ();
        `Stop_daemon)
end

module P = Gcloud_pubsub.Make (Ps_scenarios.Harness.Runner (Base))

module S = Ps_scenarios.Scenarios.Make (struct
  include P

  let return = Base.return
  let bind = Base.bind
  let catch = Base.catch
  let sleep = Base.sleep
  let now = Base.now
  let use x = x ~sw:(get sw)
  let spawn f = Eio.Fiber.fork ~sw:(get sw) f
end)

let () =
  (* Eio_mock traces each step of its clock on stderr, from its scheduler
     (out of reach of a traceln binding). *)
  Unix.dup2 (Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0) Unix.stderr;
  Eio_mock.Backend.run_full (fun env ->
      clock := Some (env#clock :> float Eio.Time.clock_ty Eio.Resource.t);
      List.iter
        (fun (_, f) ->
          Eio.Switch.run (fun s ->
              sw := Some s;
              f ()))
        S.all)

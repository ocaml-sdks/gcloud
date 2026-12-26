module Runner = struct
  type 'a io = 'a

  let return x = x
  let bind x f = f x
  let fail = raise

  let catch f h =
    match f () with
    | v -> v
    | exception (Eio.Cancel.Cancelled _ as e) -> raise e
    | exception e -> h e

  let wait register =
    let p, r = Eio.Promise.create () in
    let undo =
      register (fun v -> ignore (Eio.Promise.try_resolve r v : bool))
    in
    match Eio.Promise.await p with
    | v -> v
    | exception (Eio.Cancel.Cancelled _ as e) ->
        undo ();
        raise e

  let now = Unix.gettimeofday

  type scope = {
    sw : Eio.Switch.t;
    tasks : Navette_eio_tasks.t;
    net : [ `Generic ] Eio.Net.ty Eio.Resource.t;
    clock : float Eio.Time.clock_ty Eio.Resource.t;
  }

  (* Set in the runner's own fibres. *)
  let in_runner_fibre : unit Eio.Fiber.key = Eio.Fiber.create_key ()

  (* A call waits for what these fibres do (its request, its reads, its
     deadline): on a switch that has ended or is ending, where they cannot
     start, a call fails at once rather than waiting for ever. A fibre of
     the runner's own, which the switch's end cancels, starts nothing more
     and goes on, so as not to fail the switch. *)
  let fork sc f =
    if
      not
        (Navette_eio_tasks.try_fork sc.tasks (fun () ->
             Eio.Fiber.with_binding in_runner_fibre () f))
    then
      match Eio.Fiber.get in_runner_fibre with
      | Some () -> ()
      | None -> invalid_arg "Gcloud_grpc_eio: the channel's switch has ended"

  let spawn sc f = fork sc f

  let timer sc d f =
    let cancelled = ref false in
    let context = ref None in
    fork sc (fun () ->
        try
          Eio.Cancel.sub (fun c ->
              context := Some c;
              if not !cancelled then (
                Eio.Time.sleep sc.clock d;
                if not !cancelled then f ()))
        with Eio.Cancel.Cancelled _ when !cancelled -> ());
    fun () ->
      if not !cancelled then (
        cancelled := true;
        Option.iter (fun c -> Eio.Cancel.cancel c Exit) !context)
end

exception Request_cancelled

(* httpc's Eio driver: a request is cancelled by cancelling a context of
   its own around it. *)
module Http = struct
  type 'a io = 'a
  type scope = Runner.scope

  module H = Httpc_eio

  let create (sc : scope) ~tls ~on_event config =
    Httpc_eio.create ~tls ~config ~on_event ~sw:sc.sw ~net:sc.net
      ~clock:sc.clock ()

  let cancellable _ register f =
    let finished = ref false and cancelled = ref false in
    match
      Eio.Cancel.sub (fun cc ->
          register (fun () ->
              if not (!finished || !cancelled) then (
                cancelled := true;
                Eio.Cancel.cancel cc Request_cancelled));
          f ())
    with
    | v ->
        finished := true;
        v
    | exception (Eio.Cancel.Cancelled _ as e) ->
        finished := true;
        if !cancelled then (
          Eio.Fiber.check ();
          raise Request_cancelled)
        else raise e
end

module C = Gcloud_grpc.Client.Make (Runner) (Http)
include C

let scope ~sw ~net ~clock =
  {
    Runner.sw;
    tasks = Navette_eio_tasks.create sw;
    net :> [ `Generic ] Eio.Net.ty Eio.Resource.t;
    clock :> float Eio.Time.clock_ty Eio.Resource.t;
  }

let credentials_of ?quota_project c =
  let c =
    match quota_project with
    | Some _ -> Gcloud_eio.Auth.with_quota_project quota_project c
    | None -> c
  in
  Gcloud_eio.Auth.credentials_provider c

let channel ?config ?port ?transport ?credentials ?quota_project ?allow_http
    ?on_event ~sw ~net ~clock host =
  let credentials = Option.map (credentials_of ?quota_project) credentials in
  Channel.create ?config ?port ?transport ?credentials ?allow_http ?on_event
    (scope ~sw ~net ~clock) host

let default_channel ?config ?port ?scopes ?quota_project ?on_event ~sw ~net
    ~clock host =
  let conn = Gcloud_eio.make ~sw ~net ~clock () in
  match
    Gcloud_eio.Auth.default (Gcloud_eio.http conn) ?scopes ?quota_project ()
  with
  | Ok c -> channel ?config ?port ?on_event ~credentials:c ~sw ~net ~clock host
  | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.Auth e))

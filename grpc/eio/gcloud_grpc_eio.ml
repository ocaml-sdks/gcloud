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
    net : [ `Generic ] Eio.Net.ty Eio.Resource.t;
    sleep : float -> unit;
  }

  let spawn sc f =
    Eio.Fiber.fork_daemon ~sw:sc.sw (fun () ->
        f ();
        `Stop_daemon)

  let timer sc d f =
    let cancelled = ref false in
    let context = ref None in
    Eio.Fiber.fork_daemon ~sw:sc.sw (fun () ->
        (try
           Eio.Cancel.sub (fun c ->
               context := Some c;
               if not !cancelled then (
                 sc.sleep d;
                 if not !cancelled then f ()))
         with Eio.Cancel.Cancelled _ when !cancelled -> ());
        `Stop_daemon);
    fun () ->
      if not !cancelled then (
        cancelled := true;
        Option.iter (fun c -> Eio.Cancel.cancel c Exit) !context)

  type socket = {
    flow : [ `Generic ] Eio.Net.stream_socket_ty Eio.Resource.t;
    release : unit Eio.Promise.u;
    mutable closed : bool;
  }

  (* The socket belongs to a switch of its own, in a fiber of the scope's
     switch, released when the socket is closed (or the scope's switch
     ends). *)
  let connect_one sc addr =
    let ready, set_ready = Eio.Promise.create () in
    let released, release = Eio.Promise.create () in
    Eio.Fiber.fork_daemon ~sw:sc.sw (fun () ->
        (try
           Eio.Switch.run (fun sw ->
               match Eio.Net.connect ~sw sc.net addr with
               | flow ->
                   Eio.Promise.resolve set_ready (Ok flow);
                   Eio.Promise.await released
               | exception (Eio.Cancel.Cancelled _ as e) -> raise e
               | exception e -> Eio.Promise.resolve set_ready (Error e))
         with
        | Eio.Cancel.Cancelled _ as e ->
            ignore (Eio.Promise.try_resolve set_ready (Error e) : bool);
            raise e
        | e -> ignore (Eio.Promise.try_resolve set_ready (Error e) : bool));
        `Stop_daemon);
    match Eio.Promise.await ready with
    | Ok flow -> { flow; release; closed = false }
    | Error e -> raise e

  (* The addresses in order, until one connects. *)
  let connect sc ~host ~port =
    let rec any = function
      | [] -> failwith (Printf.sprintf "%s: no address" host)
      | [ addr ] -> connect_one sc addr
      | addr :: rest -> (
          match connect_one sc addr with
          | s -> s
          | exception (Eio.Cancel.Cancelled _ as e) -> raise e
          | exception _ -> any rest)
    in
    any (Eio.Net.getaddrinfo_stream ~service:(string_of_int port) sc.net host)

  let read s buf ~off ~len =
    if s.closed then 0
    else
      match Eio.Flow.single_read s.flow (Cstruct.of_bigarray buf ~off ~len) with
      | n -> n
      | exception End_of_file -> 0
      | exception Eio.Io _ when s.closed -> 0

  let write s strings =
    Eio.Flow.write s.flow (List.map Cstruct.of_string strings)

  let close s =
    if not s.closed then (
      s.closed <- true;
      (* The socket's switch may have ended already (its fibre cancelled). *)
      (try Eio.Flow.shutdown s.flow `All
       with Eio.Io _ | Invalid_argument _ -> ());
      ignore (Eio.Promise.try_resolve s.release () : bool))
end

module C = Gcloud_grpc.Client_h2.Make (Runner)
include C

let scope ~sw ~net ~clock =
  {
    Runner.sw;
    net :> [ `Generic ] Eio.Net.ty Eio.Resource.t;
    sleep = (fun d -> Eio.Time.sleep clock d);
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

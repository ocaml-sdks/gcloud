open Async_kernel
open Async_unix

module Runner = struct
  type 'a io = 'a Deferred.t

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let fail = raise

  let catch f h =
    Deferred.bind (Monitor.try_with ~extract_exn:true f) ~f:(function
      | Ok v -> Deferred.return v
      | Error e -> h e)

  let wait register =
    Deferred.create (fun iv ->
        ignore (register (fun v -> Ivar.fill_if_empty iv v) : unit -> unit))

  let now = Unix.gettimeofday

  type scope = unit

  let spawn () f = don't_wait_for (f ())

  let timer () d (f : unit -> unit) =
    let ev = Clock.Event.run_after (Core.Time_float.Span.of_sec d) f () in
    fun () -> Clock.Event.abort_if_possible ev ()

  type socket = {
    socket : ([ `Active ], Socket.Address.Inet.t) Socket.t;
    reader : Reader.t;
    writer : Writer.t;
    mutable closed : bool;
  }

  let connect () ~host ~port =
    Deferred.bind
      (Tcp.connect
         (Tcp.Where_to_connect.of_host_and_port
            { Core.Host_and_port.host; port }))
      ~f:(fun (socket, reader, writer) ->
        (* Write errors end [write] (below) rather than the program. *)
        Writer.set_raise_when_consumer_leaves writer false;
        Monitor.detach (Writer.monitor writer);
        Deferred.return { socket; reader; writer; closed = false })

  let read s buf ~off ~len =
    if s.closed then Deferred.return 0
    else
      Deferred.map
        (Monitor.try_with ~extract_exn:true (fun () ->
             Reader.read_bigsubstring s.reader
               (Core.Bigsubstring.create buf ~pos:off ~len)))
        ~f:(function
          | Ok (`Ok n) -> n
          | Ok `Eof -> 0
          | Error _ when s.closed -> 0
          | Error e -> raise e)

  let write s strings =
    if s.closed || Writer.is_closed s.writer then
      raise (Failure "write: socket closed")
    else (
      List.iter (fun str -> Writer.write s.writer str) strings;
      (* [choose] takes its handlers off the connection's [consumer_left]
         and [close_started] once the flush is there: a [Deferred.map] of
         them would stay until the connection ends, one per write. *)
      Deferred.bind
        (Deferred.choose
           [
             Deferred.choice (Writer.flushed s.writer) (fun () -> true);
             Deferred.choice (Writer.consumer_left s.writer) (fun () -> false);
             Deferred.choice (Writer.close_started s.writer) (fun () -> false);
           ])
        ~f:(fun ok ->
          if ok then Deferred.return ()
          else raise (Failure "write: connection closed")))

  let close s =
    if not s.closed then (
      s.closed <- true;
      (try Socket.shutdown s.socket `Both with _ -> ());
      don't_wait_for
        (Deferred.bind
           (Monitor.try_with (fun () -> Writer.close s.writer))
           ~f:(fun _ ->
             Deferred.ignore_m
               (Monitor.try_with (fun () -> Reader.close s.reader)))))
end

module C = Gcloud_grpc.Client_h2.Make (Runner)
include C

let credentials_of ?quota_project c =
  let c =
    match quota_project with
    | Some _ -> Gcloud_async.Auth.with_quota_project quota_project c
    | None -> c
  in
  Gcloud_async.Auth.credentials_provider c

let channel ?config ?port ?transport ?credentials ?quota_project ?allow_http
    ?on_event host =
  let credentials = Option.map (credentials_of ?quota_project) credentials in
  Channel.create ?config ?port ?transport ?credentials ?allow_http ?on_event ()
    host

let default_channel ?config ?port ?scopes ?quota_project ?on_event host =
  Deferred.bind
    (Gcloud_async.Auth.default (Gcloud_async.http ()) ?scopes ?quota_project ())
    ~f:(function
      | Ok c ->
          Deferred.return (channel ?config ?port ?on_event ~credentials:c host)
      | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.Auth e)))

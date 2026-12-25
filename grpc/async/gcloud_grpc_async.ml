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
end

exception Request_cancelled

(* httpc's Async driver: a request is cancelled by interrupting its waits
   ([Httpc_async.with_interrupt]). *)
module Http = struct
  type 'a io = 'a Deferred.t
  type scope = unit

  module H = Httpc_async

  let create () ~tls ~on_event config =
    Httpc_async.create ~tls ~config ~on_event ()

  let cancellable () register f =
    let interrupt = Ivar.create () in
    register (fun () -> Ivar.fill_if_empty interrupt ());
    Deferred.bind
      (Httpc_async.with_interrupt ~interrupt:(Ivar.read interrupt) f)
      ~f:(function
        | `Ok v -> Deferred.return v | `Interrupted -> raise Request_cancelled)
end

module C = Gcloud_grpc.Client.Make (Runner) (Http)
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

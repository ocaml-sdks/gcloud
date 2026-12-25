module Runner = struct
  type 'a io = 'a Lwt.t

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch

  let wait register =
    let p, r = Lwt.task () in
    let undo =
      register (fun v -> if Lwt.is_sleeping p then Lwt.wakeup_later r v)
    in
    Lwt.on_cancel p undo;
    p

  let now = Unix.gettimeofday

  type scope = unit

  let spawn () f = Lwt.async f

  let timer () d f =
    let p = Lwt_unix.sleep d in
    Lwt.on_success p f;
    fun () -> Lwt.cancel p
end

(* httpc's Lwt driver: a request is cancelled with its promise. *)
module Http = struct
  type 'a io = 'a Lwt.t
  type scope = unit

  module H = Httpc_lwt

  let create () ~tls ~on_event config =
    Httpc_lwt.create ~tls ~config ~on_event ()

  let cancellable () register f =
    let p = f () in
    register (fun () -> Lwt.cancel p);
    p
end

module C = Gcloud_grpc.Client.Make (Runner) (Http)
include C

let credentials_of ?quota_project c =
  let c =
    match quota_project with
    | Some _ -> Gcloud_lwt.Auth.with_quota_project quota_project c
    | None -> c
  in
  Gcloud_lwt.Auth.credentials_provider c

let channel ?config ?port ?transport ?credentials ?quota_project ?allow_http
    ?on_event host =
  let credentials = Option.map (credentials_of ?quota_project) credentials in
  Channel.create ?config ?port ?transport ?credentials ?allow_http ?on_event ()
    host

let default_channel ?config ?port ?scopes ?quota_project ?on_event host =
  Lwt.bind
    (Gcloud_lwt.Auth.default (Gcloud_lwt.http ()) ?scopes ?quota_project ())
    (function
      | Ok c -> Lwt.return (channel ?config ?port ?on_event ~credentials:c host)
      | Error e -> Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.Auth e)))

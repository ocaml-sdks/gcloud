(* Gcloud_grpc_navette over httpc's Lwt driver: the same functions as
   Gcloud_grpc_lwt. *)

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

module C = Gcloud_grpc_navette.Make (Gcloud_grpc_lwt.Runner) (Http)
include C

let credentials_of = Gcloud_grpc_lwt.credentials_of

let channel ?config ?port ?transport ?credentials ?quota_project ?on_event host
    =
  let credentials = Option.map (credentials_of ?quota_project) credentials in
  Channel.create ?config ?port ?transport ?credentials ?on_event () host

let default_channel ?config ?port ?scopes ?quota_project ?on_event host =
  Lwt.bind
    (Gcloud_lwt.Auth.default (Gcloud_lwt.http ()) ?scopes ?quota_project ())
    (function
      | Ok c -> Lwt.return (channel ?config ?port ?on_event ~credentials:c host)
      | Error e -> Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.Auth e)))

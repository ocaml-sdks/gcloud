(* checks/grpc/soak/soak_lwt.ml over Gcloud_grpc_navette_lwt, with each
   channel's httpc counters and connections every minute and at the end
   (the scenario's count of calls open reads Gcloud_grpc.Connection,
   which this client does not have: it reads 0). *)

let channels = ref []
let start = Unix.gettimeofday ()

let print_stats () =
  List.iter
    (fun (host, ch) ->
      let s : Httpc.Client.stats = Gcloud_grpc_navette_lwt.http_stats ch in
      let conns =
        List.map
          (fun (i : Httpc.Client.connection_info) ->
            Printf.sprintf "#%d %d calls, %.0f s%s" i.connection i.requests
              i.age
              (if i.leaving then ", leaving" else ""))
          (Gcloud_grpc_navette_lwt.http_connections ch)
      in
      Printf.printf
        "%8.1f httpc %s: opened %d, connect failures %d, failures %d, goaways \
         %d, retired %d, requests %d, busy PINGs %d, idle PINGs %d, unanswered \
         PINGs %d; connections [%s]\n\
         %!"
        (Unix.gettimeofday () -. start)
        host s.opened s.connect_failures s.failures s.goaways s.retired
        s.requests s.busy_pings s.idle_pings s.unanswered_pings
        (String.concat "; " conns))
    (List.rev !channels)

let rec stats_loop () =
  Lwt.bind (Lwt_unix.sleep 60.) (fun () ->
      print_stats ();
      stats_loop ())

module S = Soak_scenario.Scenario.Make (struct
  include Gcloud_grpc_navette_lwt

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch
  let name = "navlwt"

  type auth = Gcloud_lwt.Auth.credentials

  let auth () =
    Lwt.bind
      (Gcloud_lwt.Auth.default (Gcloud_lwt.http ()) ())
      (function
        | Ok c -> Lwt.return c
        | Error e -> Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.Auth e)))

  let credentials_of c = Gcloud_grpc_navette_lwt.credentials_of c

  let token_expiry c =
    Lwt.map
      (function Ok (t : Gcloud_auth.token) -> t.expiry | Error _ -> None)
      (Gcloud_lwt.Auth.token c)

  let channel ~on_event ~credentials host =
    let ch =
      Gcloud_grpc_navette_lwt.Channel.create ~on_event ~credentials () host
    in
    channels := (host, ch) :: !channels;
    ch

  let sleep = Lwt_unix.sleep
  let all l = Lwt.join (List.map (fun f -> f ()) l)
  let with_scope f = f ()

  module Sub = Nav_lwt.Sub

  let sub x = x

  module Bqs = Nav_lwt.Bqs

  let bqs x = x
end)

let () =
  Lwt.async_exception_hook := S.uncaught;
  Lwt.async stats_loop;
  let code = Lwt_main.run (S.main ()) in
  print_stats ();
  exit code

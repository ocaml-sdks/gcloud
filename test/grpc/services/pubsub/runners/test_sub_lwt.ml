(* Gcloud_pubsub_grpc_lwt over localhost TLS (Sub_scenarios), and
   subscribe's cancellation: a cancelled promise stops the subscriber. *)

module Fake = Gcloud_grpc_fake
module Fps = Fake_pubsub_grpc

module R = struct
  include Gcloud_grpc_lwt

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch
  let name = "lwt"

  let channel ?config ~transport ~port host =
    Gcloud_grpc_lwt.channel ?config ~transport ~port host

  let emulator_channel ~getenv =
    Gcloud_pubsub_grpc_lwt.emulator_channel ~getenv ~config:Sub_scenarios.config
      ()

  let run f = Lwt_main.run (f ())
  let sleep = Lwt_unix.sleep

  module Sub = Gcloud_pubsub_grpc_lwt

  let unscope x = x
end

module S = Sub_scenarios.Make (R)

let cancellation () =
  let srv, ps = Sub_scenarios.start_pubsub () in
  let locked f = Sub_scenarios.locked srv f in
  let ch = S.channel srv in
  let open Lwt.Syntax in
  R.run (fun () ->
      let p =
        Gcloud_pubsub_grpc_lwt.subscribe ~settings:S.settings ~grace:0.2 ch
          Sub_scenarios.sub_name (fun _ -> Lwt.return_unit)
      in
      locked (fun () -> Fps.publish ps "a");
      let* ok = S.poll (fun () -> locked (fun () -> Fps.acked ps = [ "a" ])) in
      Sub_scenarios.check "lwt: acked" ok;
      Lwt.cancel p;
      Sub_scenarios.check "lwt: cancelled"
        (match Lwt.state p with Lwt.Fail Lwt.Canceled -> true | _ -> false);
      (* Stopped in the background: the stream half-closed. *)
      let* ok =
        S.poll (fun () ->
            locked (fun () ->
                List.for_all
                  (fun (p : Fps.pull) -> Fake.Stream.half_closed p.fs)
                  (Fps.pulls ps)))
      in
      Sub_scenarios.check "lwt: stopped" ok;
      R.Channel.shutdown ~grace:1. ch);
  Fake_tcp.stop srv

let () =
  ignore (Unix.alarm 120);
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  S.all ();
  cancellation ();
  Printf.printf "subscriber lwt: %d checks passed\n" !Sub_scenarios.checks

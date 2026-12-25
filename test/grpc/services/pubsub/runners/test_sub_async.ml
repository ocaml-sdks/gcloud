(* Gcloud_pubsub_grpc_async over localhost TLS (Sub_scenarios), stopped
   explicitly (Async has no cancellation). *)

open Async_kernel

module R = struct
  include Gcloud_grpc_async

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let fail = raise

  let catch f h =
    Deferred.bind (Monitor.try_with ~extract_exn:true f) ~f:(function
      | Ok v -> Deferred.return v
      | Error e -> h e)

  let name = "async"

  let channel ?config ~transport ~port host =
    Gcloud_grpc_async.channel ?config ~transport ~port host

  let emulator_channel ~getenv =
    Gcloud_pubsub_grpc_async.emulator_channel ~getenv
      ~config:Sub_scenarios.config ()

  let run f = Async_unix.Thread_safe.block_on_async_exn f
  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)

  module Sub = Gcloud_pubsub_grpc_async

  let unscope x = x
end

module S = Sub_scenarios.Make (R)

let () =
  ignore (Unix.alarm 120);
  S.all ();
  Printf.printf "subscriber async: %d checks passed\n" !Sub_scenarios.checks

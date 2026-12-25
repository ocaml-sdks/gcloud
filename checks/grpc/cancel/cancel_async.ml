(* The cancel check (scenario.ml) with gcloud-grpc-async. *)

open Async_kernel

module S = Cancel_scenario.Scenario.Make (struct
  include Gcloud_grpc_async

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f

  let catch f h =
    Deferred.bind (Monitor.try_with ~extract_exn:true f) ~f:(function
      | Ok v -> Deferred.return v
      | Error e -> h e)

  let name = "cancel-async"
  let channel () = Gcloud_grpc_async.default_channel "pubsub.googleapis.com"

  let channel_with_events on_event =
    Gcloud_grpc_async.default_channel ~on_event "pubsub.googleapis.com"

  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)
end)

let () = exit (Async_unix.Thread_safe.block_on_async_exn S.main)

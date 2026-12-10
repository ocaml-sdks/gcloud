(* The subscriber's live checks (scenarios.ml) with Async. *)

open Async_kernel

module S = Subscriber_live_scenarios.Scenarios.Make (struct
  include Gcloud_grpc_async

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let fail = raise

  let catch f h =
    Deferred.bind (Monitor.try_with ~extract_exn:true f) ~f:(function
      | Ok v -> Deferred.return v
      | Error e -> h e)

  let name = "async"
  let channel () = Gcloud_grpc_async.default_channel "pubsub.googleapis.com"
  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)
  let all l = Deferred.all_unit (List.map (fun f -> f ()) l)

  module Sub = Gcloud_pubsub_grpc_async

  let unscope x = x
  let subscribe_until = None
end)

let () = exit (Async_unix.Thread_safe.block_on_async_exn S.main)

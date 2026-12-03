(* The reporter and the writer's own requests, with Gcloud_logging_async. *)

open Async_kernel

module S = Loop_scenarios.Make (struct
  type 'a io = 'a Deferred.t
  type client = Gcloud_async.Client.t
  type switch = unit

  let name = "Async"
  let all_sources = false

  let client ?log ~base_url () =
    Gcloud_async.Client.make ?log ~base_url ~timeout:10.
      ~retry:Gcloud_runtime.Retry.none
      (Gcloud_runtime.Bearer Loop_scenarios.token)

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)

  module Lg = Gcloud_logging_async

  let with_switch f = f ()
end)

let () = Async_unix.Thread_safe.block_on_async_exn (fun () -> S.main ())

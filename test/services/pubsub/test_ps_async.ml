(* Http_scenarios with Gcloud_pubsub_async. *)

open Async_kernel
module Ps = Gcloud_pubsub_async

module S = Ps_http.Http_scenarios.Make (struct
  include Ps

  let client ~base_url =
    Gcloud_async.Client.make ~base_url ~timeout:10. Gcloud_runtime.Anonymous

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let catch = Gcloud_async.Io.catch
  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)
  let use x = x

  let topic_names ~project ~page_size c =
    Deferred.map
      (Pipe.to_list (Ps.topics ~project ~page_size c))
      ~f:
        (List.map (function
          | Ok (t : Gcloud_pubsub_v1.Topic.t) -> t.name
          | Error e -> raise e))
end)

let () =
  let server = Fake_api.start () in
  Async_unix.Thread_safe.block_on_async_exn (fun () -> S.main server);
  Fake_api.stop server

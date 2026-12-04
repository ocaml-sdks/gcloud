(* The live check (scenario.ml) with Gcloud_pubsub_async. *)

open Async_kernel

let () =
  exit
    (Async_unix.Thread_safe.block_on_async_exn (fun () ->
         Deferred.bind (Gcloud_async.Client.default ()) ~f:(fun client ->
             let module S = Ps_live_scenario.Scenario.Make (struct
               include Gcloud_pubsub_async

               let name = "async"
               let client = client
               let return = Deferred.return
               let bind x f = Deferred.bind x ~f
               let catch = Gcloud_async.Io.catch
               let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)
               let now = Unix.gettimeofday
               let in_scope f = f (fun x -> x)

               let topic_names ~project c =
                 Deferred.map
                   (Pipe.to_list (topics ~project ~page_size:50 c))
                   ~f:
                     (List.map (function
                       | Ok (t : Gcloud_pubsub_v1.Topic.t) -> t.name
                       | Error e -> raise e))
             end) in
             S.main ())))

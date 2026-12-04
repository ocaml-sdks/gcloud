(* The Logging live checks (scenarios.ml) with Async. *)

open Async_kernel

let () =
  exit
    (Async_unix.Thread_safe.block_on_async_exn (fun () ->
         Deferred.bind (Gcloud_async.Client.default ()) ~f:(fun client ->
             let module S =
               Logging_live_scenarios.Scenarios.Make
                 (struct
                   type 'a t = 'a Deferred.t
                   type switch = unit

                   let name = "async"
                   let return = Deferred.return
                   let bind x f = Deferred.bind x ~f
                   let catch = Gcloud_async.Io.catch

                   let sleep d =
                     Async_unix.after (Core.Time_float.Span.of_sec d)

                   let now = Unix.gettimeofday
                   let with_switch f = f ()
                 end)
                 (Gcloud_logging_async)
                 (struct
                   let client = client
                   let metadata = Gcloud_logging_async.metadata ()

                   let entries lg ~filter =
                     Deferred.map
                       (Pipe.to_list
                          (Gcloud_logging_async.entries ~filter ~page_size:2 lg))
                       ~f:(List.map (function Ok e -> e | Error e -> raise e))
                 end)
             in
             S.main ())))

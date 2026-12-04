(* The BigQuery live checks (scenarios.ml) with Async. *)

open Async_kernel

let () =
  exit
    (Async_unix.Thread_safe.block_on_async_exn (fun () ->
         Deferred.bind (Gcloud_async.Client.default ()) ~f:(fun client ->
             let module S =
               Bigquery_live_scenarios.Scenarios.Make
                 (struct
                   type 'a t = 'a Deferred.t

                   let name = "async"
                   let return = Deferred.return
                   let bind x f = Deferred.bind x ~f
                   let catch = Gcloud_async.Io.catch
                   let fail = Gcloud_async.Io.fail

                   let sleep d =
                     Async_unix.after (Core.Time_float.Span.of_sec d)
                 end)
                 (Gcloud_bigquery_async)
                 (struct
                   let client = client
                   let run op = Gcloud_async.run client op

                   let rows bq page =
                     Deferred.map
                       (Pipe.to_list (Gcloud_bigquery_async.rows bq page))
                       ~f:(List.map (function Ok r -> r | Error e -> raise e))
                 end)
             in
             S.main ())))

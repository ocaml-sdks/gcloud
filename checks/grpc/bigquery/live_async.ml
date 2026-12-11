(* The BigQuery Storage live checks (scenarios.ml) with Async. *)

open Async_kernel

let () =
  exit
    (Async_unix.Thread_safe.block_on_async_exn (fun () ->
         Deferred.bind (Gcloud_async.Client.default ()) ~f:(fun client ->
             let module S = Bqs_live_scenarios.Scenarios.Make (struct
               type 'a io = 'a Deferred.t

               let return = Deferred.return
               let bind x f = Deferred.bind x ~f
               let fail = raise

               let catch f h =
                 Deferred.bind (Monitor.try_with ~extract_exn:true f)
                   ~f:(function
                   | Ok v -> Deferred.return v
                   | Error e -> h e)

               let name = "async"

               module Bq = Gcloud_bigquery_async
               module Bqs = Gcloud_bigquery_storage_async

               let rest ~project = Bq.v ~project client

               let channel () =
                 Gcloud_grpc_async.default_channel
                   "bigquerystorage.googleapis.com"

               let shutdown ch = Gcloud_grpc_async.Channel.shutdown ~grace:2. ch
             end) in
             S.main ())))

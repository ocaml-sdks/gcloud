(* The live check (scenario.ml) with Gcloud_datastore_async. *)

open Async_kernel

let () =
  exit
    (Async_unix.Thread_safe.block_on_async_exn (fun () ->
         Deferred.bind (Gcloud_async.Client.default ()) ~f:(fun client ->
             let module S = Ds_live_scenario.Scenario.Make (struct
               include Gcloud_datastore_async

               let name = "async"
               let client = client
               let return = Deferred.return
               let bind x f = Deferred.bind x ~f
               let catch = Gcloud_async.Io.catch
               let now = Unix.gettimeofday
               let run_op op = Gcloud_async.run client op

               let wait op =
                 Gcloud_async.Operation.wait ~deadline:600. client op

               let both f g = Deferred.both (f ()) (g ())

               let result_count q =
                 Pipe.fold_without_pushback (results client q) ~init:0
                   ~f:(fun n -> function
                   | Ok _ -> n + 1
                   | Error e -> raise e)

               (* Async has no cancellation: [f], then a failure, which
                  rolls the transaction back. *)
               let cancel_in_transaction p f =
                 catch
                   (fun () ->
                     Deferred.map
                       (run_transaction client p (fun tx ->
                            Deferred.bind (f tx) ~f:(fun () -> raise Exit)))
                       ~f:(fun () -> "not failed"))
                   (fun e ->
                     return
                       ("no cancellation in Async; a failure: "
                      ^ Printexc.to_string e))
             end) in
             S.main ())))

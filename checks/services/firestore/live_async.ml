(* The live check (scenario.ml) with Gcloud_firestore_async. *)

open Async_kernel

let () =
  exit
    (Async_unix.Thread_safe.block_on_async_exn (fun () ->
         Deferred.bind (Gcloud_async.Client.default ()) ~f:(fun client ->
             let module S = Fs_live_scenario.Scenario.Make (struct
               include Gcloud_firestore_async

               let name = "async"
               let client = client
               let return = Deferred.return
               let bind x f = Deferred.bind x ~f
               let catch = Gcloud_async.Io.catch
               let now = Unix.gettimeofday
               let run_op op = Gcloud_async.run client op

               let wait op =
                 Gcloud_async.Operation.wait ~deadline:600. client op

               let doc_ids coll =
                 Deferred.map
                   (Pipe.to_list (documents ~page_size:4 client coll))
                   ~f:
                     (List.map (function
                       | Ok (d : Gcloud_firestore.document) ->
                           Gcloud_firestore.doc_id d.doc
                       | Error e -> raise e))

               (* Async has no cancellation: [f], then a failure, which
                  rolls the transaction back. *)
               let cancel_in_transaction db f =
                 catch
                   (fun () ->
                     Deferred.map
                       (run_transaction client db (fun tx ->
                            Deferred.bind (f tx) ~f:(fun () -> raise Exit)))
                       ~f:(fun () -> "not failed"))
                   (fun e ->
                     return
                       ("no cancellation in Async; a failure: "
                      ^ Printexc.to_string e))
             end) in
             S.main ())))

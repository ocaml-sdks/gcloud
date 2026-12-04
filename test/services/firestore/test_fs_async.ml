(* Scenarios with Gcloud_firestore_async. *)

open Async_kernel
module Fs = Gcloud_firestore_async

module S = Fs_scenarios.Scenarios.Make (struct
  include Fs

  let client ~base_url =
    Gcloud_async.Client.make ~base_url ~timeout:10. ~project:"p"
      ~retry:
        (Gcloud_runtime.Retry.make ~initial_delay:0.01 ~max_delay:0.01
           ~rate_limit_delay:0.01 ())
      Gcloud_runtime.Anonymous

  let run_op c op = Gcloud_async.run c op
  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let catch = Gcloud_async.Io.catch

  let doc_ids c coll =
    Deferred.map
      (Pipe.to_list (Fs.documents ~page_size:3 c coll))
      ~f:
        (List.map (function
          | Ok (d : Gcloud_firestore.document) -> Gcloud_firestore.doc_id d.doc
          | Error e -> raise e))

  (* Async has no cancellation: [f], then a failure. *)
  let cancel_in_transaction c db f =
    catch
      (fun () ->
        Deferred.map
          (Fs.run_transaction c db (fun tx ->
               Deferred.bind (f tx) ~f:(fun () -> raise Exit)))
          ~f:(fun () -> "not failed"))
      (fun e ->
        return ("no cancellation in Async; a failure: " ^ Printexc.to_string e))
end)

let () =
  let server = Fake_api.start () in
  Async_unix.Thread_safe.block_on_async_exn (fun () -> S.main server);
  Fake_api.stop server

(* Scenarios with Gcloud_datastore_async. *)

open Async_kernel
module Ds = Gcloud_datastore_async

module S = Ds_scenarios.Scenarios.Make (struct
  include Ds

  let client ~base_url =
    Gcloud_async.Client.make ~base_url ~timeout:10. ~project:"p"
      ~retry:
        (Gcloud_runtime.Retry.make ~initial_delay:0.01 ~max_delay:0.01
           ~rate_limit_delay:0.01 ())
      Gcloud_runtime.Anonymous

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let catch = Gcloud_async.Io.catch
  let both f g = Deferred.both (f ()) (g ())

  let results c q =
    Deferred.map
      (Pipe.to_list (Ds.results c q))
      ~f:(List.map (function Ok r -> r | Error e -> raise e))

  (* Async has no cancellation: [f], then a failure. *)
  let cancel_in_transaction c p f =
    catch
      (fun () ->
        Deferred.map
          (Ds.run_transaction c p (fun tx ->
               Deferred.bind (f tx) ~f:(fun () -> raise Exit)))
          ~f:(fun () -> "not failed"))
      (fun e ->
        return ("no cancellation in Async; a failure: " ^ Printexc.to_string e))
end)

let () =
  let server = Fake_api.start () in
  Async_unix.Thread_safe.block_on_async_exn (fun () -> S.main server);
  Fake_api.stop server

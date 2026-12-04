(* The live check (scenario.ml) with Gcloud_secretmanager_async. *)

open Async_kernel

let () =
  exit
    (Async_unix.Thread_safe.block_on_async_exn (fun () ->
         Deferred.bind (Gcloud_async.Client.default ()) ~f:(fun client ->
             let module S = Sm_live_scenario.Scenario.Make (struct
               include Gcloud_secretmanager_async

               let name = "async"
               let client = client
               let return = Deferred.return
               let bind x f = Deferred.bind x ~f
               let catch = Gcloud_async.Io.catch
               let now = Unix.gettimeofday
               let run_op op = Gcloud_async.run client op

               let secret_names ?location ~project ~filter () =
                 Deferred.map
                   (Pipe.to_list (secrets ?location ~project ~filter client))
                   ~f:
                     (List.map (function
                       | Ok (s : Gcloud_secretmanager_v1.Secret.t) -> s.name
                       | Error e -> raise e))
             end) in
             S.main ())))

(* The soak check (scenario.ml) with Async. Errors raised in the
   background (to the monitor) are failures of the run, not its end. *)

open Async_kernel

module S = Soak_scenario.Scenario.Make (struct
  include Gcloud_grpc_async

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let fail = raise

  let catch f h =
    Deferred.bind (Monitor.try_with ~extract_exn:true f) ~f:(function
      | Ok v -> Deferred.return v
      | Error e -> h e)

  let name = "async"

  type auth = Gcloud_async.Auth.credentials

  let auth () =
    Deferred.map
      (Gcloud_async.Auth.default (Gcloud_async.http ()) ())
      ~f:(function
        | Ok c -> c
        | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.Auth e)))

  let credentials_of c = Gcloud_grpc_async.credentials_of c

  let token_expiry c =
    Deferred.map (Gcloud_async.Auth.token c) ~f:(function
      | Ok (t : Gcloud_auth.token) -> t.expiry
      | Error _ -> None)

  let channel ~on_event ~credentials host =
    Gcloud_grpc_async.Channel.create ~on_event ~credentials () host

  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)
  let all l = Deferred.all_unit (List.map (fun f -> f ()) l)
  let with_scope f = f ()

  module Sub = Gcloud_pubsub_grpc_async

  let sub x = x

  module Bqs = Gcloud_bigquery_storage_async

  let bqs x = x
end)

let () =
  exit
    (Async_unix.Thread_safe.block_on_async_exn (fun () ->
         Deferred.map
           (Monitor.try_with ~extract_exn:true ~rest:(`Call S.uncaught) S.main)
           ~f:(function
             | Ok code -> code
             | Error e ->
                 S.uncaught e;
                 1)))

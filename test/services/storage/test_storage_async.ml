(* The storage scenarios with Gcloud_storage_async. *)

open Async_kernel

let retry =
  { Openapi_runtime.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

module S = Storage_scenarios.Make (struct
  type 'a io = 'a Deferred.t
  type client = Gcloud_async.Client.t

  let client ?base_url () =
    Gcloud_async.Client.make ?base_url ~timeout:10. ~retry
      Gcloud_runtime.Anonymous

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let catch = Gcloud_async.Io.catch

  module St = Gcloud_storage_async

  let stream l = Gcloud_storage_async.of_pipe (Pipe.of_list l)

  let get_stream c ~bucket ~name =
    Deferred.bind (Gcloud_storage_async.get_pipe c ~bucket ~name) ~f:(function
      | None -> Deferred.return None
      | Some (_, body) ->
          Deferred.map (Pipe.to_list body) ~f:(fun l ->
              Some
                (String.concat ""
                   (List.map (function Ok s -> s | Error e -> raise e) l))))

  let names s =
    Deferred.map
      (Pipe.to_list (Gcloud_storage_async.to_pipe s))
      ~f:(fun l ->
        List.map
          (function
            | Ok e -> Storage_scenarios.entry_name e | Error e -> raise e)
          l)
end)

let () =
  let server = Fake_gcs.start () in
  Fun.protect
    ~finally:(fun () -> Fake_gcs.stop server)
    (fun () ->
      Async_unix.Thread_safe.block_on_async_exn (fun () -> S.main server))

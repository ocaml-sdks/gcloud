open Async_kernel
module Runner = Gcloud_services_runner_async
include Gcloud_datastore.Make (Runner)

let results ?read client q =
  Pipe.create_reader ~close_on_exception:false (fun w ->
      let rec batch q =
        Deferred.bind
          (Monitor.try_with (fun () -> run_query_batch ?read client q))
          ~f:(function
            | Error e -> Pipe.write_if_open w (Error (Monitor.extract_exn e))
            | Ok b ->
                let rec write = function
                  | [] -> return ()
                  | r :: rest ->
                      Deferred.bind (Pipe.write_if_open w (Ok r)) ~f:(fun () ->
                          write rest)
                in
                Deferred.bind (write b.results) ~f:(fun () ->
                    match Gcloud_datastore.next_query q b with
                    | Error m ->
                        Pipe.write_if_open w
                          (Error (Failure ("Gcloud_datastore: " ^ m)))
                    | Ok None -> return ()
                    | Ok (Some q) ->
                        if Pipe.is_closed w then return () else batch q))
      in
      batch q)

open Async_kernel

module Runner = struct
  include Gcloud_async.Runner
  module Media = Gcloud_async.Media

  let project_id c =
    match Gcloud_async.Client.credentials c with
    | Some cr ->
        Deferred.map (Gcloud_async.Auth.project_id cr) ~f:(function
          | Some _ as p -> p
          | None -> Gcloud_async.Auth.quota_project cr)
    | None -> return (Sys.getenv_opt "GOOGLE_CLOUD_PROJECT")
end

include Gcloud_bigquery.Make (Runner)

let rows t (page : Gcloud_bigquery.page) =
  Pipe.create_reader ~close_on_exception:false (fun w ->
      let rec loop (page : Gcloud_bigquery.page) =
        if Pipe.is_closed w then return ()
        else
          Deferred.bind
            (Pipe.transfer_in w
               ~from:(Core.Queue.of_list (List.map Result.ok page.rows)))
            ~f:(fun () ->
              if Pipe.is_closed w then return ()
              else
                Deferred.bind
                  (Monitor.try_with ~extract_exn:true (fun () ->
                       next_page t page))
                  ~f:(function
                    | Ok None -> return ()
                    | Ok (Some p) -> loop p
                    | Error e -> Pipe.write_if_open w (Error e)))
      in
      loop page)

open Async_kernel

module Runner = struct
  include Gcloud_async.Runner

  let project_id c =
    match Gcloud_async.Client.credentials c with
    | Some cr ->
        Deferred.map (Gcloud_async.Auth.project_id cr) ~f:(function
          | Some _ as p -> p
          | None -> Gcloud_async.Auth.quota_project cr)
    | None -> return (Sys.getenv_opt "GOOGLE_CLOUD_PROJECT")

  type switch = unit

  let spawn () f = don't_wait_for (f ())

  let signal () =
    let iv = Ivar.create () in
    ((fun () -> Ivar.read iv), fun () -> Ivar.fill_if_empty iv ())
end

include Gcloud_logging.Make (Runner)

let default_project = project

let metadata () =
  let http = Gcloud_async.http () in
  {
    on_gce = (fun () -> Gcloud_async.Auth.Metadata.detect http ());
    get =
      (fun path ->
        Deferred.map
          (Gcloud_async.Auth.Metadata.get http path)
          ~f:Result.to_option);
  }

let entries ?project ?resource_names ?filter ?order ?since ?until ?page_size t =
  Pipe.create_reader ~close_on_exception:false (fun w ->
      Deferred.bind
        (Monitor.try_with ~extract_exn:true (fun () ->
             match project with Some p -> return p | None -> default_project t))
        ~f:(function
          | Error e -> Pipe.write_if_open w (Error e)
          | Ok project ->
              Pipe.transfer
                (Gcloud_async.items (client t)
                   (list_entries_op ?resource_names ?filter ?order ?since ?until
                      ?page_size project))
                w
                ~f:(Result.map Gcloud_logging.Entry.of_raw)))

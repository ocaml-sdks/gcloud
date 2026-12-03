open Async_kernel

module Runner = struct
  include Gcloud_async.Runner

  let project_id = Gcloud_async.Client.project

  type switch = unit

  let spawn () f = don't_wait_for (f ())

  let signal () =
    let iv = Ivar.create () in
    ((fun () -> Ivar.read iv), fun () -> Ivar.fill_if_empty iv ())

  let key : unit Core.Univ_map.Key.t =
    Core.Univ_map.Key.create ~name:"gcloud_logging_own" Core.sexp_of_unit

  let own f = Async_kernel_scheduler.with_local key (Some ()) ~f
  let in_own () = Async_kernel_scheduler.find_local key <> None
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
          | Ok project -> (
              match
                list_entries_op ?resource_names ?filter ?order ?since ?until
                  ?page_size project
              with
              | exception e -> Pipe.write_if_open w (Error e)
              | op ->
                  Pipe.transfer
                    (Gcloud_async.items (client t) op)
                    w
                    ~f:(Result.map Gcloud_logging.Entry.of_raw))))

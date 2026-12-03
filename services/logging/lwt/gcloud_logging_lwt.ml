module Runner = struct
  include Gcloud_lwt.Runner

  let project_id = Gcloud_lwt.Client.project

  type switch = unit

  let spawn () f = Lwt.async f

  let signal () =
    let p, r = Lwt.wait () in
    ((fun () -> p), fun () -> if Lwt.is_sleeping p then Lwt.wakeup_later r ())

  let key : unit Lwt.key = Lwt.new_key ()
  let own f = Lwt.with_value key (Some ()) f
  let in_own () = Lwt.get key <> None
end

include Gcloud_logging.Make (Runner)

let default_project = project

let metadata () =
  let http = Gcloud_lwt.http () in
  {
    on_gce = (fun () -> Gcloud_lwt.Auth.Metadata.detect http ());
    get =
      (fun path ->
        Lwt.map Result.to_option (Gcloud_lwt.Auth.Metadata.get http path));
  }

let entries ?project ?resource_names ?filter ?order ?since ?until ?page_size t =
  let open Lwt.Syntax in
  fun () ->
    let* project =
      match project with Some p -> Lwt.return p | None -> default_project t
    in
    Lwt_seq.map Gcloud_logging.Entry.of_raw
      (Gcloud_lwt.items (client t)
         (list_entries_op ?resource_names ?filter ?order ?since ?until
            ?page_size project))
      ()

module Runner = struct
  include Gcloud_eio.Runner

  let project_id = Gcloud_eio.Client.project

  type switch = Eio.Switch.t

  let spawn sw f = Eio.Fiber.fork ~sw f

  let signal () =
    let p, r = Eio.Promise.create () in
    ( (fun () -> Eio.Promise.await p),
      fun () -> ignore (Eio.Promise.try_resolve r ()) )

  let key : unit Eio.Fiber.key = Eio.Fiber.create_key ()
  let own f = Eio.Fiber.with_binding key () f

  (* Logs may be called outside any fibre (before Eio_main.run, from a
     systhread): not the writer's. *)
  let in_own () = try Eio.Fiber.get key <> None with _ -> false
end

include Gcloud_logging.Make (Runner)

let default_project = project

let metadata conn =
  let http = Gcloud_eio.http conn in
  {
    on_gce = (fun () -> Gcloud_eio.Auth.Metadata.detect http ());
    get =
      (fun path -> Result.to_option (Gcloud_eio.Auth.Metadata.get http path));
  }

let entries ?project ?resource_names ?filter ?order ?since ?until ?page_size t
    () =
  let project = match project with Some p -> p | None -> default_project t in
  Seq.map Gcloud_logging.Entry.of_raw
    (Gcloud_eio.items (client t)
       (list_entries_op ?resource_names ?filter ?order ?since ?until ?page_size
          project))
    ()

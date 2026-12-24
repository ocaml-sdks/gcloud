(* Names with dot segments: ids that are, or contain, "." or ".." would leave
   the resource they belong under once a path is resolved (fetch removes dot
   segments, %2E%2E included, and so may a server or a proxy; httpc sends
   them raw). Each call must fail with
   Invalid_argument before any request: the fake (which answers everything) must
   see none. One request at most per call, whatever happens. *)

module type RUNNER = sig
  type 'a io
  type client

  val name : string

  val attempt : (unit -> unit io) -> (unit, exn) result
  (** Run a call to its end. *)

  val secret_get :
    ?version:string -> project:string -> client -> string -> unit io

  val publish_one : project:string -> client -> string -> unit io
  val list_topics : project:string -> client -> unit io
  val object_delete : client -> bucket:string -> name:string -> unit io
  val object_stat : client -> bucket:string -> name:string -> unit io
  val delete_log : project:string -> client -> string -> unit io
  val run : client -> 'a Gcloud_runtime.op -> unit io
end

module Make (R : RUNNER) = struct
  let main server c =
    Fake_api.set_handler server (fun _ ->
        Fake_api.json {|{"name":"x","payload":{"data":"c2VjcmV0"}}|});
    let case what f =
      Fake_api.clear server;
      let r =
        match R.attempt f with
        | Ok () -> "succeeded"
        | Error (Invalid_argument m) -> "Invalid_argument: " ^ m
        | Error e -> Printexc.to_string e
      in
      Printf.printf "%s, %s:\n  %s\n" R.name what r;
      List.iter
        (fun (r : Fake_api.request) ->
          Printf.printf "  REQUEST %s %s\n" r.meth r.target)
        (Fake_api.requests server)
    in
    case "Secret Manager get, a secret ../../tenant-b/secrets/db-password"
      (fun () ->
        R.secret_get ~project:"tenant-a" c "../../tenant-b/secrets/db-password");
    case "Secret Manager get, a version ../../db-password/versions/latest"
      (fun () ->
        R.secret_get ~project:"tenant-a"
          ~version:"../../db-password/versions/latest" c "public");
    case "Secret Manager get, a full name with .. segments" (fun () ->
        R.secret_get ~project:"tenant-a" c
          "projects/tenant-a/secrets/../../tenant-b/secrets/db-password");
    case "Secret Manager get, a project ../tenant-b" (fun () ->
        R.secret_get ~project:"../tenant-b" c "db-password");
    case "Pub/Sub publish_one, a topic ../../tenant-b/topics/t" (fun () ->
        R.publish_one ~project:"tenant-a" c "../../tenant-b/topics/t");
    case "Pub/Sub list_topics, a project tenant-a/../tenant-b" (fun () ->
        R.list_topics ~project:"tenant-a/../tenant-b" c);
    case "Pub/Sub publish_one, a topic .." (fun () ->
        R.publish_one ~project:"tenant-a" c "..");
    case "Storage Objects.delete, an object .." (fun () ->
        R.object_delete c ~bucket:"my-bucket" ~name:"..");
    case "Storage Objects.stat, an object ." (fun () ->
        R.object_stat c ~bucket:"my-bucket" ~name:".");
    case "Logging delete_log, a log .." (fun () ->
        R.delete_log ~project:"tenant-a" c "..");
    (* The generated API (Gcloud_runtime.path_segment, path_reserved). *)
    case "generated Objects.delete, an object .." (fun () ->
        R.run c
          (Gcloud_storage_v1.Objects.delete ~bucket:"my-bucket" ~object_:".." ()));
    case "generated Versions.access, a name with .. segments" (fun () ->
        R.run c
          (Gcloud_secretmanager_v1.Projects.Secrets.Versions.access
             ~name:
               "projects/tenant-a/secrets/../../tenant-b/secrets/s/versions/1"
             ()));
    (* Names that are not dot segments go through. *)
    case "Storage Objects.stat, an object ...a..b/.c (kept)" (fun () ->
        R.object_stat c ~bucket:"my-bucket" ~name:"...a..b/.c")
end

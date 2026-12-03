(* The buckets of a project (default: the credentials'), with application
   default credentials: dune exec ./main.exe [PROJECT] *)

let main project =
  let open Lwt.Syntax in
  let* client = Gcloud_lwt.Client.default () in
  let* project =
    match project with
    | Some p -> Lwt.return p
    | None -> (
        let+ p = Gcloud_lwt.Client.project client in
        match p with Some p -> p | None -> failwith "no project: give one")
  in
  Lwt_seq.iter
    (fun (b : Gcloud_storage_v1.Bucket.t) ->
      Printf.printf "%s\t%s\n"
        (Option.value b.name ~default:"?")
        (Option.value b.location ~default:"?"))
    (Gcloud_lwt.items client (Gcloud_storage_v1.Buckets.list ~project ()))

let () =
  let project = if Array.length Sys.argv > 1 then Some Sys.argv.(1) else None in
  try Lwt_main.run (main project)
  with Gcloud_runtime.Error e ->
    Format.eprintf "%a@." Gcloud_runtime.pp_error e;
    exit 1

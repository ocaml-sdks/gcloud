(* The instances of a Compute Engine zone, with the binding generated in
   this project (compute.methods, compute.v1.json):
   dune exec ./main.exe ZONE [PROJECT] *)

let main ~zone project =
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
    (fun (i : Compute.Instance.t) ->
      Printf.printf "%s\t%s\t%s\n"
        (Option.value ~default:"?" i.name)
        (match i.status with
        | Some s -> Compute.Instance_status.to_string s
        | None -> "?")
        (match i.machine_type with
        | Some m -> Filename.basename m
        | None -> "?"))
    (Gcloud_lwt.items client (Compute.Instances.list ~project ~zone ()))

let () =
  match Array.to_list Sys.argv with
  | _ :: zone :: rest -> (
      let project = match rest with p :: _ -> Some p | [] -> None in
      try Lwt_main.run (main ~zone project)
      with Gcloud_runtime.Error e ->
        Format.eprintf "%a@." Gcloud_runtime.pp_error e;
        exit 1)
  | _ ->
      prerr_endline "usage: main.exe ZONE [PROJECT]";
      exit 2

(* An authenticated read-only call with application default credentials:
   the projects the caller can see (Cloud Resource Manager v3). *)

let ( let* ) = Lwt.bind

let projects =
  Gcloud_runtime.make ~meth:`GET
    ~base_url:"https://cloudresourcemanager.googleapis.com/"
    ~path:"/v3/projects:search"
    ~query:[ ("pageSize", "50") ]
    ~response:(Json Jsont.json) ()

let main () =
  let* client = Gcloud_lwt.Client.default () in
  Lwt.catch
    (fun () ->
      let* j = Gcloud_lwt.run client projects in
      (match
         Jsont.Json.decode
           Jsont.(
             Object.map Fun.id
             |> Object.mem "projects" ~dec_absent:[]
                  (list
                     (Object.map Fun.id
                     |> Object.mem "projectId" string
                     |> Object.skip_unknown |> Object.finish))
             |> Object.skip_unknown |> Object.finish)
           j
       with
      | Ok ids ->
          Printf.printf "projects: %d\n" (List.length ids);
          List.iter (Printf.printf "  %s\n") ids
      | Error e -> print_endline e);
      Lwt.return 0)
    (function
      | Gcloud_runtime.Error e ->
          Format.printf "%a@." Gcloud_runtime.pp_error e;
          Lwt.return 1
      | e -> Lwt.fail e)

let () = exit (Lwt_main.run (main ()))

(* md2mld DIR FILE.md: the odoc page of a guide. Links to the other guides
   (x.md) become references to their pages, all in the package gcloud,
   which every package depends on: references across packages do not
   resolve in dune's doc builds. Other relative links (examples, the
   README) go to the repository on GitHub: DIR is FILE's directory in
   the repository. Code spans naming {!references} become references. *)

let repository = "https://github.com/ocaml-sdks/gcloud/tree/main/"

let resolve dir dest =
  let parts =
    List.fold_left
      (fun acc p ->
        match (p, acc) with ".", _ -> acc | "..", _ :: r -> r | _ -> p :: acc)
      (List.rev (List.filter (( <> ) "") (String.split_on_char '/' dir)))
      (String.split_on_char '/' dest)
  in
  repository ^ String.concat "/" (List.rev parts)

let pages =
  [
    ("getting-started", "getting_started");
    ("coverage", "coverage");
    ("authentication", "authentication");
    ("generated-api", "generated_api");
    ("media", "media");
    ("services", "services");
    ("storage", "storage");
    ("pubsub", "pubsub");
    ("secretmanager", "secretmanager");
    ("bigquery", "bigquery");
    ("logging", "logging");
    ("firestore", "firestore");
    ("datastore", "datastore");
    ("vertexai", "vertexai");
    ("generating", "generating");
    ("javascript", "javascript");
    ("limits", "limits");
  ]

let references = [ "Gcloud_runtime.Error" ]

let () =
  match Sys.argv with
  | [| _; dir; file |] ->
      let link dest =
        let path =
          match String.index_opt dest '#' with
          | Some i -> String.sub dest 0 i
          | None -> dest
        in
        let base = Filename.remove_extension (Filename.basename path) in
        if Filename.check_suffix path ".md" then
          Option.map (fun page -> "page-" ^ page) (List.assoc_opt base pages)
        else None
      in
      (* Relative links to what is not a guide: to GitHub, before the
         conversion. *)
      let md = In_channel.with_open_bin file In_channel.input_all in
      let md =
        Str.global_substitute
          (Str.regexp "\\](\\([^)#:/][^):]*\\))")
          (fun s ->
            let dest = Str.matched_group 1 s in
            let path =
              match String.index_opt dest '#' with
              | Some i -> String.sub dest 0 i
              | None -> dest
            in
            let base = Filename.remove_extension (Filename.basename path) in
            if Filename.check_suffix path ".md" && List.mem_assoc base pages
            then Str.matched_string s
            else "](" ^ resolve dir dest ^ ")")
          md
      in
      (* Code spans naming these become references (in package gcloud,
         as the pages). *)
      let mld = Openapi_gen.Markdown_odoc.page ~link md in
      let mld =
        List.fold_left
          (fun mld r ->
            Str.global_replace
              (Str.regexp_string ("[" ^ r ^ "]"))
              ("{!" ^ r ^ "}")
              mld)
          mld references
      in
      print_string mld
  | _ ->
      prerr_endline "usage: md2mld DIR FILE.md";
      exit 2

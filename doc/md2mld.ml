(* md2mld FILE.md: the odoc page of a guide. Links to the other guides
   (x.md) become references to their pages, all in the package gcloud,
   which every package depends on: references across packages do not
   resolve in dune's doc builds. Other relative links (examples, the
   README) go to the repository on GitHub. *)

let repository = "https://github.com/vouillon/gcloud/tree/main/"

(* The directory of FILE in the repository (run by dune in
   _build/default/DIR). *)
let repo_dir file =
  let cwd = Sys.getcwd () in
  let marker = "_build/default" in
  let n = String.length marker in
  let rec find i =
    if i + n > String.length cwd then ""
    else if String.sub cwd i n = marker then
      let rest = String.sub cwd (i + n) (String.length cwd - i - n) in
      if rest = "" then "" else String.sub rest 1 (String.length rest - 1)
    else find (i + 1)
  in
  let parts =
    List.filter (( <> ) "")
      (String.split_on_char '/'
         (Filename.concat (find 0) (Filename.dirname file)))
  in
  List.rev
    (List.fold_left
       (fun acc p ->
         match (p, acc) with ".", _ -> acc | "..", _ :: r -> r | _ -> p :: acc)
       [] parts)

let resolve file dest =
  let parts =
    List.fold_left
      (fun acc p ->
        match (p, acc) with ".", _ -> acc | "..", _ :: r -> r | _ -> p :: acc)
      (List.rev (repo_dir file))
      (String.split_on_char '/' dest)
  in
  repository ^ String.concat "/" (List.rev parts)

let pages =
  [
    ("getting-started", "getting_started");
    ("authentication", "authentication");
    ("generated-api", "generated_api");
    ("media", "media");
    ("services", "services");
    ("storage", "storage");
    ("pubsub", "pubsub");
    ("secretmanager", "secretmanager");
    ("bigquery", "bigquery");
    ("logging", "logging");
    ("generating", "generating");
    ("javascript", "javascript");
    ("limits", "limits");
  ]

let () =
  match Sys.argv with
  | [| _; file |] ->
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
            else "](" ^ resolve file dest ^ ")")
          md
      in
      print_string (Openapi_gen.Markdown_odoc.page ~link md)
  | _ ->
      prerr_endline "usage: md2mld FILE.md";
      exit 2

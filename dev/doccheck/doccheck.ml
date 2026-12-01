(* doccheck OUT.mli DISCOVERY.json...: the descriptions (and enum value
   descriptions) of Discovery documents, converted to odoc as the generator
   does, as the docs of an interface, for odoc to check. *)

(* As gen/src/discovery.ml's fix_docs. *)
let list_item = Str.regexp "^\\([ \t]*[-*]\\)[ \t]*\n[ \t]*\\([^ \t\n]\\)"

let () =
  let out = open_out Sys.argv.(1) in
  let n = ref 0 in
  let add s =
    match
      Cloudflare_gen.Markdown_odoc.convert
        (Str.global_replace list_item "\\1 \\2" s)
    with
    | None -> ()
    | Some d ->
        incr n;
        if Cloudflare_gen.Markdown_odoc.comment_safe d then
          Printf.fprintf out "val d%d : unit\n(** %s *)\n\n" !n d
        else Printf.fprintf out "val d%d : unit [@@ocaml.doc %S]\n\n" !n d
  in
  let rec walk = function
    | `Assoc l ->
        List.iter
          (fun (k, v) ->
            match (k, v) with
            | "description", `String s -> add s
            | "enumDescriptions", `List l ->
                List.iter (function `String s -> add s | _ -> ()) l
            | _ -> walk v)
          l
    | `List l -> List.iter walk l
    | _ -> ()
  in
  for i = 2 to Array.length Sys.argv - 1 do
    walk (Yojson.Safe.from_file Sys.argv.(i))
  done;
  close_out out;
  Printf.printf "%d doc strings\n" !n

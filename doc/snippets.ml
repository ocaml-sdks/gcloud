(* snippets FILE.md DIR: FILE.md with each OCaml code block replaced by the
   region of a compiled example it names, so that the guides' examples
   compile (a diff rule; dune promote updates the Markdown). A block is
   named by the line before it, <!-- example: FILE.ml REGION -->, and the
   region is delimited in DIR/FILE.ml by (* BEGIN REGION *) and
   (* END REGION *) lines, its common indentation removed. An OCaml block
   without a name is an error. *)

let lines s = String.split_on_char '\n' s
let read f = In_channel.with_open_bin f In_channel.input_all

let indent l =
  let n = String.length l in
  let rec go i = if i < n && l.[i] = ' ' then go (i + 1) else i in
  go 0

let region dir file name =
  let path = Filename.concat dir file in
  let rec find = function
    | [] -> failwith (Printf.sprintf "%s: no region %s" path name)
    | l :: rest when String.trim l = Printf.sprintf "(* BEGIN %s *)" name ->
        let rec take acc = function
          | [] -> failwith (Printf.sprintf "%s: region %s not closed" path name)
          | l :: _ when String.trim l = Printf.sprintf "(* END %s *)" name ->
              List.rev acc
          | l :: rest -> take (l :: acc) rest
        in
        take [] rest
    | _ :: rest -> find rest
  in
  let body = find (lines (read path)) in
  let m =
    List.fold_left
      (fun m l -> if String.trim l = "" then m else min m (indent l))
      max_int body
  in
  List.map
    (fun l ->
      if String.length l >= m then String.sub l m (String.length l - m) else "")
    body

let marker l =
  let l = String.trim l in
  let pre = "<!-- example: " and post = " -->" in
  let np = String.length pre and nq = String.length post in
  if
    String.length l > np + nq
    && String.sub l 0 np = pre
    && String.sub l (String.length l - nq) nq = post
  then
    match
      String.split_on_char ' ' (String.sub l np (String.length l - np - nq))
    with
    | [ file; name ] -> Some (file, name)
    | _ -> None
  else None

let () =
  match Sys.argv with
  | [| _; md; dir |] ->
      let buf = Buffer.create 4096 in
      let out l =
        Buffer.add_string buf l;
        Buffer.add_char buf '\n'
      in
      let rec go prev = function
        | [] -> ()
        | l :: rest when String.trim l = "```ocaml" -> (
            out l;
            let rec skip = function
              | [] -> failwith (md ^ ": unterminated code block")
              | l :: rest when String.trim l = "```" -> rest
              | _ :: rest -> skip rest
            in
            let rest = skip rest in
            match marker prev with
            | Some (file, name) ->
                List.iter out (region dir file name);
                out "```";
                go "```" rest
            | None ->
                Printf.eprintf
                  "%s: an OCaml block not named by <!-- example: FILE.ml \
                   REGION -->\n"
                  md;
                exit 1)
        | l :: rest ->
            out l;
            go l rest
      in
      let ls = lines (read md) in
      (* The file's last newline. *)
      let ls = match List.rev ls with "" :: r -> List.rev r | _ -> ls in
      go "" ls;
      print_string (Buffer.contents buf)
  | _ ->
      prerr_endline "usage: snippets FILE.md DIR";
      exit 2

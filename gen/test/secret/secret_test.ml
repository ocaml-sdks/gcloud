(* The marks of the methods holding secrets (Profile_google.secret_methods)
   on synthetic documents (dune: what is printed). Run as secret_test
   GCLOUD_GEN. *)

let gen = Sys.argv.(1)
let read f = In_channel.with_open_bin f In_channel.input_all

(* A scratch directory, removed at exit. *)
let tmp =
  let d =
    Filename.concat
      (Filename.get_temp_dir_name ())
      (Printf.sprintf "gcloud-gen-secret-test-%06x"
         (Random.State.bits (Random.State.make_self_init ()) land 0xffffff))
  in
  Sys.mkdir d 0o700;
  let rec rm f =
    if Sys.is_directory f then (
      Array.iter (fun g -> rm (Filename.concat f g)) (Sys.readdir f);
      Sys.rmdir f)
    else Sys.remove f
  in
  at_exit (fun () -> rm d);
  d

let in_tmp f = Filename.concat tmp f

(* [text] with the scratch directory's path written TMP. *)
let hide text =
  let n = String.length tmp in
  let b = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < String.length text do
    if !i + n <= String.length text && String.sub text !i n = tmp then (
      Buffer.add_string b "TMP";
      i := !i + n)
    else (
      Buffer.add_char b text.[!i];
      incr i)
  done;
  Buffer.contents b

(* gcloud-gen DOC -o TMP/NAME: its exit code and what it printed; then,
   if it wrote the module, the functions made with ~secret:true and the
   number of "Secrets" notes of the interface. *)
let generate doc name =
  Printf.printf "== %s\n" doc;
  let out = in_tmp (name ^ ".out") in
  let code =
    Sys.command
      (Filename.quote_command gen ~stdout:out ~stderr:out
         [
           "--pages";
           "../pages.json";
           "--annotations";
           "../annotations";
           doc;
           "-o";
           in_tmp name;
         ])
  in
  Printf.printf "exit code %d\n" code;
  print_string (hide (read out));
  let ml = in_tmp (name ^ ".ml") in
  if Sys.file_exists ml then (
    let current = ref "" in
    List.iter
      (fun l ->
        if String.starts_with ~prefix:"let " l then
          current := List.nth (String.split_on_char ' ' (String.trim l)) 1
        else if String.trim l = "~secret:true" then
          Printf.printf "secret: %s\n" !current)
      (String.split_on_char '\n' (read ml));
    let notes =
      List.length
        (List.filter
           (fun l -> String.starts_with ~prefix:"{b Secrets:}" l)
           (String.split_on_char '\n' (read (in_tmp (name ^ ".mli")))))
    in
    Printf.printf "Secrets notes: %d\n" notes)

let () =
  (* A whole document of a version with the methods: marked (v1beta1 has
     no regional secrets, which is not an error). *)
  generate "secretmanager.v1beta1.json" "sm";
  (* A whole document without three of its version's methods: an
     error naming them, nothing written. *)
  generate "iamcredentials.v1.json" "iam";
  (* The same, pruned: the methods kept are marked. *)
  generate "pruned.json" "pruned"

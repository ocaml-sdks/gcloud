(* Subsets of the synthetic documents (dune: what is printed). Run as
   subset_test GCLOUD_GEN COMPARE. *)

let gen = Sys.argv.(1)
let compare_exe = Sys.argv.(2)
let read f = In_channel.with_open_bin f In_channel.input_all

(* A scratch directory, removed at exit. *)
let tmp =
  let d =
    Filename.concat
      (Filename.get_temp_dir_name ())
      (Printf.sprintf "gcloud-gen-subset-test-%06x"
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

(* A command's exit code, its output and errors printed (the scratch
   directory's path written TMP). *)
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

let run ?(show = true) prog args =
  let out = in_tmp "out.txt" in
  let code =
    Sys.command (Filename.quote_command prog ~stdout:out ~stderr:out args)
  in
  if show then print_string (hide (read out));
  code

let gcloud_gen ?show args = run ?show gen args

let check what code =
  if code <> 0 then Printf.printf "%s: exit code %d\n" what code

(* The multi-file form of a document (with options), into a new directory
   of the scratch one. *)
let generate ?(opts = []) dir doc =
  let d = in_tmp dir in
  Sys.mkdir d 0o700;
  check ("generating " ^ dir)
    (gcloud_gen ~show:false (opts @ [ "--no-dune"; doc; d; "lib"; "lib" ]));
  d

let compare ?opts ~methods doc =
  let name = Filename.remove_extension (Filename.basename methods) in
  let full = generate ?opts (name ^ ".whole") doc in
  let sub =
    generate
      ?opts:(Some (Option.value ~default:[] opts @ [ "--methods"; methods ]))
      name doc
  in
  Printf.printf "files: %s\n"
    (String.concat " " (List.sort compare (Array.to_list (Sys.readdir sub))));
  ignore (run compare_exe [ "--brief"; full; sub ])

let section title = Printf.printf "== %s\n" title
let example = [ "--pages"; "../pages.json"; "--annotations"; "../annotations" ]

let () =
  section "--list-methods ../discovery.json";
  check "list" (gcloud_gen [ "--list-methods"; "../discovery.json" ]);
  section "errors";
  List.iter
    (fun args ->
      Printf.printf "$ gcloud-gen %s\n" (hide (String.concat " " args));
      Printf.printf "exit code %d\n" (gcloud_gen args))
    [
      [
        "--methods";
        "unknown.methods";
        "--prune";
        in_tmp "x.json";
        "../discovery.json";
      ];
      [
        "--methods";
        "prefix.methods";
        "--prune";
        in_tmp "x.json";
        "../discovery.json";
      ];
      [
        "--methods";
        "empty.methods";
        "--prune";
        in_tmp "x.json";
        "../discovery.json";
      ];
      [ "--prune"; in_tmp "x.json"; "../discovery.json" ];
      (* The pruned document lacks it. *)
      [ "--methods"; "unknown.methods"; "forms.json"; "-o"; in_tmp "x" ];
      [ "../discovery.json"; "-o"; in_tmp "Bad" ];
      [ "--list-methods"; "not_json.json" ];
      [ "--list-methods"; "missing.json" ];
    ];
  section "forms.json: its methods and schemas";
  check "list" (gcloud_gen [ "--list-methods"; "forms.json" ]);
  let doc = Yojson.Safe.from_file "forms.json" in
  print_endline
    (String.concat " "
       (List.map fst
          (Yojson.Safe.Util.to_assoc (Yojson.Safe.Util.member "schemas" doc))));
  Printf.printf "%d lines (../discovery.json: %d)\n"
    (List.length (String.split_on_char '\n' (read "forms.json")) - 1)
    (List.length (String.split_on_char '\n' (read "../discovery.json")) - 1);
  section "forms.json: its record";
  print_string
    (let s = read "forms.json" in
     let i =
       let k = "  \"x-gcloud-gen\"" in
       let rec find i =
         if String.sub s i (String.length k) = k then i else find (i + 1)
       in
       find 0
     in
     String.sub s i (String.length s - i));
  section "subset_example.log (-o, the whole document with --methods)";
  print_string (read "subset_example.log");
  section "multi-file: ../discovery.json with --methods, forms.json";
  let from_whole =
    generate
      ~opts:(example @ [ "--methods"; "forms.methods" ])
      "from_whole" "../discovery.json"
  in
  let from_pruned = generate ~opts:example "from_pruned" "forms.json" in
  let names d = List.sort Stdlib.compare (Array.to_list (Sys.readdir d)) in
  let differing =
    List.filter
      (fun f ->
        (not (List.mem f (names from_pruned)))
        || read (Filename.concat from_whole f)
           <> read (Filename.concat from_pruned f))
      (names from_whole)
  in
  Printf.printf "%d files, %s\n"
    (List.length (names from_whole))
    (if differing = [] && names from_whole = names from_pruned then
       "the same bytes"
     else "differing: " ^ String.concat " " differing);
  section
    "multi-file subset of ../discovery.json (forms.methods) against the whole \
     binding";
  compare ~opts:example ~methods:"forms.methods" "../discovery.json";
  section "names.json: the pruned document's record";
  check "prune"
    (gcloud_gen
       [
         "--methods";
         "names.methods";
         "--prune";
         in_tmp "names.pruned.json";
         "names.json";
       ]);
  let names = Yojson.Safe.from_file (in_tmp "names.pruned.json") in
  print_endline
    (Yojson.Safe.pretty_to_string
       ( Yojson.Safe.Util.member "x-gcloud-gen" names
       |> Yojson.Safe.Util.to_assoc
       |> List.filter (fun (k, _) -> k <> "comment")
       |> fun l -> `Assoc l ));
  section
    "names.json: multi-file subset (names.methods) against the whole binding";
  compare ~methods:"names.methods" "names.json";
  section
    "names.json: the pruned document without its names, against the whole \
     binding";
  (match names with
  | `Assoc kv ->
      Out_channel.with_open_bin (in_tmp "unnamed.json") (fun oc ->
          Yojson.Safe.to_channel oc
            (`Assoc (List.filter (fun (k, _) -> k <> "x-gcloud-gen") kv)))
  | _ -> ());
  let full = generate "names.full" "names.json" in
  let unnamed = generate "unnamed" (in_tmp "unnamed.json") in
  ignore (run compare_exe [ "--brief"; full; unnamed ]);
  let oneof = [ "--merge-patch"; "--annotations"; "../oneof/annotations" ] in
  section "../oneof/discovery.json: things.get and things.patch";
  compare ~opts:oneof ~methods:"oneof.methods" "../oneof/discovery.json";
  section "../oneof/discovery.json: things.get, without the merge patch";
  compare ~opts:oneof ~methods:"oneof_get.methods" "../oneof/discovery.json";
  section "--dune-inc with --methods";
  check "dune-inc"
    (gcloud_gen
       (example
       @ [
           "--methods";
           "forms.methods";
           "--dune-inc";
           "../discovery.json";
           "gcloud_example_v1";
         ]))

(* Requests of the one-module library (-o) as a runner would send them. *)
module Ex = Subset_example
module Items = Ex.Projects.Items

let request (op : _ Gcloud_runtime.op) =
  let r =
    Openapi_runner.to_http
      ~auth:(Gcloud_runtime.runner_auth Gcloud_runtime.Anonymous)
      ~base_url:(Option.get (Openapi_runtime.request_base_url ~default:None op))
      op
  in
  Printf.printf "%s %s\n" r.meth r.url;
  List.iter
    (fun (k, v) -> if k <> "User-Agent" then Printf.printf "  %s: %s\n" k v)
    r.headers;
  Option.iter (Printf.printf "  %s\n") r.body

let decode (op : 'a Gcloud_runtime.op) s =
  match op.response with
  | Gcloud_runtime.Json c -> (
      match Gcloud_runtime.decode_json c s with
      | Ok v -> v
      | Error e -> failwith e)
  | _ -> failwith "not JSON"

let () =
  section "requests of subset_example (-o)";
  request
    (Items.get ~name:"projects/p/items/i" ~view:Items.Get_view.RAW
       ~projection:Items.Projection.ACL ());
  let items =
    decode
      (Items.query ~parent:"projects/p" ~body:(Ex.Item.make ()) ())
      {|[{"name":"a"},{"name":"b"}]|}
  in
  Printf.printf "a server stream: %d items\n" (List.length items);
  let widgets =
    Ex.Projects.Locations.list_widgets ~parent:"projects/p/locations/l" ()
  in
  request widgets;
  let page =
    decode widgets {|{"widgets":[{"name":"w"}],"nextPageToken":"t2"}|}
  in
  Printf.printf "page: %d items\n" (List.length page.Gcloud_runtime.Page.items);
  Option.iter request (Gcloud_runtime.Page.next widgets page);
  let module O = Gcloud_runtime.Operation in
  let archive = Items.archive ~name:"projects/p/items/i" () in
  request archive;
  let o = decode archive {|{"name":"projects/p/operations/o1","done":false}|} in
  request (O.get o);
  request (Option.get (O.cancel o));
  (match
     O.result
       (decode archive
          {|{"name":"projects/p/operations/o1","done":true,"response":{"name":"projects/p/items/i"}}|})
   with
  | Some (Ok (i : Ex.Item.t)) ->
      Printf.printf "archived: %s\n" (Option.get i.name)
  | _ -> print_endline "archived?");
  let u = Ex.Files.insert_media ~bucket:"b" ~name:"x" () in
  Printf.printf "insert_media: resumable %b, accept %s\n"
    (Gcloud_media.resumable u)
    (String.concat "; " (Gcloud_media.accept u));
  ignore (Ex.Files.get_media ~bucket:"b" ~file:"d/e" ());
  print_endline "get_media: made"

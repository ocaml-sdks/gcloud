(* The library generated from discovery.json: the generator's report, parts
   of generated interfaces (docs of enums, deprecation, pages, parameters),
   requests (reserved expansion, query parameters and their enums, int64 in
   queries, base URLs, credentials, Empty responses), and values decoded
   and encoded back (int64, uint64, bytes, enums, recursion, presence). *)

module Ex = Gcloud_example_v1
module Items = Ex.Projects.Items
module Locations = Ex.Projects.Locations

let request ?base_url ?(auth = Gcloud_runtime.Anonymous) op =
  let r =
    Cloudflare_runtime.to_http ?base_url
      ~auth:(Gcloud_runtime.runner_auth auth)
      (Gcloud_runtime.authorize auth op)
  in
  Printf.printf "%s %s\n" r.meth r.url;
  List.iter
    (fun (k, v) -> if k <> "User-Agent" then Printf.printf "  %s: %s\n" k v)
    r.headers;
  Option.iter (Printf.printf "  %s\n") r.body

let file f = print_string (In_channel.with_open_bin f In_channel.input_all)

(* The lines of a file from the one starting with [first] to the next one
   starting with [last]. *)
let section f first last =
  let lines =
    String.split_on_char '\n' (In_channel.with_open_bin f In_channel.input_all)
  in
  let rec drop = function
    | [] -> []
    | l :: r as all ->
        if String.starts_with ~prefix:first l then all else drop r
  in
  let rec take = function
    | [] -> []
    | l :: r -> if String.starts_with ~prefix:last l then [ l ] else l :: take r
  in
  match drop lines with
  | [] -> ()
  | l :: r -> List.iter print_endline (l :: take r)

let roundtrip name jsont s =
  match Gcloud_runtime.decode_json jsont s with
  | Error e -> Printf.printf "%s: decode error: %s\n" name e
  | Ok v ->
      Printf.printf "%s: %s\n" name
        (Result.get_ok (Jsont_bytesrw.encode_string jsont v))

let () =
  print_endline "== generator report";
  file "gen.log";
  print_endline "== schemas_6.mli: Widget_kind";
  section "schemas_6.mli" "module Widget_kind" "end";
  print_endline "== schemas_7.mli: the beginning";
  section "schemas_7.mli" "(** Schemas" "module Widget_spec";
  print_endline "== files.mli: list (a list item quirk, the Files schema)";
  section "files.mli" "(** Lists files." "  ((Schemas_10.Files_schema.t";
  print_endline "== projects_items.mli: operations and pages";
  section "projects_items.mli" "(** {b Request:} [POST /v1/{name}:archive]"
    "(** {1 Subresources}";
  print_endline "== projects_locations.mli";
  file "projects_locations.mli";
  print_endline "== requests";
  request
    (Items.get ~name:"projects/p 1/items/a/b" ~view:Items.Get_view.RAW
       ~projection:Items.Projection.ACL ());
  request ~base_url:"http://localhost:8085/"
    (Items.get ~name:"projects/p/items/i" ());
  request ~auth:(Gcloud_runtime.Api_key "k&y")
    (Items.list ~parent:"projects/p" ~page_size:2 ~min_size:9007199254740993L
       ~tags:[ "a"; "b" ] ~view:Items.List_view.FULL ());
  request ~auth:(Gcloud_runtime.Bearer "tok")
    (Items.create ~parent:"projects/p" ~item_id:"i"
       ~body:
         (Ex.Item.make ~name:"n"
            ~labels:(Gcloud_runtime.String_map.singleton "k" "v")
            ())
       ());
  (* Empty: unit. *)
  let (_ : unit Gcloud_runtime.op) =
    Items.delete ~name:"projects/p/items/i" ()
  in
  request (Items.delete ~name:"projects/p/items/i" ());
  request
    (Items.get_iam_policy ~resource:"projects/p/items/i"
       ~body:(Ex.Get_iam_policy_request.make ())
       ());
  request
    (Ex.Projects.Others.get_iam_policy ~resource:"projects/p/others/o"
       ~body:(Ex.Get_iam_policy_request.make ())
       ());
  request (Ex.Projects.Items.Notes.list ~parent:"projects/p/items/i" ());
  (* The same request line, two methods. *)
  request (Locations.get ~name:"projects/p/locations/l" ());
  request (Locations.get_config ~name:"projects/p/locations/l/config" ());
  request
    (Locations.search_widgets ~parent:"projects/p/locations/l"
       ~body:(Ex.Search_widgets_request.make ~page_token:"t" ())
       ());
  request
    (Ex.Files.insert ~bucket:"b/c" ~name:"x"
       ~body:(Ex.File.make ~name:"x" ())
       ());
  request (Ex.Files.copy ~bucket:"b" ());
  request (Ex.Files.get ~bucket:"b" ~file:"d/e" ());
  print_endline "== decode, encode";
  let s =
    {|{"name":"projects/p/items/i","size":"9007199254740993","count":3,"ratio":0.5,"createTime":"2026-12-01T00:00:00Z",
       "labels":{"env":"prod"},"payload":{"any":[1,"x",null]},"tags":["a"],"state":"ARCHIVED",
       "parent":{"name":"projects/p/items/h","state":"ACTIVE","size":42},"children":[{"name":"c"}],
       "owner":{"email":"e@example.com"},"tree":{"branches":[{"size":"1","tree":{}}]},"unknown":1}|}
  in
  (match Gcloud_runtime.decode_json Ex.Item.jsont s with
  | Error e -> print_endline ("decode error: " ^ e)
  | Ok (i : Ex.Item.t) ->
      Printf.printf "size: %Ld, state: %s, parent's size (a number): %Ld\n"
        (Option.get i.size)
        (Ex.Item_state.to_string (Option.get i.state))
        (match i.parent with Some { size = Some s; _ } -> s | _ -> -1L);
      print_endline
        (Result.get_ok (Jsont_bytesrw.encode_string Ex.Item.jsont i)));
  (* uint64 above Int64.max_int; bytes in base64url, written in base64. *)
  roundtrip "widget" Ex.Widget.jsont
    {|{"name":"w","serial":"18446744073709551615","blob":"-_8","kind":"SQUARE","spec":{"level":"HIGH"},"thing":{"other":{"name":"o"}}}|};
  (match
     Gcloud_runtime.decode_json Ex.Widget.jsont
       {|{"serial":"18446744073709551615","blob":"+/8=","kind":"OVAL"}|}
   with
  | Ok w ->
      Printf.printf "serial: %Ld (%s), blob: %S, kind: %s\n"
        (Option.get w.serial)
        (Gcloud_runtime.uint64_to_string (Option.get w.serial))
        (Option.get w.blob)
        (match w.kind with
        | Some (Other s) -> "Other " ^ s
        | Some k -> Ex.Widget_kind.to_string k
        | None -> "-")
  | Error e -> print_endline e);
  roundtrip "bad uint64" Ex.Widget.jsont {|{"serial":"18446744073709551616"}|}

(* A response, through an operation's codec. *)
let decode (op : 'a Gcloud_runtime.op) s =
  match op.response with
  | Gcloud_runtime.Json c -> (
      match Gcloud_runtime.decode_json c s with
      | Ok v -> v
      | Error e -> failwith e)
  | _ -> failwith "not JSON"

let () =
  print_endline "== operations";
  let module O = Gcloud_runtime.Operation in
  let show name (o : _ O.t) pp =
    Printf.printf "%s: %s, done %b: %s\n" name (O.name o) (O.is_done o)
      (match O.result o with
      | None -> "running"
      | Some (Ok v) -> pp v
      | Some (Error e) -> Format.asprintf "%a" Gcloud_runtime.pp_error e)
  in
  let archive = Items.archive ~name:"projects/p/items/i" () in
  let o = decode archive {|{"name":"projects/p/operations/o1","done":false}|} in
  show "archive" o (fun (i : Ex.Item.t) -> Option.get i.name);
  request (O.get o);
  request (Option.get (O.cancel o));
  show "archive"
    (decode archive
       {|{"name":"projects/p/operations/o1","done":true,"response":{"@type":"type.googleapis.com/example.Item","name":"projects/p/items/i"}}|})
    (fun (i : Ex.Item.t) -> Option.get i.name);
  show "purge"
    (decode
       (Items.purge ~name:"projects/p/items/i" ())
       {|{"name":"o2","done":true}|})
    (fun () -> "()");
  show "export"
    (decode
       (Items.export ~name:"projects/p/items/i" ())
       {|{"name":"o3","done":true,"response":{"uri":"gs://b/x"}}|})
    (fun j -> Result.get_ok (Jsont_bytesrw.encode_string Jsont.json j));
  show "restore"
    (decode
       (Items.restore ~name:"projects/p/items/i" ())
       {|{"name":"o4","done":true,"error":{"code":5,"message":"gone"}}|})
    (fun _ -> "?");
  print_endline "== pages";
  let next op s =
    match Gcloud_runtime.Page.next op (decode op s) with
    | Some op -> request op
    | None -> print_endline "no next page"
  in
  next
    (Items.rows ~name:"projects/p/items/i" ())
    {|{"rows":["a"],"pageToken":"P2"}|};
  next (Items.rows ~name:"projects/p/items/i" ()) {|{"rows":["a"]}|};
  next
    (Items.table ~name:"projects/p/items/i" ())
    {|{"values":[[1,"a"]],"nextPageToken":"T"}|};
  next
    (Locations.search_widgets ~parent:"projects/p/locations/l"
       ~body:(Ex.Search_widgets_request.make ~page_token:"t" ())
       ())
    {|{"results":[{"name":"w"}],"nextPageToken":"t2"}|}

(* Presence (PLAN 6.6): plain members decode absent or null as their zero
   value and are not sent at zero; the others stay options. *)
let () =
  print_endline "== presence: schemas_12.mli";
  section "schemas_12.mli" "module Presence : sig" "  val jsont";
  print_endline "== presence: decode, encode";
  let show (p : Ex.Presence.t) =
    Printf.printf
      "name %S, count %d, size %Ld, ratio %g, enabled %b, blob %S, state %s, \
       severity %s, mode %s, tags %d, kinds %d, labels %d, items %d, note %s, \
       limit %s\n"
      p.name p.count p.size p.ratio p.enabled p.blob
      (match p.state with
      | Other s -> "Other " ^ s
      | v -> Ex.Presence_state.to_string v)
      (match p.severity with
      | Other s -> "Other " ^ s
      | v -> Ex.Presence_severity.to_string v)
      (Option.fold ~none:"None" ~some:Ex.Presence_mode.to_string p.mode)
      (List.length p.tags) (List.length p.kinds)
      (Gcloud_runtime.String_map.cardinal p.labels)
      (List.length p.items)
      (Option.fold ~none:"None" ~some:(Printf.sprintf "%S") p.note)
      (Option.fold ~none:"None" ~some:string_of_int p.limit)
  in
  let decode s =
    match Gcloud_runtime.decode_json Ex.Presence.jsont s with
    | Ok p ->
        show p;
        print_endline
          ("  encoded: "
          ^ Result.get_ok (Jsont_bytesrw.encode_string Ex.Presence.jsont p))
    | Error e -> print_endline ("decode error: " ^ e)
  in
  print_endline "absent:";
  decode "{}";
  print_endline "null:";
  decode
    {|{"name":null,"count":null,"state":null,"severity":null,"tags":null,"labels":null,"note":null}|};
  print_endline "zero values sent by a server:";
  decode
    {|{"name":"","count":0,"size":"0","ratio":0,"enabled":false,"blob":"","state":"STATE_UNSPECIFIED","severity":"DEFAULT","tags":[],"kinds":[],"labels":{},"items":[]}|};
  print_endline "zero values of options (kept):";
  decode {|{"note":"","limit":0,"mode":"MODE_A","expireTime":"","wrong":""}|};
  print_endline "set:";
  decode
    {|{"name":"n","count":2,"size":"3","ratio":0.5,"enabled":true,"blob":"AAE=","state":"ON","severity":"ERROR","tags":["t"],"kinds":["BIG"],"labels":{"k":"v"},"items":[{"name":"i"}]}|};
  print_endline "unknown enum values:";
  decode {|{"state":"DIMMED","severity":"FATAL","kinds":["HUGE"]}|};
  print_endline "make, zero values given or not:";
  List.iter
    (fun p ->
      print_endline
        (Result.get_ok (Jsont_bytesrw.encode_string Ex.Presence.jsont p)))
    [
      Ex.Presence.make ();
      Ex.Presence.make ~name:"" ~count:0 ~enabled:false
        ~state:Ex.Presence_state.STATE_UNSPECIFIED
        ~severity:Ex.Presence_severity.DEFAULT ~tags:[] ();
      Ex.Presence.make ~severity:Ex.Presence_severity.DEBUG ~note:"" ~limit:0 ();
    ]

(* The library generated from discovery.json: the generator's report, parts
   of generated interfaces (docs of enums, deprecation, pages, parameters),
   requests (reserved expansion, query parameters and their enums, int64 in
   queries, base URLs, credentials, Empty responses), values decoded and
   encoded back (int64, uint64, bytes, enums, recursion, presence), and
   the requests of media uploads and downloads. *)

module Ex = Gcloud_example_v1
module Items = Ex.Projects.Items
module Locations = Ex.Projects.Locations

(* As a runner sends it: to the base URL given, else the operation's. *)
let to_http ?base_url ~auth (op : _ Gcloud_runtime.op) =
  Openapi_runner.to_http ~auth
    ~base_url:
      (Option.get
         (Openapi_runtime.request_base_url ?override:base_url ~default:None op))
    op

let request ?base_url ?(auth = Gcloud_runtime.Anonymous) op =
  let r =
    to_http ?base_url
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
  print_endline "== schemas_projects_locations.mli: Widget_kind";
  section "schemas_projects_locations.mli" "module Widget_kind" "end";
  print_endline "== schemas_projects_locations_2.mli: the beginning";
  section "schemas_projects_locations_2.mli" "(** Part of the schemas"
    "module Widget_spec";
  print_endline "== files.mli: list (a list item quirk, the Files schema)";
  section "files.mli" "(** Lists files." "  ((Schemas_files.Files_schema.t";
  print_endline "== projects_items.mli: operations and pages";
  section "projects_items.mli" "(** {b Request:} [POST /v1/{name}:archive]"
    "(** {1 Subresources}";
  print_endline
    "== projects_items.mli: enum modules of parameters (one per parameter \
     whose methods agree on its values)";
  In_channel.with_open_bin "projects_items.mli" In_channel.input_all
  |> String.split_on_char '\n'
  |> List.iter (fun l ->
      if
        String.starts_with ~prefix:"module " l
        && String.ends_with ~suffix:": sig" l
      then print_endline ("  " ^ l));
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
  (* A method's apiVersion: x-goog-api-version, once, which a call's header
     of that name replaces in any case (with_headers, or a runner's
     ?headers: add_headers); none for a method without (getIamPolicy,
     above). *)
  print_endline "== api versions";
  section "projects_items.ml" "let get " "    ()";
  section "projects_items.mli" "(** Gets an item." "  Schemas_";
  let get = Items.get ~name:"projects/p/items/i" () in
  request get;
  request
    (Gcloud_runtime.with_headers [ ("X-Goog-Api-Version", "2026-09-01") ] get);
  request (Gcloud_runtime.add_headers [ ("X-GOOG-API-VERSION", "v1") ] get);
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
  (* A member documented as base64url (Gmail's raw, Admin's photoData):
     read in either alphabet, written in base64url. *)
  roundtrip "widget, base64url member" Ex.Widget.jsont
    {|{"blob":"+/8=","blobUrl":"+/8="}|};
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
  roundtrip "bad uint64" Ex.Widget.jsont {|{"serial":"18446744073709551616"}|};
  (* uint32: Gcloud_runtime.Uint32.t, to 2^32-1, beyond an
     int's 31 bits under wasm_of_ocaml (32 under js_of_ocaml); numbers or
     decimal strings read, numbers written; out of range refused. *)
  roundtrip "uint32" Ex.Widget.jsont
    {|{"asn":4294967295,"asns":[2147483648,"7",0]}|};
  (match Gcloud_runtime.decode_json Ex.Widget.jsont {|{"asn":3000000000}|} with
  | Ok { asn = Some a; _ } ->
      Printf.printf "asn: %Ld\n" (Gcloud_runtime.Uint32.to_int64 a)
  | _ -> print_endline "asn?");
  roundtrip "uint32 too big" Ex.Widget.jsont {|{"asn":4294967296}|};
  roundtrip "uint32 negative" Ex.Widget.jsont {|{"asns":[-1]}|};
  roundtrip "uint32 not an integer" Ex.Widget.jsont {|{"asn":"1e3"}|};
  (* Parameters are ints, checked when the request is made. *)
  print_endline "uint32 in a query:";
  request (Items.rows ~name:"projects/p/items/i" ~max_results:4294967295 ());
  List.iter
    (fun n ->
      match Items.rows ~name:"projects/p/items/i" ~max_results:n () with
      | _ -> Printf.printf "max_results %d: made?!\n" n
      | exception Invalid_argument m -> Printf.printf "max_results %d: %s\n" n m)
    [ -1; 4294967296 ]

(* A response, through an operation's codec. *)
let decode (op : 'a Gcloud_runtime.op) s =
  match op.response with
  | Gcloud_runtime.Json c -> (
      match Gcloud_runtime.decode_json c s with
      | Ok v -> v
      | Error e -> failwith e)
  | _ -> failwith "not JSON"

(* A server-streaming method (the annotations' "streaming"): over REST,
   its responses come as one JSON array, decoded as a list. *)
let () =
  print_endline "== a server stream";
  section "projects_items.mli" "(** Queries items"
    "  (Schemas_88e97f02_2.Item.t list)";
  let op = Items.query ~parent:"projects/p" ~body:(Ex.Item.make ()) () in
  request op;
  let items : Ex.Item.t list = decode op {|[{"name":"a"},{"name":"b"}]|} in
  Printf.printf "%d items: %s\n" (List.length items)
    (String.concat " "
       (List.map (fun (i : Ex.Item.t) -> Option.get i.name) items));
  Printf.printf "empty: %d\n" (List.length (decode op "[]"));
  (* An element carrying an error (the status ending the stream, answered
     200) fails the decoding (Gcloud_runtime.stream). *)
  Printf.printf "an error after an item: %s\n"
    (match
       decode op
         {|[{"name":"a"},{"error":{"code":409,"message":"Aborted.","status":"ABORTED"}}]|}
     with
    | l -> Printf.sprintf "%d items, no error" (List.length l)
    | exception Failure e -> e)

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
    {|{"results":[{"name":"w"}],"nextPageToken":"t2"}|};
  (* Items in a map (aggregatedList): its bindings. *)
  let agg = Items.aggregated_list ~parent:"projects/p" () in
  let body =
    {|{"items":{"zones/a":{"nextPageToken":"x"},"zones/b":{}},"unreachables":["zones/c"],"nextPageToken":"A2"}|}
  in
  let (p : _ Gcloud_runtime.Page.t) = decode agg body in
  Printf.printf "aggregated: items %s, unreachables %s\n"
    (String.concat " " (List.map fst p.items))
    (String.concat " " (Option.value ~default:[] p.response.unreachables));
  next agg body

(* Presence (PLAN 6.6): plain members decode absent or null as their zero
   value and are not sent at zero; the others stay options. *)
let () =
  print_endline "== presence: schemas_unused_2.mli";
  section "schemas_unused_2.mli" "module Presence : sig" "  val jsont";
  print_endline "== presence: decode, encode";
  let show (p : Ex.Presence.t) =
    Printf.printf
      "name %S, count %d, size %Ld, ratio %g, enabled %b, blob %S, state %s, \
       severity %s, mode %s, tags %d, kinds %d, labels %d, items %d, note %s, \
       limit %s, port %s\n"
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
      (Gcloud_runtime.Uint32.to_string p.port)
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
    {|{"name":"","count":0,"port":0,"size":"0","ratio":0,"enabled":false,"blob":"","state":"STATE_UNSPECIFIED","severity":"DEFAULT","tags":[],"kinds":[],"labels":{},"items":[]}|};
  print_endline "zero values of options (kept):";
  decode {|{"note":"","limit":0,"mode":"MODE_A","expireTime":"","wrong":""}|};
  print_endline "set:";
  decode
    {|{"name":"n","count":2,"port":3000000000,"size":"3","ratio":0.5,"enabled":true,"blob":"AAE=","state":"ON","severity":"ERROR","tags":["t"],"kinds":["BIG"],"labels":{"k":"v"},"items":[{"name":"i"}]}|};
  print_endline "unknown enum values:";
  decode {|{"state":"DIMMED","severity":"FATAL","kinds":["HUGE"]}|};
  (* Doubles as proto3 JSON has them: NaN and the infinities as the
     strings "NaN", "Infinity", "-Infinity" (not null), numbers also
     read from decimal strings. *)
  print_endline "doubles:";
  List.iter
    (fun r -> decode (Printf.sprintf {|{"ratio":%s}|} r))
    [ {|"NaN"|}; {|"Infinity"|}; {|"-Infinity"|}; {|"2.5"|}; "1e300"; "-0.25" ];
  roundtrip "a double option" Ex.Item.jsont {|{"ratio":"-Infinity"}|};
  roundtrip "a double option, NaN" Ex.Item.jsont {|{"ratio":"NaN"}|};
  roundtrip "a double, not a number" Ex.Item.jsont {|{"ratio":"nan?"}|};
  print_endline
    (Result.get_ok
       (Jsont_bytesrw.encode_string Ex.Presence.jsont
          (Ex.Presence.make ~ratio:Float.infinity ())));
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

(* Timestamps and durations (PLAN 6.7): Ptime values, options; a value
   read back is the same instant or span, written in UTC with the digits
   needed (a timestamp) or as protobuf writes it (a duration). *)
let () =
  print_endline "== time types: decode, encode";
  List.iter
    (fun s ->
      match Gcloud_runtime.decode_json Ex.Presence.jsont s with
      | Ok p ->
          Printf.printf "%s\n  expire_time %s, ttl %s\n  encoded: %s\n" s
            (Option.fold ~none:"None" ~some:Gcloud_runtime.timestamp_to_string
               p.expire_time)
            (Option.fold ~none:"None" ~some:Gcloud_runtime.duration_to_string
               p.ttl)
            (Result.get_ok (Jsont_bytesrw.encode_string Ex.Presence.jsont p))
      | Error e -> Printf.printf "%s\n  decode error: %s\n" s e)
    [
      {|{"expireTime":"2026-12-02T10:15:40.120+01:00","ttl":"3.5s"}|};
      {|{"expireTime":"2026-12-02T09:15:40.123456789Z","ttl":"-0.000000001s"}|};
      {|{"expireTime":"","ttl":null}|};
      {|{"expireTime":"yesterday"}|};
      {|{"ttl":"3.5"}|};
    ]

(* Media variants, run by Gcloud_media's protocols over a runner that
   prints each request (multipart boundaries masked) and answers it at
   once: a session URI to a resumable upload's start, else [answer]. *)
module Sync = struct
  type 'a io = 'a
  type client = unit

  (* One client, whatever the settings: the requests are printed. *)
  module Client = struct
    let with_ ?timeout:_ ?retry:_ ?headers:_ ?follow_redirects:_ ?base_url:_
        ?credentials:_ ?on_response:_ ?on_retry:_ ?verdict:_ () =
      ()
  end

  let return x = x
  let bind x f = f x
  let fail = raise
  let catch f h = try f () with e -> h e

  let mask s =
    let p = "gcloud_ocaml_" in
    let n = String.length p + 24 in
    let b = Buffer.create (String.length s) in
    let rec go i =
      if i >= String.length s then ()
      else if i + n <= String.length s && String.sub s i (String.length p) = p
      then (
        Buffer.add_string b "BOUNDARY";
        go (i + n))
      else (
        Buffer.add_char b s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents b

  let answer = ref {|{"name":"x"}|}

  let send op =
    let r =
      to_http ~auth:(Gcloud_runtime.runner_auth Gcloud_runtime.Anonymous) op
    in
    Printf.printf "%s %s\n" r.meth r.url;
    List.iter
      (fun (k, v) ->
        if k <> "User-Agent" then Printf.printf "  %s: %s\n" k (mask v))
      r.headers;
    Option.iter (fun b -> Printf.printf "  %S\n" (mask b)) r.body;
    let contains s sub =
      let n = String.length sub in
      let rec at i =
        i + n <= String.length s && (String.sub s i n = sub || at (i + 1))
      in
      at 0
    in
    if contains r.url "uploadType=resumable" then
      ( 200,
        [ ("location", "https://example.googleapis.com/upload/s?upload_id=u") ],
        "" )
    else (200, [], !answer)

  let run () op =
    let status, headers, body = send op in
    match Openapi_runner.of_http ~headers op ~status body with
    | Ok v -> v
    | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.of_runner_error e))

  let sleep () _ = ()
  let now () = 0.
  let retry_policy () = Openapi_runner.Retry.default

  let exchange () op =
    let status, headers, body = send op in
    { Gcloud_runtime.status; headers; body }

  let protect f ~finally = Fun.protect ~finally f

  let with_response_body () op f =
    let status, headers, body = send op in
    let left = ref (Some body) in
    f status headers (fun () ->
        let b = !left in
        left := None;
        b)
end

module M = Gcloud_media.Make (Sync)

let () =
  print_endline "== media: files.mli";
  section "files.mli" "(** {2 Media upload and download}" "(* end *)";
  print_endline "== media: files.ml";
  section "files.ml" "let insert_media" "(* end *)";
  let file (f : Ex.File.t) = Option.value ~default:"-" f.name in
  let describe name u =
    Printf.printf "%s: resumable %b, accept [%s], max_size %s\n" name
      (Gcloud_media.resumable u)
      (String.concat "; " (Gcloud_media.accept u))
      (Option.fold ~none:"none" ~some:Int64.to_string (Gcloud_media.max_size u))
  in
  print_endline "== media: uploads";
  let insert = Ex.Files.insert_media ~bucket:"b" ~name:"x" in
  describe "insert" (insert ());
  print_endline (file (M.upload () (insert ()) (String "data")));
  print_endline
    (file
       (M.upload ~content_type:"text/plain" ()
          (insert ~body:(Ex.File.make ~name:"x" ()) ())
          (String "data")));
  let update ?body () =
    Ex.Files.update_media ~bucket:"b" ~file:"d/e" ?body ()
  in
  describe "update" (update ());
  print_endline
    (file
       (M.upload ~protocol:`Resumable ~content_type:"text/plain" ()
          (update ~body:(Ex.File.make ~name:"d/e" ()) ())
          (String "data")));
  (match M.upload () (update ()) (String (String.make 1025 'a')) with
  | _ -> print_endline "1025 bytes: sent"
  | exception Invalid_argument m -> print_endline ("1025 bytes: " ^ m));
  (* No metadata: the request's body is the data. *)
  let attach = Ex.Files.attach_media ~bucket:"b" ~file:"f" in
  describe "attach" (attach ());
  print_endline
    (file (M.upload () (attach ~kind:Ex.Files.Kind.LARGE ()) (String "data")));
  print_endline
    (file (M.upload ~protocol:`Resumable () (attach ()) (String "data")));
  (* No response: unit. *)
  let stamp = Ex.Files.stamp_media ~bucket:"b" ~file:"f" in
  describe "stamp" (stamp ());
  Sync.answer := "";
  let () : unit =
    M.upload ~content_type:"image/png" () (stamp ()) (String "data")
  in
  print_endline "== media: downloads";
  Sync.answer := "bytes";
  let download d =
    let media = M.download_to () d (fun s -> print_endline ("  data: " ^ s)) in
    Printf.printf "  status %d\n" media.status
  in
  download (Ex.Files.get_media ~bucket:"b" ~file:"d/e" ());
  download
    (Ex.Files.export_media ~bucket:"b" ~file:"f" ~mime_type:"text/csv" ())

(* Path parameters with a Discovery default (Gmail's userId, "me"): a
   string or an int32 one is optional, the default when left out (in the
   media variants too); an enum, a boolean, an int64 and a uint32 one stay
   required. A query parameter's default is only documented. *)
let () =
  print_endline "== path parameters with defaults: files.mli";
  section "files.mli" "(** Shards a file"
    "  Schemas_files.File.t Gcloud_runtime.op";
  print_endline "== path parameters with defaults: requests";
  let body = Ex.File.make ~name:"x" () in
  request
    (Ex.Files.shard ~zone:Ex.Files.Zone.SOUTH ~flag:false ~serial:6L ~small:4
       ~body ());
  request
    (Ex.Files.shard ~user_id:"u@example.com" ~shard:(-2)
       ~zone:Ex.Files.Zone.NORTH ~flag:true ~serial:5L ~small:3 ~limit:10 ~body
       ());
  Sync.answer := {|{"name":"x"}|};
  ignore
    (M.upload ()
       (Ex.Files.shard_media ~zone:Ex.Files.Zone.SOUTH ~flag:false ~serial:6L
          ~small:4 ())
       (String "data"));
  Sync.answer := "bytes";
  List.iter
    (fun d ->
      let media =
        M.download_to () d (fun s -> print_endline ("  data: " ^ s))
      in
      Printf.printf "  status %d\n" media.status)
    [ Ex.Files.fetch_media (); Ex.Files.fetch_media ~shard:2 () ]

(* Endpoints: the document's, registered by the library; where an
   operation goes with a location, by name, in another universe. *)
let () =
  print_endline "== endpoints";
  let module E = Gcloud_runtime.Endpoint in
  let e = Ex.endpoints in
  Printf.printf "root %s, mtls %s, by name %b\n" (E.root_url e)
    (Option.value ~default:"-" (E.mtls_root_url e))
    (E.by_name e);
  List.iter
    (fun (x : E.t) ->
      Printf.printf "  %s %s %s\n" x.location
        (match x.kind with
        | Regional -> "regional"
        | Locational -> "locational")
        x.url)
    (E.endpoints e);
  Printf.printf "locations: %s; locational: %s\n"
    (String.concat " " Ex.locations)
    (String.concat " " (E.locations ~kind:Locational e));
  let show what = function
    | Some u -> Printf.printf "%s: %s\n" what u
    | None -> Printf.printf "%s: none\n" what
  in
  show "endpoint europe-west1" (Ex.endpoint "europe-west1");
  show "endpoint europe-west1, locational"
    (Ex.endpoint ~kind:Locational "europe-west1");
  show "endpoint asia-east1" (Ex.endpoint "asia-east1");
  show "registered"
    (Option.map E.root_url (E.find "https://example.googleapis.com/"));
  let get = Locations.get ~name:"projects/p/locations/us-east1" () in
  let base what (op : _ Gcloud_runtime.op) = show what op.base_url in
  let attempt what f =
    match f () with
    | op -> base what op
    | exception Invalid_argument m ->
        Printf.printf "%s: Invalid_argument %s\n" what m
  in
  base "get" get;
  attempt "at europe-west1" (fun () -> E.at "europe-west1" get);
  attempt "at europe-west1, locational" (fun () ->
      E.at ~kind:Locational "europe-west1" get);
  attempt "at asia-east1" (fun () -> E.at "asia-east1" get);
  attempt "at, not a root URL" (fun () ->
      E.at "europe-west1" { get with base_url = Some "https://other.example/" });
  attempt "resolve (not by name)" (fun () -> E.resolve get);
  attempt "resolve, the client's location" (fun () ->
      E.resolve ~location:"europe-west1" get);
  attempt "resolve, a location without endpoint" (fun () ->
      E.resolve ~location:"asia-east1" get);
  attempt "resolve, after at" (fun () ->
      E.resolve ~location:"europe-west1" (E.at "us-east1" get));
  (* An API whose located resources are on their regional endpoint. *)
  let by_name =
    E.api ~root_url:"https://byname.googleapis.com/" ~by_name:true
      [
        {
          location = "europe-west1";
          url = "https://byname.europe-west1.rep.googleapis.com/";
          kind = Regional;
        };
      ]
  in
  ignore by_name;
  let op path =
    Gcloud_runtime.make ~meth:`GET ~base_url:"https://byname.googleapis.com/"
      ~path ~response:Gcloud_runtime.Empty ()
  in
  attempt "by name, located" (fun () ->
      E.resolve (op "/v1/projects/p/locations/europe-west1/secrets/s"));
  attempt "by name, located, the client elsewhere" (fun () ->
      E.resolve ~location:"us-east1"
        (op "/v1/projects/p/locations/europe-west1/secrets/s"));
  attempt "by name, global" (fun () ->
      E.resolve (op "/v1/projects/p/secrets/s"));
  attempt "by name, global, the client in europe-west1" (fun () ->
      E.resolve ~location:"europe-west1" (op "/v1/projects/p/secrets/s"));
  attempt "by name, locations/global" (fun () ->
      E.resolve (op "/v1/projects/p/locations/global/secrets/s"));
  attempt "by name, a location without endpoint" (fun () ->
      E.resolve (op "/v1/projects/p/locations/mars-north1/secrets/s"));
  attempt "universe example.goog" (fun () ->
      E.universe "example.goog" (E.resolve ~location:"europe-west1" get));
  attempt "universe googleapis.com" (fun () -> E.universe "googleapis.com" get);
  attempt "universe, another host" (fun () ->
      E.universe "example.goog"
        { get with base_url = Some "http://localhost:8085/" })

(* Members sent as null (Gcloud_runtime.with_nulls): a map's entry removed
   beside one set, a scalar cleared, and what is refused. *)
let () =
  print_endline "== with_nulls";
  let item labels =
    Items.create ~parent:"projects/p" ~item_id:"i"
      ~body:
        (Ex.Item.make
           ?labels:
             (Option.map
                (fun l -> Gcloud_runtime.String_map.of_seq (List.to_seq l))
                labels)
           ())
      ()
  in
  let try_ what f =
    match f () with
    | op -> (
        print_string (what ^ ": ");
        match
          Openapi_runner.to_http ~base_url:"https://x/" ~auth:(Headers []) op
        with
        | r -> print_endline (Option.value ~default:"(no body)" r.body))
    | exception Invalid_argument m ->
        Printf.printf "%s: Invalid_argument %s\n" what m
  in
  try_ "a label removed, one set" (fun () ->
      Gcloud_runtime.with_nulls
        [ [ "labels"; "env" ] ]
        (item (Some [ ("team", "a") ])));
  try_ "a label removed, none set" (fun () ->
      Gcloud_runtime.with_nulls [ [ "labels"; "env" ] ] (item None));
  try_ "a key with a dot" (fun () ->
      Gcloud_runtime.with_nulls [ [ "labels"; "a.b" ] ] (item None));
  try_ "a scalar cleared" (fun () ->
      Gcloud_runtime.with_nulls [ [ "contentType" ] ]
        (Ex.Files.update ~bucket:"b" ~file:"f"
           ~body:(Ex.File.make ~name:"n" ())
           ()));
  try_ "the map itself" (fun () ->
      Gcloud_runtime.with_nulls [ [ "labels" ] ] (item None));
  try_ "the map itself, set" (fun () ->
      Gcloud_runtime.with_nulls [ [ "labels" ] ] (item (Some [ ("team", "a") ])));
  try_ "a member set" (fun () ->
      Gcloud_runtime.with_nulls
        [ [ "labels"; "team" ] ]
        (item (Some [ ("team", "a") ])));
  try_ "through a string" (fun () ->
      Gcloud_runtime.with_nulls
        [ [ "name"; "x" ] ]
        (Ex.Files.update ~bucket:"b" ~file:"f"
           ~body:(Ex.File.make ~name:"n" ())
           ()));
  try_ "an empty path" (fun () -> Gcloud_runtime.with_nulls [ [] ] (item None));
  try_ "no body" (fun () ->
      Gcloud_runtime.with_nulls [ [ "a" ] ]
        (Items.delete ~name:"projects/p/items/i" ()))

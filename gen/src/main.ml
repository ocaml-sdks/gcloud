(* gcloud-gen [--no-dune] [--pages FILE] [--annotations DIR] [--merge-patch]
   DISCOVERY.json OUTDIR LIBRARY PUBLIC_NAME: one library for an API
   version, with one module per schema (Gcloud_pubsub_v1.Topic) and one per
   resource, nested as the resources are (Gcloud_pubsub_v1.Projects.Topics),
   and its dune file (unless --no-dune: in a dune rule). FILE gives the items member of
   the paginated methods the rule does not resolve (gen/pages.json); DIR
   the result types of long-running operations and the presence of members
   (gen/annotations, API.VERSION.json); without either, those installed
   with gcloud-gen (or in $GCLOUD_GEN_DATA). --merge-patch: the API's PATCH
   methods are merge patches, as those of Profile_google.merge_patch.
   Prints what was not generated.

   gcloud-gen [options] --dune-inc DISCOVERY.json LIBRARY: the dune stanzas
   generating and building that library in a user's project
   (doc/generating.md). gcloud-gen [options] DISCOVERY.json -o [DIR/]NAME:
   the library as one module, NAME.ml and NAME.mli. gcloud-gen --package
   PACKAGE DIR DISCOVERY.json...: the dune-project stanza of an API's
   package and its odoc index (gen/gen-api.sh).

   --methods FILE, with any of these: the methods of FILE and what they
   need only (Subset). gcloud-gen --list-methods DISCOVERY.json: its
   method ids. gcloud-gen --methods FILE [--source TEXT] --prune OUT.json
   DISCOVERY.json: the document pruned to them. gcloud-gen [--methods FILE
   | --list-methods] --fetch API VERSION [REV]: API.VERSION.json fetched
   with curl, pruned, or its ids listed. *)

module N = Openapi_gen.Normalise
module E = Openapi_gen.Emit

(* What generated code calls; no [@canonical] paths in the groups'
   modules (the schemas' are Shared's). *)
let env = E.env ~runtime:Profile_google.rt ()

(* Where the report goes: stdout, or stderr with --dune-inc, whose output
   is a dune file, and with -o. *)
let report = ref stdout

let write_file dir f s =
  Out_channel.with_open_bin (Filename.concat dir f) (fun oc ->
      output_string oc s)

let write_path f s = Out_channel.with_open_bin f (fun oc -> output_string oc s)

(* The files of a library, generated in memory: written to a directory, or
   made one module (-o). *)
let files : (string, string) Hashtbl.t = Hashtbl.create 64
let write f s = Hashtbl.replace files f s
let append f s = write f (Hashtbl.find files f ^ s)

(* The overrides of one API: method id -> items member, and the member
   holding the next page token if not nextPageToken. *)
let pages_overrides file api =
  match file with
  | None -> []
  | Some file -> (
      match Discovery.member api (Yojson.Safe.from_file file) with
      | Some (`Assoc l) ->
          List.filter_map
            (fun (id, v) ->
              match Discovery.str "items" v with
              | Some items -> Some (id, (items, Discovery.str "next" v))
              | None -> None)
            l
      | _ -> [])

(* The annotation file of one API (DIR/NAME.VERSION.json), if any. *)
let annotation_file dir ~name ~version =
  match dir with
  | None -> None
  | Some dir ->
      let f = Filename.concat dir (name ^ "." ^ version ^ ".json") in
      if Sys.file_exists f then Some (Yojson.Safe.from_file f) else None

(* Method id -> the result type of the operation it starts (a Discovery
   schema name, or google.protobuf.Empty). *)
let annotations = function
  | None -> []
  | Some j -> (
      match Discovery.member "operations" j with
      | Some (`Assoc l) ->
          List.filter_map
            (fun (id, v) ->
              Option.map (fun r -> (id, r)) (Discovery.str "response" v))
            l
      | _ -> [])

(* The server-streaming methods (method ids), whose REST response is a
   JSON array of the method's response: the annotations' "streaming". *)
let streaming = function
  | None -> []
  | Some j -> (
      match Discovery.member "streaming" j with
      | Some (`Assoc l) ->
          List.map fst (List.filter (fun (k, _) -> k <> "_comment") l)
      | _ -> [])

(* Schema (Discovery name) -> member -> its proto3 presence; a oneof
   member's group has its proto alternatives when the annotations list
   them ("oneofs": group -> JSON names). *)
let presence = function
  | None -> []
  | Some j ->
      List.filter_map
        (fun (sname, s) ->
          let oneofs = Discovery.assoc "oneofs" s in
          let alternatives g =
            match List.assoc_opt g oneofs with
            | Some (`List l) ->
                Some
                  (List.filter_map
                     (function `String a -> Some a | _ -> None)
                     l)
            | _ -> None
          in
          match Discovery.member "members" s with
          | Some (`Assoc ms) ->
              Some
                ( sname,
                  List.filter_map
                    (fun (m, e) ->
                      Option.map
                        (fun cls ->
                          let oneof = Discovery.str "oneof" e in
                          ( m,
                            {
                              Discovery.cls;
                              zero = Discovery.str "zero" e;
                              oneof;
                              alternatives = Option.bind oneof alternatives;
                            } ))
                        (Discovery.str "class" e))
                    ms )
          | _ -> None)
        (Discovery.assoc "schemas"
           (Option.value ~default:`Null (Discovery.member "presence" j)))

(* The schemas are generated once, in units shared by the resources
   (openapi-gen's Shared: units of at most [chunk] schemas, by the set of
   resources using them, Schemas_<resource> or Schemas_<digest>, and
   Schemas_unused for those no method uses); the main module aliases each
   schema (Gcloud_storage_v1.Bucket), where odoc shows it ([@canonical]).
   Unlike openapi-gen's library mode, the resources' modules do not alias
   the schemas they use: they refer to them in their units. *)
let chunk = ref 100

(* The responses of paginated methods and long-running operations, which
   the generator's profiles do not describe: [Custom_response]s. The poller
   of an operation started by a method with an apiVersion sends it too
   ([x-goog-api-version], which the method's requests send:
   Profile_google's [operation_headers]). *)
let custom_responses ~(d : Discovery.t) ~(shared : Openapi_gen.Shared.t)
    (g : Discovery.group) (ops : N.op list) =
  let entry = Hashtbl.create 1024 in
  List.iter
    (fun (e : N.entry) -> Hashtbl.replace entry e.mname e)
    shared.entries;
  let qualified m =
    match shared.path m with p -> p | exception Not_found -> m
  in
  let rec qualify : N.ty -> N.ty = function
    | Named m -> Named (qualified m)
    | List t -> List (qualify t)
    | Map t -> Map (qualify t)
    | Nullable t -> Nullable (qualify t)
    | (Prim _ | Self) as t -> t
  in
  let local m =
    match String.rindex_opt m '.' with
    | Some i -> String.sub m (i + 1) (String.length m - i - 1)
    | None -> m
  in
  let rec has_self : N.ty -> bool = function
    | Self -> true
    | List t | Map t | Nullable t -> has_self t
    | Prim _ | Named _ -> false
  in
  let page (op : N.op) ~items ~next ~token =
    match op.response with
    | Json_response (Named rm as rt) -> (
        match Hashtbl.find_opt entry (local rm) with
        | Some { def = Record fields; _ } -> (
            let field n =
              List.find_opt (fun (f : N.field) -> f.json_name = n) fields
            in
            let plain (f : N.field) =
              (f.required && not f.nullable) || f.absent <> None
            in
            (* Items in a map: its bindings, (key, value) pairs. *)
            let items_of (fi : N.field) =
              match fi.ty with
              | List it -> Some (E.ty_s env (qualify it), "")
              | Map it ->
                  Some
                    ( Printf.sprintf "(string * %s)" (E.ty_s env (qualify it)),
                      "Gcloud_runtime.String_map.bindings " )
              | _ -> None
            in
            match (field items, field next) with
            | ( Some ({ ty = List it | Map it; _ } as fi),
                Some ({ ty = Prim String; _ } as fn) )
              when not (has_self it) ->
                let item_ty, bindings = Option.get (items_of fi) in
                let get (f : N.field) = Printf.sprintf "r.%s.%s" rm f.name in
                Some
                  (N.Custom_response
                     {
                       custom_ty =
                         Printf.sprintf "(%s, %s) Gcloud_runtime.Page.t"
                           (E.ty_s env rt) item_ty;
                       custom_args =
                         Printf.sprintf
                           "~paging:Gcloud_runtime.Page.%s\n\
                           \    ~response:(Gcloud_runtime.Json \
                            (Gcloud_runtime.Page.jsont ~items:(fun r -> %s) \
                            ~next:(fun r -> %s) %s))"
                           (match token with
                           | `Query -> "query"
                           | `Body -> "body")
                           (if plain fi then bindings ^ get fi
                            else
                              Printf.sprintf
                                "match %s with Stdlib.Option.Some l -> %sl | \
                                 Stdlib.Option.None -> []"
                                (get fi) bindings)
                           (if plain fn then "Stdlib.Option.Some " ^ get fn
                            else get fn)
                           (E.codec env rt);
                       custom_named = Some rm;
                     })
            | _ -> None)
        | _ -> None)
    | _ -> None
  in
  let headers version =
    match version with
    | Some v ->
        Printf.sprintf " ~headers:[ (%S, %S) ]"
          Profile_google.api_version_header v
    | None -> ""
  in
  let poller version =
    match d.poller with
    | Some (Poll { get; name; cancel }) ->
        Printf.sprintf
          "(Gcloud_runtime.Operation.standard ~base_url:%S%s ~get:%S%s%s ())"
          d.root_url
          (match name with
          | Some n -> Printf.sprintf " ~name:%S" n
          | None -> "")
          get
          (match cancel with
          | Some (c, true) -> Printf.sprintf " ~cancel:%S" c
          | Some (c, false) -> Printf.sprintf " ~cancel:%S ~cancel_body:false" c
          | None -> "")
          (headers version)
    | Some (No_poll why) ->
        Printf.sprintf "(Gcloud_runtime.Operation.no_poll %S)" why
    | None -> "(Gcloud_runtime.Operation.no_poll \"no operations.get\")"
  in
  let operation ~version (op : N.op) (o : Discovery.operation) =
    let poller = poller version in
    match op.response with
    | Json_response _ ->
        let ty, codec, poller =
          match o with
          | Standard Untyped -> ("Jsont.json", "Jsont.json", poller)
          | Standard Empty_result ->
              ("unit", "Gcloud_runtime.Operation.empty", poller)
          | Standard (Typed t) | Self_link t -> (
              let m = qualified (N.module_name t) in
              ( m ^ ".t",
                m ^ ".jsont",
                match (o, d.status_operation) with
                | Self_link _, Some so ->
                    Printf.sprintf
                      "(Gcloud_runtime.Operation.self_link ~base_url:%S \
                       ~status:%S ~done_value:%S%s ~wait:%b ())"
                      d.root_url so.status so.done_value (headers version)
                      so.wait
                | _ -> poller ))
        in
        Some
          (N.Custom_response
             {
               custom_ty = ty ^ " Gcloud_runtime.Operation.t";
               custom_args =
                 Printf.sprintf
                   "~response:(Gcloud_runtime.Json \
                    (Gcloud_runtime.Operation.jsont %s %s))"
                   poller codec;
               custom_named = None;
             })
    | _ -> None
  in
  (* Server streams: the items of a JSON array, an element carrying an
     error failing the call (Gcloud_runtime.stream). *)
  let stream (op : N.op) =
    match op.response with
    | Json_response (List (Named rm as it) as t) ->
        Some
          (N.Custom_response
             {
               custom_ty = E.ty_s env t;
               custom_args =
                 Printf.sprintf
                   "~response:(Gcloud_runtime.Json (Gcloud_runtime.stream %s))"
                   (E.codec env it);
               custom_named = Some rm;
             })
    | _ -> None
  in
  List.map
    (fun (op : N.op) ->
      match List.find_opt (fun (m, _) -> N.value_name m = op.fn) g.extras with
      | None -> op
      | Some (_, x) -> (
          match x with
          | { id; _ } when List.mem id d.streams -> (
              match stream op with
              | Some r -> { op with response = r }
              | None -> op)
          | { page = Some (Pages { items; next; token }); _ } -> (
              match page op ~items ~next ~token with
              | Some r -> { op with response = r }
              | None ->
                  Printf.fprintf !report "  pages not typed %s.%s\n" g.group
                    op.fn;
                  op)
          | { operation = Some o; _ } -> (
              match operation ~version:x.api_version op o with
              | Some r -> { op with response = r }
              | None -> op)
          | _ -> op))
    ops

(* Media variants (dev/notes/media.md, "Emission"): NAME_media for each
   method with mediaUpload (a Gcloud_media.upload, its metadata request
   written as the method's with the body optional) and for each with
   supportsMediaDownload (a Gcloud_media.download of the method's request).
   They are driver-written, after the group's operations. *)

(* maxSize: bytes, or a number of KB, MB, GB or TB (powers of 1024, as
   Google's Python client reads them). *)
let max_size s =
  let digits t = t <> "" && String.for_all (fun c -> c >= '0' && c <= '9') t in
  let n = String.length s in
  if digits s then Int64.of_string_opt s
  else
    let shift =
      if n > 2 then
        List.assoc_opt
          (String.sub s (n - 2) 2)
          [ ("KB", 10); ("MB", 20); ("GB", 30); ("TB", 40) ]
      else None
    in
    match shift with
    | Some k when digits (String.sub s 0 (n - 2)) ->
        Option.bind
          (Int64.of_string_opt (String.sub s 0 (n - 2)))
          (fun v ->
            if v <= Int64.shift_right Int64.max_int k then
              Some (Int64.shift_left v k)
            else None)
    | _ -> None

let size_doc n =
  match
    List.find_opt
      (fun (k, _) ->
        let u = Int64.shift_left 1L k in
        n >= u && Int64.rem n u = 0L)
      [ (40, "TiB"); (30, "GiB"); (20, "MiB"); (10, "KiB") ]
  with
  | Some (k, u) ->
      Printf.sprintf "%Ld %s (%Ld bytes)" (Int64.shift_right n k) u n
  | None -> Printf.sprintf "%Ld bytes" n

type media = {
  mli : string;
  ml : string;
  variants : (string * [ `Upload | `Download ]) list;  (** generated *)
  not_generated : N.skipped list;
}

let media ~env ~entries (g : Discovery.group) (ops : N.op list) =
  let code = Openapi_gen.Markdown_odoc.code_span in
  let mli = Buffer.create 4096 and ml = Buffer.create 4096 in
  let taken = ref (List.map (fun (op : N.op) -> op.fn) ops) in
  let variants = ref [] and not_generated = ref [] in
  let runners what =
    Printf.sprintf
      "Run it with a runner's [Media.%s] ([Gcloud_lwt], [Gcloud_eio], \
       [Gcloud_async])."
      what
  in
  let emit (mname, (x : Discovery.extra)) =
    let fn = N.value_name mname in
    let op = List.find_opt (fun (op : N.op) -> op.fn = fn) ops in
    let kinds =
      (match x.upload with Some u -> [ `Upload u ] | None -> [])
      @ if x.download then [ `Download ] else []
    in
    List.iter
      (fun kind ->
        let what =
          match kind with `Upload _ -> "upload" | `Download -> "download"
        in
        let base =
          if String.ends_with ~suffix:"_" fn then
            String.sub fn 0 (String.length fn - 1)
          else fn
        in
        let name = base ^ "_media" in
        let fail ?(meth = "") ?(path = "") reason =
          not_generated :=
            {
              N.sk_fn = Printf.sprintf "%s (media %s)" mname what;
              sk_meth = meth;
              sk_path = path;
              reason;
            }
            :: !not_generated
        in
        match op with
        | None -> fail "the method is not generated"
        | Some op -> (
            let fail = fail ~meth:op.meth in
            let path_params = List.filter (fun p -> p.N.loc = Path) op.params
            and query_params = List.filter (fun p -> p.N.loc = Query) op.params
            and header_params =
              List.filter (fun p -> p.N.loc = Header) op.params
            in
            let ordered = path_params @ query_params @ header_params in
            let arg (p : N.param) =
              Printf.sprintf "%s%s:%s"
                (if p.prequired then "" else "?")
                p.label (E.ty_s env p.pty)
            in
            (* A path parameter with a default is optional, as in the
               method's arguments. *)
            let pat (p : N.param) =
              match p.pdefault with
              | Some (d, _) -> Printf.sprintf "?(%s = %s)" p.label d
              | None -> (if p.prequired then "~" else "?") ^ p.label
            in
            let param_docs =
              List.filter_map
                (fun (p : N.param) ->
                  let default =
                    Option.map
                      (fun (_, v) ->
                        "Default: "
                        ^ Openapi_gen.Markdown_odoc.code_span v
                        ^ ".")
                      p.pdefault
                  in
                  match (E.md p.pdoc, default) with
                  | Some d, Some df ->
                      Some (Printf.sprintf "@param %s %s %s" p.label d df)
                  | Some d, None | None, Some d ->
                      Some (Printf.sprintf "@param %s %s" p.label d)
                  | None, None -> None)
                op.params
            in
            let doc ?body paragraphs =
              E.item_doc ~indent:""
                (E.join_paragraphs
                   (paragraphs @ op.extra_docs
                   @ (if op.deprecated then [ "@deprecated" ] else [])
                   @ param_docs @ Option.to_list body))
            in
            let request p = code (String.uppercase_ascii op.meth ^ " " ^ p) in
            (* The body's type and codec: a merge patch's is its schema's
               patch, as for the method. *)
            let body_ty =
              match (op.body, E.patch_body env op) with
              | None, _ -> Ok None
              | Some (Json_body _), Some m ->
                  Ok (Some (m ^ ".patch", m ^ ".patch_jsont"))
              | Some (Json_body t), None ->
                  Ok (Some (E.ty_s env t, E.codec env t))
              | Some _, _ -> Error "a request body that is not JSON"
            in
            match (kind, body_ty) with
            | _ when List.mem name !taken ->
                fail ~path:op.path (name ^ " is taken")
            | _, Error why -> fail ~path:op.path why
            | `Upload (u : Discovery.upload), Ok body_ty -> (
                (* A media path as the generator's: {+x} as {x}, its
                   parameters reserved or not as there. *)
                let template p =
                  let p, reserved = Discovery.path ~service_path:"" p in
                  match
                    E.path_code env entries
                      {
                        op with
                        path = p;
                        params =
                          List.map
                            (fun (q : N.param) ->
                              if q.loc = Path then
                                {
                                  q with
                                  reserved = List.mem q.wire_name reserved;
                                }
                              else q)
                            op.params;
                      }
                  with
                  | c -> Ok (p, c)
                  | exception Failure why -> Error why
                in
                let absolute p = String.length p > 0 && p.[0] = '/' in
                let resumable =
                  match u.resumable with
                  | None -> Ok None
                  | Some p when absolute p ->
                      Result.map Option.some (template p)
                  | Some p -> Error ("resumable path not absolute: " ^ p)
                in
                let size =
                  match u.max_size with
                  | None -> Ok None
                  | Some s -> (
                      match max_size s with
                      | Some n -> Ok (Some n)
                      | None ->
                          Error (Printf.sprintf "maxSize %S not understood" s))
                in
                match
                  ( (if u.simple = "" then Error "no simple upload path"
                     else if absolute u.simple then template u.simple
                     else Error ("simple path not absolute: " ^ u.simple)),
                    resumable,
                    size )
                with
                | Error why, _, _ | _, Error why, _ | _, _, Error why ->
                    fail ~path:u.simple why
                | Ok (simple, simple_code), Ok resumable, Ok size ->
                    taken := name :: !taken;
                    variants := (name, `Upload) :: !variants;
                    let crc32c =
                      List.mem x.id Profile_google.media_crc32c_header
                    in
                    let before, after =
                      doc
                        ?body:
                          (Option.map
                             (fun _ ->
                               Printf.sprintf
                                 "@param body The metadata (optional): the \
                                  first part of a multipart upload, or what \
                                  starts a resumable one%s."
                                 (if E.patch_body env op = None then ""
                                  else
                                    Printf.sprintf
                                      "; a merge patch, as for {!val-%s}" fn))
                             body_ty)
                        ([
                           Printf.sprintf
                             "Upload variant of {!val-%s}: the data%s. %s" fn
                             (if body_ty = None then
                                " (the method takes no metadata)"
                              else ", and the metadata if [body] is given")
                             (runners "upload");
                           Printf.sprintf "{b Media upload:} %s (%s)%s."
                             (if body_ty = None then "simple"
                              else "simple and multipart")
                             (request simple)
                             (match resumable with
                             | Some (p, _) ->
                                 Printf.sprintf "; resumable (%s)" (request p)
                             | None ->
                                 ", not resumable: the data is held in memory");
                         ]
                        @ (match u.accept with
                          | [] -> []
                          | l ->
                              [
                                "{b Media types:} "
                                ^ String.concat ", " (List.map code l)
                                ^ ".";
                              ])
                        @ (match size with
                          | Some n -> [ "{b At most:} " ^ size_doc n ^ "." ]
                          | None -> [])
                        @
                        if crc32c then
                          [
                            "{b CRC32C:} the last chunk of a resumable upload \
                             carries the CRC32C of the whole data \
                             ([X-Goog-Hash]), which the server checks.";
                          ]
                        else [])
                    in
                    Buffer.add_string mli before;
                    Printf.bprintf mli
                      "val %s :\n  %s ->\n  %s Gcloud_media.upload%s\n\n" name
                      (String.concat " ->\n  "
                         (List.map arg ordered
                         @ (match body_ty with
                           | Some (t, _) -> [ "?body:" ^ t ]
                           | None -> [])
                         @ [ "unit" ]))
                      (let t = E.response_ty env op.response in
                       if String.contains t ' ' then "(" ^ t ^ ")" else t)
                      after;
                    (* The metadata request: the method's, without its
                       body, then given the optional one. *)
                    let b = Buffer.create 1024 in
                    E.emit_op env entries (Buffer.create 1024) b
                      { op with body = None; fn = "_" };
                    let make =
                      let s = Buffer.contents b in
                      let i = String.index s '\n' + 1 in
                      String.trim (String.sub s i (String.length s - i))
                    in
                    let make =
                      match body_ty with
                      | None -> make
                      | Some (_, codec) ->
                          let i = String.index make '\n' in
                          Printf.sprintf
                            "%s\n\
                            \    ?body:(Stdlib.Option.map (fun b -> \
                             %s.Json_body (%s, b)) body)%s"
                            (String.sub make 0 i) Profile_google.rt codec
                            (String.sub make i (String.length make - i))
                    in
                    Printf.bprintf ml
                      "let %s %s =\n\
                      \  Gcloud_media.upload\n\
                      \    ~simple_path:(%s)\n\
                       %s%s%s%s    (%s)\n\n"
                      name
                      (String.concat " "
                         (List.map pat ordered
                         @ (if body_ty = None then [] else [ "?body" ])
                         @ [ "()" ]))
                      simple_code
                      (match resumable with
                      | Some (_, c) ->
                          Printf.sprintf "    ~resumable_path:(%s)\n" c
                      | None -> "")
                      (match u.accept with
                      | [] -> ""
                      | l ->
                          Printf.sprintf "    ~accept:[ %s ]\n"
                            (String.concat "; "
                               (List.map (Printf.sprintf "%S") l)))
                      (match size with
                      | Some n -> Printf.sprintf "    ~max_size:%LdL\n" n
                      | None -> "")
                      (if crc32c then "    ~crc32c_header:true\n" else "")
                      make)
            | `Download, Ok body_ty ->
                taken := name :: !taken;
                variants := (name, `Download) :: !variants;
                let pin = List.assoc_opt x.id Profile_google.media_pins in
                let before, after =
                  doc
                    [
                      Printf.sprintf
                        "Download variant of {!val-%s}: the data instead of \
                         the metadata. %s"
                        fn (runners "download");
                      Printf.sprintf
                        "{b Media download:} %s. A transfer broken off is \
                         resumed from the next byte%s."
                        (request (op.path ^ "?alt=media"))
                        (match pin with
                        | Some (_, what) -> ", on " ^ what
                        | None ->
                            ", without a pin to a version of the data: if it \
                             changes meanwhile, the bytes may mix two versions");
                    ]
                in
                Buffer.add_string mli before;
                Printf.bprintf mli
                  "val %s :\n  %s ->\n  Gcloud_media.download%s\n\n" name
                  (String.concat " ->\n  "
                     (List.map arg ordered
                     @ (match body_ty with
                       | Some (t, _) -> [ "body:" ^ t ]
                       | None -> [])
                     @ [ "unit" ]))
                  after;
                let args pat =
                  String.concat " "
                    (List.map pat ordered
                    @ (if body_ty = None then [] else [ "~body" ])
                    @ [ "()" ])
                in
                (* A defaulted argument is passed on as a value. *)
                let pass (p : N.param) =
                  if p.pdefault <> None then "~" ^ p.label else pat p
                in
                Printf.bprintf ml
                  "let %s %s =\n  Gcloud_media.download%s\n    (%s %s)\n\n" name
                  (args pat)
                  (match pin with Some (c, _) -> " ~pin:" ^ c | None -> "")
                  fn (args pass)))
      kinds
  in
  List.iter emit
    (List.filter
       (fun (_, (x : Discovery.extra)) -> x.upload <> None || x.download)
       g.extras);
  {
    mli = Buffer.contents mli;
    ml = Buffer.contents ml;
    variants = List.rev !variants;
    not_generated = List.rev !not_generated;
  }

(* What the one-module form (-o) needs besides the files: the modules of
   the endpoints, of the schemas' units (in Shared's order) and of the
   resources (with their paths), and the main module's contents. *)
type generated = {
  endpoints_module : string;
  units : string list;
  groups : (string list * string) list;
  main_doc : string;
  main_items : sig_:bool -> string;
  media : bool;
}

let generate ?(single = false) ~merge_patch ~dune ~pages ~annotations_dir
    ~names_file json lib public_name =
  Hashtbl.reset files;
  let api = Option.value ~default:"" (Discovery.str "id" json) in
  let name = Option.value ~default:"" (Discovery.str "name" json)
  and version = Option.value ~default:"" (Discovery.str "version" json) in
  let file = annotation_file annotations_dir ~name ~version in
  let excluded = List.assoc_opt name Profile_google.presence_excluded in
  let d =
    Discovery.convert
      ~pages_overrides:(pages_overrides pages api)
      ~annotations:(annotations file)
      ~presence:(if excluded = None then presence file else [])
      ~streaming:(streaming file)
      ~status_operations:Profile_google.status_operations
      ~operation_names:Profile_google.operation_names
      ~merge_patch:
        (merge_patch || List.mem_assoc name Profile_google.merge_patch)
      ~secret:
        (List.map
           (fun (m : Profile_google.secret_method) -> m.id)
           Profile_google.secret_methods)
      json
  in
  (* A method that holds secrets missing from a whole document of a
     version that has it (a pruned document keeps only some): a renamed
     method would lose its mark. *)
  (if Discovery.member Discovery.record_member json = None then
     match
       List.filter_map
         (fun (m : Profile_google.secret_method) ->
           if
             String.starts_with ~prefix:(name ^ ".") m.id
             && List.mem version m.versions
             && not (List.mem m.id d.secrets)
           then Some m.id
           else None)
         Profile_google.secret_methods
     with
     | [] -> ()
     | missing ->
         raise
           (Subset.Error
              (Printf.sprintf
                 "%s:%s: not in the document, methods that \
                  Profile_google.secret_methods marks as holding secrets: %s"
                 name version
                 (String.concat ", " missing))));
  (match Discovery.member Discovery.record_member json with
  | Some r ->
      Printf.fprintf !report "  pruned document%s: %d methods, %d schemas\n"
        (match Discovery.str "source" r with
        | Some s -> " (" ^ s ^ ")"
        | None -> "")
        (List.length (Subset.ids json))
        (List.length (Discovery.assoc "schemas" json));
      List.iter
        (function
          | id, `String why -> Printf.fprintf !report "  added %s: %s\n" id why
          | _ -> ())
        (Discovery.assoc "added" r)
  | None -> ());
  let profile = Profile_google.for_api ~lib:(String.capitalize_ascii lib) d in
  let code = Openapi_gen.Markdown_odoc.code_span in
  let libmod = String.capitalize_ascii lib in
  (* Each group (dotted resource path) as a flat module; in one module
     (-o), named Lib__Group, which odoc hides behind the aliases. *)
  let used = ref [ libmod ] in
  let flat =
    List.map
      (fun (g : Discovery.group) ->
        let m =
          N.uniq !used
            ((if single then libmod ^ "__" else "") ^ N.module_name g.group)
        in
        used := m :: !used;
        (g, m))
      d.groups
  in
  (* The API's endpoints, in a module of their own that each resource's
     module refers to, so that they are registered (Gcloud_runtime.Endpoint)
     before any of its operations is made. *)
  let endpoints_module = N.uniq !used "Api_endpoints" in
  used := endpoints_module :: !used;
  write
    (String.lowercase_ascii endpoints_module ^ ".ml")
    (Printf.sprintf
       "(* Generated by gcloud-gen; do not edit. *)\n\n\
        let api =\n\
       \  Gcloud_runtime.Endpoint.api ~root_url:%S%s%s\n\
       \    [\n\
        %s    ]\n"
       d.root_url
       (match d.mtls_root_url with
       | Some u -> Printf.sprintf " ~mtls_root_url:%S" u
       | None -> "")
       (if List.mem_assoc name Profile_google.regional_names then
          " ~by_name:true"
        else "")
       (String.concat ""
          (List.map
             (fun (e : Discovery.endpoint) ->
               Printf.sprintf
                 "      { Gcloud_runtime.Endpoint.location = %S; url = %S; \
                  kind = %s };\n"
                 e.location e.url
                 (if e.locational then "Locational" else "Regional"))
             d.endpoints)));
  let endpoints_ref =
    Printf.sprintf "\nlet _ = %s.api (* registered first *)\n" endpoints_module
  in
  (* The schemas, once. Discovery's have no required or nullable members,
     which is all that sending them in requests would change. *)
  let names = List.map fst d.schemas in
  (* The schemas of the merge-patch bodies (Discovery.convert ~merge_patch):
     they and the records they reach get patch constructors
     (dev/notes/patch-constructors.md). *)
  let patch_roots =
    List.sort_uniq compare
      (List.concat_map
         (fun (g : Discovery.group) ->
           List.filter_map
             (fun (_, (x : Discovery.extra)) -> x.merge_patch)
             g.extras)
         d.groups)
  in
  let shared =
    Openapi_gen.Shared.plan ~chunk:!chunk ~patch_roots ~profile
      ~spec:(Discovery.spec d) ~used:!used ~names
      (List.map
         (fun ((g : Discovery.group), m) ->
           {
             Openapi_gen.Shared.name = g.group;
             module_name = m;
             roots = g.roots;
             sent = [];
           })
         flat)
  in
  List.iter
    (fun (u, mli, ml) ->
      let f = String.lowercase_ascii u in
      write (f ^ ".mli") mli;
      write (f ^ ".ml") ml)
    (Openapi_gen.Shared.emit_units ~profile ~libmod
       ~header:(fun _ ->
         (* The notice that the file is generated is a plain comment above
            it (openapi-gen's), out of the documentation. *)
         Printf.sprintf "Part of the schemas of %s: see {!%s}." profile.api
           libmod)
       shared);
  (* For checking names across spec updates: each schema's module, after
     its Discovery name (none for those defined inline); then each union,
     as "+oneof", the module and field, and its members' JSON names. *)
  Option.iter
    (fun f ->
      let original = List.map (fun (o, r) -> (r, o)) d.renamed in
      Out_channel.with_open_bin f (fun oc ->
          List.iter
            (fun n ->
              let o =
                match List.assoc_opt n original with
                | Some o -> o
                | None ->
                    if List.mem_assoc n (Discovery.assoc "schemas" json) then n
                    else "-"
              in
              Printf.fprintf oc "%s\t%s\n" o (N.module_name n))
            names;
          List.iter
            (fun (e : N.entry) ->
              match e.def with
              | Record fs ->
                  let alternatives =
                    List.filter_map
                      (fun (f : N.field) ->
                        Option.map
                          (fun (a : N.alternative) -> (a.label, f.json_name))
                          f.alternative)
                      fs
                  in
                  List.iter
                    (fun l ->
                      Printf.fprintf oc "+oneof\t%s.%s\t%s\n" e.mname l
                        (String.concat " "
                           (List.filter_map
                              (fun (l', j) -> if l' = l then Some j else None)
                              alternatives)))
                    (List.sort_uniq compare (List.map fst alternatives))
              | _ -> ())
            shared.entries))
    names_file;
  let is_shared = Hashtbl.create 1024 in
  List.iter (fun n -> Hashtbl.replace is_shared n ()) names;
  let gprofile =
    {
      profile with
      external_schema =
        (fun c ->
          if Hashtbl.mem is_shared c then
            Some (shared.path (shared.module_of c))
          else None);
    }
  in
  let ops = ref 0
  and patches = ref 0
  and patch_types =
    ref
      (List.length
         (List.filter
            (fun (e : N.entry) ->
              match e.def with Record _ -> shared.patched e.mname | _ -> false)
            shared.entries))
  and skipped = ref 0
  and variants = ref []
  and variants_not = ref [] in
  (* Each group (dotted resource path) as a flat module first. *)
  let modules =
    List.map
      (fun ((g : Discovery.group), m) ->
        let group = g.group in
        let runs =
          List.map
            (fun paths ->
              N.run ~profile:gprofile
                ~spec:(Discovery.spec ~group:g ~paths d)
                ~group ~prefix:"" ())
            g.tables
        in
        let entries =
          List.fold_left
            (fun acc (es, _, _) ->
              acc
              @ List.filter
                  (fun (e : N.entry) ->
                    not
                      (List.exists
                         (fun (e' : N.entry) -> e'.mname = e.mname)
                         acc))
                  es)
            [] runs
        in
        (* In the document's order. *)
        let index fn =
          let rec go i = function
            | [] -> i
            | x :: l -> if N.value_name x = fn then i else go (i + 1) l
          in
          go 0 g.methods
        in
        let gops =
          List.stable_sort
            (fun (a : N.op) (b : N.op) -> compare (index a.fn) (index b.fn))
            (List.concat_map (fun (_, o, _) -> o) runs)
        in
        let gops = custom_responses ~d ~shared g gops in
        (* The modules with patch constructors, as Emit.generate sees them:
           for the merge-patch bodies of the media variants. *)
        let genv =
          {
            env with
            E.patches = E.group_patches ~patches:shared.patched entries gops;
          }
        in
        List.iter
          (fun (op : N.op) -> if E.patch_body genv op <> None then incr patches)
          gops;
        List.iter
          (fun (e : N.entry) ->
            match e.def with
            | Record _ when genv.patches e.mname -> incr patch_types
            | _ -> ())
          entries;
        let gskipped = List.concat_map (fun (_, _, s) -> s) runs in
        let gmedia = media ~env:genv ~entries g gops in
        let front =
          List.map
            (fun (s : Discovery.skipped) ->
              {
                N.sk_fn = s.name;
                sk_meth = s.meth;
                sk_path = s.path;
                reason = s.reason;
              })
            (List.filter
               (fun (s : Discovery.skipped) -> s.group = group)
               d.skipped)
        in
        let header =
          (* The first paragraph is the module's summary in the lists of
             resources (the aliases have no doc comment of their own). *)
          Printf.sprintf "Resource [%s] of %s.%s%s" group profile.api
            ("\n\n    Methods: "
            ^ String.concat ", "
                (List.map (fun (op : N.op) -> "{!val-" ^ op.fn ^ "}") gops)
            ^ "."
            ^
            match gmedia.variants with
            | [] -> ""
            | l ->
                "\n\n    Media upload and download: "
                ^ String.concat ", "
                    (List.map (fun (v, _) -> "{!val-" ^ v ^ "}") l)
                ^ ".")
            (match gskipped @ front @ gmedia.not_generated with
            | [] -> ""
            | l ->
                "\n\n    Not generated:\n    {ul\n"
                ^ String.concat ""
                    (List.map
                       (fun (s : N.skipped) ->
                         Printf.sprintf "     {- %s%s: %s.}\n" s.sk_fn
                           (if s.sk_meth = "" && s.sk_path = "" then ""
                            else
                              " ("
                              ^ code
                                  (String.uppercase_ascii s.sk_meth
                                  ^ " " ^ s.sk_path)
                              ^ ")")
                           s.reason)
                       l)
                ^ "    }")
        in
        let mli, ml =
          E.generate ~patches:shared.patched ~read_only:shared.read_only
            ~profile:gprofile ~header ~title:group ~group
            (entries, gops, gskipped @ front)
        in
        let mli, ml =
          if gmedia.variants = [] then (mli, ml)
          else
            ( mli
              ^ "(** {2 Media upload and download}\n\n\
                \    Variants of the methods above sending or receiving data \
                 (media) rather than metadata. *)\n\n" ^ gmedia.mli,
              ml ^ gmedia.ml )
        in
        let ml =
          match String.index_opt ml '\n' with
          | Some i ->
              String.sub ml 0 (i + 1)
              ^ endpoints_ref
              ^ String.sub ml (i + 1) (String.length ml - i - 1)
          | None -> endpoints_ref ^ ml
        in
        let f = String.lowercase_ascii m in
        write (f ^ ".mli") mli;
        write (f ^ ".ml") ml;
        ops := !ops + List.length gops;
        variants := !variants @ gmedia.variants;
        variants_not :=
          !variants_not
          @ List.map (fun (s : N.skipped) -> (group, s)) gmedia.not_generated;
        skipped := !skipped + List.length gskipped;
        List.iter
          (fun (s : N.skipped) ->
            Printf.fprintf !report "  skipped %s.%s (%s %s): %s\n" group s.sk_fn
              s.sk_meth s.sk_path s.reason)
          gskipped;
        ( String.split_on_char '.' group,
          (group, m, List.map (fun (e : N.entry) -> e.mname) entries) ))
      flat
  in
  List.iter
    (fun (s : Discovery.skipped) ->
      Printf.fprintf !report "  not generated %s.%s (%s %s): %s\n" s.group
        s.name s.meth s.path s.reason)
    d.skipped;
  List.iter
    (function
      | id, Discovery.Unresolved why ->
          Printf.fprintf !report "  pages unresolved %s: %s\n" id why
      | _, Discovery.Pages _ -> ())
    d.pages;
  List.iter
    (fun id -> Printf.fprintf !report "  server stream %s: a list\n" id)
    d.streams;
  List.iter
    (fun id ->
      Printf.fprintf !report "  secret %s: its bodies in no log event\n" id)
    d.secrets;
  List.iter
    (fun (id, t) ->
      Printf.fprintf !report "  operation result %s: %s not in the document\n"
        id t)
    d.unresolved_results;
  (match d.poller with
  | Some (No_poll why) ->
      Printf.fprintf !report "  operations not pollable: %s\n" why
  | _ -> ());
  List.iter
    (fun (group, (s : N.skipped)) ->
      Printf.fprintf !report "  media variant not generated %s.%s: %s\n" group
        s.sk_fn s.reason)
    !variants_not;
  List.iter
    (fun (m, why) ->
      Printf.fprintf !report "  presence not applied %s: %s\n" m why)
    d.presence_ignored;
  if presence file <> [] then
    Option.iter (Printf.fprintf !report "  presence not applied: %s\n") excluded;
  (* Nesting: each module ends with aliases to its subgroups, and the main
     module holds the top-level ones (intermediate resources without
     methods become plain structures), as cloudflare-gen --tree does. *)
  let is_prefix p l =
    List.length l > List.length p
    && List.filteri (fun i _ -> i < List.length p) l = p
  in
  let rec aliases ~sig_ indent prefix taken =
    let children =
      List.sort_uniq compare
        (List.filter_map
           (fun (rest, _) ->
             if is_prefix prefix rest then
               Some (List.nth rest (List.length prefix))
             else None)
           modules)
    in
    let taken = ref taken in
    String.concat ""
      (List.map
         (fun c ->
           let base = String.capitalize_ascii (N.value_name c) in
           let base = if List.mem base !taken then base ^ "_api" else base in
           let name = N.uniq !taken base in
           taken := name :: !taken;
           let path = prefix @ [ c ] in
           match List.assoc_opt path modules with
           | Some (_, m, _) ->
               (* Without a doc comment: odoc lists the resource with the
                  first paragraph of its module's preamble. *)
               Printf.sprintf "%smodule %s = %s\n\n" indent name m
           | None ->
               Printf.sprintf
                 "%smodule %s %s\n\
                  %s%send\n\
                  %s(** Resource [%s] of %s, without methods: its \
                  subresources. *)\n\n"
                 indent name
                 (if sig_ then ": sig" else "= struct")
                 (aliases ~sig_ (indent ^ "  ") path [])
                 indent indent (String.concat "." path) profile.api)
         children)
  in
  List.iter
    (fun (rest, (_, m, entries)) ->
      let f = String.lowercase_ascii m in
      let sub sig_ = aliases ~sig_ "" rest entries in
      if sub false <> "" then (
        append (f ^ ".ml") ("\n(** {1 Subresources} *)\n\n" ^ sub false);
        append (f ^ ".mli") ("\n(** {1 Subresources} *)\n\n" ^ sub true)))
    modules;
  let main_doc =
    Printf.sprintf
      "(** %s ([%s:%s]).\n\n\
      \    Bindings generated by [gcloud-gen] from its Discovery document \
       (revision %s).%s\n\n\
      \    {1 Resources}\n\n\
      \    Their methods. *)\n\n"
      d.title d.name d.version d.revision
      (if d.plain = 0 then ""
       else
         "\n\n\
         \    Members that are not options are proto3 fields without presence \
          (gen/annotations): absent from JSON is their zero value ([\"\"], \
          [0], [false], [[]], an empty map, an enum's first constructor), and \
          the zero value is not sent. A response trimmed by [fields], a view \
          or a read mask reads as zero there too.")
  in
  let endpoints_doc =
    Printf.sprintf
      "The API's root URL ([%s]) and the endpoints its Discovery document \
       lists (%s): see [Gcloud_runtime.Endpoint], and the runners' \
       [Client.make ~location].%s"
      d.root_url
      (match d.endpoints with
      | [] -> "none"
      | l ->
          let locs =
            List.sort_uniq compare
              (List.map (fun (e : Discovery.endpoint) -> e.location) l)
          in
          let kinds =
            match
              List.sort_uniq compare
                (List.map (fun (e : Discovery.endpoint) -> e.locational) l)
            with
            | [ false ] -> "regional"
            | [ true ] -> "locational"
            | _ -> "regional and locational"
          in
          Printf.sprintf "%d %s, in %d locations" (List.length l) kinds
            (List.length locs))
      (match List.assoc_opt name Profile_google.regional_names with
      | Some where ->
          " Requests naming a location ([projects/P/locations/L/...]) go to "
          ^ where ^ "."
      | None -> "")
  in
  (* The main module's items: its resources, endpoints and schemas (as an
     implementation, or an interface for -o's .mli). *)
  let main_items ~sig_ =
    Printf.sprintf "%s(** {1 Endpoints} *)\n\n%s(** {1 Schemas} *)\n\n%s"
      (aliases ~sig_ "" []
         (List.map (fun (e : N.entry) -> shared.top e.mname) shared.entries))
      (if sig_ then
         Printf.sprintf
           "val endpoints : Gcloud_runtime.Endpoint.api\n\
            (** %s *)\n\n\
            val endpoint :\n\
           \  ?kind:Gcloud_runtime.Endpoint.kind -> string -> string option\n\
            (** The endpoint of [kind] (default [Regional]) for a location, if \
            listed. *)\n\n\
            val locations : string list\n\
            (** The locations with an endpoint. *)\n\n"
           endpoints_doc
       else
         Printf.sprintf
           "let endpoints = %s.api\n\
            (** %s *)\n\n\
            let endpoint ?kind location = Gcloud_runtime.Endpoint.url ?kind \
            endpoints location\n\
            (** The endpoint of [kind] (default [Regional]) for a location, if \
            listed. *)\n\n\
            let locations = Gcloud_runtime.Endpoint.locations endpoints\n\
            (** The locations with an endpoint. *)\n\n"
           endpoints_module endpoints_doc)
      (String.concat ""
         (List.map
            (fun (e : N.entry) ->
              Printf.sprintf "module %s = %s\n" (shared.top e.mname)
                (shared.path e.mname))
            shared.entries))
  in
  write (lib ^ ".ml")
    ("(* Generated by gcloud-gen; do not edit. *)\n\n" ^ main_doc
   ^ main_items ~sig_:false);
  if dune then
    write "dune"
      (Printf.sprintf
         "; Generated by gcloud-gen (gen/gen-api.sh); do not edit.\n\n\
          (library\n\
         \ (name %s)\n\
         \ (public_name %s)\n\
         \ (libraries %s%s jsont ptime)\n\
         \ (flags\n\
         \  (:standard -w -a)))\n"
         lib public_name profile.runtime_library
         (if !variants = [] then "" else " gcloud.media"));
  let uploads =
    List.length (List.filter (fun (_, k) -> k = `Upload) !variants)
  in
  let resolved =
    List.length
      (List.filter
         (function _, Discovery.Pages _ -> true | _ -> false)
         d.pages)
  in
  Printf.fprintf !report
    "%s:%s: %d schemas (%d renamed), %d types, %d resources, %d methods \
     generated, %d skipped, media variants: %d uploads, %d downloads, %d not \
     generated, %d paginated (%d resolved), %d of %d members plain, %d merge \
     patches (%d patch types)%s\n"
    d.name d.version (List.length d.schemas) (List.length d.renamed)
    (List.length shared.entries)
    (List.length modules) !ops
    (!skipped + List.length d.skipped)
    uploads
    (List.length !variants - uploads)
    (List.length !variants_not)
    (List.length d.pages) resolved d.plain d.members !patches !patch_types
    (* The unions openapi-gen makes (its IR), and the groups marked if it
       did not take them all. *)
    (let alternatives =
       List.concat_map
         (fun (e : N.entry) ->
           match e.def with
           | Record fs ->
               List.filter_map
                 (fun (f : N.field) ->
                   Option.map
                     (fun (a : N.alternative) -> (e.mname, a.label))
                     f.alternative)
                 fs
           | _ -> [])
         shared.entries
     in
     let groups = List.length (List.sort_uniq compare alternatives)
     and members = List.length alternatives in
     (if (groups, members) = (0, 0) then ""
      else Printf.sprintf ", %d oneof unions (%d members)" groups members)
     ^
     if (groups, members) = d.unions then ""
     else
       Printf.sprintf " (%d groups of %d members marked)" (fst d.unions)
         (snd d.unions));
  {
    endpoints_module;
    units = List.map fst shared.units;
    groups = List.map (fun (path, (_, m, _)) -> (path, m)) modules;
    main_doc;
    main_items;
    media = !variants <> [];
  }

(* The data installed with gcloud-gen (share/gcloud-gen: pages.json and
   annotations/ for the preferred versions of the Discovery directory),
   used when --pages and --annotations are not given. *)
let data_dir () =
  let installed =
    Filename.concat
      (Filename.dirname (Filename.dirname Sys.executable_name))
      (Filename.concat "share" "gcloud-gen")
  in
  match Sys.getenv_opt "GCLOUD_GEN_DATA" with
  | Some d when d <> "" -> Some d
  | _ ->
      if Sys.file_exists (Filename.concat installed "pages.json") then
        Some installed
      else None

let quote s =
  let b = Buffer.create (String.length s + 2) in
  Buffer.add_char b '"';
  String.iter
    (function
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_char b ' '
      | c -> Buffer.add_char b c)
    s;
  Buffer.add_char b '"';
  Buffer.contents b

(* --dune-inc: the dune stanzas that generate and build the library in a
   user's project (a rule with the files as targets, and the library),
   found by generating once (in memory). With --methods, the methods file is
   a dependency too. *)
let dune_inc ~generate ~methods ~flags file lib =
  report := stderr;
  let g = generate ~dune:true lib lib in
  let files =
    List.sort compare
      (List.filter
         (fun f -> f <> "dune")
         (Hashtbl.fold (fun f _ acc -> f :: acc) files []))
  in
  Printf.printf
    "; Generated by gcloud-gen --dune-inc (dune build @regen --auto-promote); \
     do not edit.\n\n\
     (rule\n\
    \ (targets\n\
     %s)\n\
    \ (deps %s)\n\
    \ (action\n\
    \  (run gcloud-gen --no-dune%s %s . %s %s)))\n\n\
     (library\n\
    \ (name %s)\n\
    \ (libraries gcloud.runtime%s jsont ptime)\n\
    \ (flags\n\
    \  (:standard -w -a)))\n"
    (String.concat "\n" (List.map (fun f -> "  " ^ f) files))
    (String.concat " "
       (Filename.basename file
       :: Option.to_list (Option.map Filename.basename methods)))
    (String.concat ""
       (List.map (fun f -> " " ^ f) flags
       @
       match methods with
       | Some m -> [ " --methods "; Filename.basename m ]
       | None -> []))
    (if methods = None then "%{deps}" else Filename.basename file)
    lib lib lib
    (if g.media then " gcloud.media" else "")

(* -o NAME: the library as one module, NAME.ml and NAME.mli: the schemas'
   units in dependency order, then the resources' modules (subresources
   first, Lib__Group), as submodules, hidden from odoc ((**/**)) behind the
   main module's aliases; warnings off (dune's development profile makes
   some errors). *)
let single_module (g : generated) =
  let strip s =
    (* The notice, once at the top of the file. *)
    let notice = "(* Generated by gcloud-gen; do not edit. *)\n\n" in
    if String.starts_with ~prefix:notice s then
      String.sub s (String.length notice)
        (String.length s - String.length notice)
    else s
  in
  let get f = strip (Hashtbl.find files f) in
  let file m ext = String.lowercase_ascii m ^ ext in
  (* The units a unit refers to (U.M), in dependency order, as Shared cuts
     them (no cycle). *)
  let is_id c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_' || c = '\''
  in
  let refs u =
    let text = get (file u ".ml") ^ get (file u ".mli") in
    let n = String.length text in
    let found = ref [] in
    let i = ref 0 in
    while !i < n do
      if
        text.[!i] >= 'A'
        && text.[!i] <= 'Z'
        && (!i = 0 || not (is_id text.[!i - 1]))
      then (
        let j = ref !i in
        while !j < n && is_id text.[!j] do
          incr j
        done;
        let w = String.sub text !i (!j - !i) in
        if !j < n && text.[!j] = '.' && w <> u && List.mem w g.units then
          found := w :: !found;
        i := !j)
      else incr i
    done;
    List.sort_uniq compare !found
  in
  let deps = List.map (fun u -> (u, refs u)) g.units in
  let rec order done_ = function
    | [] -> List.rev done_
    | todo -> (
        match
          List.find_opt
            (fun u ->
              List.for_all (fun v -> List.mem v done_) (List.assoc u deps))
            todo
        with
        | Some u -> order (u :: done_) (List.filter (( <> ) u) todo)
        | None ->
            failwith
              ("-o: the schemas' units refer to each other: "
             ^ String.concat ", " todo))
  in
  let units = order [] g.units in
  let groups =
    List.map snd
      (List.stable_sort
         (fun (a, _) (b, _) -> compare (List.length b) (List.length a))
         g.groups)
  in
  let names =
    (g.endpoints_module :: units)
    @ groups
    @ List.map (fun m -> m ^ "__make") (units @ groups)
  in
  (match
     List.find_opt
       (fun m -> List.length (List.filter (( = ) m) names) > 1)
       names
   with
  | Some m -> failwith ("-o: two modules named " ^ m)
  | None -> ());
  let ml = Buffer.create 1_000_000 and mli = Buffer.create 1_000_000 in
  let notice = "(* Generated by gcloud-gen; do not edit. *)\n\n" in
  let warnings = "[@@@ocaml.warning \"-a\"]\n\n" in
  Buffer.add_string ml (notice ^ warnings);
  Buffer.add_string mli (notice ^ g.main_doc ^ warnings ^ "(**/**)\n\n");
  Printf.bprintf ml "module %s = struct\n%send\n\n" g.endpoints_module
    (get (file g.endpoints_module ".ml"));
  (* Each module made by a functor of its own, applied once: its
     initialisation, a function of its own rather than part of the whole
     module's, which the register allocator of ocamlopt (graph colouring)
     takes a time superlinear in (Compute, 500 methods: 48 s and 3 GB as
     modules, 9 s and 0.9 GB so). Not inlined back (flambda). *)
  List.iter
    (fun m ->
      Printf.bprintf ml
        "module %s__make () = struct\n\
         %send\n\
         [@@inline never]\n\n\
         module %s = %s__make ()\n\n"
        m
        (get (file m ".ml"))
        m m;
      Printf.bprintf mli "module %s : sig\n%send\n\n" m (get (file m ".mli")))
    (units @ groups);
  Buffer.add_string mli "(**/**)\n\n";
  Buffer.add_string ml (g.main_items ~sig_:false);
  Buffer.add_string mli (g.main_items ~sig_:true);
  (Buffer.contents ml, Buffer.contents mli)

(* The documentation site, where the API packages' pages link to the
   others. *)
let site = "https://ocaml-sdks.github.io/gcloud/"

(* --package: the dune-project stanza of an API's package (printed), and
   DIR/index.mld, its odoc page, from the documents of its versions. *)
let package name dir files =
  let docs = List.map (fun f -> (f, Yojson.Safe.from_file f)) files in
  let str k j = Option.value ~default:"" (Discovery.str k j) in
  let title = str "title" (snd (List.hd docs)) in
  let libs =
    List.map
      (fun (_, j) ->
        let v = str "version" j in
        let lib =
          String.map
            (function
              | ('a' .. 'z' | 'A' .. 'Z' | '0' .. '9') as c -> c | _ -> '_')
            (Printf.sprintf "gcloud_%s_%s" (str "name" j) v)
        in
        ( Printf.sprintf "%s.%s" name v,
          String.capitalize_ascii lib,
          str "description" j,
          str "documentationLink" j,
          str "name" j ^ ":" ^ v ))
      docs
  in
  let api = String.concat ", " (List.map (fun (_, _, _, _, id) -> id) libs) in
  let description =
    match libs with (_, _, d, _, _) :: _ -> String.trim d | [] -> ""
  in
  let modules =
    String.concat ", "
      (List.map (fun (pub, m, _, _, _) -> Printf.sprintf "%s (%s)" m pub) libs)
  in
  Printf.printf
    "(package\n\
    \ (name %s)\n\
    \ (synopsis %s)\n\
    \ (description %s)\n\
    \ (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))\n\
    \  (ptime (>= 1.1.0))))\n"
    name
    (quote
       (Printf.sprintf "%s (%s), generated from its Discovery document" title
          api))
    (quote
       (Printf.sprintf
          "%s%s Bindings generated by gcloud-gen: one library per API version, \
           %s. Operations are values, run with gcloud-lwt, gcloud-eio or \
           gcloud-async."
          description
          (if
             description = ""
             || description.[String.length description - 1] = '.'
           then ""
           else ".")
          modules));
  Out_channel.with_open_bin (Filename.concat dir "index.mld") (fun oc ->
      Printf.fprintf oc
        "{0 %s}\n\n\
         %s ([%s]), generated from its Discovery document by \
         {{:%sgcloud-gen/index.html}gcloud-gen}. A function of the binding \
         sends nothing: it returns an operation, which a runner sends: \
         {{:%sgcloud-lwt/index.html}gcloud-lwt}, \
         {{:%sgcloud-eio/index.html}gcloud-eio} or \
         {{:%sgcloud-async/index.html}gcloud-async}.\n\n\
         {1 Where to start}\n\n\
         The guide {{:%sgcloud/generated_api.html}Calling the generated API}, \
         in the documentation of {{:%sgcloud/index.html}gcloud}, explains the \
         names, types, pages, long-running operations and errors of the \
         generated modules.\n\n\
         {1 Libraries}\n\n\
         {ul\n\
         %s}\n"
        name title api site site site site site site
        (String.concat ""
           (List.map
              (fun (pub, m, _, link, _) ->
                Printf.sprintf "{- [%s]: {!%s}%s}\n" pub m
                  (if link = "" then ""
                   else
                     Printf.sprintf " (Google's documentation: {{:%s}%s})" link
                       link))
              libs)));
  Out_channel.with_open_bin (Filename.concat dir "dune") (fun oc ->
      Printf.fprintf oc
        "; Generated by gen/gen-api.sh; do not edit.\n\n\
         (documentation\n\
        \ (package %s))\n"
        name)

(* --fetch API VERSION [REV]: the document from
   googleapis/discovery-artifact-manager at REV (by default the snapshot of
   gcloud-gen's data, else master), or the Discovery service (live), with
   curl (Windows 10 and macOS have it): see [curl]. *)
let fetch_url api version rev =
  let ok s =
    s <> ""
    && String.for_all
         (function
           | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' | '-' | '.' -> true
           | _ -> false)
         s
  in
  if not (ok api && ok version && ok rev) then
    raise (Subset.Error "--fetch: API, VERSION and REV are names");
  if rev = "live" then
    Printf.sprintf "https://www.googleapis.com/discovery/v1/apis/%s/%s/rest" api
      version
  else
    Printf.sprintf
      "https://raw.githubusercontent.com/googleapis/discovery-artifact-manager/%s/discoveries/%s.%s.json"
      rev api version

let default_rev () =
  match data_dir () with
  | Some d -> (
      let f = Filename.concat d "discovery-version" in
      if not (Sys.file_exists f) then "master"
      else
        let v = String.trim (In_channel.with_open_bin f In_channel.input_all) in
        match (String.index_opt v '@', String.index_opt v ' ') with
        | Some i, Some j when j > i -> String.sub v (i + 1) (j - i - 1)
        | Some i, None -> String.sub v (i + 1) (String.length v - i - 1)
        | _ -> "master")
  | None -> "master"

(* One curl per attempt, whose status it reads (-w): a failure that may
   not last (no connection, a timeout, a reset, a 408, 429 or 5xx) is tried
   again, 6 more times at most, after 1, 2, 4, 8, 16 and 32 s, none
   starting more than 5 minutes after the first; another status, such as a
   404, fails at once, and so does curl failing for a reason of its own (a
   bad URL or option, a file it cannot write, curl missing). Each attempt
   has 20 s to connect and 120 s in all, so that none hangs. *)
let curl url out =
  let tmp = out ^ ".new" and status_file = out ^ ".status" in
  let remove f = if Sys.file_exists f then Sys.remove f in
  let fail why =
    remove tmp;
    remove status_file;
    raise (Subset.Error ("cannot fetch " ^ url ^ why))
  in
  let started = Unix.gettimeofday () in
  let rec attempt retries delay =
    let code =
      Sys.command
        (Filename.quote_command "curl" ~stdout:status_file
           [
             "-sSL";
             "--connect-timeout";
             "20";
             "--max-time";
             "120";
             "-w";
             "%{http_code}";
             "-o";
             tmp;
             url;
           ])
    in
    let status =
      if code <> 0 || not (Sys.file_exists status_file) then None
      else
        int_of_string_opt
          (String.trim
             (In_channel.with_open_bin status_file In_channel.input_all))
    in
    match status with
    | Some s when s >= 200 && s < 300 ->
        remove status_file;
        tmp
    | Some s when s <> 408 && s <> 429 && s < 500 ->
        fail (Printf.sprintf ": HTTP %d" s)
    | None when List.mem code [ 1; 2; 3; 23; 26; 27; 126; 127 ] ->
        fail (Printf.sprintf " (curl exited with %d)" code)
    | _ ->
        if retries > 0 && Unix.gettimeofday () -. started +. delay < 300. then (
          Unix.sleepf delay;
          attempt (retries - 1) (2. *. delay))
        else
          fail
            (match status with
            | Some s -> Printf.sprintf ": HTTP %d" s
            | None -> Printf.sprintf " (curl exited with %d)" code)
  in
  attempt 6 1.

(* A document, or an error naming it ("a pruned document" when fetched:
   an HTML page, say). *)
let read_json ?(name = "") file =
  try Yojson.Safe.from_file file
  with Yojson.Json_error _ ->
    raise
      (Subset.Error
         ((if name = "" then file else name) ^ ": not a JSON document"))

let usage () =
  prerr_endline
    "usage: gcloud-gen [options] DISCOVERY.json OUTDIR LIBRARY PUBLIC_NAME\n\
    \       gcloud-gen [options] DISCOVERY.json -o NAME\n\
    \       gcloud-gen [options] --dune-inc DISCOVERY.json LIBRARY\n\
    \       gcloud-gen --list-methods DISCOVERY.json\n\
    \       gcloud-gen --methods FILE [--source TEXT] --prune OUT.json \
     DISCOVERY.json\n\
    \       gcloud-gen [--methods FILE | --list-methods] --fetch API VERSION \
     [REV|master|live]\n\
    \       gcloud-gen --package PACKAGE DIR DISCOVERY.json...\n\
     options: --methods FILE, --no-dune, --pages FILE, --annotations DIR, \
     --names FILE, --chunk N, --merge-patch";
  exit 2

let () =
  let annotations_dir = ref None
  and pages = ref None
  and names_file = ref None in
  let merge_patch = ref false and dune = ref true in
  let explicit = ref [] in
  let methods = ref None and prune = ref None and source = ref None in
  let single = ref None and list = ref false and fetch = ref false in
  let dune_inc_mode = ref false in
  let positional = ref [] in
  let rec args = function
    | "--no-dune" :: rest ->
        dune := false;
        args rest
    | "--merge-patch" :: rest ->
        explicit := !explicit @ [ "--merge-patch" ];
        merge_patch := true;
        args rest
    | "--pages" :: f :: rest ->
        explicit := !explicit @ [ "--pages"; f ];
        pages := Some f;
        args rest
    | "--names" :: f :: rest ->
        names_file := Some f;
        args rest
    | "--annotations" :: d :: rest ->
        explicit := !explicit @ [ "--annotations"; d ];
        annotations_dir := Some d;
        args rest
    | "--chunk" :: n :: rest ->
        explicit := !explicit @ [ "--chunk"; n ];
        chunk := int_of_string n;
        args rest
    | "--methods" :: f :: rest ->
        methods := Some f;
        args rest
    | "--prune" :: f :: rest ->
        prune := Some f;
        args rest
    | "--source" :: s :: rest ->
        source := Some s;
        args rest
    | "-o" :: n :: rest ->
        single := Some n;
        args rest
    | "--list-methods" :: rest ->
        list := true;
        args rest
    | "--fetch" :: rest ->
        fetch := true;
        args rest
    | "--dune-inc" :: rest ->
        dune_inc_mode := true;
        args rest
    | "--package" :: name :: dir :: (_ :: _ as files) ->
        package name dir files;
        exit 0
    | x :: _ when String.length x > 1 && x.[0] = '-' ->
        prerr_endline ("gcloud-gen: unknown option " ^ x);
        usage ()
    | x :: rest ->
        positional := !positional @ [ x ];
        args rest
    | [] -> ()
  in
  args (List.tl (Array.to_list Sys.argv));
  let pages, annotations_dir =
    match (!pages, !annotations_dir, data_dir ()) with
    | None, None, Some d ->
        ( Some (Filename.concat d "pages.json"),
          Some (Filename.concat d "annotations") )
    | p, a, _ -> (p, a)
  in
  (* The document, pruned to the methods of --methods if given. *)
  let pruned ?source json =
    match !methods with
    | None -> json
    | Some file ->
        let selected = Subset.select ~file json in
        let str k = Option.value ~default:"" (Discovery.str k json) in
        let ann =
          annotation_file annotations_dir ~name:(str "name")
            ~version:(str "version")
        in
        fst
          (Subset.prune ?source ~results:(annotations ann)
             ~operation_names:Profile_google.operation_names
             ~status_schema:
               (Option.map
                  (fun (so : Discovery.status_operation) -> so.schema)
                  (List.find_opt
                     (fun (so : Discovery.status_operation) ->
                       so.api = str "name")
                     Profile_google.status_operations))
             ~selected json)
  in
  let load file = pruned (read_json file) in
  let generate ?single ~dune lib public json =
    generate ?single ~merge_patch:!merge_patch ~dune ~pages ~annotations_dir
      ~names_file:!names_file json lib public
  in
  try
    match (!positional, !fetch, !list, !prune, !single, !dune_inc_mode) with
    | [ api; version ], true, _, None, None, false
    | [ api; version; _ ], true, _, None, None, false ->
        let rev =
          match !positional with [ _; _; r ] -> r | _ -> default_rev ()
        in
        let url = fetch_url api version rev in
        let out = api ^ "." ^ version ^ ".json" in
        let tmp = curl url out in
        Fun.protect
          ~finally:(fun () -> if Sys.file_exists tmp then Sys.remove tmp)
          (fun () ->
            if !list then
              List.iter print_endline (Subset.ids (read_json ~name:url tmp))
            else
              match !methods with
              | None ->
                  Sys.rename tmp out;
                  Printf.printf "%s: %s\n" out url
              | Some _ ->
                  let d = pruned ~source:url (read_json ~name:url tmp) in
                  write_path out (Subset.to_string d);
                  Printf.printf "%s: %s, pruned (%d methods, %d schemas)\n" out
                    url
                    (List.length (Subset.ids d))
                    (List.length (Discovery.assoc "schemas" d)))
    | [ file ], false, true, None, None, false ->
        List.iter print_endline (Subset.ids (read_json file))
    | [ file ], false, false, Some out, None, false ->
        if !methods = None then raise (Subset.Error "--prune needs --methods");
        let d = pruned ?source:!source (read_json file) in
        write_path out (Subset.to_string d)
    | [ file ], false, false, None, Some path, false ->
        let dir = Filename.dirname path and name = Filename.basename path in
        let ok =
          name <> ""
          && (match name.[0] with 'a' .. 'z' -> true | _ -> false)
          && String.for_all
               (function 'a' .. 'z' | '0' .. '9' | '_' -> true | _ -> false)
               name
        in
        if not ok then
          raise
            (Subset.Error
               ("-o " ^ name ^ ": a library name (a-z, 0-9, _, from a letter)"));
        report := stderr;
        let g = generate ~single:true ~dune:false name name (load file) in
        let ml, mli = single_module g in
        write_file dir (name ^ ".ml") ml;
        write_file dir (name ^ ".mli") mli;
        if g.media then
          Printf.eprintf
            "gcloud-gen: %s uses Gcloud_media (media uploads or downloads): \
             the library needs gcloud.media\n"
            name
    | [ file; lib ], false, false, None, None, true ->
        dune_inc
          ~generate:(fun ~dune lib public ->
            generate ~dune lib public (load file))
          ~methods:!methods ~flags:!explicit file lib
    | [ file; outdir; lib; public_name ], false, false, None, None, false ->
        ignore (generate ~dune:!dune lib public_name (load file));
        Hashtbl.iter (fun f s -> write_file outdir f s) files
    | _ -> usage ()
  with Subset.Error msg | Sys_error msg ->
    prerr_endline ("gcloud-gen: " ^ msg);
    exit 1

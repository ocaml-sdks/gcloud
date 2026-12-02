(* gcloud-gen [--no-dune] [--pages FILE] [--annotations DIR] DISCOVERY.json
   OUTDIR LIBRARY PUBLIC_NAME: one library for an API version, with one
   module per schema (Gcloud_pubsub_v1.Topic) and one per resource, nested
   as the resources are (Gcloud_pubsub_v1.Projects.Topics), and its dune
   file (unless --no-dune: in a dune rule). FILE gives the items member of
   the paginated methods the rule does not resolve (gen/pages.json); DIR
   the result types of long-running operations and the presence of members
   (gen/annotations, API.VERSION.json). Prints what was not generated. *)

module N = Cloudflare_gen.Normalise
module E = Cloudflare_gen.Emit

let write dir f s =
  Out_channel.with_open_bin (Filename.concat dir f) (fun oc ->
      output_string oc s)

let append dir f s =
  let old =
    In_channel.with_open_bin (Filename.concat dir f) In_channel.input_all
  in
  write dir f (old ^ s)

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

(* Schema (Discovery name) -> member -> its proto3 presence. *)
let presence = function
  | None -> []
  | Some j ->
      List.filter_map
        (fun (sname, s) ->
          match Discovery.member "members" s with
          | Some (`Assoc ms) ->
              Some
                ( sname,
                  List.filter_map
                    (fun (m, e) ->
                      Option.map
                        (fun cls ->
                          (m, { Discovery.cls; zero = Discovery.str "zero" e }))
                        (Discovery.str "class" e))
                    ms )
          | _ -> None)
        (Discovery.assoc "schemas"
           (Option.value ~default:`Null (Discovery.member "presence" j)))

(* The schemas, in compilation units of about [chunk] schemas each
   (Schemas_1, ...), in dependency order, mutually recursive ones together;
   the main module aliases each schema (Gcloud_storage_v1.Bucket), and odoc
   shows them there ([@canonical]). The schemas only one resource uses
   (directly or not) are in units of their own, so that a program using a
   resource links its types and the shared ones, not all ([classes]: a
   schema's class, units keep to one).

   Not one unit for all: with OCaml 5.4, a reference into a submodule of a
   unit costs time quadratic in its number of submodules (5 s for each unit
   using one of Compute's 2,248). Not one unit each: a compiler run costs
   0.15 s even for an empty file, three runs per unit (.cmi, .cmo, .cmx).
   Returns each schema's unit. *)
let chunk = ref 100

(* The modules a definition refers to. *)
let entry_deps (e : N.entry) =
  let rec refs acc = function
    | N.Named m -> m :: acc
    | N.List t | N.Map t | N.Nullable t -> refs acc t
    | N.Prim _ | N.Self -> acc
  in
  let fields acc =
    List.fold_left (fun acc (f : N.field) -> refs acc f.ty) acc
  in
  match e.def with
  | N.Record fs -> fields [] fs
  | N.Union u ->
      fields
        (List.filter_map (fun (c : N.case) -> c.case_module) u.cases)
        u.common
  | N.Untagged cs ->
      List.fold_left (fun acc (c : N.ucase) -> refs acc c.uty) [] cs
  | N.Alias m -> [ m ]
  | N.Parts p -> fields [] (List.map fst p.parts)
  | N.Enum _ | N.Opaque _ -> []

let schema_units ~(profile : Cloudflare_gen.Profile.t) ~lib ~classes outdir
    (entries : N.entry list) =
  E.rt := profile.runtime;
  (E.canonical := fun m -> Some (String.capitalize_ascii lib ^ "." ^ m));
  let fallback = E.fallback_docs entries [] in
  (* Units: cut every [chunk] entries, not within a group of mutually
     recursive ones. *)
  let units =
    let rec go acc cur n = function
      | [] -> List.rev (if cur = [] then acc else List.rev cur :: acc)
      | (e : N.entry) :: rest ->
          let cut =
            n >= !chunk
            &&
            match e.recursive with
            | [] -> true
            | first :: _ -> first = e.mname
          in
          if cut then go (List.rev cur :: acc) [ e ] 1 rest
          else go acc (e :: cur) (n + 1) rest
    in
    let keys =
      List.sort_uniq compare
        (List.map (fun (e : N.entry) -> classes e.mname) entries)
    in
    List.concat_map
      (fun k ->
        go [] [] 0
          (List.filter (fun (e : N.entry) -> classes e.mname = k) entries))
      keys
  in
  let home = Hashtbl.create 1024 in
  List.iteri
    (fun i es ->
      List.iter
        (fun (e : N.entry) ->
          Hashtbl.replace home e.mname (Printf.sprintf "Schemas_%d" (i + 1)))
        es)
    units;
  let deps = entry_deps in
  List.iteri
    (fun i es ->
      let u = Printf.sprintf "Schemas_%d" (i + 1) in
      let own = List.map (fun (e : N.entry) -> e.mname) es in
      let ext =
        List.sort_uniq compare
          (List.filter
             (fun m -> not (List.mem m own))
             (List.concat_map deps es))
      in
      let aliases =
        String.concat ""
          (List.map
             (fun m ->
               Printf.sprintf "module %s = %s.%s\n" m (Hashtbl.find home m) m)
             ext)
      in
      let mli = Buffer.create 65536 and ml = Buffer.create 65536 in
      E.emit_entries ~fallback mli ml es;
      write outdir
        (String.lowercase_ascii u ^ ".mli")
        (Printf.sprintf "(** Schemas (part %d): see {!%s}. *)\n\n%s%s" (i + 1)
           (String.capitalize_ascii lib)
           (if ext = [] then "" else "(**/**)\n\n" ^ aliases ^ "\n(**/**)\n\n")
           (Buffer.contents mli));
      write outdir
        (String.lowercase_ascii u ^ ".ml")
        ("(* Generated by gcloud-gen; do not edit. *)\n\n\
          [@@@warning \"-30\"]\n\n" ^ aliases ^ "\n" ^ Buffer.contents ml))
    units;
  (E.canonical := fun _ -> None);
  List.map (fun (e : N.entry) -> (e.mname, Hashtbl.find home e.mname)) entries

(* The responses of paginated methods and long-running operations, which
   the generator's profiles do not describe: [Custom_response]s. *)
let custom_responses ~(d : Discovery.t) ~homes ~entries (g : Discovery.group)
    (ops : N.op list) =
  let entry = Hashtbl.create 1024 in
  List.iter (fun (e : N.entry) -> Hashtbl.replace entry e.mname e) entries;
  let qualified m =
    match List.assoc_opt m homes with Some u -> u ^ "." ^ m | None -> m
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
            match (field items, field next) with
            | ( Some ({ ty = List it; _ } as fi),
                Some ({ ty = Prim String; _ } as fn) )
              when not (has_self it) ->
                let get (f : N.field) = Printf.sprintf "r.%s.%s" rm f.name in
                Some
                  (N.Custom_response
                     {
                       custom_ty =
                         Printf.sprintf "(%s, %s) Gcloud_runtime.Page.t"
                           (E.ty_s rt)
                           (E.ty_s (qualify it));
                       custom_args =
                         Printf.sprintf
                           "~paging:Gcloud_runtime.Page.%s\n\
                           \    ~response:(Gcloud_runtime.Json \
                            (Gcloud_runtime.Page.jsont ~items:(fun r -> %s) \
                            ~next:(fun r -> %s) %s))"
                           (match token with
                           | `Query -> "query"
                           | `Body -> "body")
                           (if plain fi then get fi
                            else
                              Printf.sprintf
                                "match %s with Stdlib.Option.Some l -> l | \
                                 Stdlib.Option.None -> []"
                                (get fi))
                           (if plain fn then "Stdlib.Option.Some " ^ get fn
                            else get fn)
                           (E.codec rt);
                       custom_named = Some rm;
                     })
            | _ -> None)
        | _ -> None)
    | _ -> None
  in
  let poller =
    match d.poller with
    | Some (Poll { get; name; cancel }) ->
        Printf.sprintf
          "(Gcloud_runtime.Operation.standard ~base_url:%S%s ~get:%S%s ())"
          d.root_url
          (match name with
          | Some n -> Printf.sprintf " ~name:%S" n
          | None -> "")
          get
          (match cancel with
          | Some (c, true) -> Printf.sprintf " ~cancel:%S" c
          | Some (c, false) -> Printf.sprintf " ~cancel:%S ~cancel_body:false" c
          | None -> "")
    | Some (No_poll why) ->
        Printf.sprintf "(Gcloud_runtime.Operation.no_poll %S)" why
    | None -> "(Gcloud_runtime.Operation.no_poll \"no operations.get\")"
  in
  let operation (op : N.op) (o : Discovery.operation) =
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
                       ~status:%S ~done_value:%S ~wait:%b ())"
                      d.root_url so.status so.done_value so.wait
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
  List.map
    (fun (op : N.op) ->
      match List.find_opt (fun (m, _) -> N.value_name m = op.fn) g.extras with
      | Some (_, { page = Some (Pages { items; next; token }); _ }) -> (
          match page op ~items ~next ~token with
          | Some r -> { op with response = r }
          | None ->
              Printf.printf "  pages not typed %s.%s\n" g.group op.fn;
              op)
      | Some (_, { operation = Some o; _ }) -> (
          match operation op o with
          | Some r -> { op with response = r }
          | None -> op)
      | _ -> op)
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

let media ~entries (g : Discovery.group) (ops : N.op list) =
  let code = Cloudflare_gen.Markdown_odoc.code_span in
  let mli = Buffer.create 4096 and ml = Buffer.create 4096 in
  let taken = ref (List.map (fun (op : N.op) -> op.fn) ops) in
  let variants = ref [] and not_generated = ref [] in
  let runners what =
    Printf.sprintf
      "Run it with [Gcloud_lwt.Media.%s] (or [Gcloud_eio.Media], \
       [Gcloud_async.Media])."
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
                p.label (E.ty_s p.pty)
            in
            let pat (p : N.param) =
              (if p.prequired then "~" else "?") ^ p.label
            in
            let param_docs =
              List.filter_map
                (fun (p : N.param) ->
                  Option.map
                    (Printf.sprintf "@param %s %s" p.label)
                    (E.md p.pdoc))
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
            let body_ty =
              match op.body with
              | None -> Ok None
              | Some (Json_body t) -> Ok (Some t)
              | Some _ -> Error "a request body that is not JSON"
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
                    E.path_code entries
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
                               "@param body The metadata (optional): the first \
                                part of a multipart upload, or what starts a \
                                resumable one.")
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
                           | Some t -> [ "?body:" ^ E.ty_s t ]
                           | None -> [])
                         @ [ "unit" ]))
                      (let t = E.response_ty op.response in
                       if String.contains t ' ' then "(" ^ t ^ ")" else t)
                      after;
                    (* The metadata request: the method's, without its
                       body, then given the optional one. *)
                    let b = Buffer.create 1024 in
                    E.emit_op entries (Buffer.create 1024) b
                      { op with body = None; fn = "_" };
                    let make =
                      let s = Buffer.contents b in
                      let i = String.index s '\n' + 1 in
                      String.trim (String.sub s i (String.length s - i))
                    in
                    let make =
                      match body_ty with
                      | None -> make
                      | Some t ->
                          let i = String.index make '\n' in
                          Printf.sprintf
                            "%s\n\
                            \    ?body:(Stdlib.Option.map (fun b -> \
                             %s.Json_body (%s, b)) body)%s"
                            (String.sub make 0 i) !E.rt (E.codec t)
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
                       | Some t -> [ "body:" ^ E.ty_s t ]
                       | None -> [])
                     @ [ "unit" ]))
                  after;
                let args =
                  String.concat " "
                    (List.map pat ordered
                    @ (if body_ty = None then [] else [ "~body" ])
                    @ [ "()" ])
                in
                Printf.bprintf ml
                  "let %s %s =\n  Gcloud_media.download%s\n    (%s %s)\n\n" name
                  args
                  (match pin with Some (c, _) -> " ~pin:" ^ c | None -> "")
                  fn args))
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

let generate ~dune ~pages ~annotations_dir ~names_file file outdir lib
    public_name =
  let json = Yojson.Safe.from_file file in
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
      ~status_operations:Profile_google.status_operations
      ~operation_names:Profile_google.operation_names json
  in
  let profile = Profile_google.for_api ~lib:(String.capitalize_ascii lib) d in
  let code = Cloudflare_gen.Markdown_odoc.code_span in
  (* The schemas, once. *)
  let names = List.map fst d.schemas in
  let entries, _, _ =
    N.run
      ~profile:{ profile with extra_schemas = (fun _ -> names) }
      ~spec:(Discovery.spec d) ~group:"" ~prefix:"" ()
  in
  let shared_entries = entries in
  (* Which resources use each schema: its class is 0 if several do, 1 + the
     resource's index if one does, the number of resources + 1 if none. *)
  let deps_of = Hashtbl.create 1024 in
  List.iter
    (fun (e : N.entry) -> Hashtbl.replace deps_of e.mname (entry_deps e))
    entries;
  let users = Hashtbl.create 1024 in
  List.iteri
    (fun i (g : Discovery.group) ->
      let rec visit m =
        let l = Option.value ~default:[] (Hashtbl.find_opt users m) in
        if not (List.mem i l) then (
          Hashtbl.replace users m (i :: l);
          List.iter visit
            (Option.value ~default:[] (Hashtbl.find_opt deps_of m)))
      in
      List.iter (fun r -> visit (N.module_name r)) g.roots)
    d.groups;
  let classes m =
    match Hashtbl.find_opt users m with
    | Some (_ :: _ as l) ->
        String.concat "," (List.map string_of_int (List.sort compare l))
    | Some [] | None -> "~"
  in
  let homes = schema_units ~profile ~lib ~classes outdir entries in
  let units = List.map fst homes in
  let chunks = List.sort_uniq compare (List.map snd homes) in
  (* For checking names across spec updates: each schema's module, after
     its Discovery name (none for those defined inline). *)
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
            names))
    names_file;
  let shared = Hashtbl.create 1024 in
  List.iter (fun n -> Hashtbl.replace shared n ()) names;
  let gprofile =
    {
      profile with
      external_schema =
        (fun c ->
          if Hashtbl.mem shared c then
            let m = N.module_name c in
            Some (List.assoc m homes ^ "." ^ m)
          else None);
    }
  in
  let used = ref (String.capitalize_ascii lib :: chunks)
  and ops = ref 0
  and skipped = ref 0
  and variants = ref []
  and variants_not = ref [] in
  (* Each group (dotted resource path) as a flat module first. *)
  let modules =
    List.map
      (fun (g : Discovery.group) ->
        let group = g.group in
        let m = N.uniq !used (N.module_name group) in
        used := m :: !used;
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
        let gops = custom_responses ~d ~homes ~entries:shared_entries g gops in
        let gskipped = List.concat_map (fun (_, _, s) -> s) runs in
        let gmedia = media ~entries g gops in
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
          Printf.sprintf
            "Resource [%s] of %s.\n\n\
            \    Generated by [gcloud-gen] from %s; do not edit.%s%s"
            group profile.api profile.spec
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
          E.generate ~profile:gprofile ~header ~title:group ~group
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
        let f = String.lowercase_ascii m in
        write outdir (f ^ ".mli") mli;
        write outdir (f ^ ".ml") ml;
        ops := !ops + List.length gops;
        variants := !variants @ gmedia.variants;
        variants_not :=
          !variants_not
          @ List.map (fun (s : N.skipped) -> (group, s)) gmedia.not_generated;
        skipped := !skipped + List.length gskipped;
        List.iter
          (fun (s : N.skipped) ->
            Printf.printf "  skipped %s.%s (%s %s): %s\n" group s.sk_fn
              s.sk_meth s.sk_path s.reason)
          gskipped;
        ( String.split_on_char '.' group,
          (group, m, List.map (fun (e : N.entry) -> e.mname) entries) ))
      d.groups
  in
  List.iter
    (fun (s : Discovery.skipped) ->
      Printf.printf "  not generated %s.%s (%s %s): %s\n" s.group s.name s.meth
        s.path s.reason)
    d.skipped;
  List.iter
    (function
      | id, Discovery.Unresolved why ->
          Printf.printf "  pages unresolved %s: %s\n" id why
      | _, Discovery.Pages _ -> ())
    d.pages;
  List.iter
    (fun (id, t) ->
      Printf.printf "  operation result %s: %s not in the document\n" id t)
    d.unresolved_results;
  (match d.poller with
  | Some (No_poll why) -> Printf.printf "  operations not pollable: %s\n" why
  | _ -> ());
  List.iter
    (fun (group, (s : N.skipped)) ->
      Printf.printf "  media variant not generated %s.%s: %s\n" group s.sk_fn
        s.reason)
    !variants_not;
  List.iter
    (fun (m, why) -> Printf.printf "  presence not applied %s: %s\n" m why)
    d.presence_ignored;
  if presence file <> [] then
    Option.iter (Printf.printf "  presence not applied: %s\n") excluded;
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
           | Some (group, m, _) ->
               Printf.sprintf "%smodule %s = %s\n%s(** Resource [%s]. *)\n\n"
                 indent name m indent group
           | None ->
               Printf.sprintf "%smodule %s %s\n%s%send\n\n" indent name
                 (if sig_ then ": sig" else "= struct")
                 (aliases ~sig_ (indent ^ "  ") path [])
                 indent)
         children)
  in
  List.iter
    (fun (rest, (_, m, entries)) ->
      let f = String.lowercase_ascii m in
      let sub sig_ = aliases ~sig_ "" rest entries in
      if sub false <> "" then (
        append outdir (f ^ ".ml") ("\n(** {1 Subresources} *)\n\n" ^ sub false);
        append outdir (f ^ ".mli") ("\n(** {1 Subresources} *)\n\n" ^ sub true)))
    modules;
  write outdir (lib ^ ".ml")
    (Printf.sprintf
       "(** %s ([%s:%s]).\n\n\
       \    Bindings generated by [gcloud-gen] from its Discovery document \
        (revision %s); do not edit.%s\n\n\
       \    {1 Resources}\n\n\
       \    Their methods. *)\n\n\
        %s(** {1 Schemas} *)\n\n\
        %s%s"
       d.title d.name d.version d.revision
       (if d.plain = 0 then ""
        else
          "\n\n\
          \    Members that are not options are proto3 fields without presence \
           (gen/annotations): absent from JSON is their zero value ([\"\"], \
           [0], [false], [[]], an empty map, an enum's first constructor), and \
           the zero value is not sent. A response trimmed by [fields], a view \
           or a read mask reads as zero there too.")
       (aliases ~sig_:false "" [] units)
       (String.concat ""
          (List.map
             (fun (m, u) -> Printf.sprintf "module %s = %s.%s\n" m u m)
             homes))
       "");
  if dune then
    write outdir "dune"
      (Printf.sprintf
         "; Generated by gcloud-gen (gen/gen-api.sh); do not edit.\n\n\
          (library\n\
         \ (name %s)\n\
         \ (public_name %s)\n\
         \ (libraries %s%s jsont)\n\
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
  Printf.printf
    "%s:%s: %d schemas (%d renamed), %d types, %d resources, %d methods \
     generated, %d skipped, media variants: %d uploads, %d downloads, %d not \
     generated, %d paginated (%d resolved), %d of %d members plain\n"
    d.name d.version (List.length d.schemas) (List.length d.renamed)
    (List.length entries) (List.length modules) !ops
    (!skipped + List.length d.skipped)
    uploads
    (List.length !variants - uploads)
    (List.length !variants_not)
    (List.length d.pages) resolved d.plain d.members

let () =
  let annotations_dir = ref None in
  let rec args ~dune ~pages ~names_file = function
    | "--no-dune" :: rest -> args ~dune:false ~pages ~names_file rest
    | "--pages" :: f :: rest -> args ~dune ~pages:(Some f) ~names_file rest
    | "--names" :: f :: rest -> args ~dune ~pages ~names_file:(Some f) rest
    | "--annotations" :: d :: rest ->
        annotations_dir := Some d;
        args ~dune ~pages ~names_file rest
    | "--chunk" :: n :: rest ->
        chunk := int_of_string n;
        args ~dune ~pages ~names_file rest
    | [ file; outdir; lib; public_name ] ->
        generate ~dune ~pages ~annotations_dir:!annotations_dir ~names_file file
          outdir lib public_name
    | _ ->
        prerr_endline
          "usage: gcloud-gen [--no-dune] [--pages FILE] [--annotations DIR] \
           [--names FILE] [--chunk N] DISCOVERY.json OUTDIR LIBRARY \
           PUBLIC_NAME";
        exit 2
  in
  args ~dune:true ~pages:None ~names_file:None
    (List.tl (Array.to_list Sys.argv))

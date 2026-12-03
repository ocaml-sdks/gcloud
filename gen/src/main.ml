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
   (doc/generating.md). gcloud-gen --package PACKAGE DIR DISCOVERY.json...:
   the dune-project stanza of an API's package and its odoc index
   (gen/gen-api.sh). *)

module N = Openapi_gen.Normalise
module E = Openapi_gen.Emit

(* What generated code calls; no [@canonical] paths in the groups'
   modules (the schemas' are Shared's). *)
let env = E.env ~runtime:Profile_google.rt ()

(* Where the report goes: stdout, or stderr with --dune-inc, whose output
   is a dune file. *)
let report = ref stdout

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

(* The schemas are generated once, in units shared by the resources
   (openapi-gen's Shared: units of at most [chunk] schemas, by the set of
   resources using them, Schemas_<resource> or Schemas_<digest>, and
   Schemas_unused for those no method uses); the main module aliases each
   schema (Gcloud_storage_v1.Bucket), where odoc shows it ([@canonical]).
   Unlike openapi-gen's library mode, the resources' modules do not alias
   the schemas they use: they refer to them in their units. *)
let chunk = ref 100

(* The responses of paginated methods and long-running operations, which
   the generator's profiles do not describe: [Custom_response]s. *)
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
              Printf.fprintf !report "  pages not typed %s.%s\n" g.group op.fn;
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
                           | Some t -> [ "?body:" ^ E.ty_s env t ]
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
                      | Some t ->
                          let i = String.index make '\n' in
                          Printf.sprintf
                            "%s\n\
                            \    ?body:(Stdlib.Option.map (fun b -> \
                             %s.Json_body (%s, b)) body)%s"
                            (String.sub make 0 i) Profile_google.rt
                            (E.codec env t)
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
                       | Some t -> [ "body:" ^ E.ty_s env t ]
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

(* Merge patches (dev/notes/patch-constructors.md): each schema reachable
   from the body of a merge-patch method through object members (not
   arrays or maps, sent whole) gets [type patch], [patch_jsont], a [patch]
   constructor and [patch_of], inserted into its module in the units
   Shared.emit_units wrote (no hook there to add items to a module); the
   method takes a [patch]. *)

(* The schemas with a patch type (modules), from the merge-patch bodies. *)
let patchable (shared : Openapi_gen.Shared.t) roots =
  let entry = Hashtbl.create 1024 in
  List.iter
    (fun (e : N.entry) -> Hashtbl.replace entry e.mname e)
    shared.entries;
  let rec record m =
    match Hashtbl.find_opt entry m with
    | Some { def = Record _; _ } -> Some m
    | Some { def = Alias t; _ } -> record t
    | _ -> None
  in
  let seen = Hashtbl.create 64 in
  let rec visit m =
    match record m with
    | Some m when not (Hashtbl.mem seen m) -> (
        Hashtbl.add seen m ();
        match Hashtbl.find entry m with
        | { def = Record fields; _ } ->
            List.iter
              (fun (f : N.field) ->
                match f.ty with
                | Named n when not f.read_only -> visit n
                | _ -> ())
              fields
        | _ -> ())
    | _ -> ()
  in
  List.iter visit roots;
  (* The read-only members of a schema, as JSON paths, through its nested
     objects (not arrays or maps, sent whole), each schema once per path:
     what [patch] leaves out, for [patch_of] to leave out too. *)
  let rec read_only path m =
    match Hashtbl.find_opt entry m with
    | Some { def = Record fields; _ } ->
        List.concat_map
          (fun (f : N.field) ->
            if f.read_only then [ [ f.json_name ] ]
            else
              match f.ty with
              | Named n -> (
                  match record n with
                  | Some n when not (List.mem n path) ->
                      List.map
                        (fun p -> f.json_name :: p)
                        (read_only (n :: path) n)
                  | _ -> [])
              | _ -> [])
          fields
    | _ -> []
  in
  (seen, record, fun m -> read_only [ m ] m)

(* The items added to a schema's module in unit [u] (interface,
   implementation). [is_patch m]: whether module [m] (resolved) has a
   patch type; [qualify]: a module's path from [u]; [rec_names]: the
   [_rec] modules of the schema's recursive group, as Emit names them. *)
let patch_items ~is_patch ~resolve ~qualify ~rec_names ~read_only (e : N.entry)
    =
  let fields =
    match e.def with
    | Record fs -> List.filter (fun (f : N.field) -> not f.read_only) fs
    | _ -> []
  in
  let ienv = env and cenv = { env with E.in_group = rec_names } in
  let rt = Profile_google.rt in
  let args =
    List.map
      (fun (f : N.field) ->
        let ty = N.map_ty qualify f.ty in
        (* A nested patch is sent as it is: its codec is its module's
           [patch_jsont], or [Jsont.json] in its own recursive group, whose
           later modules are not defined yet (their [patch] is a
           [Jsont.json] there). *)
        let nested t c =
          (f.name, t, Printf.sprintf "%s.Patch.value %S %s" rt f.json_name c)
        in
        match f.ty with
        | Self -> nested "patch" "Jsont.json"
        | Named n when Option.fold ~none:false ~some:is_patch (resolve n) ->
            nested
              (qualify n ^ ".patch")
              (if List.mem_assoc n rec_names then "Jsont.json"
               else qualify n ^ ".patch_jsont")
        | Map v ->
            ( f.name,
              Printf.sprintf "%s option %s.String_map.t"
                (E.ty_atom ienv (N.map_ty qualify v))
                rt,
              Printf.sprintf "%s.Patch.map %S %s" rt f.json_name
                (E.codec cenv (N.map_ty qualify v)) )
        | _ ->
            ( f.name,
              E.ty_s ienv ty,
              Printf.sprintf "%s.Patch.value %S %s" rt f.json_name
                (E.codec cenv ty) ))
      fields
  in
  let mli =
    Printf.sprintf
      "\n\
      \  type patch = private Jsont.json\n\
      \  (** A JSON merge patch of a {!type-t}. *)\n\n\
      \  val patch_jsont : patch Jsont.t\n\
      \  (** JSON codec of patches. *)\n\n\
      \  val patch :\n\
       %s    unit ->\n\
      \    patch\n\
      \  (** [Some v] sets a member, [None] removes it ([null]), one left out \
       is unchanged; a nested object takes a patch, a map has its entries set \
       or removed one by one, an array is replaced whole. Read-only members \
       are left out. *)\n\n\
      \  val patch_of : ?before:t -> t -> patch\n\
      \  (** [patch_of ~before after]: the patch turning [before] into \
       [after], a changed copy of it ([Gcloud_runtime.Patch.diff]); without \
       [before], the members [after] has, set. Read-only members, of nested \
       objects too (not inside arrays or maps, sent whole), are left out. *)\n"
      (String.concat ""
         (List.map
            (fun (n, t, _) ->
              Printf.sprintf "    ?%s:%s option ->\n" n
                (if String.contains t ' ' then "(" ^ t ^ ")" else t))
            args))
  in
  let ml =
    Printf.sprintf
      "\n\
      \  type patch = Jsont.json\n\n\
      \  let patch_jsont = Jsont.json\n\n\
      \  let patch %s () =\n\
      \    %s.Patch.make [\n\
       %s    ]\n\n\
      \  let patch_of ?before after =\n\
      \    %s.Patch.diff%s jsont ?before after\n"
      (String.concat " " (List.map (fun (n, _, _) -> "?" ^ n) args))
      rt
      (String.concat ""
         (List.map (fun (n, _, c) -> Printf.sprintf "      %s %s;\n" c n) args))
      rt
      (match read_only e.mname with
      | [] -> ""
      | l ->
          Printf.sprintf " ~omit:[ %s ]"
            (String.concat "; "
               (List.map
                  (fun p ->
                    "[ "
                    ^ String.concat "; " (List.map (Printf.sprintf "%S") p)
                    ^ " ]")
                  l)))
  in
  (mli, ml)

(* [s] with [items] inserted before the [end] closing module [m]'s
   signature or structure: the first line [end] (alone: an attribute
   follows on the next line) after the one of [heads], at column 0, that
   [s] has (once). *)
let insert_items s ~heads ~what items =
  let fail why =
    failwith (Printf.sprintf "patch constructors: %s %s" why what)
  in
  let find_from i sub =
    match Str.search_forward (Str.regexp_string sub) s i with
    | j -> Some j
    | exception Not_found -> None
  in
  let heads =
    List.filter_map
      (fun h ->
        let h = h ^ "\n" in
        if String.starts_with ~prefix:h s then Some (0, String.length h)
        else
          Option.map
            (fun i -> (i + 1, String.length h))
            (find_from 0 ("\n" ^ h)))
      heads
  in
  match heads with
  | [ (i, n) ] -> (
      if find_from (i + n) ("\n" ^ String.sub s i n) <> None then
        fail "two modules";
      match find_from i "\nend\n" with
      | Some j ->
          let j = j + 1 in
          String.sub s 0 j ^ items ^ String.sub s j (String.length s - j)
      | None -> fail "no end of module")
  | [] -> fail "no module"
  | _ -> fail "two modules"

let generate ~merge_patch ~dune ~pages ~annotations_dir ~names_file file outdir
    lib public_name =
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
      ~operation_names:Profile_google.operation_names
      ~merge_patch:
        (merge_patch || List.mem_assoc name Profile_google.merge_patch)
      json
  in
  let profile = Profile_google.for_api ~lib:(String.capitalize_ascii lib) d in
  let code = Openapi_gen.Markdown_odoc.code_span in
  let libmod = String.capitalize_ascii lib in
  (* Each group (dotted resource path) as a flat module. *)
  let used = ref [ libmod ] in
  let flat =
    List.map
      (fun (g : Discovery.group) ->
        let m = N.uniq !used (N.module_name g.group) in
        used := m :: !used;
        (g, m))
      d.groups
  in
  (* The API's endpoints, in a module of their own that each resource's
     module refers to, so that they are registered (Gcloud_runtime.Endpoint)
     before any of its operations is made. *)
  let endpoints_module = N.uniq !used "Api_endpoints" in
  used := endpoints_module :: !used;
  write outdir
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
       (if List.mem name Profile_google.regional_names then " ~by_name:true"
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
  let shared =
    Openapi_gen.Shared.plan ~chunk:!chunk ~profile ~spec:(Discovery.spec d)
      ~used:!used ~names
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
  (* The schemas with a patch type, from the merge-patch bodies. *)
  let patch_roots =
    List.sort_uniq compare
      (List.concat_map
         (fun (g : Discovery.group) ->
           List.filter_map
             (fun (_, (x : Discovery.extra)) ->
               Option.bind x.merge_patch (fun r ->
                   match shared.module_of r with
                   | m -> Some m
                   | exception Failure _ -> None))
             g.extras)
         d.groups)
  in
  let patch_set, resolve, read_only = patchable shared patch_roots in
  let is_patch m = Hashtbl.mem patch_set m in
  let home = Hashtbl.create 1024 in
  List.iter
    (fun (u, es) ->
      List.iter (fun (e : N.entry) -> Hashtbl.replace home e.mname u) es)
    shared.units;
  List.iter
    (fun (u, mli, ml) ->
      let es = List.assoc u shared.units in
      let names = List.map (fun (e : N.entry) -> e.mname) es in
      let qualify m =
        match Hashtbl.find_opt home m with
        | Some u' when u' <> u -> u' ^ "." ^ m
        | _ -> m
      in
      (* As Emit.emit_entries names the [_rec] modules. *)
      let rec fresh n = if List.mem n names then fresh (n ^ "_") else n in
      let mli, ml =
        List.fold_left
          (fun (mli, ml) (e : N.entry) ->
            if not (is_patch e.mname) then (mli, ml)
            else
              let rec_names =
                List.map (fun m -> (m, fresh (m ^ "_rec"))) e.recursive
              in
              let i, c =
                patch_items ~is_patch ~resolve ~qualify ~rec_names ~read_only e
              in
              let m = e.mname in
              ( insert_items mli ~what:m
                  ~heads:
                    [
                      "module " ^ m ^ " : sig";
                      "module rec " ^ m ^ " : sig";
                      "and " ^ m ^ " : sig";
                    ]
                  i,
                insert_items ml ~what:m ~heads:[ "module " ^ m ^ " = struct" ] c
              ))
          (mli, ml) es
      in
      let f = String.lowercase_ascii u in
      write outdir (f ^ ".mli") mli;
      write outdir (f ^ ".ml") ml)
    (Openapi_gen.Shared.emit_units ~profile ~libmod
       ~header:(fun _ ->
         Printf.sprintf
           "Part of the schemas of %s: see {!%s}.\n\n\
           \    Generated by [gcloud-gen] from %s; do not edit."
           profile.api libmod profile.spec)
       shared);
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
        (* Merge-patch methods take their body's patch. *)
        let gops =
          List.map
            (fun (op : N.op) ->
              match
                ( List.find_opt (fun (m, _) -> N.value_name m = op.fn) g.extras,
                  op.body )
              with
              | ( Some (_, { merge_patch = Some r; _ }),
                  Some (Json_body (Named p)) )
                when match shared.module_of r with
                     | m -> is_patch m
                     | exception Failure _ -> false ->
                  incr patches;
                  {
                    op with
                    body =
                      Some
                        (Json_body
                           (Prim
                              (Scalar
                                 {
                                   ocaml = p ^ ".patch";
                                   codec = p ^ ".patch_jsont";
                                   to_text = "Stdlib.Fun.id";
                                   zero = None;
                                 })));
                  }
              | _ -> op)
            gops
        in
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
        let ml =
          match String.index_opt ml '\n' with
          | Some i ->
              String.sub ml 0 (i + 1)
              ^ endpoints_ref
              ^ String.sub ml (i + 1) (String.length ml - i - 1)
          | None -> endpoints_ref ^ ml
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
        %s(** {1 Endpoints} *)\n\n\
        let endpoints = %s.api\n\
        (** The API's root URL ([%s]) and the endpoints its Discovery document \
        lists (%s): see [Gcloud_runtime.Endpoint], and the runners' \
        [Client.make ~location].%s *)\n\n\
        let endpoint ?kind location = Gcloud_runtime.Endpoint.url ?kind \
        endpoints location\n\
        (** The endpoint of [kind] (default [Regional]) for a location, if \
        listed. *)\n\n\
        let locations = Gcloud_runtime.Endpoint.locations endpoints\n\
        (** The locations with an endpoint. *)\n\n\
        (** {1 Schemas} *)\n\n\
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
       (aliases ~sig_:false "" []
          (List.map (fun (e : N.entry) -> shared.top e.mname) shared.entries))
       endpoints_module d.root_url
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
       (if List.mem name Profile_google.regional_names then
          " Requests naming a location ([projects/P/locations/L/...]) go to \
           its regional endpoint: the global one refuses them."
        else "")
       (String.concat ""
          (List.map
             (fun (e : N.entry) ->
               Printf.sprintf "module %s = %s\n" (shared.top e.mname)
                 (shared.path e.mname))
             shared.entries))
       "");
  if dune then
    write outdir "dune"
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
     patches (%d patch types)\n"
    d.name d.version (List.length d.schemas) (List.length d.renamed)
    (List.length shared.entries)
    (List.length modules) !ops
    (!skipped + List.length d.skipped)
    uploads
    (List.length !variants - uploads)
    (List.length !variants_not)
    (List.length d.pages) resolved d.plain d.members !patches
    (Hashtbl.length patch_set)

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

let rec rm_rf f =
  if Sys.is_directory f then (
    Array.iter (fun g -> rm_rf (Filename.concat f g)) (Sys.readdir f);
    Sys.rmdir f)
  else Sys.remove f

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

(* A new directory in the temporary directory (Filename.temp_dir is
   OCaml 5.1's). *)
let temp_dir prefix =
  let rnd = Random.State.make_self_init () in
  let rec go n =
    let d =
      Filename.concat
        (Filename.get_temp_dir_name ())
        (Printf.sprintf "%s%06x" prefix (Random.State.bits rnd land 0xffffff))
    in
    match Sys.mkdir d 0o700 with
    | () -> d
    | exception Sys_error _ when n < 100 -> go (n + 1)
  in
  go 0

(* --dune-inc: the dune stanzas that generate and build the library in a
   user's project (a rule with the files as targets, and the library),
   found by generating once into a temporary directory. *)
let dune_inc ~merge_patch ~pages ~annotations_dir ~names_file ~flags file lib =
  let tmp = temp_dir "gcloud-gen" in
  Fun.protect
    ~finally:(fun () -> rm_rf tmp)
    (fun () ->
      report := stderr;
      generate ~merge_patch ~dune:true ~pages ~annotations_dir ~names_file file
        tmp lib lib;
      let files =
        List.sort compare
          (List.filter (fun f -> f <> "dune") (Array.to_list (Sys.readdir tmp)))
      in
      let dune =
        In_channel.with_open_bin
          (Filename.concat tmp "dune")
          In_channel.input_all
      in
      let has s sub =
        let n = String.length sub in
        let rec go i =
          i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
        in
        go 0
      in
      Printf.printf
        "; Generated by gcloud-gen --dune-inc (dune build @regen \
         --auto-promote); do not edit.\n\n\
         (rule\n\
        \ (targets\n\
         %s)\n\
        \ (deps %s)\n\
        \ (action\n\
        \  (run gcloud-gen --no-dune%s %%{deps} . %s %s)))\n\n\
         (library\n\
        \ (name %s)\n\
        \ (libraries gcloud.runtime%s jsont ptime)\n\
        \ (flags\n\
        \  (:standard -w -a)))\n"
        (String.concat "\n" (List.map (fun f -> "  " ^ f) files))
        (Filename.basename file)
        (String.concat "" (List.map (fun f -> " " ^ f) flags))
        lib lib lib
        (if has dune "gcloud.media" then " gcloud.media" else ""))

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
         %s ([%s]), generated from its Discovery document by [gcloud-gen]; see \
         the guides in the documentation of [gcloud].\n\n\
         {1 Libraries}\n\n\
         {ul\n\
         %s}\n"
        name title api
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

let () =
  let annotations_dir = ref None in
  let merge_patch = ref false in
  let explicit = ref [] in
  let rec args ~dune ~pages ~names_file = function
    | "--no-dune" :: rest -> args ~dune:false ~pages ~names_file rest
    | "--merge-patch" :: rest ->
        explicit := !explicit @ [ "--merge-patch" ];
        merge_patch := true;
        args ~dune ~pages ~names_file rest
    | "--pages" :: f :: rest ->
        explicit := !explicit @ [ "--pages"; f ];
        args ~dune ~pages:(Some f) ~names_file rest
    | "--names" :: f :: rest -> args ~dune ~pages ~names_file:(Some f) rest
    | "--annotations" :: d :: rest ->
        explicit := !explicit @ [ "--annotations"; d ];
        annotations_dir := Some d;
        args ~dune ~pages ~names_file rest
    | "--chunk" :: n :: rest ->
        explicit := !explicit @ [ "--chunk"; n ];
        chunk := int_of_string n;
        args ~dune ~pages ~names_file rest
    | "--package" :: name :: dir :: (_ :: _ as files) -> package name dir files
    | rest -> (
        let pages, annotations_dir =
          match (pages, !annotations_dir, data_dir ()) with
          | None, None, Some d ->
              ( Some (Filename.concat d "pages.json"),
                Some (Filename.concat d "annotations") )
          | p, a, _ -> (p, a)
        in
        match rest with
        | [ "--dune-inc"; file; lib ] ->
            dune_inc ~merge_patch:!merge_patch ~pages ~annotations_dir
              ~names_file ~flags:!explicit file lib
        | [ file; outdir; lib; public_name ] ->
            generate ~merge_patch:!merge_patch ~dune ~pages ~annotations_dir
              ~names_file file outdir lib public_name
        | _ ->
            prerr_endline
              "usage: gcloud-gen [--no-dune] [--pages FILE] [--annotations \
               DIR] [--names FILE] [--chunk N] [--merge-patch] DISCOVERY.json \
               OUTDIR LIBRARY PUBLIC_NAME\n\
              \       gcloud-gen [options] --dune-inc DISCOVERY.json LIBRARY\n\
              \       gcloud-gen --package PACKAGE DIR DISCOVERY.json...";
            exit 2)
  in
  args ~dune:true ~pages:None ~names_file:None
    (List.tl (Array.to_list Sys.argv))

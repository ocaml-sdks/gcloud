(* Google Discovery documents rewritten into the OpenAPI 3.0 form the
   generator (openapi-gen's Normalise and Emit) reads, as Openapi31 does
   for OpenAPI 3.1. What OpenAPI cannot say travels in x-google-*
   extensions, read by Profile_google.

   - Schemas are renamed without their package prefix
     (GoogleCloudAiplatformV1Endpoint: Endpoint; see [names]), and the
     enums and objects defined inline in them become schemas of their own
     (Bucket.lifecycle: BucketLifecycle), so that every type's name is a
     function of the document alone. They are generated once per API, a
     module each, shared by the resources.
   - Each resource (nested: projects.topics) is a group, generated from
     path tables of its own: methods of different resources often share a
     request line (GET v1/{+resource}:getIamPolicy), and so do some methods
     of one resource (GET v1/{+name} for locations.get and
     locations.getConfig), which one OpenAPI paths object cannot hold.
     The enums of a resource's parameters are schemas local to it.
   - Paths are absolute from the root URL (servicePath prepended), which
     operations carry as their base URL ([servers]).
   - [{+name}] (reserved expansion) becomes [{name}] with
     [allowReserved: true].
   - [$ref: "Name"] becomes [#/components/schemas/Name]; [type: any] an
     untyped schema; [repeated] parameters arrays; [minimum]/[maximum]
     (strings in Discovery) numbers; [enumDescriptions] and
     [enumDeprecated] [x-enum-descriptions] and [x-enum-deprecated].
   - [request]/[response] become JSON bodies; a method without response,
     or answering the empty message (google.protobuf.Empty), answers 204.
   - The global parameters (alt, fields, key, quotaUser...) are left out:
     they are client settings.
   - Media uploads and downloads ([mediaUpload], [supportsMediaDownload])
     travel in each method's [extra]; the driver writes their variants.
   - A method's [apiVersion] (Compute's dated interfaces) is the
     operation's [x-google-apiVersion], which the profile sends as the
     header [x-goog-api-version], and travels in its [extra] too: the
     driver gives it to the poller of an operation the method starts.
   - The methods given as holding secrets ([convert ~secret], by method
     id) are marked [x-openapi-gen-secret], which the generator turns
     into [~secret:true]: the runners keep their bodies out of their log
     events. *)

type json = Yojson.Safe.t

let member k (j : json) =
  match j with `Assoc l -> List.assoc_opt k l | _ -> None

let str k j = match member k j with Some (`String s) -> Some s | _ -> None
let assoc k j = match member k j with Some (`Assoc l) -> l | _ -> []

type skipped = {
  group : string;
  name : string;
  meth : string;
  path : string;
  reason : string;
}

(* Where a paginated method's items and page tokens are: the member of the
   response holding the items and the one holding the next page token
   (nextPageToken, or BigQuery's pageToken), and where the request takes
   the token (the pageToken query parameter or request member). *)
type pages =
  | Pages of { items : string; next : string; token : [ `Query | `Body ] }
  | Unresolved of string  (** why the rule does not apply *)

(* What a method returning a long-running operation gives once done. *)
type result =
  | Untyped  (** nothing says: JSON *)
  | Empty_result  (** google.protobuf.Empty *)
  | Typed of string  (** a schema, by its new name *)

type operation =
  | Standard of result  (** a google.longrunning.Operation *)
  | Self_link of string
      (** an operation with a status enum, polled at its selfLink (Compute):
          its schema's new name, which is also its result *)

(* How an API's standard operations are polled: path templates from the
   root URL, and the pattern binding their variables to the operation's
   name (None: {+name}, the whole name). *)
type poller =
  | Poll of {
      get : string;
      name : string option;
      cancel : (string * bool) option;  (** with a request body *)
    }
  | No_poll of string  (** why *)

(* A status-enum operation (PLAN 3.2): the API, its schema, the member
   holding its status and the value saying it is done, and whether it has
   a wait method. *)
type status_operation = {
  api : string;
  schema : string;
  status : string;
  done_value : string;
  wait : bool;
}

type group = {
  group : string;  (** projects.topics *)
  methods : string list;  (** in order, as in the document *)
  tables : (string * (string * json) list) list list;
      (** OpenAPI paths objects, no request line twice in one *)
  locals : (string * json) list;  (** the schemas of its parameters' enums *)
  roots : string list;  (** the schemas its methods take or answer *)
  extras : (string * extra) list;  (** by method name *)
}

(* What a method's response is besides its schema, and its media
   variants. *)
and extra = {
  id : string;  (** the method's id: storage.objects.insert *)
  page : pages option;  (** paginated, resolved or not *)
  operation : operation option;  (** a long-running operation *)
  upload : upload option;  (** [mediaUpload] *)
  download : bool;  (** [supportsMediaDownload] *)
  merge_patch : string option;
      (** its body is a merge patch, of this schema (new name): a [PATCH]
          of an API with merge-patch semantics ([convert ~merge_patch]),
          whose request is an object schema, without field mask *)
  api_version : string option;
      (** its [apiVersion] (Compute's dated interfaces: 2026-11-01), sent
          as [x-goog-api-version] with the polls of an operation it starts
          (its own requests send it: Profile_google's
          [operation_headers]) *)
}

(* A method's [mediaUpload]: its paths (templates from the root URL, as
   in the document; [simple] is "" if absent), the media types it accepts
   and its maxSize. *)
and upload = {
  simple : string;
  resumable : string option;
  accept : string list;
  max_size : string option;
}

(* The proto3 presence of a member matched to a proto field
   (gen/annotations, "presence"): its class (scalar, enum, repeated, map:
   plain; optional, message, oneof: option), an enum's value 0, and the
   group of a oneof member with, if the annotations list them ("oneofs"),
   the JSON names of all the group's proto alternatives. *)
type presence = {
  cls : string;
  zero : string option;
  oneof : string option;
  alternatives : string list option;
}

(* An endpoint the document lists ([endpoints]): its location, URL, and
   whether it is locational ([L-S.googleapis.com], "Locational Endpoint")
   rather than regional. *)
type endpoint = { location : string; url : string; locational : bool }

(* The names a document's types get that depend on the whole document:
   its schemas' (collisions, prefixes, top-level resources), those defined
   inline ([lift]: by location) and the enums of parameters (by method id
   and parameter: "storage.objects.list projection"). A pruned document
   carries those of the whole one that its own would not give
   ([x-gcloud-gen], gen/src/subset.ml), so that its types are named as in
   the whole document's binding. *)
type naming = {
  schema_names : (string * string) list;  (** Discovery name, new name *)
  inline_names : (string * string) list;  (** location, new name *)
  param_names : (string * string) list;  (** "id parameter", module *)
}

let no_naming = { schema_names = []; inline_names = []; param_names = [] }

(* The member of a pruned document recording where it comes from and its
   names (gen/src/subset.ml). *)
let record_member = "x-gcloud-gen"

let fixed_naming (doc : json) =
  match member record_member doc with
  | None -> no_naming
  | Some r ->
      let pairs k =
        List.filter_map
          (function k, `String v -> Some (k, v) | _ -> None)
          (assoc k r)
      in
      {
        schema_names = pairs "schemaNames";
        inline_names = pairs "inlineNames";
        param_names = pairs "parameterNames";
      }

type t = {
  name : string;  (** storage *)
  version : string;  (** v1 *)
  title : string;
  description : string;
  revision : string;
  root_url : string;
  mtls_root_url : string option;
  endpoints : endpoint list;
  schemas : (string * json) list;
      (** OpenAPI schemas, shared by the groups, by their new names *)
  renamed : (string * string) list;  (** Discovery name, new name *)
  groups : group list;
  skipped : skipped list;  (** methods not generated *)
  pages : (string * pages) list;  (** by method id, paginated methods only *)
  poller : poller option;  (** if the API has standard operations *)
  status_operation : status_operation option;
  unresolved_results : (string * string) list;
      (** method id, annotated result type not found in the document *)
  members : int;  (** members of the document's schemas *)
  plain : int;  (** of which plain, by their presence *)
  presence_ignored : (string * string) list;
      (** schema.member, why its annotated presence was not applied *)
  unions : int * int;
      (** oneof groups marked as unions ([x-oneof]), and their members *)
  streams : string list;
      (** server-streaming methods (annotated) whose response is a list *)
  secrets : string list;
      (** methods marked as holding secrets ([convert ~secret]), by id *)
  naming : naming;  (** the names given, all of them *)
}

let number s =
  match int_of_string_opt s with
  | Some i -> Some (`Int i)
  | None -> Option.map (fun f -> `Float f) (float_of_string_opt s)

let ref_prefix = "#/components/schemas/"

(* ---------------------------------------------------------------------- *)
(* Names *)

(* Words of a name: GoogleCloudAiplatformV1beta1HTTPRule: Google, Cloud,
   Aiplatform, V1beta1, HTTP, Rule. *)
let words s =
  let n = String.length s in
  let is_up c = c >= 'A' && c <= 'Z'
  and is_low c = (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') in
  let acc = ref [] and start = ref 0 in
  for i = 1 to n do
    let cut =
      i = n
      || is_up s.[i]
         && (is_low s.[i - 1]
            || (i + 1 < n && is_up s.[i - 1] && is_low s.[i + 1]))
      || (not (is_up s.[i] || is_low s.[i]))
      || not (is_up s.[i - 1] || is_low s.[i - 1])
    in
    if cut then (
      let w = String.sub s !start (i - !start) in
      if String.exists (fun c -> is_up c || is_low c) w then acc := w :: !acc;
      start := i)
  done;
  List.rev !acc

(* V1, V1beta1, V1p2beta1, V23 *)
let is_version w =
  String.length w >= 2
  && w.[0] = 'V'
  && w.[1] >= '0'
  && w.[1] <= '9'
  && String.for_all
       (fun c -> (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9'))
       (String.sub w 1 (String.length w - 1))

(* Proto packages without a version. *)
let well_known =
  [
    "GoogleCloudLocation";
    "GoogleLongrunning";
    "GoogleProtobuf";
    "GoogleGeoType";
    "GoogleType";
    "GoogleRpc";
    "GoogleApi";
  ]

let is_upper c = c >= 'A' && c <= 'Z'
let drop_underscores = String.concat "" (* of a split *)

(* A schema name split into its package prefix and its name proper:
   GoogleCloudAiplatformV1Endpoint: GoogleCloudAiplatformV1, Endpoint;
   GoogleCloudMlV1__Job, GoogleCloudMlV1_Measurement_Metric (a nested
   message): GoogleCloudMlV1, MeasurementMetric; GoogleRpcStatus: GoogleRpc,
   Status. A name without a package keeps its prefix empty. *)
let split_name n =
  let rest r =
    let r = drop_underscores (String.split_on_char '_' r) in
    if r <> "" && is_upper r.[0] then Some r else None
  in
  let at_version p =
    match List.rev (words p) with
    | w :: _ :: _ when is_version w -> true
    | _ -> false
  in
  let by_underscore =
    match String.index_opt n '_' with
    | Some i when i > 0 ->
        let p = String.sub n 0 i in
        let r = String.sub n (i + 1) (String.length n - i - 1) in
        let double = String.length r > 0 && r.[0] = '_' in
        if double || at_version p then Option.map (fun r -> (p, r)) (rest r)
        else None
    | _ -> None
  in
  match by_underscore with
  | Some x -> x
  | None -> (
      let ws = words n in
      let rec find i acc = function
        | w :: (_ :: _ as more) when i >= 1 && is_version w ->
            let p = String.concat "" (List.rev (w :: acc)) in
            if
              String.length p < String.length n
              && String.sub n 0 (String.length p) = p
            then Some (p, more)
            else None
        | w :: more when i < 8 -> find (i + 1) (w :: acc) more
        | _ -> None
      in
      let versioned =
        match ws with
        | ("Google" | "Apps") :: _ -> (
            match find 0 [] ws with
            | Some (p, _) ->
                Option.map
                  (fun r -> (p, r))
                  (rest
                     (String.sub n (String.length p)
                        (String.length n - String.length p)))
            | None -> None)
        | _ -> None
      in
      match versioned with
      | Some x -> x
      | None -> (
          match
            List.find_opt
              (fun k ->
                String.length n > String.length k
                && String.sub n 0 (String.length k) = k
                && is_upper n.[String.length k])
              well_known
          with
          | Some k ->
              ( k,
                String.sub n (String.length k)
                  (String.length n - String.length k) )
          | None -> ("", drop_underscores (String.split_on_char '_' n))))

let module_name = Openapi_gen.Normalise.module_name

(* Modules the generated code refers to by name, which a schema's module
   must not hide. *)
let reserved = [ "Gcloud_runtime"; "Gcloud_media"; "Lazy" ]

(* Camel case of a member or parameter name: max_results, maxResults:
   MaxResults. *)
let camel s =
  String.concat ""
    (List.map String.capitalize_ascii
       (String.split_on_char '_'
          (String.map
             (fun c ->
               if
                 (c >= 'a' && c <= 'z')
                 || (c >= 'A' && c <= 'Z')
                 || (c >= '0' && c <= '9')
               then c
               else '_')
             s)))

(* New names for the schemas of a document, distinct as modules. A name
   proper that several schemas share goes, in order, to the one without a
   prefix, the one with the document's most common prefix, then the others
   in alphabetical order; the others keep what their prefix does not share
   with the first one's (PolicyIamV1), or get a number. A schema named
   like a top-level resource's module ([resources]: Storage's Buckets, the
   list of buckets) gets the suffix Schema (BucketsSchema). [fixed]: names
   given (a pruned document's, [fixed_naming]), taken first. *)
let names ~resources ?(fixed = []) ?(also = []) (schemas : string list) =
  let given = List.filter (fun n -> List.mem_assoc n fixed) schemas in
  let schemas' = List.filter (fun n -> not (List.mem_assoc n fixed)) schemas in
  let split = List.map (fun n -> (n, split_name n)) schemas' in
  let counts = Hashtbl.create 16 in
  List.iter
    (fun (_, (p, _)) ->
      if p <> "" then
        Hashtbl.replace counts p
          (1 + Option.value ~default:0 (Hashtbl.find_opt counts p)))
    split;
  let own =
    Hashtbl.fold
      (fun p c best ->
        match best with
        | Some (p', c') when c' > c || (c' = c && p' < p) -> best
        | _ -> Some (p, c))
      counts None
  in
  let own = Option.map fst own in
  let rank (n, (p, _)) =
    ((if p = "" then 0 else if Some p = own then 1 else 2), n)
  in
  let by_module = Hashtbl.create 64 in
  List.iter
    (fun ((_, (_, r)) as x) ->
      let m = module_name r in
      Hashtbl.replace by_module m
        (x :: Option.value ~default:[] (Hashtbl.find_opt by_module m)))
    split;
  let taken = Hashtbl.create 64 in
  List.iter (fun m -> Hashtbl.replace taken m ()) (reserved @ resources);
  List.iter (fun n -> Hashtbl.replace taken (module_name n) ()) also;
  let result = Hashtbl.create 64 in
  List.iter
    (fun n ->
      let r = List.assoc n fixed in
      Hashtbl.replace taken (module_name r) ();
      Hashtbl.replace result n r)
    given;
  let rec fresh base i =
    let n = if i = 1 then base else base ^ string_of_int i in
    if Hashtbl.mem taken (module_name n) then
      if i = 1 && List.mem (module_name n) resources then
        fresh (base ^ "Schema") 1
      else fresh base (i + 1)
    else n
  in
  let assign n r =
    let r = fresh r 1 in
    Hashtbl.replace taken (module_name r) ();
    Hashtbl.replace result n r
  in
  (* Winners first, so that a loser's new name never takes a winner's. *)
  let groups =
    List.map
      (fun (_, l) -> List.sort (fun a b -> compare (rank a) (rank b)) l)
      (List.sort compare
         (Hashtbl.fold (fun m l acc -> (m, l) :: acc) by_module []))
  in
  List.iter (function (n, (_, r)) :: _ -> assign n r | [] -> ()) groups;
  List.iter
    (function
      | [] -> ()
      | (_, (wp, _)) :: losers ->
          List.iter
            (fun (n, (p, r)) ->
              let rec drop a b =
                match (a, b) with
                | x :: a', y :: b' when x = y -> drop a' b'
                | _, b -> b
              in
              assign n (r ^ String.concat "" (drop (words wp) (words p))))
            losers)
    groups;
  ( List.map (fun n -> (n, Hashtbl.find result n)) schemas,
    (fun m -> Hashtbl.mem taken m),
    fun m -> Hashtbl.replace taken m () )

(* ---------------------------------------------------------------------- *)
(* Schemas *)

let is_enum s =
  match member "enum" s with
  | Some (`List (_ :: _ :: _)) -> str "type" s = Some "string"
  | _ -> false

let is_object s = member "properties" s <> None

(* The schemas defined inline in a schema ([owner]), as schemas of their
   own: enums and objects, named after where they are (BucketLifecycle,
   BucketLifecycleRuleItem, BucketCorsItem, MapValue). [add ~loc base body]
   adds one and returns its name; [loc] is where it is, from the Discovery
   schema: Bucket.lifecycle.rule[] (an array's items), Foo.labels{} (a
   map's values), which a pruned document's names refer to. *)
let rec lift ~add ~loc owner (s : json) : json =
  match s with
  | `Assoc kv ->
      `Assoc
        (List.map
           (fun (k, v) ->
             match (k, v) with
             | "properties", `Assoc ps ->
                 ( k,
                   `Assoc
                     (List.map
                        (fun (p, ps) ->
                          (p, sub ~add ~loc:(loc ^ "." ^ p) (owner ^ camel p) ps))
                        ps) )
             | "items", (`Assoc _ as i) ->
                 (k, sub ~add ~loc:(loc ^ "[]") (owner ^ "Item") i)
             | "additionalProperties", (`Assoc _ as a) ->
                 (k, sub ~add ~loc:(loc ^ "{}") (owner ^ "Value") a)
             | _ -> (k, v))
           kv)
  | j -> j

and sub ~add ~loc base (s : json) : json =
  if is_enum s || is_object s then
    let body =
      lift ~add ~loc base
        (match s with
        | `Assoc kv -> `Assoc (List.remove_assoc "default" kv)
        | j -> j)
    in
    let name = add ~loc base body in
    (* The member keeps its description (and what else documents it). *)
    `Assoc
      (("$ref", `String name)
      :: List.filter
           (fun (k, _) ->
             List.mem k
               [
                 "description";
                 "readOnly";
                 "deprecated";
                 "annotations";
                 "default";
               ])
           (match s with `Assoc kv -> kv | _ -> []))
  else lift ~add ~loc base s

(* Markdown appended to a description: Default: [x]. Pattern: [^...$]. *)
let with_notes ?(deprecated = false) (s : json) =
  let code v =
    "`" ^ String.map (fun c -> if c = '`' then '\'' else c) v ^ "`"
  in
  let notes =
    (match member "default" s with
      | Some (`String d) -> [ "Default: " ^ code d ^ "." ]
      | _ -> [])
    @ (match str "pattern" s with
      | Some p -> [ "Pattern: " ^ code p ^ "." ]
      | None -> [])
    @
    match member "deprecated" s with
    | Some (`Bool true) when deprecated -> [ "Deprecated." ]
    | _ -> []
  in
  match (notes, str "description" s) with
  | [], _ -> None
  | _, Some d -> Some (`String (String.trim d ^ " " ^ String.concat " " notes))
  | _, None -> Some (`String (String.concat " " notes))

(* Bytes whose description says they are in the URL-safe alphabet of
   base64 (10 members of the 523 documents of 2026-12-01: Gmail's raw and
   data, Admin's photoData, Drive's thumbnail image...): written so
   (format google-base64url, Gcloud_runtime.base64url), as their servers
   may refuse the standard alphabet. *)
let url_safe_bytes (s : json) =
  let d =
    String.lowercase_ascii (Option.value ~default:"" (str "description" s))
  in
  let has sub =
    let n = String.length sub and m = String.length d in
    let rec go i = i + n <= m && (String.sub d i n = sub || go (i + 1)) in
    go 0
  in
  List.exists has
    [
      "base64url";
      "base64-url";
      "url-safe";
      "urlsafe";
      "url safe";
      "web-safe";
      "websafe";
      "rfc 4648 section 5";
      "rfc 4648, section 5";
    ]

(* A Discovery schema (or the schema part of a parameter) as an OpenAPI
   one. Keys OpenAPI has no use for keep their value as x-google-KEY. *)
let rec schema ~rename (s : json) : json =
  match s with
  | `Assoc kv ->
      let kv =
        match with_notes s with
        | Some d -> List.remove_assoc "description" kv @ [ ("description", d) ]
        | None -> kv
      in
      let kv =
        if str "format" s = Some "byte" && url_safe_bytes s then
          ("format", `String "google-base64url")
          :: List.remove_assoc "format" kv
        else kv
      in
      `Assoc
        (List.concat_map
           (fun (k, v) ->
             match (k, v) with
             | "$ref", `String r -> [ (k, `String (ref_prefix ^ rename r)) ]
             | "type", `String "any" -> []
             | "id", _ -> []
             | "properties", `Assoc ps ->
                 [
                   ( k,
                     `Assoc (List.map (fun (n, p) -> (n, schema ~rename p)) ps)
                   );
                 ]
             | ("items" | "additionalProperties"), _ ->
                 [ (k, schema ~rename v) ]
             | ("minimum" | "maximum"), `String n -> (
                 match number n with
                 | Some x -> [ (k, x) ]
                 | None -> [ ("x-google-" ^ k, v) ])
             | "annotations", _ -> (
                 match member "required" v with
                 | Some r -> [ ("x-google-required-for", r) ]
                 | None -> [])
             | "enumDescriptions", _ -> [ ("x-enum-descriptions", v) ]
             | "enumDeprecated", _ -> [ ("x-enum-deprecated", v) ]
             | ( ( "type" | "format" | "description" | "enum" | "default"
                 | "readOnly" | "pattern" | "deprecated" | "x-zero-default"
                 | "x-oneof" | "x-oneof-null" ),
                 _ ) ->
                 [ (k, v) ]
             | k, v -> [ ("x-google-" ^ k, v) ])
           kv)
  | j -> j

(* An empty message (google.protobuf.Empty), which methods answer as
   [unit]. *)
let is_empty (s : json) =
  assoc "properties" s = [] && member "additionalProperties" s = None

(* ---------------------------------------------------------------------- *)
(* Methods *)

(* A path template relative to the service path, as an absolute OpenAPI
   path, and the names of its reserved-expansion parameters. *)
let path ~service_path p =
  let p =
    if String.length p > 0 && p.[0] = '/' then p else "/" ^ service_path ^ p
  in
  let reserved = ref [] in
  let p =
    Str.global_substitute
      (Str.regexp "{\\+\\([^}]*\\)}")
      (fun s ->
        let n = Str.matched_group 1 s in
        reserved := n :: !reserved;
        "{" ^ n ^ "}")
      p
  in
  (p, !reserved)

(* A path parameter's default that openapi-gen makes an optional
   argument's, a string's or an integer's (Gmail's userId, "me"): typed
   (Discovery writes every default as a string). *)
let path_default p =
  match (member "default" p, str "type" p, str "format" p) with
  | _ when member "enum" p <> None || member "repeated" p = Some (`Bool true) ->
      None
  | Some (`String d), Some "string", None -> Some (`String d)
  | Some (`String d), Some "integer", (None | Some "int32")
    when member "maximum" p = None ->
      Option.map (fun n -> `Int n) (int_of_string_opt d)
  | _ -> None

let parameter ~rename ~reserved ~local (name, p) =
  let loc = Option.value ~default:"query" (str "location" p) in
  (* Such a default is in the schema, typed, and documented by openapi-gen
     rather than in a description (the parameter's or its schema's). *)
  let default = if loc = "path" then path_default p else None in
  let base = match p with `Assoc kv -> kv | _ -> [] in
  let base, noted =
    if default = None then (base, p)
    else
      let b = List.remove_assoc "default" base in
      (b, `Assoc b)
  in
  let s =
    match local with
    | Some l -> `Assoc [ ("$ref", `String (ref_prefix ^ l)) ]
    | None -> (
        match
          schema ~rename
            (`Assoc
               (List.filter
                  (fun (k, _) ->
                    not
                      (List.mem k
                         [ "location"; "required"; "repeated"; "description" ]))
                  base))
        with
        | `Assoc kv ->
            `Assoc
              (kv
              @ Option.to_list (Option.map (fun d -> ("default", d)) default))
        | j -> j)
  in
  let s =
    if member "repeated" p = Some (`Bool true) then
      `Assoc [ ("type", `String "array"); ("items", s) ]
    else s
  in
  `Assoc
    ([ ("name", `String name); ("in", `String loc) ]
    @ (if loc = "path" || member "required" p = Some (`Bool true) then
         [ ("required", `Bool true) ]
       else [])
    @ (match with_notes ~deprecated:true noted with
      | Some d -> [ ("description", d) ]
      | None -> (
          match member "description" p with
          | Some d -> [ ("description", d) ]
          | None -> []))
    @ [ ("schema", s) ]
    @ if List.mem name reserved then [ ("allowReserved", `Bool true) ] else [])

let methods = [ "GET"; "POST"; "PUT"; "PATCH"; "DELETE" ]

(* The member of a list response holding its items: the only array, or
   the only one that does not list what could not be reached
   ([unreachable], and its variants); and where the page token goes. *)
let side =
  [
    "unreachable";
    "unreachables";
    "unreachableLocations";
    "failedLocations";
    "failedLocation";
  ]

let pages ~schema_of ?override (m : json) =
  let params = assoc "parameters" m in
  let body =
    Option.bind (Option.bind (member "request" m) (str "$ref")) schema_of
  in
  let response =
    Option.bind (Option.bind (member "response" m) (str "$ref")) schema_of
  in
  let props =
    match response with Some r -> assoc "properties" r | None -> []
  in
  let in_query = List.mem_assoc "pageToken" params in
  let in_body =
    match body with
    | Some b -> List.mem_assoc "pageToken" (assoc "properties" b)
    | None -> false
  in
  let next_member =
    match override with Some (_, Some n) -> n | _ -> "nextPageToken"
  in
  let next = List.mem_assoc next_member props in
  if override = None && not (in_query || in_body || next) then None
  else
    let arrays =
      List.filter_map
        (fun (k, p) -> if str "type" p = Some "array" then Some k else None)
        props
    in
    let token =
      if in_query then Some `Query else if in_body then Some `Body else None
    in
    Some
      (match (token, next) with
      | None, _ -> Unresolved "no pageToken parameter or request member"
      | _, false -> Unresolved ("no " ^ next_member ^ " in the response")
      | _, true
        when Option.bind (List.assoc_opt next_member props) (str "format")
             = Some "byte" ->
          (* Decoded from base64, it would have to be sent back as
             received, not re-encoded. *)
          Unresolved (next_member ^ " in bytes")
      | Some token, true -> (
          match override with
          | Some (items, _) ->
              if List.mem items arrays then
                Pages { items; next = next_member; token }
              else Unresolved ("pages.json: " ^ items ^ " is not an array")
          | None -> (
              (* A map of lists by scope (Compute's aggregatedList): its
                 bindings are the items. *)
              let maps =
                List.filter_map
                  (fun (k, p) ->
                    if
                      str "type" p = Some "object"
                      && member "additionalProperties" p <> None
                    then Some k
                    else None)
                  props
              in
              match List.filter (fun a -> not (List.mem a side)) arrays with
              | [ items ] -> Pages { items; next = next_member; token }
              | [] when List.length maps = 1 ->
                  Pages { items = List.hd maps; next = next_member; token }
              | [] when arrays = [] -> Unresolved "no array in the response"
              | [] -> Unresolved ("arrays: " ^ String.concat ", " arrays)
              | _ -> Unresolved ("arrays: " ^ String.concat ", " arrays))))

(* Google's descriptions write some list items with their text on the
   next line ("- \n   To manage NEGs..."), which Markdown reads as an empty
   item followed by a paragraph: the text goes back on the item's line. *)
let list_item = Str.regexp "^\\([ \t]*[-*]\\)[ \t]*\n[ \t]*\\([^ \t\n]\\)"

(* A code span of backslashes only (`\`): in odoc, [\] escapes the closing
   bracket, and there is no escape for a final backslash; a space after it
   reads the same. *)
let backslashes = Str.regexp "\\([^`]\\|^\\)`\\(\\\\+\\)`"

let fix_doc d =
  Str.global_replace backslashes "\\1`\\2 `"
    (Str.global_replace list_item "\\1 \\2" d)

let rec fix_docs (j : json) : json =
  match j with
  | `Assoc kv ->
      `Assoc
        (List.map
           (fun (k, v) ->
             match (k, v) with
             | "description", `String d -> (k, `String (fix_doc d))
             | "enumDescriptions", `List l ->
                 ( k,
                   `List
                     (List.map
                        (function `String d -> `String (fix_doc d) | x -> x)
                        l) )
             | _ -> (k, fix_docs v))
           kv)
  | `List l -> `List (List.map fix_docs l)
  | j -> j

(* A standard operation (google.longrunning.Operation), by its members. *)
let is_standard_operation (s : json) =
  let ps = assoc "properties" s in
  List.for_all
    (fun k -> List.mem_assoc k ps)
    [ "name"; "done"; "error"; "response" ]

(* A path template relative to the service path, from the root URL, with
   its {+name} variables (Gcloud_runtime.Operation's templates). *)
let template ~service_path p =
  if String.length p > 0 && p.[0] = '/' then p else "/" ^ service_path ^ p

(* An operations.get method's path, as a template from the root URL, and
   the pattern of the names it takes: {+name} (None), or, for a path of
   simple variables after the version (App Engine's
   v1/apps/{appsId}/operations/{operationsId}), that path without the
   version. *)
let poll_path ~service_path ~version (m : json) =
  let raw = Option.value ~default:"" (str "path" m) in
  let p = template ~service_path raw in
  match String.split_on_char '/' raw with
  | _ when Str.string_match (Str.regexp "^[^{}]*{\\+name}$") raw 0 ->
      Some (p, None)
  | v :: (_ :: _ as rest) when v = version && not (String.contains raw '+') ->
      Some (p, Some (String.concat "/" rest))
  | _ -> None

(* Plain members (PLAN 6.6): the members of a schema ([original], as in
   the document; [lifted], with its inline types out) whose presence is
   plain get [x-zero-default], if their JSON shape is the one their class
   predicts and, for an enum, its value 0 is the first Discovery lists
   (the one decoded from absence). [ignored] collects the others. *)
let mark_plain ~presence ~ignored name (original : json) (lifted : json) =
  let props = assoc "properties" original in
  let plain m p =
    match List.assoc_opt m presence with
    | None -> false
    | Some { cls; zero; _ } -> (
        let t = str "type" p in
        let enum =
          match member "enum" p with
          | Some (`List l) ->
              List.filter_map (function `String v -> Some v | _ -> None) l
          | _ -> []
        in
        let verdict =
          match cls with
          | "scalar"
            when List.mem t
                   [
                     Some "string";
                     Some "integer";
                     Some "number";
                     Some "boolean";
                   ]
                 && enum = [] ->
              `Plain
          | "enum" when t = Some "string" -> (
              match (enum, zero) with
              | [ _ ], _ ->
                  (* Generated as a string, whose absent value "" is not
                     the enum's value 0. *)
                  `Ignored "enum: one value in Discovery"
              | first :: _, Some z when first = z -> `Plain
              | first :: _, Some z ->
                  `Ignored
                    (Printf.sprintf "enum: value 0 is %s, Discovery's first %s"
                       z first)
              | [], _ -> `Ignored "enum: no values in Discovery"
              | _, None -> `Ignored "enum: no value 0")
          | "repeated" when t = Some "array" -> `Plain
          | "map"
            when t = Some "object" && member "additionalProperties" p <> None ->
              `Plain
          | "scalar" | "enum" | "repeated" | "map" ->
              `Ignored
                (Printf.sprintf "%s, but not of that shape in Discovery" cls)
          | _ -> `Option
        in
        match verdict with
        | `Plain -> true
        | `Option -> false
        | `Ignored why ->
            ignored := (name ^ "." ^ m, why) :: !ignored;
            false)
  in
  let marked = List.filter (fun (m, p) -> plain m p) props in
  ( List.length marked,
    match lifted with
    | `Assoc kv ->
        `Assoc
          (List.map
             (fun (k, v) ->
               match (k, v) with
               | "properties", `Assoc ps ->
                   ( k,
                     `Assoc
                       (List.map
                          (fun (m, p) ->
                            match p with
                            | `Assoc pk when List.mem_assoc m marked ->
                                (* A plain string ([""] for absent or null):
                                   said where it is documented, for byte
                                   strings above all (an empty signature
                                   and none read alike). *)
                                let pk =
                                  match
                                    ( List.assoc_opt "type" pk,
                                      List.assoc_opt "enum" pk,
                                      List.assoc_opt "format" pk,
                                      List.assoc_opt "description" pk )
                                  with
                                  | ( Some (`String "string"),
                                      None,
                                      (None | Some (`String "byte")),
                                      Some (`String d) ) ->
                                      let note =
                                        "Absent or null in a response: `\"\"`, \
                                         as an empty value."
                                      in
                                      List.map
                                        (function
                                          | "description", _ ->
                                              ( "description",
                                                `String
                                                  (String.trim d ^ " " ^ note)
                                              )
                                          | kv -> kv)
                                        pk
                                  | _ -> pk
                                in
                                ( m,
                                  `Assoc
                                    (pk @ [ ("x-zero-default", `Bool true) ]) )
                            | _ -> (m, p))
                          ps) )
               | _ -> (k, v))
             kv)
    | j -> j )

(* Unions (dev/notes/oneof.md): the members of a schema ([original], as in
   the document; [lifted], with its inline types out) annotated as
   alternatives of a proto oneof get [x-oneof] (the group's name) when the
   group has at least two such members in the document (their shape was
   checked by the annotation tool: Any and Struct are objects, ListValue an
   array); a google.protobuf.NullValue alternative (a one-value enum
   NULL_VALUE in Discovery, sent as null) also [x-oneof-null]. openapi-gen
   makes each group one field of a variant type. Smaller groups (a
   single-field oneof) and partial ones (an alternative of the proto's,
   listed by the annotations, missing from the document or not annotated)
   stay members of their own. Returns the groups and members marked. *)
let mark_oneofs ~presence (original : json) (lifted : json) =
  let props = assoc "properties" original in
  let alternative m =
    match List.assoc_opt m presence with
    | Some { cls = "oneof"; oneof = Some g; alternatives; _ } ->
        Some (g, alternatives)
    | _ -> None
  in
  let marked =
    List.filter_map
      (fun (m, _) -> Option.map (fun a -> (m, a)) (alternative m))
      props
  in
  let complete g alternatives =
    let members =
      List.filter_map
        (fun (m, (g', _)) -> if g' = g then Some m else None)
        marked
    in
    List.length members >= 2
    &&
    match alternatives with
    | Some l -> List.for_all (fun a -> List.mem a members) l
    | None -> true
  in
  let marked =
    List.filter_map
      (fun (m, (g, alternatives)) ->
        if complete g alternatives then Some (m, g) else None)
      marked
  in
  let groups = List.sort_uniq compare (List.map snd marked) in
  let marked = List.filter (fun (_, g) -> List.mem g groups) marked in
  let null p =
    match member "enum" p with
    | Some (`List [ `String "NULL_VALUE" ]) -> true
    | _ -> false
  in
  ( (List.length groups, List.length marked),
    match lifted with
    | `Assoc kv when marked <> [] ->
        `Assoc
          (List.map
             (function
               | "properties", `Assoc ps ->
                   ( "properties",
                     `Assoc
                       (List.map
                          (fun (m, p) ->
                            match (List.assoc_opt m marked, p) with
                            | Some g, `Assoc pk ->
                                ( m,
                                  `Assoc
                                    (pk
                                    @ [ ("x-oneof", `String g) ]
                                    @
                                    if null p then
                                      [ ("x-oneof-null", `Bool true) ]
                                    else []) )
                            | _ -> (m, p))
                          ps) )
               | kv -> kv)
             kv)
    | j -> j )

(* The operations.get of an API (the shortest path when several resources
   have one) and its operations.cancel, if the API has standard operations
   (google.longrunning): how its operations are polled, and the ids of
   those methods, which the generated code does not call but whose paths
   it embeds (a pruned document keeps them, gen/src/subset.ml). *)
let standard_poller ~operation_names ~schema_of (doc : json) =
  let get k = Option.value ~default:"" (str k doc) in
  let name = get "name" and version = get "version" in
  let service_path = get "servicePath" in
  let rec all prefix r =
    List.map (fun (n, m) -> (prefix @ [ n ], m)) (assoc "methods" r)
    @ List.concat_map
        (fun (n, r) -> all (prefix @ [ n ]) r)
        (assoc "resources" r)
  in
  let ms = all [] doc in
  let id p m =
    match str "id" m with Some i -> i | None -> String.concat "." p
  in
  let operation_method verb =
    List.filter
      (fun (p, _) ->
        match List.rev p with v :: "operations" :: _ -> v = verb | _ -> false)
      ms
  in
  let standard m =
    match Option.bind (member "response" m) (str "$ref") with
    | Some r ->
        Option.fold ~none:false ~some:is_standard_operation (schema_of r)
    | None -> false
  in
  let has_standard = List.exists (fun (_, m) -> standard m) ms in
  if not has_standard then None
  else
    let gets =
      List.filter_map
        (fun (p, m) ->
          if standard m then
            match poll_path ~service_path ~version m with
            | Some (path, pattern) ->
                let pattern =
                  match List.assoc_opt name operation_names with
                  | Some n -> Some n
                  | None -> pattern
                in
                Some (p, m, path, pattern)
            | None -> (
                match List.assoc_opt name operation_names with
                | Some n ->
                    Some
                      ( p,
                        m,
                        template ~service_path
                          (Option.value ~default:"" (str "path" m)),
                        Some n )
                | None -> None)
          else None)
        (operation_method "get")
    in
    match
      List.sort
        (fun (_, _, a, _) (_, _, b, _) ->
          compare (String.length a, a) (String.length b, b))
        gets
    with
    | [] ->
        Some
          ( No_poll
              (Printf.sprintf
                 "%s:%s has no operations.get method taking an operation's name"
                 name version),
            None )
    | (p, m, get, pattern) :: _ ->
        let resource = List.rev (List.tl (List.rev p)) in
        let cancel =
          List.find_map
            (fun (p', m') ->
              if List.rev (List.tl (List.rev p')) = resource then
                let raw = Option.value ~default:"" (str "path" m') in
                Some
                  ( (template ~service_path raw, member "request" m' <> None),
                    id p' m' )
              else None)
            (operation_method "cancel")
        in
        Some
          ( Poll { get; name = pattern; cancel = Option.map fst cancel },
            Some (id p m, Option.map snd cancel) )

let convert ?(pages_overrides = []) ?(annotations = []) ?(presence = [])
    ?(streaming = []) ?(status_operations = []) ?(operation_names = [])
    ?(merge_patch = false) ?(secret = []) (doc : json) : t =
  let doc = fix_docs doc in
  let get k = Option.value ~default:"" (str k doc) in
  let name = get "name" and version = get "version" in
  let service_path = get "servicePath" and root_url = get "rootUrl" in
  let originals = assoc "schemas" doc in
  let resources =
    List.map
      (fun (r, _) ->
        String.capitalize_ascii (Openapi_gen.Normalise.value_name r))
      (assoc "resources" doc)
  in
  let fixed = fixed_naming doc in
  let renamed, is_taken, take =
    names ~resources ~fixed:fixed.schema_names
      ~also:(List.map snd fixed.inline_names)
      (List.map fst originals)
  in
  let rename n =
    match List.assoc_opt n renamed with Some r -> r | None -> n
  in
  (* Schemas, then the ones they define inline, in order; the names given
     taken first. *)
  List.iter (fun (_, n) -> take (module_name n)) fixed.inline_names;
  let lifted = ref [] and inline_names = ref [] in
  let add ~loc base body =
    let n =
      match List.assoc_opt loc fixed.inline_names with
      | Some n -> n
      | None ->
          let rec fresh i =
            let n = if i = 1 then base else base ^ string_of_int i in
            if is_taken (module_name n) then fresh (i + 1) else n
          in
          let n = fresh 1 in
          take (module_name n);
          n
    in
    lifted := (n, body) :: !lifted;
    inline_names := (loc, n) :: !inline_names;
    n
  in
  let param_names = ref [] in
  let ignored = ref [] and plain = ref 0 and members = ref 0 in
  let unions = ref (0, 0) in
  let schemas =
    List.map
      (fun (n, s) ->
        let r = rename n in
        members := !members + List.length (assoc "properties" s);
        let lifted = lift ~add ~loc:n r s in
        match List.assoc_opt n presence with
        | Some presence ->
            let k, marked = mark_plain ~presence ~ignored n s lifted in
            plain := !plain + k;
            let (g, m), marked = mark_oneofs ~presence s marked in
            unions := (fst !unions + g, snd !unions + m);
            (r, marked)
        | None -> (r, lifted))
      originals
  in
  let schemas = schemas @ List.rev !lifted in
  let schema_of r = List.assoc_opt (rename r) schemas in
  let empty r =
    match schema_of r with
    | Some s -> module_name (rename r) = "Empty" && is_empty s
    | None -> false
  in
  let skipped = ref [] and all_pages = ref [] and unresolved = ref [] in
  let streams = ref [] and secrets = ref [] in
  let status_operation =
    List.find_opt
      (fun (so : status_operation) -> so.api = name)
      status_operations
  in
  let groups = ref [] in
  let rec resource prefix r =
    let ms = assoc "methods" r in
    if ms <> [] then groups := group prefix ms :: !groups;
    List.iter
      (fun (rname, r) -> resource (prefix @ [ rname ]) r)
      (assoc "resources" r)
  and group prefix ms =
    let group = match prefix with [] -> name | l -> String.concat "." l in
    (* The enums of the parameters: Projection if all the methods having a
       [projection] parameter agree on its values, else ListProjection. *)
    let enums =
      List.concat_map
        (fun (mname, m) ->
          List.filter_map
            (fun (p, ps) -> if is_enum ps then Some (p, mname, ps) else None)
            (assoc "parameters" m))
        ms
    in
    let key p mname =
      let id =
        match List.assoc_opt mname ms with
        | Some m -> Option.value ~default:mname (str "id" m)
        | None -> mname
      in
      id ^ " " ^ p
    in
    let given p mname = List.assoc_opt (key p mname) fixed.param_names in
    (* Not a schema's name either: the resource's module refers to them.
       One module per shared parameter (all its methods agree on the
       values), else per method; names given in the order of their bases,
       not of the methods (taken: names of schemas, resources and reserved
       ones only, then). *)
    let local_taken =
      ref
        (List.filter_map
           (fun (p, mname, _) -> Option.map module_name (given p mname))
           enums
        @ reserved)
    in
    let taken m = List.mem m !local_taken || is_taken m in
    let base p mname ps =
      let values = member "enum" ps in
      let shared =
        List.for_all
          (fun (p', _, ps') -> p' <> p || member "enum" ps' = values)
          enums
      in
      let users = List.length (List.filter (fun (p', _, _) -> p' = p) enums) in
      (* A name a schema has: the method's for a parameter of one method,
         else the parameter's with a number. *)
      let taken m = List.mem m reserved || is_taken m in
      if shared && (users > 1 || not (taken (module_name (camel p)))) then
        camel p
      else camel mname ^ camel p
    in
    let names = Hashtbl.create 8 in
    List.iter
      (fun base ->
        let rec fresh i =
          let n = if i = 1 then base else base ^ string_of_int i in
          if taken (module_name n) then fresh (i + 1) else n
        in
        let n = fresh 1 in
        local_taken := module_name n :: !local_taken;
        Hashtbl.replace names base n)
      (List.sort_uniq compare
         (List.filter_map
            (fun (p, mname, ps) ->
              if given p mname = None then Some (base p mname ps) else None)
            enums));
    let locals = ref [] and memo = Hashtbl.create 8 in
    let local_name p mname ps =
      let n =
        match given p mname with
        | Some n -> n
        | None -> Hashtbl.find names (base p mname ps)
      in
      param_names := (key p mname, n) :: !param_names;
      match Hashtbl.find_opt memo n with
      | Some n -> n
      | None ->
          let body =
            `Assoc
              (List.filter
                 (fun (k, _) ->
                   List.mem k
                     [
                       "type";
                       "enum";
                       "enumDescriptions";
                       "enumDeprecated";
                       "description";
                     ])
                 (match ps with `Assoc kv -> kv | _ -> []))
          in
          locals := (n, schema ~rename body) :: !locals;
          Hashtbl.add memo n n;
          n
    in
    let tables = ref [] in
    let add_op p meth op =
      let rec go = function
        | [] -> [ [ (p, [ (meth, op) ]) ] ]
        | t :: rest -> (
            match List.assoc_opt p t with
            | Some ops when List.mem_assoc meth ops -> t :: go rest
            | Some ops ->
                List.map
                  (fun (p', o) ->
                    if p' = p then (p', ops @ [ (meth, op) ]) else (p', o))
                  t
                :: rest
            | None -> (t @ [ (p, [ (meth, op) ]) ]) :: rest)
      in
      tables := go !tables
    in
    let methods_here = ref [] and roots = ref [] and extras = ref [] in
    List.iter
      (fun (mname, m) ->
        let http = Option.value ~default:"" (str "httpMethod" m) in
        let raw_path = Option.value ~default:"" (str "path" m) in
        let id = Option.value ~default:mname (str "id" m) in
        let skip reason =
          skipped :=
            {
              group;
              name = mname;
              meth = http;
              path = fst (path ~service_path raw_path);
              reason;
            }
            :: !skipped
        in
        let upload =
          Option.bind (member "mediaUpload" m) (fun u ->
              let protocol k =
                Option.bind (member "protocols" u) (fun p ->
                    Option.bind (member k p) (str "path"))
              in
              Some
                {
                  simple = Option.value ~default:"" (protocol "simple");
                  resumable = protocol "resumable";
                  accept =
                    (match member "accept" u with
                    | Some (`List l) ->
                        List.filter_map
                          (function `String s -> Some s | _ -> None)
                          l
                    | _ -> []);
                  max_size = str "maxSize" u;
                })
        in
        let download = member "supportsMediaDownload" m = Some (`Bool true) in
        let api_version = str "apiVersion" m in
        if not (List.mem http methods) then (
          skip ("HTTP method " ^ http);
          (* Its media variants are reported as not generated. *)
          extras :=
            ( mname,
              {
                id;
                page = None;
                operation = None;
                upload;
                download;
                merge_patch = None;
                api_version;
              } )
            :: !extras)
        else
          let p, reserved = path ~service_path raw_path in
          let params = assoc "parameters" m in
          (* Positional order first (parameterOrder), then the others. *)
          let order =
            match member "parameterOrder" m with
            | Some (`List l) ->
                List.filter_map (function `String s -> Some s | _ -> None) l
            | _ -> []
          in
          let params =
            List.filter_map
              (fun n -> Option.map (fun p -> (n, p)) (List.assoc_opt n params))
              order
            @ List.filter (fun (n, _) -> not (List.mem n order)) params
          in
          let ext k =
            match member k m with
            | Some v -> [ ("x-google-" ^ k, v) ]
            | None -> []
          in
          let page =
            pages ~schema_of ?override:(List.assoc_opt id pages_overrides) m
          in
          let response_ref = Option.bind (member "response" m) (str "$ref") in
          (* A merge patch: no field mask, as a parameter (updateMask) or a
             member of the request (Pub/Sub's UpdateTopicRequest), says what
             to change; the body does, null removing. *)
          let merge_patch =
            let mask s = str "format" s = Some "google-fieldmask" in
            match Option.bind (member "request" m) (str "$ref") with
            | Some r
              when merge_patch && http = "PATCH"
                   && not (List.exists (fun (_, p) -> mask p) params) -> (
                match schema_of r with
                | Some s
                  when is_object s
                       && not
                            (List.exists
                               (fun (_, p) -> mask p)
                               (assoc "properties" s)) ->
                    Some (rename r)
                | _ -> None)
            | _ -> None
          in
          let operation =
            match (response_ref, status_operation) with
            | Some r, Some so when r = so.schema -> Some (Self_link (rename r))
            | Some r, _
              when Option.fold ~none:false ~some:is_standard_operation
                     (schema_of r) ->
                Some
                  (Standard
                     (match List.assoc_opt id annotations with
                     | Some "google.protobuf.Empty" -> Empty_result
                     | Some t when List.mem_assoc t originals ->
                         Typed (rename t)
                     | Some t ->
                         unresolved := (id, t) :: !unresolved;
                         Untyped
                     | None -> Untyped))
            | _ -> None
          in
          extras :=
            ( mname,
              {
                id;
                page;
                operation;
                upload;
                download;
                merge_patch;
                api_version;
              } )
            :: !extras;
          Option.iter (fun pg -> all_pages := (id, pg) :: !all_pages) page;
          let response =
            match Option.bind (member "response" m) (str "$ref") with
            | Some r when empty r -> None
            | _ -> member "response" m
          in
          (* A server stream (the annotations' "streaming"): over REST its
             responses are the items of one JSON array. *)
          let stream = response <> None && List.mem id streaming in
          if stream then streams := id :: !streams;
          let holds_secrets = List.mem id secret in
          if holds_secrets then secrets := id :: !secrets;
          let response =
            if stream then
              Option.map
                (fun r -> `Assoc [ ("type", `String "array"); ("items", r) ])
                response
            else response
          in
          let description =
            let note =
              "Over REST, the responses of this server stream come as one JSON \
               array, read whole: a list."
            in
            match member "description" m with
            | Some (`String d) when stream -> Some (`String (d ^ "\n\n" ^ note))
            | None when stream -> Some (`String note)
            | d -> d
          in
          let op =
            `Assoc
              ([
                 ("operationId", `String id);
                 ("x-google-resource", `String group);
                 ("x-google-method", `String mname);
               ]
              @ (match description with
                | Some d -> [ ("description", d) ]
                | None -> [])
              @ (match member "deprecated" m with
                | Some d -> [ ("deprecated", d) ]
                | None -> [])
              @ [
                  ( "parameters",
                    `List
                      (List.map
                         (fun ((pn, ps) as x) ->
                           let local =
                             if is_enum ps then Some (local_name pn mname ps)
                             else None
                           in
                           parameter ~rename ~reserved ~local x)
                         params) );
                ]
              @ (match member "request" m with
                | Some r ->
                    [
                      ( "requestBody",
                        `Assoc
                          [
                            ("required", `Bool true);
                            ( "content",
                              `Assoc
                                [
                                  ( "application/json",
                                    `Assoc [ ("schema", schema ~rename r) ] );
                                ] );
                          ] );
                    ]
                | None -> [])
              @ [
                  ( "responses",
                    match response with
                    | Some r ->
                        `Assoc
                          [
                            ( "200",
                              `Assoc
                                [
                                  ("description", `String "OK");
                                  ( "content",
                                    `Assoc
                                      [
                                        ( "application/json",
                                          `Assoc
                                            [ ("schema", schema ~rename r) ] );
                                      ] );
                                ] );
                          ]
                    | None ->
                        `Assoc
                          [
                            ( "204",
                              `Assoc [ ("description", `String "No content") ]
                            );
                          ] );
                ]
              @ ext "scopes" @ ext "flatPath" @ ext "mediaUpload"
              @ ext "supportsMediaDownload"
              @ ext "apiVersion"
              @ (if merge_patch <> None then
                   [ ("x-google-merge-patch", `Bool true) ]
                 else [])
              @ (if holds_secrets then [ ("x-openapi-gen-secret", `Bool true) ]
                 else [])
              @ (match operation with
                | Some (Standard r) ->
                    [
                      ( "x-google-operation",
                        `Assoc
                          [
                            ( "result",
                              match r with
                              | Untyped -> `Null
                              | Empty_result -> `String "google.protobuf.Empty"
                              | Typed t -> `String t );
                          ] );
                    ]
                | Some (Self_link t) ->
                    [ ("x-google-operation", `Assoc [ ("status", `String t) ]) ]
                | None -> [])
              @
              match page with
              | Some (Pages { items; next; token }) ->
                  [
                    ( "x-google-pages",
                      `Assoc
                        [
                          ("items", `String items);
                          ("next", `String next);
                          ( "token",
                            `String
                              (match token with
                              | `Query -> "query"
                              | `Body -> "body") );
                        ] );
                  ]
              | _ -> [])
          in
          add_op p (String.lowercase_ascii http) op;
          methods_here := mname :: !methods_here;
          List.iter
            (fun k ->
              Option.iter
                (fun r -> roots := rename r :: !roots)
                (Option.bind (member k m) (str "$ref")))
            [ "request"; "response" ];
          match operation with
          | Some (Standard (Typed t)) -> roots := t :: !roots
          | _ -> ())
      ms;
    {
      group;
      methods = List.rev !methods_here;
      tables = !tables;
      locals = List.rev !locals;
      roots = List.sort_uniq compare !roots;
      extras = List.rev !extras;
    }
  in
  resource [] doc;
  let poller =
    Option.map fst (standard_poller ~operation_names ~schema_of doc)
  in
  {
    name;
    version;
    title = get "title";
    description = get "description";
    revision = get "revision";
    root_url;
    mtls_root_url = str "mtlsRootUrl" doc;
    endpoints =
      (match member "endpoints" doc with
      | Some (`List l) ->
          List.filter_map
            (fun e ->
              match (str "location" e, str "endpointUrl" e) with
              | Some location, Some url ->
                  let locational =
                    match str "description" e with
                    | Some d -> String.lowercase_ascii d = "locational endpoint"
                    | None -> false
                  in
                  Some { location; url; locational }
              | _ -> None)
            l
      | _ -> []);
    schemas = List.map (fun (n, s) -> (n, schema ~rename s)) schemas;
    renamed = List.filter (fun (n, r) -> n <> r) renamed;
    groups = List.rev !groups;
    skipped = List.rev !skipped;
    pages = List.rev !all_pages;
    poller;
    status_operation;
    unresolved_results = List.rev !unresolved;
    members = !members;
    plain = !plain;
    presence_ignored = List.rev !ignored;
    unions = !unions;
    streams = List.rev !streams;
    secrets = List.rev !secrets;
    naming =
      {
        schema_names = renamed;
        inline_names = List.rev !inline_names;
        param_names = List.rev !param_names;
      };
  }

(* The OpenAPI document of a path table of a group (or, without [group],
   of the shared schemas only). *)
let spec ?group ?(paths = []) (d : t) =
  let locals = match group with Some g -> g.locals | None -> [] in
  `Assoc
    [
      ("openapi", `String "3.0.3");
      ( "info",
        `Assoc [ ("title", `String d.title); ("version", `String d.version) ] );
      ("servers", `List [ `Assoc [ ("url", `String d.root_url) ] ]);
      ("paths", `Assoc (List.map (fun (p, ops) -> (p, `Assoc ops)) paths));
      ("components", `Assoc [ ("schemas", `Assoc (d.schemas @ locals)) ]);
    ]

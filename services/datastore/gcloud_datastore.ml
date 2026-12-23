module V1 = Gcloud_datastore_v1
module G = Gcloud_runtime
module SM = G.String_map

let invalid fmt = Printf.ksprintf invalid_arg ("Gcloud_datastore: " ^^ fmt)
let ( let* ) = Result.bind

(* Partitions *)

type partition = { project : string; database : string; namespace : string }

let check_project p =
  if p = "" || p = "." || p = ".." || String.contains p '/' then
    invalid "%S is not a project id" p

let reserved s =
  String.length s >= 4
  && String.starts_with ~prefix:"__" s
  && String.ends_with ~suffix:"__" s

let check_database d =
  let n = String.length d in
  let ok =
    n >= 4 && n <= 63
    && (match d.[0] with 'a' .. 'z' -> true | _ -> false)
    && d.[n - 1] <> '-'
    && String.for_all
         (function 'a' .. 'z' | '0' .. '9' | '-' -> true | _ -> false)
         d
  in
  if not ok then
    invalid
      "%S is not a database id (\"\" or (default), or 4 to 63 of a-z, 0-9 and \
       -, from a letter, not ending with -)"
      d

(* The Value reference: PartitionId dimensions match [A-Za-z\d\.\-_]{1,100};
   __.*__ is reserved. *)
let check_namespace ns =
  if
    String.length ns > 100
    || (not
          (String.for_all
             (function
               | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '.' | '-' | '_' -> true
               | _ -> false)
             ns))
    || reserved ns
  then
    invalid
      "%S is not a namespace (at most 100 of A-Z, a-z, 0-9, ., - and _, not \
       __.*__)"
      ns

let partition ?(database = "") ?(namespace = "") project =
  check_project project;
  let database = if database = "(default)" then "" else database in
  if database <> "" then check_database database;
  check_namespace namespace;
  { project; database; namespace }

let equal_partition (a : partition) b = a = b

let pp_partition ppf p =
  Format.fprintf ppf "%s%s%s" p.project
    (if p.database = "" then "" else "/" ^ p.database)
    (if p.namespace = "" then "" else "[" ^ p.namespace ^ "]")

let partition_to_raw p =
  V1.Partition_id.make ~project_id:p.project ~database_id:p.database
    ~namespace_id:p.namespace ()

(* x-goog-request-params, as Google's clients send it (an URL-encoded
   form; the gRPC routing annotations of google/datastore/v1/datastore.proto:
   project_id, database_id). *)
let form_encode s =
  let b = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '_' | '.' | '~' ->
          Buffer.add_char b c
      | c -> Buffer.add_string b (Printf.sprintf "%%%02X" (Char.code c)))
    s;
  Buffer.contents b

let routing_header p =
  [
    ( "x-goog-request-params",
      "project_id=" ^ form_encode p.project
      ^ if p.database = "" then "" else "&database_id=" ^ form_encode p.database
    );
  ]

(* Keys *)

type id = Id of int64 | Name of string
type key = { kp : partition; kpath : (string * id option) list }

(* The Value reference (Key, PathElement) and the entities page ("kind
   names that begin with two underscores are reserved"). *)
let name_error s =
  if s = "" then Some "empty"
  else if String.length s > 1500 then Some "longer than 1,500 bytes"
  else if not (String.is_valid_utf_8 s) then Some "not UTF-8"
  else None

(* A name in a message: its first 40 bytes. *)
let shown s =
  if String.length s <= 40 then Printf.sprintf "%S" s
  else Printf.sprintf "%S..." (String.sub s 0 40)

let check_kind k =
  match name_error k with
  | Some why -> invalid "%s is not a kind: %s" (shown k) why
  | None ->
      if String.starts_with ~prefix:"__" k then
        invalid "%S is not a kind: reserved (__)" k

let check_id = function
  | Id 0L -> invalid "an id of 0"
  | Id _ -> ()
  | Name n -> (
      match name_error n with
      | Some why -> invalid "%s is not a name: %s" (shown n) why
      | None -> if reserved n then invalid "%S is not a name: reserved" n)

let check_length n =
  if n > 100 then invalid "a key path of %d elements (at most 100)" n

let key p path =
  if path = [] then invalid "an empty key path";
  check_length (List.length path);
  List.iter
    (fun (k, i) ->
      check_kind k;
      check_id i)
    path;
  { kp = p; kpath = List.map (fun (k, i) -> (k, Some i)) path }

let is_complete k =
  match List.rev k.kpath with (_, Some _) :: _ -> true | _ -> false

let incomplete ?parent p kind =
  check_kind kind;
  match parent with
  | None -> { kp = p; kpath = [ (kind, None) ] }
  | Some k ->
      if not (is_complete k) then invalid "an incomplete parent key";
      if k.kp <> p then invalid "a parent key of another partition";
      check_length (List.length k.kpath + 1);
      { kp = p; kpath = k.kpath @ [ (kind, None) ] }

let child k kind i =
  if not (is_complete k) then invalid "an incomplete parent key";
  check_kind kind;
  check_id i;
  check_length (List.length k.kpath + 1);
  { k with kpath = k.kpath @ [ (kind, Some i) ] }

let key_partition k = k.kp
let last k = List.nth k.kpath (List.length k.kpath - 1)
let kind k = fst (last k)
let id k = snd (last k)
let path k = k.kpath

let parent k =
  match List.rev k.kpath with
  | _ :: (_ :: _ as rest) -> Some { k with kpath = List.rev rest }
  | _ -> None

let compare_key (a : key) b = compare a b
let equal_key (a : key) b = a = b

let pp_key ppf k =
  if k.kp.namespace <> "" || k.kp.database <> "" then
    Format.fprintf ppf "%a:" pp_partition k.kp;
  Format.pp_print_list
    ~pp_sep:(fun ppf () -> Format.pp_print_char ppf '/')
    (fun ppf (kind, i) ->
      match i with
      | Some (Id n) -> Format.fprintf ppf "%s:%Ld" kind n
      | Some (Name n) -> Format.fprintf ppf "%s:%S" kind n
      | None -> Format.fprintf ppf "%s:?" kind)
    ppf k.kpath

let key_to_raw k =
  V1.Key.make ~partition_id:(partition_to_raw k.kp)
    ~path:
      (List.map
         (fun (kind, i) ->
           V1.Path_element.make ~kind
             ?id_type:
               (Option.map
                  (function Id n -> V1.Path_element.Id n | Name s -> Name s)
                  i)
             ())
         k.kpath)
    ()

(* [ctx]: the partition of the request, for the dimensions an answer leaves
   out (project and database). *)
let key_of_raw_in ?ctx (k : V1.Key.t) =
  let p = k.partition_id in
  let get f d =
    match p with
    | Some p when f p <> "" -> f p
    | _ -> ( match ctx with Some c -> d c | None -> "")
  in
  let project = get (fun p -> p.V1.Partition_id.project_id) (fun c -> c.project)
  and database =
    get (fun p -> p.V1.Partition_id.database_id) (fun c -> c.database)
  and namespace =
    match p with Some p -> p.V1.Partition_id.namespace_id | None -> ""
  in
  if project = "" then Error "a key without project"
  else if k.path = [] then Error "a key without path"
  else
    let n = List.length k.path in
    let rec go i acc = function
      | [] -> Ok (List.rev acc)
      | (e : V1.Path_element.t) :: rest -> (
          if e.kind = "" then Error "a key path element without kind"
          else
            match e.id_type with
            | Some (Id n) -> go (i + 1) ((e.kind, Some (Id n)) :: acc) rest
            | Some (Name s) -> go (i + 1) ((e.kind, Some (Name s)) :: acc) rest
            | None when i = n - 1 -> go (i + 1) ((e.kind, None) :: acc) rest
            | None -> Error "a key with an incomplete ancestor")
    in
    let* kpath = go 0 [] k.path in
    Ok { kp = { project; database; namespace }; kpath }

let key_of_raw k = key_of_raw_in k

(* Values *)

type value =
  | Null
  | Bool of bool
  | Int of int64
  | Double of float
  | Timestamp of Ptime.t
  | String of string
  | Blob of string
  | Key of key
  | Geo_point of { latitude : float; longitude : float }
  | Array of value list
  | Entity of entity

and entity = {
  key : key option;
  properties : (string * value) list;
  unindexed : string list;
}

let int n = Int (Int64.of_int n)

let entity ?(unindexed = []) k properties =
  { key = Some k; properties; unindexed }

let float_eq a b = a = b || (Float.is_nan a && Float.is_nan b)
let sort_props l = List.sort (fun (a, _) (b, _) -> String.compare a b) l

let rec equal_value a b =
  match (a, b) with
  | Double x, Double y -> float_eq x y
  | Timestamp x, Timestamp y -> Ptime.equal x y
  | Geo_point a, Geo_point b ->
      float_eq a.latitude b.latitude && float_eq a.longitude b.longitude
  | Array a, Array b ->
      List.length a = List.length b && List.for_all2 equal_value a b
  | Entity a, Entity b -> equal_entity a b
  | (Null | Bool _ | Int _ | String _ | Blob _ | Key _), _ -> a = b
  | _ -> false

and equal_entity a b =
  let pa = sort_props a.properties and pb = sort_props b.properties in
  Option.equal equal_key a.key b.key
  && List.length pa = List.length pb
  && List.for_all2 (fun (k, v) (l, w) -> k = l && equal_value v w) pa pb
  && List.sort_uniq String.compare a.unindexed
     = List.sort_uniq String.compare b.unindexed

(* The shortest decimal that reads back the same. *)
let shortest f =
  if not (Float.is_finite f) then G.double_to_string f
  else
    let s = Printf.sprintf "%.15g" f in
    if float_of_string s = f then s
    else
      let s = Printf.sprintf "%.16g" f in
      if float_of_string s = f then s else Printf.sprintf "%.17g" f

let pp_list pp ppf l =
  Format.pp_print_list
    ~pp_sep:(fun ppf () -> Format.pp_print_string ppf ", ")
    pp ppf l

let rec pp_value ppf = function
  | Null -> Format.pp_print_string ppf "null"
  | Bool b -> Format.pp_print_bool ppf b
  | Int i -> Format.fprintf ppf "%Ld" i
  | Double f -> Format.pp_print_string ppf (shortest f)
  | Timestamp t -> Ptime.pp_rfc3339 ~tz_offset_s:0 ~frac_s:6 () ppf t
  | String s -> Format.fprintf ppf "%S" s
  | Blob s -> Format.fprintf ppf "b%S" s
  | Key k -> Format.fprintf ppf "key(%a)" pp_key k
  | Geo_point { latitude; longitude } ->
      Format.fprintf ppf "geo(%g, %g)" latitude longitude
  | Array l -> Format.fprintf ppf "[%a]" (pp_list pp_value) l
  | Entity e -> pp_entity ppf e

and pp_entity ppf e =
  (match e.key with Some k -> Format.fprintf ppf "%a " pp_key k | None -> ());
  Format.fprintf ppf "{%a}"
    (pp_list (fun ppf (k, v) ->
         Format.fprintf ppf "%s%s: %a" k
           (if List.mem k e.unindexed then "*" else "")
           pp_value v))
    (sort_props e.properties)

(* Datastore keeps microseconds ("any additional precision is rounded
   down", the Value reference): written so, read back equal. *)
let truncate_time t = Ptime.truncate ~frac_s:6 t

(* [excluded]: excludeFromIndexes, set on each element of an array (the
   array value itself must not have it). *)
let rec value_to_raw_x ~excluded v =
  let raw t = V1.Value.make ~value_type:t ~exclude_from_indexes:excluded () in
  match v with
  | Null -> raw Null_value
  | Bool b -> raw (Boolean_value b)
  | Int i -> raw (Integer_value i)
  | Double f -> raw (Double_value f)
  | Timestamp t -> raw (Timestamp_value (truncate_time t))
  | String s -> raw (String_value s)
  | Blob s -> raw (Blob_value s)
  | Key k -> raw (Key_value (key_to_raw k))
  | Geo_point { latitude; longitude } ->
      raw (Geo_point_value (V1.Lat_lng.make ~latitude ~longitude ()))
  | Array l ->
      V1.Value.make
        ~value_type:
          (Array_value
             (V1.Array_value.make
                ~values:
                  (List.map
                     (function
                       | Array _ -> invalid "an array in an array"
                       | x -> value_to_raw_x ~excluded x)
                     l)
                ()))
        ()
  | Entity e -> raw (Entity_value (entity_to_raw e))

and entity_to_raw e =
  let properties =
    List.fold_left
      (fun m (k, v) ->
        if k = "" then invalid "an empty property name";
        if SM.mem k m then invalid "the property %S is given twice" k;
        SM.add k (value_to_raw_x ~excluded:(List.mem k e.unindexed) v) m)
      SM.empty e.properties
  in
  V1.Entity.make ?key:(Option.map key_to_raw e.key) ~properties ()

let value_to_raw v = value_to_raw_x ~excluded:false v

(* A value and whether it is excluded from indexes (for an array: its
   elements; when some are and others not, written so by another client,
   the array reads as indexed: written back, an element too long to be
   indexed fails loudly, where reading it as unindexed would silently drop
   the index entries of the others). *)
let rec value_of_raw_x ?ctx (v : V1.Value.t) =
  let x = v.exclude_from_indexes in
  match v.value_type with
  | None | Some Null_value -> Ok (Null, x)
  | Some (Boolean_value b) -> Ok (Bool b, x)
  | Some (Integer_value i) -> Ok (Int i, x)
  | Some (Double_value f) -> Ok (Double f, x)
  | Some (Timestamp_value t) -> Ok (Timestamp t, x)
  | Some (String_value s) -> Ok (String s, x)
  | Some (Blob_value s) -> Ok (Blob s, x)
  | Some (Key_value k) ->
      let* k = key_of_raw_in ?ctx k in
      Ok (Key k, x)
  | Some (Geo_point_value { latitude; longitude }) ->
      Ok (Geo_point { latitude; longitude }, x)
  | Some (Array_value a) ->
      let* l =
        List.fold_right
          (fun v acc ->
            let* acc = acc in
            let* v = value_of_raw_x ?ctx v in
            Ok (v :: acc))
          a.values (Ok [])
      in
      let excluded = l <> [] && List.for_all snd l in
      Ok (Array (List.map fst l), excluded)
  | Some (Entity_value e) ->
      let* e = entity_of_raw_in ?ctx e in
      Ok (Entity e, x)

and entity_of_raw_in ?ctx (e : V1.Entity.t) =
  let* key =
    match e.key with
    | None -> Ok None
    | Some k ->
        let* k = key_of_raw_in ?ctx k in
        Ok (Some k)
  in
  let* props =
    SM.fold
      (fun name v acc ->
        let* acc = acc in
        match value_of_raw_x ?ctx v with
        | Ok (v, x) -> Ok ((name, v, x) :: acc)
        | Error m -> Error (Printf.sprintf "property %S: %s" name m))
      e.properties (Ok [])
  in
  let props = List.rev props in
  Ok
    {
      key;
      properties = List.map (fun (n, v, _) -> (n, v)) props;
      unindexed =
        List.filter_map (fun (n, _, x) -> if x then Some n else None) props;
    }

let value_of_raw v = Result.map fst (value_of_raw_x v)
let entity_of_raw e = entity_of_raw_in e
let property e name = List.assoc_opt name e.properties

(* Firestore's field path syntax, which Datastore mode reads too. *)
let simple n =
  n <> ""
  && (match n.[0] with 'A' .. 'Z' | 'a' .. 'z' | '_' -> true | _ -> false)
  && String.for_all
       (function
         | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' -> true | _ -> false)
       n

let quote n =
  if simple n then n
  else
    let b = Buffer.create (String.length n + 2) in
    Buffer.add_char b '`';
    String.iter
      (fun c ->
        if c = '`' || c = '\\' then Buffer.add_char b '\\';
        Buffer.add_char b c)
      n;
    Buffer.add_char b '`';
    Buffer.contents b

let property_path = function
  | [] -> invalid "an empty property path"
  | names ->
      String.concat "."
        (List.map
           (fun n ->
             if n = "" then invalid "an empty property name";
             quote n)
           names)

(* Decoding *)

module Decode = struct
  (* Decoders take the path of the value (for messages): "" at the top,
     then address, address.lines[2]... *)
  type 'a t = string -> value -> ('a, string) result
  type 'a properties = string -> entity -> ('a, string) result

  let err path fmt =
    Printf.ksprintf
      (fun m ->
        Error (if path = "" then m else Printf.sprintf "property %S: %s" path m))
      fmt

  let expected what path v =
    err path "expected %s, got %s" what (Format.asprintf "%a" pp_value v)

  let sub path name = if path = "" then name else path ^ "." ^ name
  let value (d : 'a t) v = d "" v
  let any _ v = Ok v
  let bool p = function Bool b -> Ok b | v -> expected "a boolean" p v
  let int64 p = function Int i -> Ok i | v -> expected "an integer" p v

  let int p = function
    | Int i when Int64.of_int (Int64.to_int i) = i -> Ok (Int64.to_int i)
    | v -> expected "an integer that fits in an int" p v

  let float p = function
    | Double f -> Ok f
    | Int i -> Ok (Int64.to_float i)
    | v -> expected "a number" p v

  let string p = function String s -> Ok s | v -> expected "a string" p v
  let blob p = function Blob s -> Ok s | v -> expected "a blob" p v

  (* Microseconds since the epoch, as projections give timestamps. *)
  let of_micros us =
    let day = 86_400_000_000L in
    let d = Int64.div us day and r = Int64.rem us day in
    let d, r = if r < 0L then (Int64.pred d, Int64.add r day) else (d, r) in
    Option.bind
      (Ptime.Span.of_d_ps (Int64.to_int d, Int64.mul r 1_000_000L))
      Ptime.of_span

  let timestamp p = function
    | Timestamp t -> Ok t
    | Int us as v -> (
        match of_micros us with
        | Some t -> Ok t
        | None -> expected "a timestamp" p v)
    | v -> expected "a timestamp" p v

  let key_value p = function Key k -> Ok k | v -> expected "a key" p v

  let geo_point p = function
    | Geo_point { latitude; longitude } -> Ok (latitude, longitude)
    | v -> expected "a geo point" p v

  let option d p = function
    | Null -> Ok None
    | v -> Result.map Option.some (d p v)

  let list d p = function
    | Array l ->
        let rec go i acc = function
          | [] -> Ok (List.rev acc)
          | x :: rest -> (
              match d (Printf.sprintf "%s[%d]" p i) x with
              | Ok v -> go (i + 1) (v :: acc) rest
              | Error _ as e -> e)
        in
        go 0 [] l
    | v -> expected "an array" p v

  let embedded (f : 'a properties) p = function
    | Entity e -> f p e
    | v -> expected "an embedded entity" p v

  let custom what f p v =
    match f v with Some x -> Ok x | None -> expected what p v

  let property name (d : 'a t) : 'a properties =
   fun p e ->
    match List.assoc_opt name e.properties with
    | Some v -> d (sub p name) v
    | None -> err (sub p name) "absent"

  let property_opt name (d : 'a t) : 'a option properties =
   fun p e ->
    match List.assoc_opt name e.properties with
    | None | Some Null -> Ok None
    | Some v -> Result.map Option.some (d (sub p name) v)

  let key : key properties =
   fun p e ->
    match e.key with
    | Some k -> Ok k
    | None -> if p = "" then Error "no key" else err p "no key"

  let return x : 'a properties = fun _ _ -> Ok x

  let map f (d : 'a properties) : 'b properties =
   fun p e -> Result.map f (d p e)

  let ( let+ ) d f = map f d

  let ( and+ ) (a : 'a properties) (b : 'b properties) : ('a * 'b) properties =
   fun p e ->
    match a p e with
    | Error _ as e -> e
    | Ok x -> ( match b p e with Ok y -> Ok (x, y) | Error _ as e -> e)

  let entity (d : 'a properties) e = d "" e
  let entity_exn d e = match entity d e with Ok v -> v | Error m -> failwith m
end

(* Results *)

type cursor = string

let cursor_to_string c = G.base64url_encode c

let cursor_of_string s =
  match Jsont.Json.decode G.base64url (Jsont.Json.string s) with
  | Ok c -> Ok c
  | Error _ -> Error (Printf.sprintf "%S is not a cursor (base64)" s)

let cursor_to_raw c = c
let cursor_of_raw c = c

type entity_result = {
  entity : entity;
  version : int64;
  create_time : Ptime.t option;
  update_time : Ptime.t option;
  cursor : cursor option;
}

let nonempty s = if s = "" then None else Some s

let entity_result_of_raw ?ctx (r : V1.Entity_result.t) =
  match r.entity with
  | None -> Error "a result without entity"
  | Some e ->
      let* entity = entity_of_raw_in ?ctx e in
      Ok
        {
          entity;
          version = r.version;
          create_time = r.create_time;
          update_time = r.update_time;
          cursor = nonempty r.cursor;
        }

(* Mutations *)

type condition = Version of int64 | Update_time of Ptime.t
type on_conflict = Skip | Fail

type transform =
  | Server_time
  | Increment of value
  | Maximum of value
  | Minimum of value
  | Append_missing of value list
  | Remove_all of value list

let transform_raw (property, t) =
  if property = "" then invalid "a transform of an empty property name";
  let array l = V1.Array_value.make ~values:(List.map value_to_raw l) () in
  let transform_type : V1.Property_transform.transform_type =
    match t with
    | Server_time -> Set_to_server_value REQUEST_TIME
    | Increment v -> Increment (value_to_raw v)
    | Maximum v -> Maximum (value_to_raw v)
    | Minimum v -> Minimum (value_to_raw v)
    | Append_missing l -> Append_missing_elements (array l)
    | Remove_all l -> Remove_all_from_array (array l)
  in
  V1.Property_transform.make ~property ~transform_type ()

module Mutation = struct
  type t = { m_key : key; raw : V1.Mutation.t }

  let make ?mask ?(transforms = []) ?condition ?on_conflict k operation =
    let conflict_detection_strategy =
      Option.map
        (function
          | Version v -> V1.Mutation.Base_version v
          | Update_time t -> Update_time (truncate_time t))
        condition
    in
    let conflict_resolution_strategy =
      match (on_conflict, condition) with
      | Some _, None -> invalid "on_conflict without condition"
      | Some Fail, Some _ -> Some V1.Mutation_conflict_resolution_strategy.FAIL
      | (None | Some Skip), _ -> None
    in
    {
      m_key = k;
      raw =
        V1.Mutation.make ~operation ?conflict_detection_strategy
          ?conflict_resolution_strategy
          ?property_mask:
            (Option.map (fun paths -> V1.Property_mask.make ~paths ()) mask)
          ~property_transforms:(List.map transform_raw transforms)
          ();
    }

  let top_key what (e : entity) =
    match e.key with
    | Some k -> k
    | None -> invalid "%s: an entity without key" what

  let complete what k =
    if not (is_complete k) then invalid "%s: an incomplete key" what

  let insert ?transforms e =
    let k = top_key "insert" e in
    make ?transforms k (Insert (entity_to_raw e))

  let upsert ?mask ?transforms ?condition ?on_conflict e =
    let k = top_key "upsert" e in
    make ?mask ?transforms ?condition ?on_conflict k (Upsert (entity_to_raw e))

  let update ?mask ?transforms ?condition ?on_conflict e =
    let k = top_key "update" e in
    complete "update" k;
    make ?mask ?transforms ?condition ?on_conflict k (Update (entity_to_raw e))

  let delete ?condition ?on_conflict k =
    complete "delete" k;
    make ?condition ?on_conflict k (Delete (key_to_raw k))

  let key m = m.m_key
  let to_raw m = m.raw
end

type mutation_result = {
  key : key;
  version : int64;
  create_time : Ptime.t option;
  update_time : Ptime.t option;
  conflict_detected : bool;
  transform_results : value list;
}

(* Queries *)

let key_property = "__key__"

module Filter = struct
  type t = V1.Filter.t

  let prop op name v =
    if name = "" then invalid "a filter on an empty property name";
    V1.Filter.make
      ~filter_type:
        (Property_filter
           (V1.Property_filter.make ~op
              ~property:(V1.Property_reference.make ~name ())
              ~value:v ()))
      ()

  let eq n v = prop EQUAL n (value_to_raw v)
  let ne n v = prop NOT_EQUAL n (value_to_raw v)
  let lt n v = prop LESS_THAN n (value_to_raw v)
  let le n v = prop LESS_THAN_OR_EQUAL n (value_to_raw v)
  let gt n v = prop GREATER_THAN n (value_to_raw v)
  let ge n v = prop GREATER_THAN_OR_EQUAL n (value_to_raw v)

  let values what l =
    if l = [] then invalid "%s: no values" what;
    value_to_raw (Array l)

  let in_ n l = prop IN n (values "in_" l)
  let not_in n l = prop NOT_IN n (values "not_in" l)

  let has_ancestor k =
    if not (is_complete k) then invalid "has_ancestor: an incomplete key";
    prop HAS_ANCESTOR key_property (value_to_raw (Key k))

  let composite op what = function
    | [] -> invalid "%s: no filters" what
    | [ f ] -> f
    | l ->
        V1.Filter.make
          ~filter_type:
            (Composite_filter (V1.Composite_filter.make ~op ~filters:l ()))
          ()

  let and_ l = composite AND "and_" l
  let or_ l = composite OR "or_" l
  let to_raw f = f
end

type direction = Ascending | Descending

module Query = struct
  type t = { qp : partition; q : V1.Query.t }

  let kind p k =
    if k = "" then invalid "an empty kind";
    {
      qp = p;
      q = V1.Query.make ~kind:[ V1.Kind_expression.make ~name:k () ] ();
    }

  let kindless p = { qp = p; q = V1.Query.make () }

  let where f t =
    let filter =
      match t.q.filter with
      | None -> f
      | Some { filter_type = Some (Composite_filter { op = AND; filters }) } ->
          Filter.and_ (filters @ [ f ])
      | Some g -> Filter.and_ [ g; f ]
    in
    { t with q = { t.q with filter = Some filter } }

  let reference name =
    if name = "" then invalid "an empty property name";
    V1.Property_reference.make ~name ()

  let order_by ?(direction = Ascending) name t =
    let o =
      V1.Property_order.make ~property:(reference name)
        ~direction:
          (match direction with
          | Ascending -> ASCENDING
          | Descending -> DESCENDING)
        ()
    in
    { t with q = { t.q with order = t.q.order @ [ o ] } }

  let project names t =
    {
      t with
      q =
        {
          t.q with
          projection =
            List.map
              (fun n -> V1.Projection.make ~property:(reference n) ())
              names;
        };
    }

  let keys_only t = project [ key_property ] t

  let distinct_on names t =
    { t with q = { t.q with distinct_on = List.map reference names } }

  let start_cursor c t = { t with q = { t.q with start_cursor = c } }
  let end_cursor c t = { t with q = { t.q with end_cursor = c } }

  let limit n t =
    if n < 0 then invalid "a negative limit";
    { t with q = { t.q with limit = Some n } }

  let offset n t =
    if n < 0 then invalid "a negative offset";
    { t with q = { t.q with offset = n } }

  let query_partition t = t.qp
  let to_raw t = t.q
  let of_raw qp q = { qp; q }
end

type more_results =
  | Not_finished
  | More_after_limit
  | More_after_cursor
  | No_more_results

type batch = {
  results : entity_result list;
  end_cursor : cursor option;
  more_results : more_results;
  skipped_results : int;
  read_time : Ptime.t option;
}

(* python-datastore (query.py): the next page from the end cursor, while
   NOT_FINISHED; the offset less the results skipped, the limit less the
   results given. *)
let next_query (t : Query.t) b =
  match b.more_results with
  | More_after_limit | More_after_cursor | No_more_results -> Ok None
  | Not_finished -> (
      let n = List.length b.results in
      match b.end_cursor with
      | None -> Error "a batch NOT_FINISHED without end cursor"
      | Some c when n = 0 && b.skipped_results = 0 && c = t.q.start_cursor ->
          Error "a batch NOT_FINISHED without progress"
      | Some c -> (
          let limit = Option.map (fun l -> l - n) t.q.limit in
          match limit with
          | Some l when l <= 0 -> Ok None
          | _ ->
              Ok
                (Some
                   {
                     t with
                     q =
                       {
                         t.q with
                         start_cursor = c;
                         offset = max 0 (t.q.offset - b.skipped_results);
                         limit;
                       };
                   })))

(* Aggregations *)

type aggregation = Count of int64 option | Sum of string | Avg of string

(* Errors *)

let api_status status = function
  | G.Error (Api { status = Some s; _ }) -> s = status
  | _ -> false

let is_not_found = function
  | G.Error (Api { code = 404; status = None; _ }) -> true
  | e -> api_status "NOT_FOUND" e

let is_already_exists = api_status "ALREADY_EXISTS"
let is_aborted = api_status "ABORTED"
let is_failed_precondition = api_status "FAILED_PRECONDITION"
let is_invalid_argument = api_status "INVALID_ARGUMENT"

module type RUNNER = Gcloud_services_runner.RUNNER

type read = Strong | Eventual | At of Ptime.t
type gql_binding = Value of value | Cursor of cursor

module type S = sig
  type 'a io
  type client

  val partition :
    ?project:string ->
    ?database:string ->
    ?namespace:string ->
    client ->
    partition io

  val lookup :
    ?read:read ->
    ?mask:string list ->
    client ->
    key list ->
    (key * entity_result option) list io

  val get :
    ?read:read -> ?mask:string list -> client -> key -> entity_result option io

  val allocate_ids : client -> key list -> key list io
  val reserve_ids : client -> key list -> unit io

  val commit :
    ?atomic:bool -> client -> Mutation.t list -> mutation_result list io

  val insert :
    ?transforms:(string * transform) list ->
    client ->
    entity ->
    mutation_result io

  val upsert :
    ?mask:string list ->
    ?transforms:(string * transform) list ->
    ?condition:condition ->
    ?on_conflict:on_conflict ->
    client ->
    entity ->
    mutation_result io

  val update :
    ?mask:string list ->
    ?transforms:(string * transform) list ->
    ?condition:condition ->
    ?on_conflict:on_conflict ->
    client ->
    entity ->
    mutation_result io

  val delete :
    ?condition:condition ->
    ?on_conflict:on_conflict ->
    client ->
    key ->
    mutation_result io

  val run_query_batch : ?read:read -> client -> Query.t -> batch io
  val run_query : ?read:read -> client -> Query.t -> entity_result list io

  val fold_query :
    ?read:read ->
    client ->
    Query.t ->
    ('a -> entity_result -> 'a io) ->
    'a ->
    'a io

  val run_gql :
    ?read:read ->
    ?allow_literals:bool ->
    ?named:(string * gql_binding) list ->
    ?positional:gql_binding list ->
    client ->
    partition ->
    string ->
    entity_result list io

  val aggregate :
    ?read:read ->
    client ->
    Query.t ->
    (string * aggregation) list ->
    (string * value) list io

  val count : ?up_to:int64 -> ?read:read -> client -> Query.t -> int64 io

  type transaction

  val run_transaction :
    ?max_attempts:int ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    client ->
    partition ->
    (transaction -> 'a io) ->
    'a io

  val run_read_only :
    ?read_time:Ptime.t -> client -> partition -> (transaction -> 'a io) -> 'a io

  module Tx : sig
    val lookup :
      ?mask:string list ->
      transaction ->
      key list ->
      (key * entity_result option) list io

    val get : ?mask:string list -> transaction -> key -> entity_result option io
    val run_query : transaction -> Query.t -> entity_result list io

    val aggregate :
      transaction ->
      Query.t ->
      (string * aggregation) list ->
      (string * value) list io

    val mutate : transaction -> Mutation.t -> unit

    val insert :
      ?transforms:(string * transform) list -> transaction -> entity -> unit

    val upsert :
      ?mask:string list ->
      ?transforms:(string * transform) list ->
      ?condition:condition ->
      ?on_conflict:on_conflict ->
      transaction ->
      entity ->
      unit

    val update :
      ?mask:string list ->
      ?transforms:(string * transform) list ->
      ?condition:condition ->
      ?on_conflict:on_conflict ->
      transaction ->
      entity ->
      unit

    val delete :
      ?condition:condition ->
      ?on_conflict:on_conflict ->
      transaction ->
      key ->
      unit

    val id : transaction -> string
  end
end

(* The database of a request: a project and a database id. *)
let same_db what (keys : key list) =
  match keys with
  | [] -> None
  | k :: rest ->
      List.iter
        (fun (k' : key) ->
          if k'.kp.project <> k.kp.project || k'.kp.database <> k.kp.database
          then
            invalid "%s: keys of several databases (%a and %a)" what
              (fun () -> Format.asprintf "%a" pp_partition)
              k.kp
              (fun () -> Format.asprintf "%a" pp_partition)
              k'.kp)
        rest;
      Some k.kp

(* Answers are matched to the keys asked by namespace, database and path
   (the project as asked). *)
let match_key (k : key) = (k.kp.database, k.kp.namespace, k.kpath)

let chunks n l =
  let rec go acc cur i = function
    | [] -> List.rev (if cur = [] then acc else List.rev cur :: acc)
    | x :: rest ->
        if i = n then go (List.rev cur :: acc) [ x ] 1 rest
        else go acc (x :: cur) (i + 1) rest
  in
  go [] [] 0 l

let max_lookup_keys = 1000
let max_deferred_rounds = 128

module Make (R : RUNNER) = struct
  type 'a io = 'a R.io
  type client = R.client

  module P = V1.Projects
  module T = Gcloud_services_runner.Transaction (R)

  let ( let* ) = R.bind
  let ( let*? ) = Result.bind

  (* Every request names its project and database in a header too: a named
     database's are refused without it ("Missing routing header", checked
     live: the REST API too). *)
  let run ?timeout ?retry ?idempotent client p op =
    let client =
      if timeout = None && retry = None then client
      else R.Client.with_ ?timeout ?retry client
    in
    let op = G.with_headers (routing_header p) op in
    R.run client
      (match idempotent with Some b -> G.with_idempotent b op | None -> op)

  let guard f = match f () with v -> R.return v | exception e -> R.fail e

  let partition ?project ?database ?namespace client =
    let* p =
      match project with
      | Some p -> R.return (Some p)
      | None -> R.default_project client
    in
    match p with
    | None ->
        R.fail
          (Invalid_argument
             "Gcloud_datastore: no project given, and the client knows none")
    | Some p -> guard (fun () -> partition ?database ?namespace p)

  let unexpected reason =
    G.Error
      (G.Other (Openapi_runner.Unexpected { status = 200; reason; body = "" }))

  let of_result = function
    | Ok v -> R.return v
    | Error m -> R.fail (unexpected m)

  let rec all_ok = function
    | [] -> Ok []
    | Ok x :: l -> Result.map (fun l -> x :: l) (all_ok l)
    | (Error _ as e) :: _ -> e

  let rec each f acc = function
    | [] -> R.return acc
    | x :: l ->
        let* acc = f acc x in
        each f acc l

  type consistency = Read of read | Transaction of string

  let read_options = function
    | None -> None
    | Some c ->
        Some
          (V1.Read_options.make
             ~consistency_type:
               (match c with
               | Read Strong -> Read_consistency STRONG
               | Read Eventual -> Read_consistency EVENTUAL
               | Read (At t) -> Read_time (truncate_time t)
               | Transaction id -> Transaction id)
             ())

  let read_consistency = Option.map (fun r -> Read r)

  (* Lookup: by 1,000 keys; the deferred ones asked again. *)
  let lookup_raw ?consistency ?mask client keys =
    match keys with
    | [] -> R.return []
    | _ ->
        let* p =
          guard (fun () ->
              List.iter
                (fun k ->
                  if not (is_complete k) then
                    invalid "lookup: an incomplete key")
                keys;
              Option.get (same_db "lookup" keys))
        in
        let distinct = List.sort_uniq compare_key keys in
        let property_mask =
          Option.map (fun paths -> V1.Property_mask.make ~paths ()) mask
        in
        let rec rounds n acc (raw : V1.Key.t list) =
          if n > max_deferred_rounds then
            R.fail
              (unexpected
                 (Printf.sprintf "lookup: keys still deferred after %d rounds"
                    max_deferred_rounds))
          else
            let* (r : V1.Lookup_response.t) =
              run ~idempotent:true client p
                (P.lookup ~project_id:p.project
                   ~body:
                     (V1.Lookup_request.make ~database_id:p.database ~keys:raw
                        ?property_mask ?read_options:(read_options consistency)
                        ())
                   ())
            in
            let* found =
              of_result
                (all_ok
                   (List.map
                      (fun (e : V1.Entity_result.t) ->
                        let*? r = entity_result_of_raw ~ctx:p e in
                        match r.entity.key with
                        | Some k -> Ok (match_key k, Some r)
                        | None -> Error "lookup: a found entity without key")
                      r.found))
            in
            let* missing =
              of_result
                (all_ok
                   (List.map
                      (fun (e : V1.Entity_result.t) ->
                        match e.entity with
                        | Some { key = Some k; _ } ->
                            let*? k = key_of_raw_in ~ctx:p k in
                            Ok (match_key k, None)
                        | _ -> Error "lookup: a missing entity without key")
                      r.missing))
            in
            let acc = found @ missing @ acc in
            match r.deferred with
            | [] -> R.return acc
            | d -> rounds (n + 1) acc d
        in
        let* answers =
          each
            (fun acc ks ->
              let* l = rounds 1 [] (List.map key_to_raw ks) in
              R.return (l @ acc))
            []
            (chunks max_lookup_keys distinct)
        in
        let rec answer acc = function
          | [] -> R.return (List.rev acc)
          | k :: rest -> (
              match List.assoc_opt (match_key k) answers with
              | Some r -> answer ((k, r) :: acc) rest
              | None ->
                  R.fail
                    (unexpected
                       (Format.asprintf "lookup: no answer for %a" pp_key k)))
        in
        answer [] keys

  let lookup ?read ?mask client keys =
    lookup_raw ?consistency:(read_consistency read) ?mask client keys

  let get ?read ?mask client k =
    let* l = lookup ?read ?mask client [ k ] in
    match l with [ (_, r) ] -> R.return r | _ -> R.return None

  let ids what ~complete keys f =
    match keys with
    | [] -> R.return None
    | _ ->
        let* p =
          guard (fun () ->
              List.iter
                (fun k ->
                  if is_complete k <> complete then
                    invalid "%s: %s key" what
                      (if complete then "an incomplete" else "a complete"))
                keys;
              Option.get (same_db what keys))
        in
        let* r = f p (List.map key_to_raw keys) in
        R.return (Some (p, r))

  let allocate_ids client keys =
    let* r =
      ids "allocate_ids" ~complete:false keys (fun p raw ->
          run client p
            (P.allocate_ids ~project_id:p.project
               ~body:
                 (V1.Allocate_ids_request.make ~database_id:p.database ~keys:raw
                    ())
               ()))
    in
    match r with
    | None -> R.return []
    | Some (p, (r : V1.Allocate_ids_response.t)) ->
        if List.length r.keys <> List.length keys then
          R.fail (unexpected "allocateIds: not a key for each key")
        else
          (* Each in the partition asked (the answer may leave it out). *)
          of_result
            (all_ok
               (List.map2
                  (fun (k : key) raw ->
                    let*? k' = key_of_raw_in ~ctx:p raw in
                    Ok { k' with kp = k.kp })
                  keys r.keys))

  let reserve_ids client keys =
    let* _ =
      ids "reserve_ids" ~complete:true keys (fun p raw ->
          run ~idempotent:true client p
            (P.reserve_ids ~project_id:p.project
               ~body:
                 (V1.Reserve_ids_request.make ~database_id:p.database ~keys:raw
                    ())
               ()))
    in
    R.return ()

  let mutation_result p (m : Mutation.t) (r : V1.Mutation_result.t) =
    let*? key =
      match r.key with
      | None -> Ok (Mutation.key m)
      | Some k ->
          let*? k = key_of_raw_in ~ctx:p k in
          Ok { k with kp = (Mutation.key m).kp }
    in
    let*? transform_results =
      all_ok
        (List.map
           (fun v -> Result.map fst (value_of_raw_x ~ctx:p v))
           r.transform_results)
    in
    Ok
      {
        key;
        version = r.version;
        create_time = r.create_time;
        update_time = r.update_time;
        conflict_detected = r.conflict_detected;
        transform_results;
      }

  (* [transaction]: its id and partition. Its commit is sent even without
     mutations: it ends the transaction (and releases its locks), as
     Google's clients do (google-cloud-go datastore/transaction.go:432-456,
     Commit, always sent by RunInTransaction; python-datastore
     transaction.py:308-345, commit once begun). *)
  let commit_raw ?(atomic = true) ?transaction client mutations =
    match (mutations, transaction) with
    | [], None -> R.return []
    | _ ->
        let* p =
          match transaction with
          | Some (_, p) -> R.return p
          | None ->
              guard (fun () ->
                  Option.get
                    (same_db "commit" (List.map Mutation.key mutations)))
        in
        let mode, transaction_selector =
          match transaction with
          | Some (id, _) ->
              ( V1.Commit_request_mode.TRANSACTIONAL,
                Some (V1.Commit_request.Transaction id) )
          | None when atomic ->
              ( TRANSACTIONAL,
                Some
                  (V1.Commit_request.Single_use_transaction
                     (V1.Transaction_options.make
                        ~mode:(Read_write (V1.Read_write.make ()))
                        ())) )
          | None -> (NON_TRANSACTIONAL, None)
        in
        let* (r : V1.Commit_response.t) =
          run client p
            (P.commit ~project_id:p.project
               ~body:
                 (V1.Commit_request.make ~database_id:p.database ~mode
                    ~mutations:(List.map Mutation.to_raw mutations)
                    ?transaction_selector ())
               ())
        in
        if List.length r.mutation_results <> List.length mutations then
          R.fail (unexpected "commit: not a result for each mutation")
        else
          of_result
            (all_ok
               (List.map2 (mutation_result p) mutations r.mutation_results))

  let commit ?atomic client mutations = commit_raw ?atomic client mutations

  let one client m =
    let* l = commit client [ m ] in
    match l with
    | [ r ] -> R.return r
    | _ -> R.fail (unexpected "commit: not one result")

  let insert ?transforms client e =
    let* m = guard (fun () -> Mutation.insert ?transforms e) in
    one client m

  let upsert ?mask ?transforms ?condition ?on_conflict client e =
    let* m =
      guard (fun () ->
          Mutation.upsert ?mask ?transforms ?condition ?on_conflict e)
    in
    one client m

  let update ?mask ?transforms ?condition ?on_conflict client e =
    let* m =
      guard (fun () ->
          Mutation.update ?mask ?transforms ?condition ?on_conflict e)
    in
    one client m

  let delete ?condition ?on_conflict client k =
    let* m = guard (fun () -> Mutation.delete ?condition ?on_conflict k) in
    one client m

  (* Queries *)

  let batch_of_raw p (b : V1.Query_result_batch.t) =
    let*? results =
      all_ok (List.map (entity_result_of_raw ~ctx:p) b.entity_results)
    in
    Ok
      {
        results;
        end_cursor = nonempty b.end_cursor;
        more_results =
          (match b.more_results with
          | NOT_FINISHED -> Not_finished
          | MORE_RESULTS_AFTER_LIMIT -> More_after_limit
          | MORE_RESULTS_AFTER_CURSOR -> More_after_cursor
          | NO_MORE_RESULTS | MORE_RESULTS_TYPE_UNSPECIFIED | Other _ ->
              No_more_results);
        skipped_results = b.skipped_results;
        read_time = b.read_time;
      }

  let run_query_request ?consistency client p query_type =
    let* (r : V1.Run_query_response.t) =
      run ~idempotent:true client p
        (P.run_query ~project_id:p.project
           ~body:
             (V1.Run_query_request.make ~database_id:p.database
                ~partition_id:(partition_to_raw p) ~query_type
                ?read_options:(read_options consistency) ())
           ())
    in
    match r.batch with
    | None -> R.fail (unexpected "runQuery: no batch")
    | Some b ->
        let* b = of_result (batch_of_raw p b) in
        R.return (b, r.query)

  let batch_raw ?consistency client (q : Query.t) =
    let* b, _ =
      run_query_request ?consistency client q.qp (Query (Query.to_raw q))
    in
    R.return b

  let run_query_batch ?read client q =
    batch_raw ?consistency:(read_consistency read) client q

  let rec fold_from ?consistency client q b f acc =
    let* acc = each f acc b.results in
    let* next = of_result (next_query q b) in
    match next with
    | None -> R.return acc
    | Some q ->
        let* b = batch_raw ?consistency client q in
        fold_from ?consistency client q b f acc

  let fold_raw ?consistency client q f acc =
    let* b = batch_raw ?consistency client q in
    fold_from ?consistency client q b f acc

  let fold_query ?read client q f acc =
    fold_raw ?consistency:(read_consistency read) client q f acc

  let collect ?consistency client q =
    let* l = fold_raw ?consistency client q (fun l r -> R.return (r :: l)) [] in
    R.return (List.rev l)

  let run_query ?read client q =
    collect ?consistency:(read_consistency read) client q

  let gql_param = function
    | Value v ->
        V1.Gql_query_parameter.make ~parameter_type:(Value (value_to_raw v)) ()
    | Cursor c -> V1.Gql_query_parameter.make ~parameter_type:(Cursor c) ()

  let run_gql ?read ?(allow_literals = false) ?(named = []) ?(positional = [])
      client p gql =
    let* query =
      guard (fun () ->
          V1.Gql_query.make ~query_string:gql ~allow_literals
            ~named_bindings:
              (List.fold_left
                 (fun m (k, b) ->
                   if SM.mem k m then invalid "run_gql: %S bound twice" k;
                   SM.add k (gql_param b) m)
                 SM.empty named)
            ~positional_bindings:(List.map gql_param positional)
            ())
    in
    let consistency = read_consistency read in
    let* b, parsed =
      run_query_request ?consistency client p (Gql_query query)
    in
    match (b.more_results, parsed) with
    | Not_finished, None ->
        R.fail
          (unexpected
             "runQuery: a GQL query not finished, without its parsed form")
    | _ ->
        let q =
          Query.of_raw p (Option.value ~default:(V1.Query.make ()) parsed)
        in
        let* l =
          fold_from ?consistency client q b (fun l r -> R.return (r :: l)) []
        in
        R.return (List.rev l)

  let aggregation_raw (alias, a) =
    let reference name = V1.Property_reference.make ~name () in
    let operator : V1.Aggregation.operator =
      match a with
      | Count up_to -> Count (V1.Count.make ?up_to ())
      | Sum p -> Sum (V1.Sum.make ~property:(reference p) ())
      | Avg p -> Avg (V1.Avg.make ~property:(reference p) ())
    in
    V1.Aggregation.make ~alias ~operator ()

  let aggregate_raw ?consistency client (q : Query.t) aggs =
    let p = q.qp in
    let* (r : V1.Run_aggregation_query_response.t) =
      run ~idempotent:true client p
        (P.run_aggregation_query ~project_id:p.project
           ~body:
             (V1.Run_aggregation_query_request.make ~database_id:p.database
                ~partition_id:(partition_to_raw p)
                ~query_type:
                  (Aggregation_query
                     (V1.Aggregation_query.make
                        ~aggregations:(List.map aggregation_raw aggs)
                        ~nested_query:(Query.to_raw q) ()))
                ?read_options:(read_options consistency) ())
           ())
    in
    match r.batch with
    | Some { aggregation_results = res :: _; _ } ->
        let* l =
          of_result
            (all_ok
               (SM.fold
                  (fun k v acc ->
                    Result.map (fun (v, _) -> (k, v)) (value_of_raw_x ~ctx:p v)
                    :: acc)
                  res.aggregate_properties []))
        in
        R.return
          (List.map
             (fun (alias, _) ->
               (alias, Option.value ~default:Null (List.assoc_opt alias l)))
             aggs)
    | _ -> R.fail (unexpected "runAggregationQuery: no result")

  let aggregate ?read client q aggs =
    aggregate_raw ?consistency:(read_consistency read) client q aggs

  let count ?up_to ?read client q =
    let* r = aggregate ?read client q [ ("count", Count up_to) ] in
    match r with
    | [ (_, Int n) ] -> R.return n
    | _ -> R.fail (unexpected "count: not an integer")

  (* Transactions *)

  type transaction = {
    client : client;
    p : partition;
    id : string;
    read_only : bool;
    mutable mutations : Mutation.t list;  (** In reverse order. *)
    mutable finished : bool;
        (** Set once [f] has returned or failed, before the commit or the
            rollback: the handle is no longer usable. *)
  }

  let begin_ client p options =
    let* (r : V1.Begin_transaction_response.t) =
      run client p
        (P.begin_transaction ~project_id:p.project
           ~body:
             (V1.Begin_transaction_request.make ~database_id:p.database
                ~transaction_options:options ())
           ())
    in
    R.return r.transaction

  (* Best effort (a transaction not rolled back expires); bounded, as it
     runs protected from cancellation: one attempt (no retry, not even
     after a 429), at most 10 s. *)
  let rollback client p id =
    let* _ =
      run ~timeout:10. ~retry:G.Retry.none client p
        (P.rollback ~project_id:p.project
           ~body:
             (V1.Rollback_request.make ~database_id:p.database ~transaction:id
                ())
           ())
    in
    R.return ()

  let attempt ~began ~read_only client p options f =
    T.attempt
      ~begin_:(fun () -> begin_ client p options)
      ~began ~rollback:(rollback client p)
      (fun id ->
        let t =
          { client; p; id; read_only; mutations = []; finished = false }
        in
        let* v =
          R.on_failure
            (fun () -> f t)
            (fun _ ->
              t.finished <- true;
              R.return ())
        in
        t.finished <- true;
        let* _ =
          commit_raw ~transaction:(id, p) client (List.rev t.mutations)
        in
        R.return v)

  let run_transaction ?(max_attempts = 5)
      ?(backoff = Gcloud_services_runner.default_backoff) client p f =
    let options previous_transaction =
      V1.Transaction_options.make
        ~mode:(Read_write (V1.Read_write.make ?previous_transaction ()))
        ()
    in
    T.run ~name:"Gcloud_datastore.run_transaction" ~max_attempts ~backoff
      ~retry:is_aborted client (fun ~previous ~began ->
        attempt ~began ~read_only:false client p (options previous) f)

  let run_read_only ?read_time client p f =
    let options =
      V1.Transaction_options.make
        ~mode:
          (Read_only
             (V1.Read_only.make
                ?read_time:(Option.map truncate_time read_time)
                ()))
        ()
    in
    attempt ~began:ignore ~read_only:true client p options f

  module Tx = struct
    let live t = if t.finished then invalid "Tx: the transaction has ended"

    let lookup ?mask t keys =
      let* () = guard (fun () -> live t) in
      lookup_raw ~consistency:(Transaction t.id) ?mask t.client keys

    let get ?mask t k =
      let* l = lookup ?mask t [ k ] in
      match l with [ (_, r) ] -> R.return r | _ -> R.return None

    let run_query t q =
      let* () = guard (fun () -> live t) in
      collect ~consistency:(Transaction t.id) t.client q

    let aggregate t q aggs =
      let* () = guard (fun () -> live t) in
      aggregate_raw ~consistency:(Transaction t.id) t.client q aggs

    let mutate t m =
      live t;
      if t.read_only then invalid "Tx: a mutation in a read-only transaction";
      let k = Mutation.key m in
      if not (is_complete k) then
        invalid
          "Tx: an incomplete key (its id would not be seen: allocate_ids first)";
      if k.kp.project <> t.p.project || k.kp.database <> t.p.database then
        invalid "Tx: a key of another database";
      t.mutations <- m :: t.mutations

    let insert ?transforms t e = mutate t (Mutation.insert ?transforms e)

    let upsert ?mask ?transforms ?condition ?on_conflict t e =
      mutate t (Mutation.upsert ?mask ?transforms ?condition ?on_conflict e)

    let update ?mask ?transforms ?condition ?on_conflict t e =
      mutate t (Mutation.update ?mask ?transforms ?condition ?on_conflict e)

    let delete ?condition ?on_conflict t k =
      mutate t (Mutation.delete ?condition ?on_conflict k)

    let id t =
      live t;
      t.id
  end
end

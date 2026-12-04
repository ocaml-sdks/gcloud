module V1 = Gcloud_firestore_v1
module G = Gcloud_runtime
module SM = G.String_map

let invalid fmt = Printf.ksprintf invalid_arg ("Gcloud_firestore: " ^^ fmt)

(* References *)

type database = { project : string; database : string }

(* Project ids as Resource Manager documents them (lowercase letters, digits
   and hyphens, not at either end), or a project number; possibly after a
   domain and a colon (the legacy domain-scoped ids, example.com:name). The
   length (6 to 30) and the first letter are not checked: older ids and
   project numbers. *)
let check_project p =
  let name s =
    s <> ""
    && s.[0] <> '-'
    && s.[String.length s - 1] <> '-'
    && String.for_all
         (function 'a' .. 'z' | '0' .. '9' | '-' -> true | _ -> false)
         s
  in
  let ok =
    match String.split_on_char ':' p with
    | [ id ] -> name id
    | [ domain; id ] ->
        name id && domain <> ""
        && List.for_all name (String.split_on_char '.' domain)
    | _ -> false
  in
  if not ok then
    invalid
      "%S is not a project id (a-z, 0-9 and -, not at either end, possibly \
       after a domain and :)"
      p

let check_database_id d =
  let n = String.length d in
  let ok =
    d = "(default)"
    || n >= 4 && n <= 63
       && (match d.[0] with 'a' .. 'z' -> true | _ -> false)
       && d.[n - 1] <> '-'
       && String.for_all
            (function 'a' .. 'z' | '0' .. '9' | '-' -> true | _ -> false)
            d
  in
  if not ok then
    invalid
      "%S is not a database id ((default), or 4 to 63 of a-z, 0-9 and -, from \
       a letter, not ending with -)"
      d

let database ?(database = "(default)") project =
  check_project project;
  check_database_id database;
  { project; database }

let database_name d =
  Printf.sprintf "projects/%s/databases/%s" d.project d.database

let documents_root d = database_name d ^ "/documents"

(* Firestore's rules for ids (quotas page, "Collections, documents, and
   fields"); the reserved __.*__ only for ids the caller builds. *)
let id_error ~reserved id =
  let n = String.length id in
  if id = "" then Some "empty"
  else if n > 1500 then Some "longer than 1,500 bytes"
  else if not (String.is_valid_utf_8 id) then Some "not UTF-8"
  else if String.contains id '/' then Some "has a /"
  else if id = "." || id = ".." then Some ". or .."
  else if
    reserved && n >= 4
    && String.starts_with ~prefix:"__" id
    && String.ends_with ~suffix:"__" id
  then Some "reserved (__.*__)"
  else None

let check_id id =
  match id_error ~reserved:true id with
  | None -> ()
  | Some why -> invalid "%S is not a collection or document id: %s" id why

(* A path: its ids, in order; a collection's has an odd number, a
   document's an even number. *)
type collection = { c_db : database; c_path : string list }
type doc = { d_db : database; d_path : string list }

let split_path p =
  let ids = String.split_on_char '/' p in
  List.iter check_id ids;
  ids

let collection db path =
  let ids = split_path path in
  if List.length ids mod 2 = 0 then
    invalid "%S is a document's path, not a collection's" path;
  { c_db = db; c_path = ids }

let doc c id =
  check_id id;
  { d_db = c.c_db; d_path = c.c_path @ [ id ] }

let subcollection d id =
  check_id id;
  { c_db = d.d_db; c_path = d.d_path @ [ id ] }

let doc_of_path db path =
  let ids = split_path path in
  if List.length ids mod 2 = 1 then
    invalid "%S is a collection's path, not a document's" path;
  { d_db = db; d_path = ids }

let last l = List.nth l (List.length l - 1)
let drop_last l = List.rev (List.tl (List.rev l))
let doc_id d = last d.d_path
let collection_id c = last c.c_path
let parent d = { c_db = d.d_db; c_path = drop_last d.d_path }

let parent_doc c =
  match c.c_path with
  | [ _ ] -> None
  | p -> Some { d_db = c.c_db; d_path = drop_last p }

let doc_database d = d.d_db
let collection_database c = c.c_db
let doc_path d = String.concat "/" d.d_path
let collection_path c = String.concat "/" c.c_path
let doc_name d = documents_root d.d_db ^ "/" ^ doc_path d

let doc_of_name name =
  match String.split_on_char '/' name with
  | "projects" :: project :: "databases" :: dbid :: "documents" :: path -> (
      match
        List.find_map
          (fun id ->
            Option.map
              (fun why -> Printf.sprintf "id %S: %s" id why)
              (id_error ~reserved:false id))
          path
      with
      | Some e -> Error (Printf.sprintf "%S: %s" name e)
      | None -> (
          if path = [] || List.length path mod 2 = 1 then
            Error (Printf.sprintf "%S is not a document's name" name)
          else
            match database ~database:dbid project with
            | db -> Ok { d_db = db; d_path = path }
            | exception Invalid_argument m -> Error m))
  | _ -> Error (Printf.sprintf "%S is not a document's name" name)

let equal_doc a b = a = b
let compare_doc a b = compare (doc_name a) (doc_name b)
let pp_doc ppf d = Format.pp_print_string ppf (doc_name d)

(* A path in a URL: every byte but the unreserved ones and '/'
   percent-encoded. Firestore reads '+' as a space and a final ":verb" as a
   method (live, 2026-12-04); %2B and %3A are read as + and :. *)
let encode_path s =
  let b = Buffer.create (String.length s + 16) in
  String.iter
    (function
      | ('A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '.' | '_' | '~' | '/') as
        c ->
          Buffer.add_char b c
      | c -> Buffer.add_string b (Printf.sprintf "%%%02X" (Char.code c)))
    s;
  Buffer.contents b

(* The path of a request: the database's documents, its project and
   database ids checked already and encoded too, as the generated operations
   encode them (':' and '(' kept), then the path of a document or collection,
   encoded, then the method ([:runQuery]), not encoded. *)
let with_path ?verb db rel (op : _ G.op) =
  let verb = match verb with Some v -> ":" ^ v | None -> "" in
  let rel = if rel = "" then "" else "/" ^ encode_path rel in
  {
    op with
    G.path =
      Printf.sprintf "/v1/projects/%s/databases/%s/documents%s%s"
        (G.path_reserved db.project)
        (G.path_reserved db.database)
        rel verb;
  }

(* Values *)

type value =
  | Null
  | Bool of bool
  | Int of int64
  | Double of float
  | Timestamp of Ptime.t
  | String of string
  | Bytes of string
  | Reference of doc
  | Geo_point of { latitude : float; longitude : float }
  | Array of value list
  | Map of (string * value) list
  | Vector of float list

type fields = (string * value) list

let int n = Int (Int64.of_int n)
let float_eq a b = a = b || (Float.is_nan a && Float.is_nan b)
let sort_fields l = List.sort (fun (a, _) (b, _) -> String.compare a b) l

let rec equal_value a b =
  match (a, b) with
  | Double x, Double y -> float_eq x y
  | Timestamp x, Timestamp y -> Ptime.equal x y
  | Geo_point a, Geo_point b ->
      float_eq a.latitude b.latitude && float_eq a.longitude b.longitude
  | Array a, Array b ->
      List.length a = List.length b && List.for_all2 equal_value a b
  | Map a, Map b ->
      let a = sort_fields a and b = sort_fields b in
      List.length a = List.length b
      && List.for_all2 (fun (k, v) (l, w) -> k = l && equal_value v w) a b
  | Vector a, Vector b ->
      List.length a = List.length b && List.for_all2 float_eq a b
  | Reference a, Reference b -> equal_doc a b
  | (Null | Bool _ | Int _ | String _ | Bytes _), _ -> a = b
  | _ -> false

(* The shortest decimal that reads back the same. *)
let shortest f =
  if not (Float.is_finite f) then G.double_to_string f
  else
    let s = Printf.sprintf "%.15g" f in
    if float_of_string s = f then s
    else
      let s = Printf.sprintf "%.16g" f in
      if float_of_string s = f then s else Printf.sprintf "%.17g" f

let rec pp_value ppf = function
  | Null -> Format.pp_print_string ppf "null"
  | Bool b -> Format.pp_print_bool ppf b
  | Int i -> Format.fprintf ppf "%Ld" i
  | Double f -> Format.pp_print_string ppf (shortest f)
  | Timestamp t -> Ptime.pp_rfc3339 ~tz_offset_s:0 ~frac_s:6 () ppf t
  | String s -> Format.fprintf ppf "%S" s
  | Bytes s -> Format.fprintf ppf "b%S" s
  | Reference d -> Format.fprintf ppf "ref(%s)" (doc_path d)
  | Geo_point { latitude; longitude } ->
      Format.fprintf ppf "geo(%g, %g)" latitude longitude
  | Array l ->
      Format.fprintf ppf "[%a]"
        (Format.pp_print_list
           ~pp_sep:(fun ppf () -> Format.pp_print_string ppf ", ")
           pp_value)
        l
  | Map l ->
      Format.fprintf ppf "{%a}"
        (Format.pp_print_list
           ~pp_sep:(fun ppf () -> Format.pp_print_string ppf ", ")
           (fun ppf (k, v) -> Format.fprintf ppf "%s: %a" k pp_value v))
        l
  | Vector l ->
      Format.fprintf ppf "vector[%a]"
        (Format.pp_print_list
           ~pp_sep:(fun ppf () -> Format.pp_print_string ppf ", ")
           (fun ppf f -> Format.pp_print_string ppf (shortest f)))
        l

(* Firestore keeps microseconds ("any additional precision is rounded
   down", the Value reference): written so, read back equal. *)
let truncate_time t = Ptime.truncate ~frac_s:6 t
let raw t = V1.Value.make ~value_type:t ()

let rec value_to_raw = function
  | Null -> raw Null_value
  | Bool b -> raw (Boolean_value b)
  | Int i -> raw (Integer_value i)
  | Double f -> raw (Double_value f)
  | Timestamp t -> raw (Timestamp_value (truncate_time t))
  | String s -> raw (String_value s)
  | Bytes s -> raw (Bytes_value s)
  | Reference d -> raw (Reference_value (doc_name d))
  | Geo_point { latitude; longitude } ->
      raw (Geo_point_value (V1.Lat_lng.make ~latitude ~longitude ()))
  | Array l ->
      raw
        (Array_value (V1.Array_value.make ~values:(List.map value_to_raw l) ()))
  | Map l -> raw (Map_value (V1.Map_value.make ~fields:(fields_to_raw l) ()))
  | Vector l ->
      value_to_raw
        (Map
           [
             ("__type__", String "__vector__");
             ("value", Array (List.map (fun f -> Double f) l));
           ])

and fields_to_raw l =
  List.fold_left
    (fun m (k, v) ->
      if SM.mem k m then invalid "the key %S is given twice" k;
      SM.add k (value_to_raw v) m)
    SM.empty l

let ( let* ) = Result.bind

let rec value_of_raw (v : V1.Value.t) =
  match v.value_type with
  | None | Some Null_value -> Ok Null
  | Some (Boolean_value b) -> Ok (Bool b)
  | Some (Integer_value i) -> Ok (Int i)
  | Some (Double_value f) -> Ok (Double f)
  | Some (Timestamp_value t) -> Ok (Timestamp t)
  | Some (String_value s) -> Ok (String s)
  | Some (Bytes_value s) -> Ok (Bytes s)
  | Some (Reference_value n) ->
      let* d = doc_of_name n in
      Ok (Reference d)
  | Some (Geo_point_value { latitude; longitude }) ->
      Ok (Geo_point { latitude; longitude })
  | Some (Array_value a) ->
      let* l = values_of_raw a.values in
      Ok (Array l)
  | Some (Map_value m) -> (
      let* l = fields_of_raw m.fields in
      match l with
      | [ ("__type__", String "__vector__"); ("value", Array xs) ]
        when List.for_all (function Double _ -> true | _ -> false) xs ->
          Ok
            (Vector (List.map (function Double f -> f | _ -> assert false) xs))
      | l -> Ok (Map l))
  | Some
      ( Field_reference_value _ | Function_value _ | Pipeline_value _
      | Variable_reference_value _ ) ->
      Error "a pipeline's value (not a document's)"

and values_of_raw l =
  List.fold_right
    (fun v acc ->
      let* acc = acc in
      let* v = value_of_raw v in
      Ok (v :: acc))
    l (Ok [])

and fields_of_raw m =
  SM.fold
    (fun k v acc ->
      let* acc = acc in
      let* v = value_of_raw v in
      Ok ((k, v) :: acc))
    m (Ok [])
  |> Result.map List.rev

(* Field paths *)

module Field_path = struct
  type t = string list

  let check_name n =
    if n = "" then invalid "an empty field name"
    else if String.length n > 1500 then
      invalid "a field name longer than 1,500 bytes"
    else if not (String.is_valid_utf_8 n) then
      invalid "a field name that is not UTF-8"

  let v l =
    if l = [] then invalid "an empty field path";
    List.iter check_name l;
    l

  let simple n =
    n <> ""
    && (match n.[0] with 'a' .. 'z' | 'A' .. 'Z' | '_' -> true | _ -> false)
    && String.for_all
         (function
           | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true | _ -> false)
         n

  let quote n =
    if simple n then n
    else
      let b = Buffer.create (String.length n + 2) in
      Buffer.add_char b '`';
      String.iter
        (function
          | ('`' | '\\') as c ->
              Buffer.add_char b '\\';
              Buffer.add_char b c
          | c -> Buffer.add_char b c)
        n;
      Buffer.add_char b '`';
      Buffer.contents b

  let to_string l = String.concat "." (List.map quote l)

  let parse s =
    let n = String.length s in
    let err fmt = Printf.ksprintf (fun m -> Error m) fmt in
    (* Names, from position i; a name, then '.' or the end. *)
    let rec names i acc =
      if i >= n then err "%S is not a field path (it ends with .)" s
      else if s.[i] = '`' then quoted (i + 1) (Buffer.create 8) acc
      else
        let j = ref i in
        while !j < n && s.[!j] <> '.' do
          incr j
        done;
        let name = String.sub s i (!j - i) in
        if name = "" then err "%S is not a field path (an empty name)" s
        else if not (simple name) then
          err "%S is not a field path (%S is to be quoted with backticks)" s
            name
        else after !j (name :: acc)
    and quoted i b acc =
      if i >= n then err "%S is not a field path (an unclosed `)" s
      else
        match s.[i] with
        | '`' ->
            let name = Buffer.contents b in
            if name = "" then err "%S is not a field path (an empty name)" s
            else after (i + 1) (name :: acc)
        | '\\' ->
            if i + 1 >= n then err "%S is not a field path (a final \\)" s
            else (
              Buffer.add_char b s.[i + 1];
              quoted (i + 2) b acc)
        | c ->
            Buffer.add_char b c;
            quoted (i + 1) b acc
    and after i acc =
      if i >= n then Ok (List.rev acc)
      else if s.[i] = '.' then names (i + 1) acc
      else err "%S is not a field path (. expected at %d)" s i
    in
    if s = "" then err "an empty field path"
    else
      match names 0 [] with
      | Ok l -> (
          match v l with l -> Ok l | exception Invalid_argument m -> Error m)
      | Error _ as e -> e

  let of_string s =
    match parse s with
    | Ok p -> p
    | Error m -> invalid_arg ("Gcloud_firestore: " ^ m)

  let names l = l
  let document_id = [ "__name__" ]
  let equal = ( = )
  let compare = compare
  let pp ppf p = Format.pp_print_string ppf (to_string p)
  let ref_ p = V1.Field_reference.make ~field_path:(to_string p) ()

  let rec is_prefix a b =
    match (a, b) with
    | [], _ -> true
    | x :: a, y :: b -> x = y && is_prefix a b
    | _ :: _, [] -> false
end

let rec field fields = function
  | [] -> None
  | [ n ] -> List.assoc_opt n fields
  | n :: rest -> (
      match List.assoc_opt n fields with
      | Some (Map m) -> field m rest
      | _ -> None)

(* Documents *)

type document = {
  doc : doc;
  fields : fields;
  create_time : Ptime.t option;
  update_time : Ptime.t option;
}

let document_of_raw (d : V1.Document.t) =
  let* doc = doc_of_name d.name in
  let* fields = fields_of_raw d.fields in
  Ok { doc; fields; create_time = d.create_time; update_time = d.update_time }

module Decode = struct
  (* Decoders take the path of the value (for messages): "" at the top,
     then address, address.lines[2]... *)
  type 'a t = string -> value -> ('a, string) result
  type 'a fields = string -> (string * value) list -> ('a, string) result

  let err path fmt =
    Printf.ksprintf
      (fun m ->
        Error (if path = "" then m else Printf.sprintf "field %S: %s" path m))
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
  let bytes p = function Bytes s -> Ok s | v -> expected "bytes" p v

  let timestamp p = function
    | Timestamp t -> Ok t
    | v -> expected "a timestamp" p v

  let reference p = function
    | Reference d -> Ok d
    | v -> expected "a reference" p v

  let geo_point p = function
    | Geo_point { latitude; longitude } -> Ok (latitude, longitude)
    | v -> expected "a geo point" p v

  let vector p = function Vector l -> Ok l | v -> expected "a vector" p v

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

  let entries d p = function
    | Map l ->
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | (k, x) :: rest -> (
              match d (sub p k) x with
              | Ok v -> go ((k, v) :: acc) rest
              | Error _ as e -> e)
        in
        go [] l
    | v -> expected "a map" p v

  let record (f : 'a fields) p = function
    | Map l -> f p l
    | v -> expected "a map" p v

  let custom what f p v =
    match f v with Some x -> Ok x | None -> expected what p v

  let field name (d : 'a t) : 'a fields =
   fun p l ->
    match List.assoc_opt name l with
    | Some v -> d (sub p name) v
    | None -> err (sub p name) "absent"

  let field_opt name (d : 'a t) : 'a option fields =
   fun p l ->
    match List.assoc_opt name l with
    | None | Some Null -> Ok None
    | Some v -> Result.map Option.some (d (sub p name) v)

  let return x : 'a fields = fun _ _ -> Ok x
  let map f (d : 'a fields) : 'b fields = fun p l -> Result.map f (d p l)
  let ( let+ ) d f = map f d

  let ( and+ ) (a : 'a fields) (b : 'b fields) : ('a * 'b) fields =
   fun p l ->
    match a p l with
    | Error _ as e -> e
    | Ok x -> ( match b p l with Ok y -> Ok (x, y) | Error _ as e -> e)

  let fields (d : 'a fields) l = d "" l
  let document d (doc : document) = fields d doc.fields

  let document_exn d doc =
    match document d doc with Ok v -> v | Error m -> failwith m
end

(* Writes *)

type precondition = Exists of bool | Update_time of Ptime.t

type transform =
  | Server_timestamp
  | Increment of value
  | Maximum of value
  | Minimum of value
  | Array_union of value list
  | Array_remove of value list

type change = Set of value | Delete | Transform of transform
type merge = All | Fields of Field_path.t list

let precondition_raw = function
  | Exists b -> V1.Precondition.make ~condition_type:(Exists b) ()
  | Update_time t ->
      V1.Precondition.make ~condition_type:(Update_time (truncate_time t)) ()

let transform_raw (p, t) =
  let field_path = Field_path.to_string p in
  let array l = V1.Array_value.make ~values:(List.map value_to_raw l) () in
  let transform_type : V1.Field_transform.transform_type =
    match t with
    | Server_timestamp -> Set_to_server_value REQUEST_TIME
    | Increment v -> Increment (value_to_raw v)
    | Maximum v -> Maximum (value_to_raw v)
    | Minimum v -> Minimum (value_to_raw v)
    | Array_union l -> Append_missing_elements (array l)
    | Array_remove l -> Remove_all_from_array (array l)
  in
  V1.Field_transform.make ~field_path ~transform_type ()

(* Fields from (path, value) pairs: nested maps. *)
let rec insert fields path v =
  match path with
  | [] -> assert false
  | [ n ] -> (n, v) :: List.remove_assoc n fields
  | n :: rest ->
      let inner =
        match List.assoc_opt n fields with Some (Map m) -> m | _ -> []
      in
      (n, Map (insert inner rest v)) :: List.remove_assoc n fields

(* Sorted by name, in maps too. *)
let rec sort_deep fields =
  List.map
    (fun (k, v) -> (k, match v with Map m -> Map (sort_deep m) | v -> v))
    (sort_fields fields)

(* These fields only. *)
let project fields paths =
  sort_deep
    (List.fold_left
       (fun acc p ->
         match field fields p with Some v -> insert acc p v | None -> acc)
       [] paths)

(* The leaves of the data (non-empty maps are not leaves). *)
let rec leaves prefix fields =
  List.concat_map
    (fun (k, v) ->
      match v with
      | Map (_ :: _ as m) -> leaves (prefix @ [ k ]) m
      | _ -> [ prefix @ [ k ] ])
    fields

let check_paths what paths =
  let rec go = function
    | [] -> ()
    | p :: rest ->
        List.iter
          (fun q ->
            if Field_path.is_prefix p q || Field_path.is_prefix q p then
              invalid "%s: the field paths %s and %s overlap" what
                (Field_path.to_string p) (Field_path.to_string q))
          rest;
        go rest
  in
  go paths

module Write = struct
  type t = {
    target : doc;
    op : [ `Update of fields | `Delete ];
    mask : Field_path.t list option;
    transforms : (Field_path.t * transform) list;
    precondition : precondition option;
  }

  let check_fields fields = ignore (fields_to_raw fields : V1.Value.t SM.t)

  let create ?(transforms = []) target fields =
    check_fields fields;
    {
      target;
      op = `Update fields;
      mask = None;
      transforms;
      precondition = Some (Exists false);
    }

  let set ?merge ?(transforms = []) target fields =
    check_fields fields;
    let mask, fields =
      match merge with
      | None -> (None, fields)
      | Some All -> (Some (leaves [] fields), fields)
      | Some (Fields paths) ->
          check_paths "set ~merge" paths;
          ( Some paths,
            List.fold_left
              (fun acc p ->
                match field fields p with
                | Some v -> insert acc p v
                | None -> acc)
              [] paths )
    in
    { target; op = `Update fields; mask; transforms; precondition = None }

  let update ?(precondition = Exists true) target changes =
    if changes = [] then invalid "update: no field to change";
    check_paths "update" (List.map fst changes);
    let fields, mask, transforms =
      List.fold_left
        (fun (fields, mask, transforms) (p, c) ->
          match c with
          | Set v -> (insert fields p v, p :: mask, transforms)
          | Delete -> (fields, p :: mask, transforms)
          | Transform t -> (fields, mask, (p, t) :: transforms))
        ([], [], []) changes
    in
    check_fields fields;
    {
      target;
      op = `Update fields;
      mask = Some (List.rev mask);
      transforms = List.rev transforms;
      precondition = Some precondition;
    }

  let delete ?precondition target =
    { target; op = `Delete; mask = None; transforms = []; precondition }

  let doc w = w.target

  let to_raw w =
    let operation : V1.Write.operation =
      match w.op with
      | `Delete -> Delete (doc_name w.target)
      | `Update fields ->
          Update
            (V1.Document.make ~name:(doc_name w.target)
               ~fields:(fields_to_raw fields) ())
    in
    V1.Write.make
      ?current_document:(Option.map precondition_raw w.precondition)
      ~operation
      ?update_mask:
        (Option.map
           (fun m ->
             V1.Document_mask.make
               ~field_paths:(List.map Field_path.to_string m)
               ())
           w.mask)
      ~update_transforms:(List.map transform_raw w.transforms)
      ()
end

type write_result = {
  update_time : Ptime.t option;
  transform_results : value list;
}

(* Queries *)

module Filter = struct
  type t = V1.Filter.t

  let field_filter op p v : t =
    V1.Filter.make
      ~filter_type:
        (Field_filter
           (V1.Field_filter.make ~field:(Field_path.ref_ p) ~op
              ~value:(value_to_raw v) ()))
      ()

  let unary op p : t =
    V1.Filter.make
      ~filter_type:
        (Unary_filter (V1.Unary_filter.make ~field:(Field_path.ref_ p) ~op ()))
      ()

  let is_null = unary IS_NULL
  let is_not_null = unary IS_NOT_NULL
  let is_nan = unary IS_NAN
  let is_not_nan = unary IS_NOT_NAN

  let eq p = function
    | Null -> is_null p
    | Double f when Float.is_nan f -> is_nan p
    | v -> field_filter EQUAL p v

  let ne p = function
    | Null -> is_not_null p
    | Double f when Float.is_nan f -> is_not_nan p
    | v -> field_filter NOT_EQUAL p v

  let lt = field_filter LESS_THAN
  let le = field_filter LESS_THAN_OR_EQUAL
  let gt = field_filter GREATER_THAN
  let ge = field_filter GREATER_THAN_OR_EQUAL
  let array_contains = field_filter ARRAY_CONTAINS
  let array_contains_any p l = field_filter ARRAY_CONTAINS_ANY p (Array l)
  let in_ p l = field_filter IN p (Array l)
  let not_in p l = field_filter NOT_IN p (Array l)

  let composite op = function
    | [ f ] -> f
    | filters ->
        V1.Filter.make
          ~filter_type:
            (Composite_filter (V1.Composite_filter.make ~filters ~op ()))
          ()

  let and_ = composite AND
  let or_ = composite OR

  (* The fields of inequality filters (which complete the orders). *)
  let rec inequalities (f : t) =
    match f.filter_type with
    | Some (Field_filter { field = Some r; op; _ }) -> (
        match op with
        | LESS_THAN | LESS_THAN_OR_EQUAL | GREATER_THAN | GREATER_THAN_OR_EQUAL
        | NOT_EQUAL | NOT_IN ->
            [ Field_path.of_string r.field_path ]
        | _ -> [])
    | Some (Unary_filter { field = Some r; op = IS_NOT_NAN | IS_NOT_NULL }) ->
        [ Field_path.of_string r.field_path ]
    | Some (Composite_filter c) -> List.concat_map inequalities c.filters
    | _ -> []
end

type direction = Ascending | Descending

module Query = struct
  type cursor = { values : value list; before : bool }
  type position = Values of cursor | After_document of bool * document

  type t = {
    db : database;
    parent : doc option;
    collection_id : string;
    all_descendants : bool;
    filters : Filter.t list;
    orders : (Field_path.t * direction) list;
    select : Field_path.t list option;
    limit : int option;
    last : bool;  (** limit_to_last *)
    offset : int option;
    start : position option;
    end_ : position option;
  }

  let collection c =
    {
      db = c.c_db;
      parent = parent_doc c;
      collection_id = collection_id c;
      all_descendants = false;
      filters = [];
      orders = [];
      select = None;
      limit = None;
      last = false;
      offset = None;
      start = None;
      end_ = None;
    }

  let collection_group ?parent db id =
    check_id id;
    Option.iter
      (fun d ->
        if d.d_db <> db then invalid "collection_group: the parent's database")
      parent;
    {
      (collection { c_db = db; c_path = [ id ] }) with
      parent;
      all_descendants = true;
    }

  let where f q = { q with filters = q.filters @ [ f ] }

  let order_by ?(direction = Ascending) p q =
    { q with orders = q.orders @ [ (p, direction) ] }

  let select ps q = { q with select = Some ps }

  let limit n q =
    if n < 0 then invalid "limit %d" n;
    { q with limit = Some n; last = false }

  let limit_to_last n q =
    if n < 0 then invalid "limit_to_last %d" n;
    { q with limit = Some n; last = true }

  let offset n q =
    if n < 0 then invalid "offset %d" n;
    { q with offset = Some n }

  let start_at values q =
    { q with start = Some (Values { values; before = true }) }

  let start_after values q =
    { q with start = Some (Values { values; before = false }) }

  let end_at values q =
    { q with end_ = Some (Values { values; before = false }) }

  let end_before values q =
    { q with end_ = Some (Values { values; before = true }) }

  let start_after_document d q =
    { q with start = Some (After_document (false, d)) }

  let start_at_document d q = { q with start = Some (After_document (true, d)) }
  let end_at_document d q = { q with end_ = Some (After_document (false, d)) }

  let end_before_document d q =
    { q with end_ = Some (After_document (true, d)) }

  let parent q =
    match q.parent with None -> documents_root q.db | Some d -> doc_name d

  let rel q = match q.parent with None -> "" | Some d -> doc_path d
  let database q = q.db

  (* The orders as Firestore (Standard edition) completes them, from the
     StructuredQuery reference (orderBy): the orders given, then the fields
     of inequality filters not in them, in the lexicographic order of their
     paths, then __name__; the fields added with the last order's
     direction (ascending without order). *)
  let normalized_orders q =
    let dir =
      match List.rev q.orders with (_, d) :: _ -> d | [] -> Ascending
    in
    let missing =
      List.sort_uniq Field_path.compare
        (List.concat_map Filter.inequalities q.filters)
      |> List.filter (fun p ->
          p <> Field_path.document_id && not (List.mem_assoc p q.orders))
    in
    let orders = q.orders @ List.map (fun p -> (p, dir)) missing in
    if List.mem_assoc Field_path.document_id orders then orders
    else orders @ [ (Field_path.document_id, dir) ]

  let cursor_of q = function
    | Values c -> (c, q.orders)
    | After_document (before, d) ->
        let orders = normalized_orders q in
        let values =
          List.map
            (fun (p, _) ->
              if p = Field_path.document_id then Reference d.doc
              else
                match field d.fields p with
                | Some v -> v
                | None ->
                    invalid "a cursor: the document %s has no field %s"
                      (doc_path d.doc) (Field_path.to_string p))
            orders
        in
        ({ values; before }, orders)

  let flip = function Ascending -> Descending | Descending -> Ascending

  let to_raw q =
    let start = Option.map (cursor_of q) q.start
    and end_ = Option.map (cursor_of q) q.end_ in
    (* A document cursor needs the completed orders. *)
    let orders =
      match (start, end_) with
      | Some (_, o), _ when List.length o > List.length q.orders -> o
      | _, Some (_, o) when List.length o > List.length q.orders -> o
      | _ -> q.orders
    in
    let start = Option.map fst start and end_ = Option.map fst end_ in
    let orders, start, end_ =
      if not q.last then (orders, start, end_)
      else (
        if orders = [] then invalid "limit_to_last needs an order (order_by)";
        ( List.map (fun (p, d) -> (p, flip d)) orders,
          Option.map (fun (c : cursor) -> { c with before = not c.before }) end_,
          Option.map
            (fun (c : cursor) -> { c with before = not c.before })
            start ))
    in
    let cursor (c : cursor) =
      V1.Cursor.make ~before:c.before
        ~values:(List.map value_to_raw c.values)
        ()
    in
    V1.Structured_query.make
      ~from:
        [
          V1.Collection_selector.make ~collection_id:q.collection_id
            ~all_descendants:q.all_descendants ();
        ]
      ?where:(match q.filters with [] -> None | fs -> Some (Filter.and_ fs))
      ~order_by:
        (List.map
           (fun (p, d) ->
             V1.Order.make ~field:(Field_path.ref_ p)
               ~direction:
                 (match d with
                 | Ascending -> ASCENDING
                 | Descending -> DESCENDING)
               ())
           orders)
      ?select:
        (Option.map
           (fun ps ->
             (* No field: the name only (an empty projection is every
                field). *)
             let ps = if ps = [] then [ Field_path.document_id ] else ps in
             V1.Projection.make ~fields:(List.map Field_path.ref_ ps) ())
           q.select)
      ?limit:q.limit ?offset:q.offset ?start_at:(Option.map cursor start)
      ?end_at:(Option.map cursor end_) ()
end

type aggregation =
  | Count of int64 option
  | Sum of Field_path.t
  | Avg of Field_path.t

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

module type RUNNER = Gcloud_services_runner.RUNNER

type transaction_mode = Optimistic | Pessimistic

module type S = sig
  type 'a io
  type client

  val database : ?project:string -> ?database:string -> client -> database io

  val get :
    ?mask:Field_path.t list ->
    ?read_time:Ptime.t ->
    client ->
    doc ->
    document option io

  val exists : client -> doc -> bool io

  val get_all :
    ?mask:Field_path.t list ->
    ?read_time:Ptime.t ->
    client ->
    doc list ->
    (doc * document option) list io

  val fold_documents :
    ?page_size:int ->
    ?mask:Field_path.t list ->
    ?read_time:Ptime.t ->
    ?show_missing:bool ->
    client ->
    collection ->
    ('a -> document -> 'a io) ->
    'a ->
    'a io

  val list_documents_op :
    ?page_size:int ->
    ?mask:Field_path.t list ->
    ?read_time:Ptime.t ->
    ?show_missing:bool ->
    collection ->
    (V1.List_documents_response.t, V1.Document.t) G.Page.t G.op

  val fold_collection_ids :
    ?page_size:int ->
    ?read_time:Ptime.t ->
    client ->
    [ `Root of database | `Doc of doc ] ->
    ('a -> string -> 'a io) ->
    'a ->
    'a io

  val create :
    ?transforms:(Field_path.t * transform) list ->
    client ->
    doc ->
    fields ->
    write_result io

  val set :
    ?merge:merge ->
    ?transforms:(Field_path.t * transform) list ->
    client ->
    doc ->
    fields ->
    write_result io

  val update :
    ?precondition:precondition ->
    client ->
    doc ->
    (Field_path.t * change) list ->
    write_result io

  val delete : ?precondition:precondition -> client -> doc -> unit io

  val commit :
    client -> database -> Write.t list -> (Ptime.t * write_result list) io

  val batch_write :
    client ->
    database ->
    Write.t list ->
    (write_result, G.api_error) result list io

  val run_query : ?read_time:Ptime.t -> client -> Query.t -> document list io

  val fold_query :
    ?page_size:int ->
    ?read_time:Ptime.t ->
    client ->
    Query.t ->
    ('a -> document -> 'a io) ->
    'a ->
    'a io

  val aggregate :
    ?read_time:Ptime.t ->
    client ->
    Query.t ->
    (string * aggregation) list ->
    (string * value) list io

  val count :
    ?up_to:int64 -> ?read_time:Ptime.t -> client -> Query.t -> int64 io

  type transaction

  val run_transaction :
    ?max_attempts:int ->
    ?backoff:G.Operation.backoff ->
    ?mode:transaction_mode ->
    client ->
    database ->
    (transaction -> 'a io) ->
    'a io

  val run_read_only :
    ?read_time:Ptime.t -> client -> database -> (transaction -> 'a io) -> 'a io

  module Tx : sig
    val get :
      ?mask:Field_path.t list -> transaction -> doc -> document option io

    val get_all :
      ?mask:Field_path.t list ->
      transaction ->
      doc list ->
      (doc * document option) list io

    val run_query : transaction -> Query.t -> document list io

    val aggregate :
      transaction ->
      Query.t ->
      (string * aggregation) list ->
      (string * value) list io

    val write : transaction -> Write.t -> unit

    val create :
      ?transforms:(Field_path.t * transform) list ->
      transaction ->
      doc ->
      fields ->
      unit

    val set :
      ?merge:merge ->
      ?transforms:(Field_path.t * transform) list ->
      transaction ->
      doc ->
      fields ->
      unit

    val update :
      ?precondition:precondition ->
      transaction ->
      doc ->
      (Field_path.t * change) list ->
      unit

    val delete : ?precondition:precondition -> transaction -> doc -> unit
    val id : transaction -> string
  end
end

module Make (R : RUNNER) = struct
  type 'a io = 'a R.io
  type client = R.client

  module D = V1.Projects.Databases.Documents
  module H = G.Helpers (R)
  module T = Gcloud_services_runner.Transaction (R)

  let ( let* ) = R.bind
  let guard f = match f () with v -> R.return v | exception e -> R.fail e

  let database ?project ?database:d client =
    let* p =
      match project with
      | Some p -> R.return (Some p)
      | None -> R.default_project client
    in
    match p with
    | None ->
        R.fail
          (Invalid_argument
             "Gcloud_firestore: no project given, and the client knows none")
    | Some p -> guard (fun () -> database ?database:d p)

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

  (* A server stream's answer: a JSON array of responses, one of which may
     be an error object (after some results: the error comes with a 200);
     decoded here rather than by the generated list codec, which would read
     {"error": ...} as an empty response. *)
  let run_stream ?(idempotent = true) client (op : 'a list G.op)
      (codec : 'a Jsont.t) =
    let* l =
      R.run ~idempotent client
        { op with G.response = G.Json (Jsont.list Jsont.json) }
    in
    (* An element with an [error] member ends the stream with that error,
       even one not read strictly (not skipped as an empty message). *)
    let has_error = function
      | Jsont.Object (m, _) -> List.exists (fun ((n, _), _) -> n = "error") m
      | _ -> false
    in
    let rec go acc = function
      | [] -> R.return (List.rev acc)
      | j :: _ when has_error j -> (
          match Jsont.Json.decode' G.api_error_jsont j with
          | Ok e -> R.fail (G.Error (Api e))
          | Error e ->
              R.fail
                (unexpected
                   ("an error in the stream, not read: " ^ G.json_error e)))
      | j :: rest -> (
          match Jsont.Json.decode' codec j with
          | Ok v -> go (v :: acc) rest
          | Error e -> R.fail (unexpected (G.json_error e)))
    in
    go [] l

  let mask_raw = function
    | None -> None
    | Some ps ->
        Some
          (V1.Document_mask.make
             ~field_paths:(List.map Field_path.to_string ps)
             ())

  let same_db what db docs =
    List.iter
      (fun d ->
        if d.d_db <> db then
          invalid "%s: %s is not in database %s" what (doc_path d)
            (database_name db))
      docs

  (* batchGet, in the order asked. *)
  let batch_get ?mask ?consistency_selector client docs =
    match docs with
    | [] -> R.return []
    | d0 :: _ ->
        let* () = guard (fun () -> same_db "get_all" d0.d_db docs) in
        let names = List.sort_uniq String.compare (List.map doc_name docs) in
        let op =
          D.batch_get ~database:(database_name d0.d_db)
            ~body:
              (V1.Batch_get_documents_request.make ~documents:names
                 ?mask:(mask_raw mask) ?consistency_selector ())
            ()
        in
        let* rs = run_stream client op V1.Batch_get_documents_response.jsont in
        (* By path: the names given back may not be written as sent (a
           project number for its id). *)
        let* found =
          of_result
            (all_ok
               (List.filter_map
                  (fun (r : V1.Batch_get_documents_response.t) ->
                    match r.result with
                    | Some (Found d) ->
                        Some
                          (Result.map
                             (fun x -> (doc_path x.doc, Some x))
                             (document_of_raw d))
                    | Some (Missing n) ->
                        Some
                          (Result.map
                             (fun d -> (doc_path d, None))
                             (doc_of_name n))
                    | None -> None)
                  rs))
        in
        let rec answers acc = function
          | [] -> R.return (List.rev acc)
          | d :: rest -> (
              match List.assoc_opt (doc_path d) found with
              | Some x -> answers ((d, x) :: acc) rest
              | None ->
                  R.fail (unexpected ("batchGet: no answer for " ^ doc_name d)))
        in
        answers [] docs

  let get_all ?mask ?read_time client docs =
    batch_get ?mask
      ?consistency_selector:
        (Option.map
           (fun t -> V1.Batch_get_documents_request.Read_time (truncate_time t))
           read_time)
      client docs

  let get ?mask ?read_time client d =
    let* l = get_all ?mask ?read_time client [ d ] in
    match l with [ (_, r) ] -> R.return r | _ -> R.return None

  let exists client d =
    let* r = get ~mask:[] client d in
    R.return (r <> None)

  let list_documents_op ?page_size ?mask ?read_time ?show_missing c =
    let parent =
      match parent_doc c with
      | None -> documents_root c.c_db
      | Some d -> doc_name d
    in
    let collection_id = collection_id c in
    D.list ~parent ~collection_id ?page_size
      ?mask_field_paths:(Option.map (List.map Field_path.to_string) mask)
      ?read_time:(Option.map truncate_time read_time)
      ?show_missing ()
    |> with_path c.c_db (collection_path c)

  let each f acc l =
    let rec go acc = function
      | [] -> R.return acc
      | x :: l ->
          let* acc = f acc x in
          go acc l
    in
    go acc l

  let fold_documents ?page_size ?mask ?read_time ?show_missing client c f acc =
    let* op =
      guard (fun () ->
          list_documents_op ?page_size ?mask ?read_time ?show_missing c)
    in
    H.fold_pages client
      (fun acc (p : _ G.Page.t) ->
        let* docs = of_result (all_ok (List.map document_of_raw p.items)) in
        each f acc docs)
      acc op

  let fold_collection_ids ?page_size ?read_time client parent f acc =
    let db, rel, parent =
      match parent with
      | `Root db -> (db, "", documents_root db)
      | `Doc d -> (d.d_db, doc_path d, doc_name d)
    in
    let op =
      D.list_collection_ids ~parent
        ~body:
          (V1.List_collection_ids_request.make ?page_size
             ?read_time:(Option.map truncate_time read_time)
             ())
        ()
      |> with_path ~verb:"listCollectionIds" db rel
    in
    H.fold_pages client
      (fun acc (p : _ G.Page.t) -> each f acc p.items)
      acc
      { op with idempotent = Some true }

  let write_result (r : V1.Write_result.t) =
    Result.map
      (fun transform_results ->
        { update_time = r.update_time; transform_results })
      (values_of_raw r.transform_results)

  let commit_raw ?transaction client db writes =
    let* writes =
      guard (fun () ->
          same_db "commit" db (List.map Write.doc writes);
          List.map Write.to_raw writes)
    in
    let* (r : V1.Commit_response.t) =
      R.run client
        (D.commit ~database:(database_name db)
           ~body:(V1.Commit_request.make ?transaction ~writes ())
           ())
    in
    let* results = of_result (all_ok (List.map write_result r.write_results)) in
    let time = match r.commit_time with Some t -> t | None -> Ptime.epoch in
    R.return (time, results)

  let commit client db writes = commit_raw client db writes

  let one client w =
    let* _, results = commit client (doc_database (Write.doc w)) [ w ] in
    match results with
    | [ r ] -> R.return r
    | _ -> R.fail (unexpected "commit: not one result for one write")

  let create ?transforms client d fields =
    let* w = guard (fun () -> Write.create ?transforms d fields) in
    one client w

  let set ?merge ?transforms client d fields =
    let* w = guard (fun () -> Write.set ?merge ?transforms d fields) in
    one client w

  let update ?precondition client d changes =
    let* w = guard (fun () -> Write.update ?precondition d changes) in
    one client w

  let delete ?precondition client d =
    let* _ = one client (Write.delete ?precondition d) in
    R.return ()

  let batch_write client db writes =
    let* raws =
      guard (fun () ->
          same_db "batch_write" db (List.map Write.doc writes);
          List.map Write.to_raw writes)
    in
    let* (r : V1.Batch_write_response.t) =
      R.run client
        (D.batch_write ~database:(database_name db)
           ~body:(V1.Batch_write_request.make ~writes:raws ())
           ())
    in
    (* One status and one result per write (the i-th for the i-th write),
       or the answer is not read: a write without either is not a success. *)
    let n = List.length writes in
    if List.length r.status <> n || List.length r.write_results <> n then
      R.fail
        (unexpected
           (Printf.sprintf
              "batch_write: %d writes, %d statuses and %d results answered" n
              (List.length r.status)
              (List.length r.write_results)))
    else
      of_result
        (all_ok
           (List.map2
              (fun (s : V1.Status.t) w ->
                if s.code <> 0 then
                  Ok
                    (Error
                       (G.of_status
                          (Jsont.Json.encode V1.Status.jsont s |> Result.get_ok)))
                else Result.map Result.ok (write_result w))
              r.status r.write_results))

  (* Queries *)

  type consistency = Read_time of Ptime.t | Transaction of string

  let run_query_raw ?consistency client q =
    let* sq = guard (fun () -> Query.to_raw q) in
    let parent = Query.parent q in
    let op =
      D.run_query ~parent
        ~body:
          (V1.Run_query_request.make ~structured_query:sq
             ?consistency_selector:
               (Option.map
                  (function
                    | Read_time t ->
                        V1.Run_query_request.Read_time (truncate_time t)
                    | Transaction t -> Transaction t)
                  consistency)
             ())
        ()
      |> with_path ~verb:"runQuery" q.Query.db (Query.rel q)
    in
    let* rs = run_stream client op V1.Run_query_response.jsont in
    let* docs =
      of_result
        (all_ok
           (List.filter_map
              (fun (r : V1.Run_query_response.t) ->
                Option.map document_of_raw r.document)
              rs))
    in
    R.return (if q.Query.last then List.rev docs else docs)

  let run_query ?read_time client q =
    run_query_raw
      ?consistency:(Option.map (fun t -> Read_time t) read_time)
      client q

  let fold_query ?(page_size = 500) ?read_time client q f acc =
    if q.Query.last then
      R.fail (Invalid_argument "Gcloud_firestore.fold_query: limit_to_last")
    else if page_size <= 0 then
      R.fail (Invalid_argument "Gcloud_firestore.fold_query: page_size")
    else
      (* A projection gets the fields of the orders too, for the cursors
         (taken away from the documents given to [f]). *)
      let q, strip =
        match q.select with
        | None -> (q, Fun.id)
        | Some ps -> (
            let extra =
              List.filter
                (fun (o, _) ->
                  o <> Field_path.document_id
                  && not (List.exists (fun p -> Field_path.is_prefix p o) ps))
                (Query.normalized_orders q)
              |> List.map fst
            in
            match extra with
            | [] -> (q, Fun.id)
            | extra ->
                ( { q with select = Some (ps @ extra) },
                  fun (d : document) -> { d with fields = project d.fields ps }
                ))
      in
      (* The completed orders from the first page on: the next pages start
         after a document by them. *)
      let q = { q with orders = Query.normalized_orders q } in
      let rec page q remaining acc =
        let n =
          match remaining with Some r -> min r page_size | None -> page_size
        in
        let* docs = run_query ?read_time client (Query.limit n q) in
        let* acc = each f acc (List.map strip docs) in
        let got = List.length docs in
        let remaining = Option.map (fun r -> r - got) remaining in
        match (List.rev docs, remaining) with
        | _, Some 0 -> R.return acc
        | last :: _, _ when got = n ->
            (* The offset is consumed by the first page. *)
            page
              { (Query.start_after_document last q) with offset = None }
              remaining acc
        | _ -> R.return acc
      in
      page q q.limit acc

  let aggregation_raw (alias, a) =
    let operator : V1.Aggregation.operator =
      match a with
      | Count up_to -> Count (V1.Count.make ?up_to ())
      | Sum p -> Sum (V1.Sum.make ~field:(Field_path.ref_ p) ())
      | Avg p -> Avg (V1.Avg.make ~field:(Field_path.ref_ p) ())
    in
    V1.Aggregation.make ~alias ~operator ()

  let aggregate_raw ?consistency client q aggs =
    let* sq = guard (fun () -> Query.to_raw q) in
    let parent = Query.parent q in
    let op =
      D.run_aggregation_query ~parent
        ~body:
          (V1.Run_aggregation_query_request.make
             ~structured_aggregation_query:
               (V1.Structured_aggregation_query.make
                  ~aggregations:(List.map aggregation_raw aggs)
                  ~structured_query:sq ())
             ?consistency_selector:
               (Option.map
                  (function
                    | Read_time t ->
                        V1.Run_aggregation_query_request.Read_time
                          (truncate_time t)
                    | Transaction t -> Transaction t)
                  consistency)
             ())
        ()
      |> with_path ~verb:"runAggregationQuery" q.Query.db (Query.rel q)
    in
    let* rs = run_stream client op V1.Run_aggregation_query_response.jsont in
    match
      List.filter_map
        (fun (r : V1.Run_aggregation_query_response.t) -> r.result)
        rs
    with
    | r :: _ ->
        let* l = of_result (fields_of_raw r.aggregate_fields) in
        (* In the order asked. *)
        R.return
          (List.map
             (fun (alias, _) ->
               (alias, Option.value ~default:Null (List.assoc_opt alias l)))
             aggs)
    | [] -> R.fail (unexpected "runAggregationQuery: no result")

  let aggregate ?read_time client q aggs =
    aggregate_raw
      ?consistency:(Option.map (fun t -> Read_time t) read_time)
      client q aggs

  let count ?up_to ?read_time client q =
    let* r = aggregate ?read_time client q [ ("count", Count up_to) ] in
    match r with
    | [ (_, Int n) ] -> R.return n
    | _ -> R.fail (unexpected "count: not an integer")

  (* Transactions *)

  type transaction = {
    client : client;
    db : database;
    id : string;
    read_only : bool;
    mutable writes : Write.t list;  (** In reverse order. *)
    mutable finished : bool;
        (** Set once [f] has returned or failed, before the commit or the
            rollback: the handle is no longer usable. *)
  }

  let begin_ client db options =
    let* (r : V1.Begin_transaction_response.t) =
      R.run ~idempotent:true client
        (D.begin_transaction ~database:(database_name db)
           ~body:(V1.Begin_transaction_request.make ~options ())
           ())
    in
    R.return r.transaction

  (* Best effort (a transaction not rolled back expires; its failure is
     ignored); bounded, as it runs protected from cancellation: one attempt
     (no retry, not even after a 429), at most 10 s. *)
  let rollback client db id =
    let* _ =
      R.run ~timeout:10. ~retry:G.Retry.none ~idempotent:true client
        (D.rollback ~database:(database_name db)
           ~body:(V1.Rollback_request.make ~transaction:id ())
           ())
    in
    R.return ()

  (* One attempt: begin, [f], commit; rolled back after any failure.
     [began] is told the transaction's id. *)
  let attempt ~began ~read_only client db options f =
    T.attempt
      ~begin_:(fun () -> begin_ client db options)
      ~began ~rollback:(rollback client db)
      (fun id ->
        let t = { client; db; id; read_only; writes = []; finished = false } in
        let* v =
          R.on_failure
            (fun () -> f t)
            (fun _ ->
              t.finished <- true;
              R.return ())
        in
        t.finished <- true;
        let* _ = commit_raw ~transaction:id client db (List.rev t.writes) in
        R.return v)

  let run_transaction ?(max_attempts = 5)
      ?(backoff = Gcloud_services_runner.default_backoff) ?mode client db f =
    let concurrency_mode : V1.Read_write_concurrency_mode.t option =
      match mode with
      | None -> None
      | Some Optimistic -> Some OPTIMISTIC
      | Some Pessimistic -> Some PESSIMISTIC
    in
    let options retry_transaction =
      V1.Transaction_options.make
        ~mode:
          (Read_write
             (V1.Read_write.make ?concurrency_mode ?retry_transaction ()))
        ()
    in
    (* [previous]: the id of the last transaction begun, which the next one
       names (Go's client does the same). *)
    T.run ~name:"Gcloud_firestore.run_transaction" ~max_attempts ~backoff
      ~retry:is_aborted client (fun ~previous ~began ->
        attempt ~began ~read_only:false client db (options previous) f)

  let run_read_only ?read_time client db f =
    let options =
      V1.Transaction_options.make
        ~mode:
          (Read_only
             (V1.Read_only.make
                ?read_time:(Option.map truncate_time read_time)
                ()))
        ()
    in
    attempt ~began:ignore ~read_only:true client db options f

  module Tx = struct
    let live t =
      if t.finished then
        invalid_arg "Gcloud_firestore.Tx: the transaction has ended"

    let reading t =
      live t;
      if t.writes <> [] then
        invalid_arg
          "Gcloud_firestore.Tx: a read after a write (a transaction reads \
           first, then writes)"

    let get_all ?mask t docs =
      let* () = guard (fun () -> reading t) in
      batch_get ?mask ~consistency_selector:(Transaction t.id) t.client docs

    let get ?mask t d =
      let* l = get_all ?mask t [ d ] in
      match l with [ (_, r) ] -> R.return r | _ -> R.return None

    let run_query t q =
      let* () = guard (fun () -> reading t) in
      run_query_raw ~consistency:(Transaction t.id) t.client q

    let aggregate t q aggs =
      let* () = guard (fun () -> reading t) in
      aggregate_raw ~consistency:(Transaction t.id) t.client q aggs

    let write t w =
      live t;
      if t.read_only then
        invalid_arg "Gcloud_firestore.Tx: a write in a read-only transaction";
      same_db "Tx.write" t.db [ Write.doc w ];
      ignore (Write.to_raw w : V1.Write.t);
      t.writes <- w :: t.writes

    let create ?transforms t d fields =
      write t (Write.create ?transforms d fields)

    let set ?merge ?transforms t d fields =
      write t (Write.set ?merge ?transforms d fields)

    let update ?precondition t d changes =
      write t (Write.update ?precondition d changes)

    let delete ?precondition t d = write t (Write.delete ?precondition d)

    let id t =
      live t;
      t.id
  end
end

(* An in-memory Firestore behind Fake_api: documents with their history
   (reads at a past time), commits with preconditions, masks and
   transforms, batchWrite, structured queries (filters, orders, cursors,
   offset, limit, projections, collection groups) and their aggregations,
   listDocuments and listCollectionIds in pages, transactions (optimistic:
   ABORTED at commit after a conflicting write; pessimistic: a write to a
   document a transaction read is ABORTED), and faults to inject.

   Paths are read as Firestore reads them (checked live): a final ":verb"
   of the raw path is a method, a '+' is a space, then %XX are decoded.

   Times are a logical clock: second N after 2023-11-14T22:13:20Z, one per
   commit. Documents' values are Gcloud_firestore's (its conversions are
   tested on their own). *)

module V1 = Gcloud_firestore_v1
module Fs = Gcloud_firestore
module F = Fake_api
module SM = Gcloud_runtime.String_map

type version = {
  time : int;
  state : (Fs.fields * int) option;  (** Fields, create time; [None]: deleted. *)
}

type tx = {
  read_only : bool;
  read_at : int option;  (** A read-only transaction's read time. *)
  optimistic : bool;
  mutable reads : (string * int) list;
      (** Paths read and the time of the version read (0: absent). *)
}

type fault =
  | Respond of F.response  (** Answer this instead. *)
  | Apply_then of F.response  (** Do the request, then answer this. *)
  | Error_after_first of string
      (** A stream: its first element, then this error object (200). *)

type t = {
  project : string;
  database : string;
  docs : (string, version list) Hashtbl.t;  (** Newest first. *)
  mutable now : int;
  txs : (string, tx) Hashtbl.t;
  mutable next_tx : int;
  mutable faults : (string * fault) list;
  mutable log : string list;  (** Transaction events, newest first. *)
  default_optimistic : bool;
}

let create ?(optimistic = false) ?(project = "p") ?(database = "(default)") () =
  {
    project;
    database;
    docs = Hashtbl.create 17;
    now = 1;
    txs = Hashtbl.create 7;
    next_tx = 1;
    faults = [];
    log = [];
    default_optimistic = optimistic;
  }

let fault t verb f = t.faults <- t.faults @ [ (verb, f) ]
let log t = List.rev t.log
let clear_log t = t.log <- []
let base = 1_700_000_000
let time n = Option.get (Ptime.of_float_s (float (base + n)))

let time_of p =
  let s = Ptime.to_float_s p in
  int_of_float (Float.round s) - base

let encode c v =
  match Jsont_bytesrw.encode_string c v with Ok s -> s | Error e -> failwith e

let decode c s =
  match Jsont_bytesrw.decode_string c s with Ok v -> v | Error e -> failwith e

let error_json code message status =
  Printf.sprintf {|{"error":{"code":%d,"message":%S,"status":"%s"}}|} code
    message status

let error code message status =
  F.json ~status:code (error_json code message status)

(* Fields at paths (through maps). *)
module Fake_paths = struct
  let rec set (fields : Fs.fields) path v : Fs.fields =
    match path with
    | [] -> fields
    | [ n ] -> (n, v) :: List.remove_assoc n fields
    | n :: rest ->
        let inner =
          match List.assoc_opt n fields with Some (Fs.Map m) -> m | _ -> []
        in
        (n, Fs.Map (set inner rest v)) :: List.remove_assoc n fields

  let rec remove (fields : Fs.fields) path : Fs.fields =
    match path with
    | [] -> fields
    | [ n ] -> List.remove_assoc n fields
    | n :: rest -> (
        match List.assoc_opt n fields with
        | Some (Fs.Map m) ->
            (n, Fs.Map (remove m rest)) :: List.remove_assoc n fields
        | _ -> fields)

  let rec sort (fields : Fs.fields) : Fs.fields =
    List.sort
      (fun (a, _) (b, _) -> String.compare a b)
      (List.map
         (fun (k, v) ->
           (k, match v with Fs.Map m -> Fs.Map (sort m) | v -> v))
         fields)
end

exception Fail of F.response

let fail code message status = raise (Fail (error code message status))

let root t =
  Printf.sprintf "projects/%s/databases/%s/documents" t.project t.database

(* A document's path from its name. *)
let rel t name =
  let r = root t in
  if String.starts_with ~prefix:(r ^ "/") name then
    String.sub name
      (String.length r + 1)
      (String.length name - String.length r - 1)
  else fail 400 ("not a document of this database: " ^ name) "INVALID_ARGUMENT"

let name t path = root t ^ "/" ^ path

(* The state at a time (now by default). *)
let state ?at t path =
  match Hashtbl.find_opt t.docs path with
  | None -> None
  | Some vs -> (
      let at = Option.value ~default:t.now at in
      match List.find_opt (fun v -> v.time <= at) vs with
      | Some { state = Some s; time } -> Some (s, time)
      | _ -> None)

let version_time t path =
  match Hashtbl.find_opt t.docs path with Some (v :: _) -> v.time | _ -> 0

(* Documents *)

let doc_raw ?mask t path ((fields, created), updated) =
  let fields =
    match mask with
    | None -> fields
    | Some paths ->
        List.fold_left
          (fun acc p ->
            match Fs.field fields p with
            | None -> acc
            | Some v -> Fake_paths.set acc (Fs.Field_path.names p) v)
          [] paths
  in
  V1.Document.make ~name:(name t path)
    ~fields:
      (List.fold_left
         (fun m (k, v) -> SM.add k (Fs.value_to_raw v) m)
         SM.empty fields)
    ~create_time:(time created) ~update_time:(time updated) ()

let field_path s =
  match Fs.Field_path.parse s with
  | Ok p -> p
  | Error m -> fail 400 m "INVALID_ARGUMENT"

let mask_of (m : V1.Document_mask.t option) =
  Option.map
    (fun (m : V1.Document_mask.t) -> List.map field_path m.field_paths)
    m

(* Transactions *)

let tx t id =
  match Hashtbl.find_opt t.txs id with
  | Some x -> x
  | None -> fail 400 "Transaction is invalid or has expired." "INVALID_ARGUMENT"

let record_read x path time =
  if not (List.mem_assoc path x.reads) then x.reads <- (path, time) :: x.reads

(* A path is locked by a pessimistic transaction other than [except]. *)
let locked t ?except path =
  Hashtbl.fold
    (fun id x acc ->
      acc
      || Some id <> except && (not x.optimistic) && (not x.read_only)
         && List.mem_assoc path x.reads)
    t.txs false

(* Reads: the time to read at, and the transaction reading, if any. *)
let read_at t ~transaction ~read_time =
  match (transaction, read_time) with
  | Some id, _ ->
      let x = tx t id in
      (x.read_at, Some x)
  | None, Some p -> (Some (time_of p), None)
  | None, None -> (None, None)

let read t ?at ?x path =
  let s = state ?at t path in
  Option.iter
    (fun x ->
      record_read x path (match s with Some (_, tm) -> tm | None -> 0))
    x;
  s

(* Values: Firestore's order of types, then of values. *)

let rank : Fs.value -> int = function
  | Null -> 0
  | Bool _ -> 1
  | Double f when Float.is_nan f -> 2
  | Int _ | Double _ -> 3
  | Timestamp _ -> 4
  | String _ -> 5
  | Bytes _ -> 6
  | Reference _ -> 7
  | Geo_point _ -> 8
  | Array _ -> 9
  | Vector _ -> 10
  | Map _ -> 11

let num : Fs.value -> float = function
  | Int i -> Int64.to_float i
  | Double f -> f
  | _ -> assert false

let rec compare_value (a : Fs.value) (b : Fs.value) =
  match compare (rank a) (rank b) with
  | 0 -> (
      match (a, b) with
      | Int x, Int y -> Int64.compare x y
      | (Int _ | Double _), (Int _ | Double _) -> Float.compare (num a) (num b)
      | Bool x, Bool y -> Bool.compare x y
      | Timestamp x, Timestamp y -> Ptime.compare x y
      | String x, String y | Bytes x, Bytes y -> String.compare x y
      | Reference x, Reference y ->
          compare
            (String.split_on_char '/' (Fs.doc_path x))
            (String.split_on_char '/' (Fs.doc_path y))
      | Geo_point x, Geo_point y ->
          compare (x.latitude, x.longitude) (y.latitude, y.longitude)
      | Array x, Array y -> compare_list x y
      | Vector x, Vector y -> (
          match compare (List.length x) (List.length y) with
          | 0 -> compare x y
          | c -> c)
      | Map x, Map y ->
          let sort = List.sort (fun (k, _) (l, _) -> String.compare k l) in
          let rec go x y =
            match (x, y) with
            | [], [] -> 0
            | [], _ -> -1
            | _, [] -> 1
            | (k, v) :: x, (l, w) :: y -> (
                match String.compare k l with
                | 0 -> ( match compare_value v w with 0 -> go x y | c -> c)
                | c -> c)
          in
          go (sort x) (sort y)
      | _ -> 0)
  | c -> c

and compare_list x y =
  match (x, y) with
  | [], [] -> 0
  | [], _ -> -1
  | _, [] -> 1
  | v :: x, w :: y -> (
      match compare_value v w with 0 -> compare_list x y | c -> c)

let equal_value a b = compare_value a b = 0 && not (rank a = 2 || rank b = 2)

(* Queries *)

type qdoc = { path : string; fields : Fs.fields; created : int; updated : int }

let value_raw v =
  match Fs.value_of_raw v with
  | Ok v -> v
  | Error m -> fail 400 m "INVALID_ARGUMENT"

(* References compare by path. *)
let any_db = Fs.database "p"

let get_field d p =
  if Fs.Field_path.equal p Fs.Field_path.document_id then
    Some (Fs.Reference (Fs.doc_of_path any_db d.path))
  else Fs.field d.fields p

let ref_path (r : V1.Field_reference.t option) =
  match r with
  | Some r -> field_path r.field_path
  | None -> fail 400 "no field" "INVALID_ARGUMENT"

let rec matches d (f : V1.Filter.t) =
  match f.filter_type with
  | None -> true
  | Some (Composite_filter c) -> (
      match c.op with
      | OR -> List.exists (matches d) c.filters
      | _ -> List.for_all (matches d) c.filters)
  | Some (Unary_filter u) -> (
      let v = get_field d (ref_path u.field) in
      match (u.op, v) with
      | IS_NULL, Some Null -> true
      | IS_NAN, Some (Double f) -> Float.is_nan f
      | IS_NOT_NULL, Some v -> v <> Null
      | IS_NOT_NAN, Some v -> rank v <> 2
      | _ -> false)
  | Some (Field_filter ff) -> (
      let x = value_raw (Option.get ff.value) in
      match get_field d (ref_path ff.field) with
      | None -> false
      | Some v -> (
          let same_kind = rank v = rank x in
          let c () = compare_value v x in
          let elements = function Fs.Array l -> l | _ -> [] in
          match ff.op with
          | EQUAL -> equal_value v x
          | NOT_EQUAL -> not (equal_value v x)
          | LESS_THAN -> same_kind && c () < 0
          | LESS_THAN_OR_EQUAL -> same_kind && c () <= 0
          | GREATER_THAN -> same_kind && c () > 0
          | GREATER_THAN_OR_EQUAL -> same_kind && c () >= 0
          | ARRAY_CONTAINS -> List.exists (equal_value x) (elements v)
          | ARRAY_CONTAINS_ANY ->
              List.exists
                (fun e -> List.exists (equal_value e) (elements x))
                (elements v)
          | IN -> List.exists (equal_value v) (elements x)
          | NOT_IN ->
              v <> Null && not (List.exists (equal_value v) (elements x))
          | _ -> fail 400 "operator" "INVALID_ARGUMENT"))

let rec inequality_fields (f : V1.Filter.t) =
  match f.filter_type with
  | Some
      (Field_filter
         {
           op =
             ( LESS_THAN | LESS_THAN_OR_EQUAL | GREATER_THAN
             | GREATER_THAN_OR_EQUAL | NOT_EQUAL | NOT_IN );
           field;
           _;
         }) ->
      [ ref_path field ]
  | Some (Unary_filter { op = IS_NOT_NULL | IS_NOT_NAN; field }) ->
      [ ref_path field ]
  | Some (Composite_filter c) -> List.concat_map inequality_fields c.filters
  | _ -> []

(* The query's orders, completed as Firestore's Standard edition does. *)
let orders (q : V1.Structured_query.t) =
  let given =
    List.map
      (fun (o : V1.Order.t) -> (ref_path o.field, o.direction = DESCENDING))
      q.order_by
  in
  let ineq =
    match q.where with
    | None -> []
    | Some w -> List.sort_uniq Fs.Field_path.compare (inequality_fields w)
  in
  let last = match List.rev given with (_, d) :: _ -> d | [] -> false in
  let missing =
    List.filter
      (fun p ->
        (not (Fs.Field_path.equal p Fs.Field_path.document_id))
        && not (List.exists (fun (q, _) -> Fs.Field_path.equal p q) given))
      ineq
  in
  let o = given @ List.map (fun p -> (p, last)) missing in
  if
    List.exists
      (fun (p, _) -> Fs.Field_path.equal p Fs.Field_path.document_id)
      o
  then o
  else o @ [ (Fs.Field_path.document_id, last) ]

let compare_docs orders a b =
  let rec go = function
    | [] -> 0
    | (p, desc) :: rest -> (
        let c =
          compare_value
            (Option.get (get_field a p))
            (Option.get (get_field b p))
        in
        match if desc then -c else c with 0 -> go rest | c -> c)
  in
  go orders

(* The position of a document relative to a cursor: <0 before it. *)
let compare_cursor orders d (values : Fs.value list) =
  let rec go os vs =
    match (os, vs) with
    | _, [] -> 0
    | [], _ -> fail 400 "cursor longer than the orders" "INVALID_ARGUMENT"
    | (p, desc) :: os, v :: vs -> (
        let c = compare_value (Option.get (get_field d p)) v in
        match if desc then -c else c with 0 -> go os vs | c -> c)
  in
  go orders values

(* The documents a query selects, at a time, in order. *)
let run_query t ?at ?x ~parent (q : V1.Structured_query.t) =
  let parent = if parent = root t then "" else rel t parent in
  let sel =
    match q.from with
    | [ s ] -> s
    | _ -> fail 400 "one collection" "INVALID_ARGUMENT"
  in
  let in_scope path =
    let segs = String.split_on_char '/' path in
    let n = List.length segs in
    let cid = List.nth segs (n - 2) in
    let coll_parent =
      String.concat "/" (List.filteri (fun i _ -> i < n - 2) segs)
    in
    cid = sel.collection_id
    &&
    if sel.all_descendants then
      parent = "" || coll_parent = parent
      || String.starts_with ~prefix:(parent ^ "/") coll_parent
    else coll_parent = parent
  in
  let docs =
    Hashtbl.fold
      (fun path _ acc ->
        if in_scope path then
          match read t ?at ?x path with
          | Some ((fields, created), updated) ->
              { path; fields; created; updated } :: acc
          | None -> acc
        else acc)
      t.docs []
  in
  let orders = orders q in
  let docs =
    List.filter
      (fun d ->
        (match q.where with None -> true | Some w -> matches d w)
        && List.for_all (fun (p, _) -> get_field d p <> None) orders)
      docs
  in
  let docs = List.sort (compare_docs orders) docs in
  let cursor (c : V1.Cursor.t option) keep =
    match c with
    | None -> Fun.id
    | Some c ->
        let values = List.map value_raw c.values in
        List.filter (fun d -> keep c.before (compare_cursor orders d values))
  in
  let docs =
    docs
    |> cursor q.start_at (fun before c -> if before then c >= 0 else c > 0)
    |> cursor q.end_at (fun before c -> if before then c < 0 else c <= 0)
  in
  let docs = List.filteri (fun i _ -> i >= q.offset) docs in
  let docs =
    match q.limit with
    | Some n -> List.filteri (fun i _ -> i < n) docs
    | None -> docs
  in
  match q.select with
  | None -> docs
  | Some p ->
      let paths =
        List.filter
          (fun p -> not (Fs.Field_path.equal p Fs.Field_path.document_id))
          (List.map (fun r -> ref_path (Some r)) p.fields)
      in
      if p.fields = [] then docs
      else
        List.map
          (fun d ->
            {
              d with
              fields =
                List.fold_left
                  (fun acc p ->
                    match Fs.field d.fields p with
                    | Some v -> Fake_paths.set acc (Fs.Field_path.names p) v
                    | None -> acc)
                  [] paths;
            })
          docs

let qdoc_raw t d = doc_raw t d.path ((d.fields, d.created), d.updated)

(* Writes *)

let numeric_add (a : Fs.value) (b : Fs.value) : Fs.value =
  match (a, b) with
  | Int x, Int y ->
      let s = Int64.add x y in
      (* Saturating, as Firestore does. *)
      if
        Int64.compare x 0L > 0
        && Int64.compare y 0L > 0
        && Int64.compare s 0L < 0
      then Int Int64.max_int
      else if
        Int64.compare x 0L < 0
        && Int64.compare y 0L < 0
        && Int64.compare s 0L >= 0
      then Int Int64.min_int
      else Int s
  | (Int _ | Double _), (Int _ | Double _) -> Double (num a +. num b)
  | _ -> b

let apply_transform t fields (ft : V1.Field_transform.t) =
  let p = field_path ft.field_path in
  let cur = Fs.field fields p in
  let arr = function Some (Fs.Array l) -> l | _ -> [] in
  let raw_arr (a : V1.Array_value.t) = List.map value_raw a.values in
  let v, result =
    match ft.transform_type with
    | Some (Set_to_server_value _) ->
        let v = Fs.Timestamp (time t.now) in
        (v, v)
    | Some (Increment i) ->
        let i = value_raw i in
        let v =
          match cur with
          | Some ((Int _ | Double _) as c) -> numeric_add c i
          | _ -> i
        in
        (v, v)
    | Some (Maximum m) ->
        let m = value_raw m in
        let v =
          match cur with
          | Some ((Int _ | Double _) as c) when compare_value c m >= 0 -> c
          | _ -> m
        in
        (v, v)
    | Some (Minimum m) ->
        let m = value_raw m in
        let v =
          match cur with
          | Some ((Int _ | Double _) as c) when compare_value c m <= 0 -> c
          | _ -> m
        in
        (v, v)
    | Some (Append_missing_elements a) ->
        let l = arr cur in
        let v =
          Fs.Array
            (List.fold_left
               (fun acc e ->
                 if List.exists (equal_value e) acc then acc else acc @ [ e ])
               l (raw_arr a))
        in
        (v, Fs.Null)
    | Some (Remove_all_from_array a) ->
        let rm = raw_arr a in
        ( Fs.Array
            (List.filter
               (fun e -> not (List.exists (equal_value e) rm))
               (arr cur)),
          Fs.Null )
    | None -> fail 400 "no transform" "INVALID_ARGUMENT"
  in
  (Fake_paths.set fields (Fs.Field_path.names p) v, result)

(* A write, checked against [states] (path -> current state), giving the new
   state and the write's result; raises Fail. *)
let apply_write t states (w : V1.Write.t) =
  let path, op =
    match w.operation with
    | Some (Update d) -> (rel t d.name, `Update d)
    | Some (Delete n) -> (rel t n, `Delete)
    | _ -> fail 400 "operation" "INVALID_ARGUMENT"
  in
  let cur : (Fs.fields * int * int) option =
    match List.assoc_opt path states with
    | Some s -> s
    | None -> (
        match state t path with
        | Some ((f, c), u) -> Some (f, c, u)
        | None -> None)
  in
  (match (w.current_document, cur) with
  | Some { condition_type = Some (Exists true) }, None ->
      fail 404 ("No document to update: " ^ name t path) "NOT_FOUND"
  | Some { condition_type = Some (Exists false) }, Some _ ->
      fail 409 ("Document already exists: " ^ name t path) "ALREADY_EXISTS"
  | Some { condition_type = Some (Update_time u) }, Some (_, _, updated)
    when time_of u <> updated ->
      fail 400 "the stored version does not match the required base version"
        "FAILED_PRECONDITION"
  | Some { condition_type = Some (Update_time _) }, None ->
      fail 404 ("No document to update: " ^ name t path) "NOT_FOUND"
  | _ -> ());
  match op with
  | `Delete -> (path, None, V1.Write_result.make ())
  | `Update (d : V1.Document.t) ->
      let given =
        List.map (fun (k, v) -> (k, value_raw v)) (SM.bindings d.fields)
      in
      let fields =
        match (w.update_mask, cur) with
        | None, _ -> given
        | Some m, cur ->
            let base = match cur with Some (f, _, _) -> f | None -> [] in
            List.fold_left
              (fun acc s ->
                let p = field_path s in
                match Fs.field given p with
                | Some v -> Fake_paths.set acc (Fs.Field_path.names p) v
                | None -> Fake_paths.remove acc (Fs.Field_path.names p))
              base m.field_paths
      in
      let fields, results =
        List.fold_left
          (fun (f, rs) ft ->
            let f, r = apply_transform t f ft in
            (f, r :: rs))
          (fields, []) w.update_transforms
      in
      let created = match cur with Some (_, c, _) -> c | None -> t.now in
      ( path,
        Some (Fake_paths.sort fields, created, t.now),
        V1.Write_result.make ~update_time:(time t.now)
          ~transform_results:(List.rev_map Fs.value_to_raw results)
          () )

let store t path s =
  let vs = Option.value ~default:[] (Hashtbl.find_opt t.docs path) in
  let state = Option.map (fun (f, c, _) -> (f, c)) s in
  Hashtbl.replace t.docs path ({ time = t.now; state } :: vs)

(* Writes applied in order, all or none. *)
let commit_writes t ?except writes =
  t.now <- t.now + 1;
  let states, results =
    List.fold_left
      (fun (states, results) w ->
        let path, s, r = apply_write t states w in
        if locked t ?except path then
          fail 409 "Too much contention on these documents. Please try again."
            "ABORTED";
        ((path, s) :: List.remove_assoc path states, r :: results))
      ([], []) writes
  in
  List.iter (fun (path, s) -> store t path s) (List.rev states);
  List.rev results

let status_of (resp : F.response) =
  match decode Gcloud_runtime.api_error_jsont resp.body with
  | e -> Option.value ~default:"?" e.status
  | exception Failure _ -> "?"

let commit t body =
  let r = decode V1.Commit_request.jsont body in
  let run () =
    let except =
      if r.transaction = "" then None
      else
        let x = tx t r.transaction in
        Hashtbl.remove t.txs r.transaction;
        if x.read_only && r.writes <> [] then
          fail 400 "Cannot modify entities in a read-only transaction."
            "INVALID_ARGUMENT";
        if x.optimistic && not x.read_only then
          List.iter
            (fun (path, seen) ->
              if version_time t path <> seen then
                fail 409
                  "Aborted due to cross-transaction contention. This occurs \
                   when multiple transactions attempt to access the same data."
                  "ABORTED")
            x.reads;
        Some r.transaction
    in
    commit_writes t ?except r.writes
  in
  let logged outcome =
    if r.transaction <> "" then
      t.log <- ("commit " ^ r.transaction ^ outcome) :: t.log
  in
  match run () with
  | results ->
      logged "";
      F.json
        (encode V1.Commit_response.jsont
           (V1.Commit_response.make ~commit_time:(time t.now)
              ~write_results:results ()))
  | exception Fail resp ->
      logged (": " ^ status_of resp);
      resp

let batch_write t body =
  let r = decode V1.Batch_write_request.jsont body in
  let paths = Hashtbl.create 7 in
  List.iter
    (fun (w : V1.Write.t) ->
      let n =
        match w.operation with
        | Some (Update d) -> d.name
        | Some (Delete n) -> n
        | _ -> ""
      in
      if Hashtbl.mem paths n then
        fail 400 "A document cannot be written more than once."
          "INVALID_ARGUMENT";
      Hashtbl.add paths n ())
    r.writes;
  let outcomes =
    List.map
      (fun w ->
        match commit_writes t [ w ] with
        | [ r ] -> Ok r
        | _ -> assert false
        | exception Fail resp -> Error resp)
      r.writes
  in
  let status = function
    | Ok _ -> {|{}|}
    | Error (resp : F.response) ->
        let e = decode Gcloud_runtime.api_error_jsont resp.body in
        let code =
          match e.status with
          | Some "NOT_FOUND" -> 5
          | Some "ALREADY_EXISTS" -> 6
          | Some "FAILED_PRECONDITION" -> 9
          | Some "ABORTED" -> 10
          | _ -> 3
        in
        Printf.sprintf {|{"code":%d,"message":%S}|} code e.message
  in
  let result = function
    | Ok r -> encode V1.Write_result.jsont r
    | Error _ -> "{}"
  in
  F.json
    (Printf.sprintf {|{"writeResults":[%s],"status":[%s]}|}
       (String.concat "," (List.map result outcomes))
       (String.concat "," (List.map status outcomes)))

let begin_transaction t body =
  let r = decode V1.Begin_transaction_request.jsont body in
  let id = Printf.sprintf "tx%d" t.next_tx in
  t.next_tx <- t.next_tx + 1;
  let x, what =
    match r.options with
    | Some { mode = Some (Read_only ro) } ->
        ( {
            read_only = true;
            read_at = Option.map time_of ro.read_time;
            optimistic = true;
            reads = [];
          },
          "read-only" )
    | Some { mode = Some (Read_write rw) } ->
        let optimistic =
          match rw.concurrency_mode with
          | OPTIMISTIC -> true
          | PESSIMISTIC -> false
          | _ -> t.default_optimistic
        in
        ( { read_only = false; read_at = None; optimistic; reads = [] },
          (if optimistic then "optimistic" else "pessimistic")
          ^
          if rw.retry_transaction = "" then ""
          else ", retrying " ^ rw.retry_transaction )
    | _ ->
        ( {
            read_only = false;
            read_at = None;
            optimistic = t.default_optimistic;
            reads = [];
          },
          "default" )
  in
  Hashtbl.replace t.txs id x;
  t.log <- Printf.sprintf "begin %s (%s)" id what :: t.log;
  F.json
    (encode V1.Begin_transaction_response.jsont
       (V1.Begin_transaction_response.make ~transaction:id ()))

let rollback t body =
  let r = decode V1.Rollback_request.jsont body in
  Hashtbl.remove t.txs r.transaction;
  t.log <- ("rollback " ^ r.transaction) :: t.log;
  F.json "{}"

let stream = function
  | [] -> F.json "[]"
  | l -> F.json ("[" ^ String.concat "," l ^ "]")

let read_time_json t at =
  Printf.sprintf {|"readTime":%s|}
    (encode Jsont.json
       (Jsont.Json.string
          (Ptime.to_rfc3339 ~frac_s:6 ~tz_offset_s:0
             (time (Option.value ~default:t.now at)))))

let batch_get t body =
  let r = decode V1.Batch_get_documents_request.jsont body in
  let transaction, read_time =
    match r.consistency_selector with
    | Some (Transaction id) -> (Some id, None)
    | Some (Read_time p) -> (None, Some p)
    | Some (New_transaction _) -> fail 400 "unsupported" "INVALID_ARGUMENT"
    | None -> (None, None)
  in
  let at, x = read_at t ~transaction ~read_time in
  let mask = mask_of r.mask in
  stream
    (List.map
       (fun n ->
         let path = rel t n in
         match read t ?at ?x path with
         | Some s ->
             Printf.sprintf {|{"found":%s,%s}|}
               (encode V1.Document.jsont (doc_raw ?mask t path s))
               (read_time_json t at)
         | None -> Printf.sprintf {|{"missing":%S,%s}|} n (read_time_json t at))
       r.documents)

let query_consistency t (c : V1.Run_query_request.consistency_selector option) =
  match c with
  | Some (Transaction id) -> read_at t ~transaction:(Some id) ~read_time:None
  | Some (Read_time p) -> read_at t ~transaction:None ~read_time:(Some p)
  | Some (New_transaction _) -> fail 400 "unsupported" "INVALID_ARGUMENT"
  | None -> (None, None)

let run_query_http t parent body =
  let r = decode V1.Run_query_request.jsont body in
  let at, x = query_consistency t r.consistency_selector in
  let q = Option.get r.structured_query in
  match run_query t ?at ?x ~parent q with
  | [] -> stream [ "{" ^ read_time_json t at ^ "}" ]
  | docs ->
      stream
        (List.map
           (fun d ->
             Printf.sprintf {|{"document":%s,%s}|}
               (encode V1.Document.jsont (qdoc_raw t d))
               (read_time_json t at))
           docs)

let aggregate t parent body =
  let r = decode V1.Run_aggregation_query_request.jsont body in
  let at, x =
    query_consistency t
      (match r.consistency_selector with
      | Some (Transaction i) -> Some (Transaction i)
      | Some (Read_time p) -> Some (Read_time p)
      | Some (New_transaction n) -> Some (New_transaction n)
      | None -> None)
  in
  let sq = Option.get r.structured_aggregation_query in
  let q = Option.get sq.structured_query in
  let docs = run_query t ?at ?x ~parent q in
  (* Only the documents with every field summed or averaged (as Firestore:
     checked live). *)
  let docs =
    List.filter
      (fun d ->
        List.for_all
          (fun (a : V1.Aggregation.t) ->
            match a.operator with
            | Some (Sum { field; _ }) | Some (Avg { field; _ }) ->
                Fs.field d.fields (ref_path field) <> None
            | _ -> true)
          sq.aggregations)
      docs
  in
  let numbers p =
    List.filter_map
      (fun d ->
        match Fs.field d.fields p with
        | Some ((Int _ | Double _) as v) -> Some v
        | _ -> None)
      docs
  in
  let result (a : V1.Aggregation.t) : Fs.value =
    match a.operator with
    | Some (Count c) ->
        let n = List.length docs in
        Int
          (match c.up_to with
          | Some u -> Int64.min u (Int64.of_int n)
          | None -> Int64.of_int n)
    | Some (Sum s) -> (
        match numbers (ref_path s.field) with
        | [] -> Int 0L
        | l -> List.fold_left numeric_add (Int 0L) l)
    | Some (Avg s) -> (
        match numbers (ref_path s.field) with
        | [] -> Null
        | l ->
            Double
              (List.fold_left (fun a v -> a +. num v) 0. l
              /. float (List.length l)))
    | None -> fail 400 "operator" "INVALID_ARGUMENT"
  in
  let fields =
    List.map
      (fun (a : V1.Aggregation.t) ->
        Printf.sprintf "%S:%s" a.alias
          (encode V1.Value.jsont (Fs.value_to_raw (result a))))
      sq.aggregations
  in
  stream
    [
      Printf.sprintf {|{"result":{"aggregateFields":{%s}},%s}|}
        (String.concat "," fields) (read_time_json t at);
    ]

(* One page: the token is the index of the first item. *)
let page_bounds query ~default =
  let start =
    Option.value ~default:0
      (Option.bind (List.assoc_opt "pageToken" query) int_of_string_opt)
  in
  let size =
    Option.value ~default
      (Option.bind (List.assoc_opt "pageSize" query) int_of_string_opt)
  in
  (start, size)

let next_token start size total =
  if start + size < total then
    Printf.sprintf {|,"nextPageToken":"%d"|} (start + size)
  else ""

let list_documents t parent cid query =
  let parent_rel = if parent = "" then "" else parent ^ "/" in
  let at =
    Option.map
      (fun s ->
        match Ptime.of_rfc3339 s with
        | Ok (p, _, _) -> time_of p
        | Error _ -> fail 400 "readTime" "INVALID_ARGUMENT")
      (List.assoc_opt "readTime" query)
  in
  let mask =
    match List.filter (fun (k, _) -> k = "mask.fieldPaths") query with
    | [] -> None
    | l -> Some (List.map (fun (_, v) -> field_path v) l)
  in
  let show_missing = List.assoc_opt "showMissing" query = Some "true" in
  let prefix = parent_rel ^ cid ^ "/" in
  (* Documents of the collection; with [showMissing], also the absent
     ones having an existing document below them (name only). *)
  let docs =
    Hashtbl.fold
      (fun path _ acc ->
        if String.starts_with ~prefix path then
          let rest =
            String.sub path (String.length prefix)
              (String.length path - String.length prefix)
          in
          match String.index_opt rest '/' with
          | None -> (
              match state ?at t path with
              | Some s -> (path, Some s) :: acc
              | None -> acc)
          | Some i ->
              let p = prefix ^ String.sub rest 0 i in
              if
                show_missing
                && state ?at t path <> None
                && state ?at t p = None
                && not (List.mem_assoc p acc)
              then (p, None) :: acc
              else acc
        else acc)
      t.docs []
    |> List.sort compare
  in
  let start, size = page_bounds query ~default:1000 in
  let page = List.filteri (fun i _ -> i >= start && i < start + size) docs in
  F.json
    (Printf.sprintf {|{"documents":[%s]%s}|}
       (String.concat ","
          (List.map
             (fun (path, s) ->
               encode V1.Document.jsont
                 (match s with
                 | Some s -> doc_raw ?mask t path s
                 | None -> V1.Document.make ~name:(name t path) ()))
             page))
       (next_token start size (List.length docs)))

let list_collection_ids t parent body =
  let r = decode V1.List_collection_ids_request.jsont body in
  let parent_rel = if parent = "" then "" else parent ^ "/" in
  let ids =
    Hashtbl.fold
      (fun path _ acc ->
        if String.starts_with ~prefix:parent_rel path && state t path <> None
        then
          let rest =
            String.sub path (String.length parent_rel)
              (String.length path - String.length parent_rel)
          in
          match String.split_on_char '/' rest with
          | cid :: _ :: _ -> cid :: acc
          | _ -> acc
        else acc)
      t.docs []
    |> List.sort_uniq compare
  in
  let start = if r.page_token = "" then 0 else int_of_string r.page_token in
  let size = if r.page_size > 0 then r.page_size else 1000 in
  let page = List.filteri (fun i _ -> i >= start && i < start + size) ids in
  F.json
    (Printf.sprintf {|{"collectionIds":[%s]%s}|}
       (String.concat "," (List.map (Printf.sprintf "%S") page))
       (next_token start size (List.length ids)))

(* Requests *)

let percent_decode s =
  let b = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      match s.[i] with
      | '+' ->
          Buffer.add_char b ' ';
          go (i + 1)
      | '%' when i + 2 < n ->
          Buffer.add_char b
            (Char.chr (int_of_string ("0x" ^ String.sub s (i + 1) 2)));
          go (i + 3)
      | c ->
          Buffer.add_char b c;
          go (i + 1)
  in
  go 0;
  Buffer.contents b

let split_target target =
  let path, query =
    match String.index_opt target '?' with
    | None -> (target, [])
    | Some i ->
        ( String.sub target 0 i,
          List.filter_map
            (fun kv ->
              match String.index_opt kv '=' with
              | Some j ->
                  Some
                    ( percent_decode (String.sub kv 0 j),
                      percent_decode
                        (String.sub kv (j + 1) (String.length kv - j - 1)) )
              | None -> None)
            (String.split_on_char '&'
               (String.sub target (i + 1) (String.length target - i - 1))) )
  in
  (* The method: after the last ':' of the last segment, as sent. *)
  let last = match String.rindex_opt path '/' with Some i -> i | None -> 0 in
  let path, verb =
    match String.rindex_opt path ':' with
    | Some i when i > last ->
        ( String.sub path 0 i,
          String.sub path (i + 1) (String.length path - i - 1) )
    | _ -> (path, "")
  in
  (percent_decode path, verb, query)

let handle_request t (r : F.request) =
  let path, verb, query = split_target r.target in
  let path =
    if String.starts_with ~prefix:"/v1/" path then
      String.sub path 4 (String.length path - 4)
    else path
  in
  let db = Printf.sprintf "projects/%s/databases/%s" t.project t.database in
  let docs = db ^ "/documents" in
  let under p =
    if p = docs then Some ""
    else if String.starts_with ~prefix:(docs ^ "/") p then
      Some
        (String.sub p
           (String.length docs + 1)
           (String.length p - String.length docs - 1))
    else None
  in
  match (r.meth, verb) with
  | "POST", "batchGet" when path = docs -> batch_get t r.body
  | "POST", "commit" when path = docs -> commit t r.body
  | "POST", "batchWrite" when path = docs -> batch_write t r.body
  | "POST", "beginTransaction" when path = docs -> begin_transaction t r.body
  | "POST", "rollback" when path = docs -> rollback t r.body
  | "POST", "runQuery" when under path <> None -> run_query_http t path r.body
  | "POST", "runAggregationQuery" when under path <> None ->
      aggregate t path r.body
  | "POST", "listCollectionIds" when under path <> None ->
      list_collection_ids t (Option.get (under path)) r.body
  | "GET", "" -> (
      match under path with
      | Some p -> (
          let segs = String.split_on_char '/' p in
          let n = List.length segs in
          if n mod 2 = 1 then
            list_documents t
              (String.concat "/" (List.filteri (fun i _ -> i < n - 1) segs))
              (List.nth segs (n - 1))
              query
          else
            match state t p with
            | Some s -> F.json (encode V1.Document.jsont (doc_raw t p s))
            | None ->
                error 404
                  ("Document \"" ^ name t p ^ "\" not found.")
                  "NOT_FOUND")
      | None ->
          if String.starts_with ~prefix:"projects/" path then
            error 404 "The database does not exist." "NOT_FOUND"
          else error 404 "not found" "NOT_FOUND")
  | _ ->
      if
        under path = None
        && String.starts_with ~prefix:"projects/" path
        && not (String.starts_with ~prefix:(db ^ "/") path || path = db)
      then error 404 "The database does not exist." "NOT_FOUND"
      else error 400 ("bad request: " ^ verb) "INVALID_ARGUMENT"

let verb_of target =
  let _, verb, _ = split_target target in
  verb

(* Server streams answer their errors in an array (live: HTTP 400 with
   [[{"error": ...}]]). *)
let as_stream verb (resp : F.response) =
  if
    List.mem verb [ "batchGet"; "runQuery"; "runAggregationQuery" ]
    && resp.status >= 400
    && String.length resp.body > 0
    && resp.body.[0] = '{'
  then { resp with body = "[" ^ resp.body ^ "]" }
  else resp

let handle t (r : F.request) =
  let verb = verb_of r.target in
  as_stream verb
  @@
  let fault =
    match List.partition (fun (v, _) -> v = verb) t.faults with
    | (_, f) :: rest_same, others ->
        t.faults <- others @ rest_same;
        Some f
    | [], _ -> None
  in
  let run () = try handle_request t r with Fail resp -> resp in
  match fault with
  | None -> run ()
  | Some (Respond resp) -> resp
  | Some (Apply_then resp) ->
      ignore (run ());
      resp
  | Some (Error_after_first e) ->
      let resp = run () in
      let body = resp.body in
      (* The first element of the array, then the error. *)
      let first =
        match decode (Jsont.list Jsont.json) body with
        | x :: _ -> encode Jsont.json x ^ ","
        | [] -> ""
      in
      F.json ("[" ^ first ^ e ^ "]")

(* An in-memory Datastore (Firestore in Datastore mode) behind Fake_api:
   entities with their history (reads at a past time, transactions'
   snapshots), lookups (with keys deferred on demand), commits (insert,
   upsert, update, delete; masks, transforms, conflict detection; atomic or
   not), allocated and reserved ids, structured queries (filters on
   indexed values, Datastore's order of types and of keys, orders,
   ancestors, projections, distinct on, keys only, cursors, offset, limit,
   batches of a fixed size with NOT_FINISHED), aggregations, GQL queries
   registered by the test, transactions (a commit is ABORTED if what it
   read changed or another transaction holds what it writes; a write
   outside to an entity a transaction read is ABORTED), the routing header
   a named database requires, and faults to inject.

   What the live check showed it follows: the routing header; key order
   (ids before names, a parent before its children); statuses (insert of
   an existing entity ALREADY_EXISTS 409, update of a missing one
   NOT_FOUND 404, a FAIL conflict FAILED_PRECONDITION 400, an entity twice
   in a non-transactional commit INVALID_ARGUMENT); a non-transactional
   commit applies the mutations before a failing one; masks in the field
   path syntax, property names in queries flat (never quoted); projected timestamps as integers; an indexed string over
   1,500 bytes refused.

   Times are a logical clock: second N after 2023-11-14T22:13:20Z, one per
   commit; an entity's version is the clock's value. Values are
   Gcloud_datastore's (its conversions are tested on their own). *)

module V1 = Gcloud_datastore_v1
module Ds = Gcloud_datastore
module F = Fake_api
module SM = Gcloud_runtime.String_map

type slot = string * (string * Ds.id option) list
(** Namespace and path. *)

type version = {
  time : int;
  state : (Ds.entity * int) option;  (** The entity and its create time. *)
}

type tx = {
  read_only : bool;
  snapshot : int;  (** The time its reads see. *)
  mutable reads : slot list;
}

type fault =
  | Respond of F.response  (** Answer this instead. *)
  | Apply_then of F.response  (** Do the request, then answer this. *)

type t = {
  project : string;
  database : string;
  entities : (slot, version list) Hashtbl.t;  (** Newest first. *)
  mutable now : int;
  txs : (string, tx) Hashtbl.t;
  mutable next_tx : int;
  mutable next_id : int64;
  mutable reserved : int64 list;
  mutable faults : (string * fault) list;
  mutable log : string list;  (** Transaction events, newest first. *)
  mutable defer : int;  (** Keys to defer in the next lookups. *)
  mutable batch_size : int;
  mutable pessimistic : bool;
  mutable gql : (string * (V1.Gql_query.t -> V1.Query.t)) list;
}

let create ?(project = "p") ?(database = "") ?(batch_size = 3)
    ?(pessimistic = true) () =
  {
    project;
    database;
    entities = Hashtbl.create 17;
    now = 1;
    txs = Hashtbl.create 7;
    next_tx = 1;
    next_id = 1001L;
    reserved = [];
    faults = [];
    log = [];
    defer = 0;
    batch_size;
    pessimistic;
    gql = [];
  }

let fault t verb f = t.faults <- t.faults @ [ (verb, f) ]
let log t = List.rev t.log
let clear_log t = t.log <- []

(** Pessimistic (a new database's default, as seen live): what a read-write
    transaction read is locked until it ends, a write to it from elsewhere
    ABORTED; optimistic: a commit is ABORTED if what it read changed. *)
let set_pessimistic t b = t.pessimistic <- b

(** The next lookups defer their first keys, [n] in all. *)
let defer t n = t.defer <- n

let register_gql t s f = t.gql <- (s, f) :: t.gql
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

exception Fail of F.response

let fail code message status = raise (Fail (error code message status))
let bad m = fail 400 m "INVALID_ARGUMENT"

(* Keys and entities, through the layer's conversions. *)

let partition t ns = Ds.partition ~database:t.database ~namespace:ns t.project

let key_of t (k : V1.Key.t) =
  match Ds.key_of_raw k with
  | Ok k ->
      let p = Ds.key_partition k in
      if p.database <> t.database then bad "a key of another database";
      k
  | Error m -> bad m

let slot k : slot = ((Ds.key_partition k).namespace, Ds.path k)

let key_of_slot t ((ns, path) : slot) =
  (* Through raw: the path may hold reserved names (metadata). *)
  match
    Ds.key_of_raw
      (V1.Key.make
         ~partition_id:(Ds.partition_to_raw (partition t ns))
         ~path:
           (List.map
              (fun (kind, i) ->
                V1.Path_element.make ~kind
                  ?id_type:
                    (Option.map
                       (function
                         | Ds.Id n -> V1.Path_element.Id n | Name s -> Name s)
                       i)
                  ())
              path)
         ())
  with
  | Ok k -> k
  | Error m -> failwith m

let entity_of t (e : V1.Entity.t) =
  match Ds.entity_of_raw e with
  | Ok e ->
      Option.iter (fun k -> ignore (key_of t (Ds.key_to_raw k))) e.key;
      e
  | Error m -> bad m

let state ?at t s =
  match Hashtbl.find_opt t.entities s with
  | None -> None
  | Some vs -> (
      let at = Option.value ~default:t.now at in
      match List.find_opt (fun v -> v.time <= at) vs with
      | Some { state = Some (e, created); time } -> Some (e, created, time)
      | _ -> None)

let last_change t s =
  match Hashtbl.find_opt t.entities s with Some (v :: _) -> v.time | _ -> 0

let entity_result_raw ?(cursor = "") (e, created, updated) =
  V1.Entity_result.make ~entity:(Ds.entity_to_raw e)
    ~version:(Int64.of_int updated) ~create_time:(time created)
    ~update_time:(time updated) ~cursor ()

(* Property paths: Firestore's field path syntax (checked live). *)
let parse_path s =
  let n = String.length s in
  let rec seg i acc =
    if i >= n then bad ("a property path ending with .: " ^ s)
    else if s.[i] = '`' then
      let b = Buffer.create 8 in
      let rec q j =
        if j >= n then bad ("an unclosed ` in " ^ s)
        else if s.[j] = '\\' && j + 1 < n then (
          Buffer.add_char b s.[j + 1];
          q (j + 2))
        else if s.[j] = '`' then j + 1
        else (
          Buffer.add_char b s.[j];
          q (j + 1))
      in
      let j = q (i + 1) in
      next j (Buffer.contents b :: acc)
    else
      let j =
        match String.index_from_opt s i '.' with Some j -> j | None -> n
      in
      let name = String.sub s i (j - i) in
      if
        name = ""
        || not
             (String.for_all
                (function
                  | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' -> true
                  | _ -> false)
                name)
      then bad ("not a property path: " ^ s);
      next j (name :: acc)
  and next j acc =
    if j >= n then List.rev acc
    else if s.[j] = '.' then seg (j + 1) acc
    else bad ("not a property path: " ^ s)
  in
  if s = "__key__" then [ "__key__" ] else seg 0 []

(* Datastore's order of values (the entities page: null, integers and
   timestamps, booleans, strings and bytes, doubles with NaN last, geo
   points, keys), and of keys (ancestor path, kind, then ids before
   names). *)

let micros t =
  let d, ps = Ptime.Span.to_d_ps (Ptime.to_span t) in
  Int64.add
    (Int64.mul (Int64.of_int d) 86_400_000_000L)
    (Int64.div ps 1_000_000L)

let rank : Ds.value -> int = function
  | Null -> 0
  | Int _ | Timestamp _ -> 1
  | Bool _ -> 2
  | String _ | Blob _ -> 3
  | Double _ -> 4
  | Geo_point _ -> 5
  | Key _ -> 6
  | Array _ | Entity _ -> 7

let compare_id a b =
  match (a, b) with
  | Some (Ds.Id x), Some (Ds.Id y) -> Int64.compare x y
  | Some (Id _), Some (Name _) -> -1
  | Some (Name _), Some (Id _) -> 1
  | Some (Name x), Some (Name y) -> String.compare x y
  | None, None -> 0
  | None, _ -> -1
  | _, None -> 1

let rec compare_path a b =
  match (a, b) with
  | [], [] -> 0
  | [], _ -> -1
  | _, [] -> 1
  | (k, i) :: a, (l, j) :: b -> (
      match String.compare k l with
      | 0 -> ( match compare_id i j with 0 -> compare_path a b | c -> c)
      | c -> c)

let compare_key a b =
  match
    String.compare (Ds.key_partition a).namespace (Ds.key_partition b).namespace
  with
  | 0 -> compare_path (Ds.path a) (Ds.path b)
  | c -> c

let compare_value (a : Ds.value) (b : Ds.value) =
  match compare (rank a) (rank b) with
  | 0 -> (
      match (a, b) with
      | (Int _ | Timestamp _), (Int _ | Timestamp _) ->
          let n = function
            | Ds.Int i -> i
            | Timestamp t -> micros t
            | _ -> assert false
          in
          Int64.compare (n a) (n b)
      | Bool x, Bool y -> Bool.compare x y
      | (String x | Blob x), (String y | Blob y) -> String.compare x y
      | Double x, Double y -> (
          match (Float.is_nan x, Float.is_nan y) with
          | true, true -> 0
          | true, false -> 1
          | false, true -> -1
          | false, false -> Float.compare x y)
      | Geo_point x, Geo_point y ->
          compare (x.latitude, x.longitude) (y.latitude, y.longitude)
      | Key x, Key y -> compare_key x y
      | _ -> 0)
  | c -> c

let same_type a b =
  rank a = rank b
  &&
  match (a, b) with
  | Ds.Int _, Ds.Int _ | Timestamp _, Timestamp _ -> true
  | (Int _ | Timestamp _), _ -> false
  | String _, String _ | Blob _, Blob _ -> true
  | (String _ | Blob _), _ -> false
  | _ -> true

(* The indexed values of a property as queries name it: the names of
   embedded entities' properties joined with ".", never quoted (seen live:
   a top-level property named "a.b" and the property b of an embedded a
   are both "a.b"); none if absent or unindexed; an array's elements. *)
let rec values_at key (e : Ds.entity) name : Ds.value list =
  if name = "__key__" then match key with Some k -> [ Ds.Key k ] | None -> []
  else
    List.concat_map
      (fun (n, v) ->
        if List.mem n e.unindexed then []
        else if n = name then match v with Ds.Array l -> l | v -> [ v ]
        else if String.starts_with ~prefix:(n ^ ".") name then
          let rest =
            String.sub name
              (String.length n + 1)
              (String.length name - String.length n - 1)
          in
          let sub = function
            | Ds.Entity e' -> values_at None e' rest
            | _ -> []
          in
          match v with Ds.Array l -> List.concat_map sub l | v -> sub v
        else [])
      e.properties

type candidate = {
  ckey : Ds.key;
  entity : Ds.entity;
  created : int;
  updated : int;
}

let rec matches c (f : V1.Filter.t) =
  match f.filter_type with
  | None -> true
  | Some (Composite_filter { op = OR; filters }) ->
      List.exists (matches c) filters
  | Some (Composite_filter { filters; _ }) -> List.for_all (matches c) filters
  | Some (Property_filter pf) -> (
      let path =
        match pf.property with
        | Some r -> r.name
        | None -> bad "a filter without property"
      in
      let x =
        match Option.map Ds.value_of_raw pf.value with
        | Some (Ok x) -> x
        | _ -> bad "a filter without value"
      in
      let vs = values_at (Some c.ckey) c.entity path in
      let cmp ok =
        List.exists (fun v -> same_type v x && ok (compare_value v x)) vs
      in
      let elements = function Ds.Array l -> l | _ -> bad "not an array" in
      match pf.op with
      | EQUAL -> cmp (fun c -> c = 0)
      | LESS_THAN -> cmp (fun c -> c < 0)
      | LESS_THAN_OR_EQUAL -> cmp (fun c -> c <= 0)
      | GREATER_THAN -> cmp (fun c -> c > 0)
      | GREATER_THAN_OR_EQUAL -> cmp (fun c -> c >= 0)
      | IN ->
          List.exists
            (fun y ->
              List.exists (fun v -> same_type v y && compare_value v y = 0) vs)
            (elements x)
      | NOT_EQUAL ->
          List.exists (fun v -> not (same_type v x && compare_value v x = 0)) vs
      | NOT_IN ->
          let l = elements x in
          List.exists
            (fun v ->
              not
                (List.exists
                   (fun y -> same_type v y && compare_value v y = 0)
                   l))
            vs
      | HAS_ANCESTOR -> (
          match x with
          | Key a ->
              let ap = Ds.path a and kp = Ds.path c.ckey in
              (Ds.key_partition a).namespace
              = (Ds.key_partition c.ckey).namespace
              && List.length ap <= List.length kp
              && List.filteri (fun i _ -> i < List.length ap) kp = ap
          | _ -> bad "HAS_ANCESTOR needs a key")
      | _ -> bad "an unknown filter operator")

let rec inequalities (f : V1.Filter.t) =
  match f.filter_type with
  | Some (Composite_filter { filters; _ }) ->
      List.concat_map inequalities filters
  | Some
      (Property_filter
         {
           op =
             ( LESS_THAN | LESS_THAN_OR_EQUAL | GREATER_THAN
             | GREATER_THAN_OR_EQUAL | NOT_EQUAL | NOT_IN );
           property = Some r;
           _;
         }) ->
      [ r.name ]
  | _ -> []

(* Transactions *)

let tx t id =
  match Hashtbl.find_opt t.txs id with
  | Some x -> x
  | None -> bad "The referenced transaction has expired or is no longer valid."

(* Reads: the time to read at, and the transaction reading, if any. *)
let read_at t (o : V1.Read_options.t option) =
  match o with
  | None | Some { consistency_type = None } -> (None, None)
  | Some { consistency_type = Some c } -> (
      match c with
      | Read_consistency _ -> (None, None)
      | Read_time p -> (Some (time_of p), None)
      | Transaction id ->
          let x = tx t id in
          (Some x.snapshot, Some x)
      | New_transaction _ -> bad "newTransaction: not in this fake")

let note_read x s =
  match x with
  | Some x when not (List.mem s x.reads) -> x.reads <- s :: x.reads
  | _ -> ()

(* An entity a read-write transaction other than [except] has read. *)
let locked t ?except s =
  t.pessimistic
  && Hashtbl.fold
       (fun id x acc ->
         acc || (Some id <> except && (not x.read_only) && List.mem s x.reads))
       t.txs false

(* Requests *)

let check_db t database_id =
  if database_id <> t.database then
    fail 404
      (Printf.sprintf "The database '%s' does not exist." database_id)
      "NOT_FOUND"

let lookup t body =
  let r = decode V1.Lookup_request.jsont body in
  check_db t r.database_id;
  if List.length r.keys > 1000 then bad "too many keys (at most 1000)";
  let at, x = read_at t r.read_options in
  let keys = List.map (key_of t) r.keys in
  let n_defer = min t.defer (List.length keys) in
  t.defer <- t.defer - n_defer;
  let deferred = List.filteri (fun i _ -> i < n_defer) keys in
  let asked = List.filteri (fun i _ -> i >= n_defer) keys in
  let mask =
    Option.map
      (fun (m : V1.Property_mask.t) -> List.map parse_path m.paths)
      r.property_mask
  in
  let project (e : Ds.entity) =
    match mask with
    | None -> e
    | Some paths ->
        {
          e with
          properties =
            List.filter_map
              (fun (n, v) ->
                let subs =
                  List.filter_map
                    (function p :: rest when p = n -> Some rest | _ -> None)
                    paths
                in
                if subs = [] then None
                else if List.mem [] subs then Some (n, v)
                else
                  match v with
                  | Ds.Entity inner ->
                      Some
                        ( n,
                          Ds.Entity
                            {
                              inner with
                              properties =
                                List.filter
                                  (fun (m, _) -> List.mem [ m ] subs)
                                  inner.properties;
                            } )
                  | _ -> None)
              e.properties;
        }
  in
  let found, missing =
    List.partition_map
      (fun k ->
        let s = slot k in
        note_read x s;
        match state ?at t s with
        | Some (e, c, u) -> Left (entity_result_raw (project e, c, u))
        | None ->
            Right
              (V1.Entity_result.make
                 ~entity:(V1.Entity.make ~key:(Ds.key_to_raw k) ())
                 ~version:(Int64.of_int t.now) ()))
      (List.sort_uniq compare asked)
  in
  (* In an order of their own, as Datastore's ("undefined"). *)
  F.json
    (encode V1.Lookup_response.jsont
       (V1.Lookup_response.make ~found:(List.rev found)
          ~missing:(List.rev missing)
          ~deferred:(List.map Ds.key_to_raw deferred)
          ~read_time:(time (Option.value ~default:t.now at))
          ()))

(* Writes *)

let set_path (e : Ds.entity) path v ~excluded =
  let rec go (e : Ds.entity) = function
    | [] -> e
    | [ n ] ->
        {
          e with
          properties = (n, v) :: List.remove_assoc n e.properties;
          unindexed =
            (if excluded then n :: List.filter (( <> ) n) e.unindexed
             else List.filter (( <> ) n) e.unindexed);
        }
    | n :: rest ->
        let inner =
          match Ds.property e n with
          | Some (Entity i) -> i
          | _ -> { Ds.key = None; properties = []; unindexed = [] }
        in
        {
          e with
          properties =
            (n, Ds.Entity (go inner rest)) :: List.remove_assoc n e.properties;
        }
  in
  go e path

let rec remove_path (e : Ds.entity) = function
  | [] -> e
  | [ n ] ->
      {
        e with
        properties = List.remove_assoc n e.properties;
        unindexed = List.filter (( <> ) n) e.unindexed;
      }
  | n :: rest -> (
      match Ds.property e n with
      | Some (Entity i) ->
          {
            e with
            properties =
              (n, Ds.Entity (remove_path i rest))
              :: List.remove_assoc n e.properties;
          }
      | _ -> e)

let rec get_path (e : Ds.entity) = function
  | [] -> None
  | [ n ] -> Option.map (fun v -> (v, List.mem n e.unindexed)) (Ds.property e n)
  | n :: rest -> (
      match Ds.property e n with
      | Some (Entity i) -> get_path i rest
      | _ -> None)

let num : Ds.value -> float option = function
  | Int i -> Some (Int64.to_float i)
  | Double f -> Some f
  | _ -> None

let arith op (cur : Ds.value option) (x : Ds.value) : Ds.value =
  match (cur, x) with
  | Some (Int a), Int b -> (
      match op with
      | `Add -> Int (Int64.add a b)
      | `Max -> Int (max a b)
      | `Min -> Int (min a b))
  | Some ((Int _ | Double _) as c), (Int _ | Double _) -> (
      let a = Option.get (num c) and b = Option.get (num x) in
      match op with
      | `Add -> Double (a +. b)
      | `Max -> if b > a then x else c
      | `Min -> if b < a then x else c)
  | _ -> x

let check_sizes (e : Ds.entity) =
  List.iter
    (fun (n, v) ->
      match v with
      | (Ds.String s | Blob s)
        when String.length s > 1500 && not (List.mem n e.unindexed) ->
          bad
            (Printf.sprintf
               "The value of property %S is longer than 1500 bytes." n)
      | _ -> ())
    e.properties

let allocate t =
  let rec go () =
    let id = t.next_id in
    t.next_id <- Int64.add t.next_id 1L;
    if List.mem id t.reserved then go () else id
  in
  go ()

let complete t k =
  if Ds.is_complete k then k
  else
    match List.rev (Ds.path k) with
    | (kind, None) :: rest ->
        key_of_slot t
          (slot k |> fst, List.rev ((kind, Some (Ds.Id (allocate t))) :: rest))
    | _ -> k

(* One mutation on the pending state [get]/[put]: its result. *)
let apply t ~get ~put ~now (m : V1.Mutation.t) =
  let op_key, op =
    match m.operation with
    | Some (Insert e) ->
        (Option.get (entity_of t e).key, `Insert (entity_of t e))
    | Some (Upsert e) ->
        (Option.get (entity_of t e).key, `Upsert (entity_of t e))
    | Some (Update e) ->
        (Option.get (entity_of t e).key, `Update (entity_of t e))
    | Some (Delete k) -> (key_of t k, `Delete)
    | None -> bad "a mutation without operation"
  in
  let k = complete t op_key in
  let allocated = not (Ds.equal_key k op_key) in
  let s = slot k in
  let current = get s in
  let conflict =
    match (m.conflict_detection_strategy, current) with
    | None, _ -> false
    | Some (Base_version v), Some (_, _, u) -> Int64.of_int u <> v
    (* A version against a missing entity: not a conflict here (not
       checked live). *)
    | Some (Base_version _), None -> false
    | Some (Update_time p), Some (_, _, u) -> time_of p <> u
    | Some (Update_time _), None -> true
  in
  let result ?(transforms = []) ~deleted () =
    V1.Mutation_result.make
      ?key:(if allocated then Some (Ds.key_to_raw k) else None)
      ~version:(Int64.of_int now)
      ?create_time:
        (if deleted then None
         else Some (time (match get s with Some (_, c, _) -> c | None -> now)))
      ?update_time:(if deleted then None else Some (time now))
      ~transform_results:transforms ()
  in
  if conflict then
    match m.conflict_resolution_strategy with
    | FAIL ->
        let stored = match current with Some (_, _, u) -> u | None -> 0 in
        fail 400
          (Printf.sprintf
             "the stored version (%d) does not match the required base version"
             stored)
          "FAILED_PRECONDITION"
    | _ ->
        V1.Mutation_result.make ~conflict_detected:true
          ~version:
            (Int64.of_int
               (match current with Some (_, _, u) -> u | None -> now))
          ()
  else
    match op with
    | `Delete ->
        put s None;
        result ~deleted:true ()
    | (`Insert e | `Upsert e | `Update e) as o ->
        (match (o, current) with
        | `Insert _, Some _ -> fail 409 "entity already exists" "ALREADY_EXISTS"
        | `Update _, None -> fail 404 "no entity to update" "NOT_FOUND"
        | _ -> ());
        let e = { e with key = Some k } in
        let e =
          match m.property_mask with
          | None -> e
          | Some { paths } ->
              let base =
                match current with
                | Some (c, _, _) -> c
                | None -> { e with properties = []; unindexed = [] }
              in
              List.fold_left
                (fun acc p ->
                  let path = parse_path p in
                  match get_path e path with
                  | Some (v, x) -> set_path acc path v ~excluded:x
                  | None -> remove_path acc path)
                base paths
        in
        let e, results =
          List.fold_left
            (fun (e, rs) (tr : V1.Property_transform.t) ->
              let path = parse_path tr.property in
              let cur = Option.map fst (get_path e path) in
              let v value =
                match Ds.value_of_raw value with Ok v -> v | Error m -> bad m
              in
              let arr (a : V1.Array_value.t) =
                List.map (fun x -> v x) a.values
              in
              let elements =
                match cur with Some (Ds.Array l) -> l | _ -> []
              in
              let nv, res =
                match tr.transform_type with
                | Some (Set_to_server_value _) ->
                    let x = Ds.Timestamp (time now) in
                    (x, x)
                | Some (Increment x) ->
                    let n = arith `Add cur (v x) in
                    (n, n)
                | Some (Maximum x) ->
                    let n = arith `Max cur (v x) in
                    (n, n)
                | Some (Minimum x) ->
                    let n = arith `Min cur (v x) in
                    (n, n)
                | Some (Append_missing_elements a) ->
                    ( Ds.Array
                        (elements
                        @ List.filter
                            (fun x ->
                              not (List.exists (Ds.equal_value x) elements))
                            (arr a)),
                      Ds.Null )
                | Some (Remove_all_from_array a) ->
                    ( Ds.Array
                        (List.filter
                           (fun x ->
                             not (List.exists (Ds.equal_value x) (arr a)))
                           elements),
                      Ds.Null )
                | None -> bad "a transform without type"
              in
              (set_path e path nv ~excluded:false, Ds.value_to_raw res :: rs))
            (e, []) m.property_transforms
        in
        check_sizes e;
        let created = match current with Some (_, c, _) -> c | None -> now in
        put s (Some (e, created, now));
        result ~transforms:(List.rev results) ~deleted:false ()

let commit t body =
  let r = decode V1.Commit_request.jsont body in
  check_db t r.database_id;
  let x =
    match r.transaction_selector with
    | Some (Transaction id) -> Some (id, tx t id)
    | _ -> None
  in
  let atomic = r.mode <> NON_TRANSACTIONAL in
  if (not atomic) && x <> None then
    bad "a transaction in a non-transactional commit";
  let slots =
    List.map
      (fun (m : V1.Mutation.t) ->
        match m.operation with
        | Some (Insert e | Upsert e | Update e) ->
            slot (Option.get (entity_of t e).key)
        | Some (Delete k) -> slot (key_of t k)
        | None -> bad "a mutation without operation")
      r.mutations
  in
  if
    (not atomic)
    && List.length (List.sort_uniq compare slots) <> List.length slots
  then
    bad
      "A non-transactional commit may not contain multiple mutations affecting \
       the same entity.";
  (match x with
  | Some (id, x) ->
      if x.read_only && r.mutations <> [] then
        bad "a mutation in a read-only transaction";
      (* What it read was written since it began: optimistic validation; or
         another transaction holds what it writes. *)
      if
        (not x.read_only)
        && List.exists (fun s -> last_change t s > x.snapshot) x.reads
        || List.exists (fun s -> locked t ~except:id s) slots
      then (
        Hashtbl.remove t.txs id;
        t.log <- ("commit " ^ id ^ ": ABORTED") :: t.log;
        fail 409 "Aborted due to cross-transaction contention." "ABORTED")
  | None ->
      if List.exists (fun s -> locked t s) slots then
        fail 409
          "Aborted due to cross-transaction contention (a transaction holds \
           the entity)."
          "ABORTED");
  t.now <- t.now + 1;
  let now = t.now in
  let pending = Hashtbl.create 7 in
  let get s =
    match Hashtbl.find_opt pending s with Some st -> st | None -> state t s
  in
  let put s st = Hashtbl.replace pending s st in
  let flush () =
    Hashtbl.iter
      (fun s st ->
        let vs = Option.value ~default:[] (Hashtbl.find_opt t.entities s) in
        Hashtbl.replace t.entities s
          ({ time = now; state = Option.map (fun (e, c, _) -> (e, c)) st } :: vs))
      pending;
    Hashtbl.reset pending
  in
  let results =
    if atomic then (
      let rs = List.map (apply t ~get ~put ~now) r.mutations in
      flush ();
      rs)
    else
      List.map
        (fun m ->
          match apply t ~get ~put ~now m with
          | res ->
              flush ();
              res
          | exception e ->
              flush ();
              raise e)
        r.mutations
  in
  Option.iter
    (fun (id, _) ->
      Hashtbl.remove t.txs id;
      t.log <- ("commit " ^ id) :: t.log)
    x;
  F.json
    (encode V1.Commit_response.jsont
       (V1.Commit_response.make ~mutation_results:results
          ?commit_time:(if atomic then Some (time now) else None)
          ()))

let allocate_ids t body =
  let r = decode V1.Allocate_ids_request.jsont body in
  check_db t r.database_id;
  let keys = List.map (key_of t) r.keys in
  if List.exists Ds.is_complete keys then bad "a complete key to allocate";
  F.json
    (encode V1.Allocate_ids_response.jsont
       (V1.Allocate_ids_response.make
          ~keys:(List.map (fun k -> Ds.key_to_raw (complete t k)) keys)
          ()))

let reserve_ids t body =
  let r = decode V1.Reserve_ids_request.jsont body in
  check_db t r.database_id;
  List.iter
    (fun k ->
      match Ds.id (key_of t k) with
      | Some (Id n) -> t.reserved <- n :: t.reserved
      | _ -> ())
    r.keys;
  F.json "{}"

let begin_transaction t body =
  let r = decode V1.Begin_transaction_request.jsont body in
  check_db t r.database_id;
  let id = Printf.sprintf "tx%d" t.next_tx in
  t.next_tx <- t.next_tx + 1;
  let x, what =
    match r.transaction_options with
    | Some { mode = Some (Read_only ro) } ->
        ( {
            read_only = true;
            snapshot = Option.fold ~none:t.now ~some:time_of ro.read_time;
            reads = [];
          },
          "read-only" )
    | Some { mode = Some (Read_write rw) } ->
        ( { read_only = false; snapshot = t.now; reads = [] },
          "read-write"
          ^
          if rw.previous_transaction = "" then ""
          else ", previous " ^ rw.previous_transaction )
    | _ -> ({ read_only = false; snapshot = t.now; reads = [] }, "read-write")
  in
  Hashtbl.replace t.txs id x;
  t.log <- Printf.sprintf "begin %s (%s)" id what :: t.log;
  F.json
    (encode V1.Begin_transaction_response.jsont
       (V1.Begin_transaction_response.make ~transaction:id ()))

let rollback t body =
  let r = decode V1.Rollback_request.jsont body in
  check_db t r.database_id;
  ignore (tx t r.transaction);
  Hashtbl.remove t.txs r.transaction;
  t.log <- ("rollback " ^ r.transaction) :: t.log;
  F.json "{}"

(* Queries *)

let candidates ?at t ns (q : V1.Query.t) =
  let kind =
    match q.kind with
    | [] -> None
    | [ k ] -> Some k.name
    | _ -> bad "at most one kind"
  in
  match kind with
  | Some "__kind__" ->
      let kinds =
        Hashtbl.fold
          (fun ((n, path) as s) _ acc ->
            if n = ns && state ?at t s <> None then
              let kind, _ = List.nth path (List.length path - 1) in
              if List.mem kind acc then acc else kind :: acc
            else acc)
          t.entities []
      in
      List.map
        (fun kind ->
          let k = key_of_slot t (ns, [ ("__kind__", Some (Ds.Name kind)) ]) in
          {
            ckey = k;
            entity = { key = Some k; properties = []; unindexed = [] };
            created = 0;
            updated = 0;
          })
        kinds
  | _ ->
      Hashtbl.fold
        (fun ((n, path) as s) _ acc ->
          let k_kind = fst (List.nth path (List.length path - 1)) in
          if n = ns && (kind = None || kind = Some k_kind) then
            match state ?at t s with
            | Some (e, c, u) ->
                { ckey = key_of_slot t s; entity = e; created = c; updated = u }
                :: acc
            | None -> acc
          else acc)
        t.entities []

let order_value (c : candidate) path dir =
  match values_at (Some c.ckey) c.entity path with
  | [] -> None
  | v :: vs ->
      Some
        (List.fold_left
           (fun a b ->
             let x = compare_value b a in
             if (dir = `Asc && x < 0) || (dir = `Desc && x > 0) then b else a)
           v vs)

let to_micros = function Ds.Timestamp t -> Ds.Int (micros t) | v -> v

(* The results of a query, all of them, in order, projected. *)
let results ?at ?x t ns (q : V1.Query.t) =
  let cs = candidates ?at t ns q in
  List.iter (fun c -> note_read x (slot c.ckey)) cs;
  let cs =
    List.filter
      (fun c -> match q.filter with None -> true | Some f -> matches c f)
      cs
  in
  let orders =
    List.map
      (fun (o : V1.Property_order.t) ->
        ( (Option.get o.property).name,
          if o.direction = DESCENDING then `Desc else `Asc ))
      q.order
  in
  (* Then the properties of inequality filters not ordered yet, ascending,
     in the order of their names (as Firestore's, which this is). *)
  let orders =
    orders
    @ List.filter_map
        (fun n ->
          if n = "__key__" || List.mem_assoc n orders then None
          else Some (n, `Asc))
        (List.sort_uniq String.compare
           (Option.fold ~none:[] ~some:inequalities q.filter))
  in
  let projected =
    List.map
      (fun (p : V1.Projection.t) -> (Option.get p.property).name)
      q.projection
  in
  (* An entity without an ordered or projected property is not a result. *)
  let cs =
    List.filter
      (fun c ->
        List.for_all (fun (p, d) -> order_value c p d <> None) orders
        && List.for_all
             (fun p ->
               p = "__key__" || values_at (Some c.ckey) c.entity p <> [])
             projected)
      cs
  in
  let cs =
    List.stable_sort
      (fun a b ->
        let rec go = function
          | [] -> compare_key a.ckey b.ckey
          | (p, d) :: rest -> (
              let x =
                compare_value
                  (Option.get (order_value a p d))
                  (Option.get (order_value b p d))
              in
              match if d = `Desc then -x else x with 0 -> go rest | x -> x)
        in
        go orders)
      cs
  in
  let cs =
    match q.distinct_on with
    | [] -> cs
    | ps ->
        let ps = List.map (fun (r : V1.Property_reference.t) -> r.name) ps in
        let seen = ref [] in
        List.filter
          (fun c ->
            let v = List.map (fun p -> values_at (Some c.ckey) c.entity p) ps in
            if List.mem v !seen then false
            else (
              seen := v :: !seen;
              true))
          cs
  in
  let result_type : V1.Query_result_batch_entity_result_type.t =
    match projected with
    | [] -> FULL
    | [ "__key__" ] -> KEY_ONLY
    | _ -> PROJECTION
  in
  let project c =
    match projected with
    | [] -> c.entity
    | ps ->
        {
          Ds.key = Some c.ckey;
          properties =
            List.filter_map
              (fun p ->
                if p = "__key__" then None
                else
                  match values_at (Some c.ckey) c.entity p with
                  | v :: _ -> Some (p, to_micros v)
                  | [] -> None)
              ps;
          unindexed = [];
        }
  in
  (List.map (fun c -> (c, project c)) cs, result_type)

let cursor_of n = Printf.sprintf "pos:%d" n

let position_of = function
  | "" -> None
  | c -> (
      match Scanf.sscanf c "pos:%d%!" Fun.id with
      | n -> Some n
      | exception _ -> bad "Invalid query cursor.")

let batch t (q : V1.Query.t)
    (rs, (result_type : V1.Query_result_batch_entity_result_type.t)) at =
  let n = List.length rs in
  let start = Option.value ~default:0 (position_of q.start_cursor) in
  let stop = min n (Option.value ~default:n (position_of q.end_cursor)) in
  let avail = max 0 (stop - start) in
  let skipped = min q.offset avail in
  let after_offset = avail - skipped in
  let wanted =
    match q.limit with Some l -> min l after_offset | None -> after_offset
  in
  let given = min wanted t.batch_size in
  let first = start + skipped in
  let results =
    List.filteri (fun i _ -> i >= first && i < first + given) rs
    |> List.mapi (fun i ((c : candidate), e) ->
        V1.Entity_result.make ~entity:(Ds.entity_to_raw e)
          ~version:(Int64.of_int c.updated)
          ?create_time:
            (if result_type = FULL then Some (time c.created) else None)
          ?update_time:
            (if result_type = FULL then Some (time c.updated) else None)
          ~cursor:(cursor_of (first + i + 1))
          ())
  in
  let more : V1.Query_result_batch_more_results.t =
    if given < wanted then NOT_FINISHED
    else if q.limit <> None && wanted < after_offset then
      MORE_RESULTS_AFTER_LIMIT
    else if q.end_cursor <> "" && stop < n then MORE_RESULTS_AFTER_CURSOR
    else NO_MORE_RESULTS
  in
  V1.Query_result_batch.make ~entity_results:results
    ~entity_result_type:result_type
    ~end_cursor:(cursor_of (first + given))
    ~skipped_results:skipped
    ?skipped_cursor:(if skipped > 0 then Some (cursor_of first) else None)
    ~more_results:more
    ~read_time:(time (Option.value ~default:t.now at))
    ()

let namespace (p : V1.Partition_id.t option) =
  match p with Some p -> p.namespace_id | None -> ""

(* A literal in a GQL string (a quote, or a digit not in a binding site
   [@1] nor in a backquoted name), refused unless allowLiterals. *)
let has_literal s =
  let n = String.length s in
  let rec go i ~quoted ~binding =
    if i >= n then false
    else
      match s.[i] with
      | '`' -> go (i + 1) ~quoted:(not quoted) ~binding:false
      | _ when quoted -> go (i + 1) ~quoted ~binding:false
      | '\'' | '"' -> true
      | '@' -> go (i + 1) ~quoted ~binding:true
      | '0' .. '9' when binding -> go (i + 1) ~quoted ~binding
      | '0' .. '9' -> true
      | ('a' .. 'z' | 'A' .. 'Z' | '_') when binding ->
          go (i + 1) ~quoted ~binding
      | 'a' .. 'z' | 'A' .. 'Z' | '_' ->
          (* A word: its digits are part of a name. *)
          let j = ref i in
          while
            !j < n
            &&
            match s.[!j] with
            | 'a' .. 'z' | 'A' .. 'Z' | '_' | '0' .. '9' -> true
            | _ -> false
          do
            incr j
          done;
          go !j ~quoted ~binding:false
      | _ -> go (i + 1) ~quoted ~binding:false
  in
  go 0 ~quoted:false ~binding:false

let run_query t body =
  let r = decode V1.Run_query_request.jsont body in
  check_db t r.database_id;
  let at, x = read_at t r.read_options in
  let ns = namespace r.partition_id in
  let q, parsed =
    match r.query_type with
    | Some (Query q) -> (q, None)
    | Some (Gql_query g) -> (
        if (not g.allow_literals) && has_literal g.query_string then
          bad "Disallowed literal in the GQL query (allowLiterals is false).";
        match List.assoc_opt g.query_string t.gql with
        | Some f ->
            let q = f g in
            (q, Some q)
        | None -> bad ("GQL query not registered in the fake: " ^ g.query_string)
        )
    | None -> bad "no query"
  in
  let rs = results ?at ?x t ns q in
  F.json
    (encode V1.Run_query_response.jsont
       (V1.Run_query_response.make ~batch:(batch t q rs at) ?query:parsed ()))

let run_aggregation_query t body =
  let r = decode V1.Run_aggregation_query_request.jsont body in
  check_db t r.database_id;
  let at, x = read_at t r.read_options in
  let ns = namespace r.partition_id in
  let aq =
    match r.query_type with
    | Some (Aggregation_query a) -> a
    | _ -> bad "an aggregation query only"
  in
  let q = Option.value ~default:(V1.Query.make ()) aq.nested_query in
  let rs, _ = results ?at ?x t ns q in
  let rs =
    List.filteri
      (fun i _ -> match q.limit with Some l -> i < l | None -> true)
      rs
  in
  let values p =
    List.concat_map
      (fun ((c : candidate), _) ->
        List.filter_map
          (fun v -> match v with Ds.Int _ | Double _ -> Some v | _ -> None)
          (values_at (Some c.ckey) c.entity p))
      rs
  in
  let props =
    List.fold_left
      (fun m (a : V1.Aggregation.t) ->
        let v : Ds.value =
          match a.operator with
          | Some (Count { up_to }) ->
              let n = List.length rs in
              Int
                (Int64.of_int
                   (match up_to with
                   | Some u -> min n (Int64.to_int u)
                   | None -> n))
          | Some (Sum { property }) ->
              let vs = values (Option.get property).name in
              if List.for_all (function Ds.Int _ -> true | _ -> false) vs then
                Int
                  (List.fold_left
                     (fun s -> function Ds.Int i -> Int64.add s i | _ -> s)
                     0L vs)
              else
                Double
                  (List.fold_left (fun s v -> s +. Option.get (num v)) 0. vs)
          | Some (Avg { property }) -> (
              match values (Option.get property).name with
              | [] -> Null
              | vs ->
                  Double
                    (List.fold_left (fun s v -> s +. Option.get (num v)) 0. vs
                    /. float (List.length vs)))
          | None -> bad "an aggregation without operator"
        in
        SM.add a.alias (Ds.value_to_raw v) m)
      SM.empty aq.aggregations
  in
  F.json
    (encode V1.Run_aggregation_query_response.jsont
       (V1.Run_aggregation_query_response.make
          ~batch:
            (V1.Aggregation_result_batch.make
               ~aggregation_results:
                 [ V1.Aggregation_result.make ~aggregate_properties:props () ]
               ~more_results:NO_MORE_RESULTS
               ~read_time:(time (Option.value ~default:t.now at))
               ())
          ()))

(* Dispatch *)

let verb_of target =
  let path =
    match String.index_opt target '?' with
    | Some i -> String.sub target 0 i
    | None -> target
  in
  match String.rindex_opt path ':' with
  | Some i ->
      (String.sub path 0 i, String.sub path (i + 1) (String.length path - i - 1))
  | None -> (path, "")

let routing_ok t (r : F.request) =
  t.database = ""
  ||
  match List.assoc_opt "x-goog-request-params" r.headers with
  | Some v ->
      List.mem ("database_id=" ^ t.database) (String.split_on_char '&' v)
      && List.mem ("project_id=" ^ t.project) (String.split_on_char '&' v)
  | None -> false

let handle_request t (r : F.request) =
  let path, verb = verb_of r.target in
  if path <> "/v1/projects/" ^ t.project then
    fail 403 "The caller does not have permission" "PERMISSION_DENIED"
  else if not (routing_ok t r) then
    bad
      (Printf.sprintf
         "Missing routing header. Please fill in the request header with \
          format x-goog-request-params:project_id=%s&database_id=%s."
         t.project t.database)
  else
    match (r.meth, verb) with
    | "POST", "lookup" -> lookup t r.body
    | "POST", "commit" -> commit t r.body
    | "POST", "runQuery" -> run_query t r.body
    | "POST", "runAggregationQuery" -> run_aggregation_query t r.body
    | "POST", "beginTransaction" -> begin_transaction t r.body
    | "POST", "rollback" -> rollback t r.body
    | "POST", "allocateIds" -> allocate_ids t r.body
    | "POST", "reserveIds" -> reserve_ids t r.body
    | _ -> fail 404 "not found" "NOT_FOUND"

let handle t (r : F.request) =
  let _, verb = verb_of r.target in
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

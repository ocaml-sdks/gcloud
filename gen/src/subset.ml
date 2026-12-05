(* Subsets of a Discovery document (dev/notes/subset.md): the methods a
   methods file selects, those their operations need to be polled, and the
   schemas they reach, as a Discovery document of its own (pruned), which
   generates as the whole document would for those methods.

   A methods file lists method ids, one per line: compute.instances.get,
   or without the API's prefix (instances.get); a trailing * selects the
   ids starting with what precedes it, as text: instances.* ,
   projects.locations.publishers.models.* , instances.get* ; # starts a
   comment.

   What is kept:
   - the methods selected, in the document's order;
   - if one of them answers a standard long-running operation
     (google.longrunning.Operation), the API's operations.get and the
     operations.cancel of its resource, as Discovery.standard_poller
     chooses them for the whole document: the generated poller embeds
     their paths (it does not call their functions). Compute's operations,
     polled at their selfLink (Discovery.Self_link), need nothing;
   - the schemas reachable from the methods kept (any $ref in a method:
     request, response, parameters), through any $ref in a schema
     (members, items, additionalProperties), and, for a method answering a
     standard operation, its result type in the annotations (as
     Discovery.convert types it; its metadata type is not used);
   - the resources with a method kept or a subresource kept, and every
     other member of the document as it is.

   The names of the types (Discovery.naming) depend on the whole document:
   the pruned one records those its own schemas would not give, so that
   its binding names them as the whole document's does. *)

type json = Yojson.Safe.t

let member = Discovery.member
let str = Discovery.str
let assoc = Discovery.assoc

(* ---------------------------------------------------------------------- *)
(* JSON, written in a fixed layout (two spaces, a member per line), members
   in their order: the document's own, sorted in Google's. *)

let escape b s =
  Buffer.add_char b '"';
  String.iter
    (function
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_string b "\\n"
      | '\r' -> Buffer.add_string b "\\r"
      | '\t' -> Buffer.add_string b "\\t"
      | '\b' -> Buffer.add_string b "\\b"
      | '\012' -> Buffer.add_string b "\\f"
      | c when Char.code c < 0x20 ->
          Buffer.add_string b (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char b c)
    s;
  Buffer.add_char b '"'

let to_string (j : json) =
  let b = Buffer.create 65536 in
  (* Yojson before 3 has `Tuple and `Variant too, which documents do not
     use. *)
  let[@warning "-11"] rec go indent (j : json) =
    match j with
    | `Null -> Buffer.add_string b "null"
    | `Bool x -> Buffer.add_string b (string_of_bool x)
    | `Int i -> Buffer.add_string b (string_of_int i)
    | `Intlit s -> Buffer.add_string b s
    | `Float _ -> Buffer.add_string b (Yojson.Safe.to_string j)
    | `String s -> escape b s
    | `Assoc [] -> Buffer.add_string b "{}"
    | `List [] -> Buffer.add_string b "[]"
    | `Assoc kv ->
        let i = indent ^ "  " in
        Buffer.add_string b "{\n";
        List.iteri
          (fun n (k, v) ->
            if n > 0 then Buffer.add_string b ",\n";
            Buffer.add_string b i;
            escape b k;
            Buffer.add_string b ": ";
            go i v)
          kv;
        Buffer.add_string b ("\n" ^ indent ^ "}")
    | `List l ->
        let i = indent ^ "  " in
        Buffer.add_string b "[\n";
        List.iteri
          (fun n v ->
            if n > 0 then Buffer.add_string b ",\n";
            Buffer.add_string b i;
            go i v)
          l;
        Buffer.add_string b ("\n" ^ indent ^ "]")
    | j -> Buffer.add_string b (Yojson.Safe.to_string j)
  in
  go "" j;
  Buffer.add_char b '\n';
  Buffer.contents b

(* ---------------------------------------------------------------------- *)
(* Methods and selection *)

(* The methods of a document, in its order: id, resource path, name, and
   the method. *)
let methods (doc : json) =
  let rec go prefix r =
    List.map
      (fun (n, m) ->
        let id =
          match str "id" m with
          | Some i -> i
          | None -> String.concat "." (prefix @ [ n ])
        in
        (id, prefix, n, m))
      (assoc "methods" r)
    @ List.concat_map
        (fun (n, r) -> go (prefix @ [ n ]) r)
        (assoc "resources" r)
  in
  go [] doc

let ids doc = List.map (fun (id, _, _, _) -> id) (methods doc)

(* An id without its API's prefix (instances.get for compute.instances.get;
   Admin's directory.users.get: users.get). *)
let short id =
  match String.index_opt id '.' with
  | Some i -> String.sub id (i + 1) (String.length id - i - 1)
  | None -> id

(* The entries of a methods file: line number and text. *)
let read_selection file =
  let lines =
    String.split_on_char '\n'
      (In_channel.with_open_bin file In_channel.input_all)
  in
  List.concat
    (List.mapi
       (fun i l ->
         let l =
           match String.index_opt l '#' with
           | Some j -> String.sub l 0 j
           | None -> l
         in
         match String.trim l with "" -> [] | e -> [ (i + 1, e) ])
       lines)

let matches entry id =
  let n = String.length entry in
  if n > 0 && entry.[n - 1] = '*' then
    let p = String.sub entry 0 (n - 1) in
    String.starts_with ~prefix:p id || String.starts_with ~prefix:p (short id)
  else entry = id || entry = short id

(* Levenshtein distance, for suggestions. *)
let distance a b =
  let m = String.length a and n = String.length b in
  let d = Array.make_matrix (m + 1) (n + 1) 0 in
  for i = 0 to m do
    d.(i).(0) <- i
  done;
  for j = 0 to n do
    d.(0).(j) <- j
  done;
  for i = 1 to m do
    for j = 1 to n do
      d.(i).(j) <-
        min
          (min (d.(i - 1).(j) + 1) (d.(i).(j - 1) + 1))
          (d.(i - 1).(j - 1) + if a.[i - 1] = b.[j - 1] then 0 else 1)
    done
  done;
  d.(m).(n)

(* The nearest id (as written: with its prefix or not) or prefix, if near
   enough. *)
let suggestion entry all =
  let n = String.length entry in
  let prefix = n > 0 && entry.[n - 1] = '*' in
  (* Written with the API's prefix: compared with whole ids. *)
  let with_prefix =
    match String.index_opt entry '.' with
    | Some i ->
        let p = String.sub entry 0 (i + 1) in
        List.exists (String.starts_with ~prefix:p) all
    | None -> false
  in
  let candidates =
    if prefix then
      (* The resources' prefixes: instances.* *)
      List.sort_uniq compare
        (List.filter_map
           (fun id ->
             let id = if with_prefix then id else short id in
             match String.rindex_opt id '.' with
             | Some i -> Some (String.sub id 0 (i + 1) ^ "*")
             | None -> None)
           all)
    else List.map (fun id -> if with_prefix then id else short id) all
  in
  let best =
    List.fold_left
      (fun acc c ->
        let d = distance entry c in
        match acc with Some (_, d') when d' <= d -> acc | _ -> Some (c, d))
      None candidates
  in
  match best with Some (c, d) when d <= max 2 (n / 3) -> Some c | _ -> None

exception Error of string

(* The ids a methods file selects, in the document's order; an entry
   matching nothing, or no entry, is an error. *)
let select ~file doc =
  let api =
    Printf.sprintf "%s:%s"
      (Option.value ~default:"" (str "name" doc))
      (Option.value ~default:"" (str "version" doc))
  in
  let all = ids doc in
  let entries = read_selection file in
  if entries = [] then
    raise (Error (Printf.sprintf "%s: no method selected" file));
  let pruned = member Discovery.record_member doc <> None in
  let errors =
    List.filter_map
      (fun (line, e) ->
        if List.exists (matches e) all then None
        else
          Some
            (Printf.sprintf "%s:%d: %s matches no method of %s%s%s" file line e
               api
               (if pruned then " (a pruned document: prune the whole one again)"
                else "")
               (* A pruned document lacks most ids: no suggestion. *)
               (match if pruned then None else suggestion e all with
               | Some s -> Printf.sprintf " (did you mean %s?)" s
               | None -> "")))
      entries
  in
  if errors <> [] then raise (Error (String.concat "\n" errors));
  List.filter (fun id -> List.exists (fun (_, e) -> matches e id) entries) all

(* ---------------------------------------------------------------------- *)
(* Pruning *)

let rec refs acc (j : json) =
  match j with
  | `Assoc kv ->
      List.fold_left
        (fun acc (k, v) ->
          match (k, v) with "$ref", `String r -> r :: acc | _ -> refs acc v)
        acc kv
  | `List l -> List.fold_left refs acc l
  | _ -> acc

(* The document of the methods [keep] (ids) and the schemas reachable from
   them and from [roots], with the record [x-gcloud-gen]: [source], the
   methods [added] and why, and the names [naming]. *)
let build ~source ~added ~roots ~naming doc keep =
  let kept_method id = List.mem id keep in
  let prune_methods r =
    List.filter
      (fun (n, m) -> kept_method (Option.value ~default:n (str "id" m)))
      (assoc "methods" r)
  in
  let rebuild r (ms, rs) =
    match r with
    | `Assoc kv ->
        `Assoc
          (List.filter_map
             (fun (k, v) ->
               match k with
               | "methods" -> if ms = [] then None else Some (k, `Assoc ms)
               | "resources" -> if rs = [] then None else Some (k, `Assoc rs)
               | _ -> Some (k, v))
             kv)
    | j -> j
  in
  let rec tree r =
    List.filter_map
      (fun (n, r) ->
        let ms = prune_methods r and rs = tree r in
        if ms = [] && rs = [] then None else Some (n, rebuild r (ms, rs)))
      (assoc "resources" r)
  in
  let schemas = assoc "schemas" doc in
  let reached = Hashtbl.create 256 in
  let rec visit r =
    if not (Hashtbl.mem reached r) then
      match List.assoc_opt r schemas with
      | Some s ->
          Hashtbl.add reached r ();
          List.iter visit (refs [] s)
      | None -> ()
  in
  List.iter
    (fun (id, _, _, m) -> if kept_method id then List.iter visit (refs [] m))
    (methods doc);
  List.iter visit roots;
  let pairs l =
    `Assoc (List.map (fun (k, v) -> (k, `String v)) (List.sort compare l))
  in
  let record =
    `Assoc
      ([
         ( "comment",
           `String
             "Pruned by gcloud-gen --methods: the methods of a methods file, \
              those its operations are polled with, and the schemas they \
              reach. gcloud-gen generates them from this document as from the \
              whole one, their types named as there." );
       ]
      @ (match source with Some s -> [ ("source", `String s) ] | None -> [])
      @ (match added with [] -> [] | l -> [ ("added", pairs l) ])
      @ List.filter_map
          (fun (k, l) -> if l = [] then None else Some (k, pairs l))
          [
            ("schemaNames", naming.Discovery.schema_names);
            ("inlineNames", naming.inline_names);
            ("parameterNames", naming.param_names);
          ])
  in
  match doc with
  | `Assoc kv ->
      `Assoc
        (List.filter_map
           (fun (k, v) ->
             match k with
             | "resources" -> (
                 match tree doc with [] -> None | rs -> Some (k, `Assoc rs))
             | "methods" -> (
                 match prune_methods doc with
                 | [] -> None
                 | ms -> Some (k, `Assoc ms))
             | "schemas" ->
                 Some
                   ( k,
                     `Assoc
                       (List.filter
                          (fun (n, _) -> Hashtbl.mem reached n)
                          schemas) )
             | k when k = Discovery.record_member -> None
             | _ -> Some (k, v))
           kv
        @ [ (Discovery.record_member, record) ])
  | j -> j

(* The names of [n] that [full]'s give otherwise, for the methods [keep]
   and the schemas [schemas] (Discovery names). *)
let differences ~keep ~schemas (full : Discovery.naming) (n : Discovery.naming)
    =
  let owner loc =
    let stop = String.index_from_opt loc 0 in
    let cut =
      List.fold_left
        (fun acc c -> match stop c with Some i -> min acc i | None -> acc)
        (String.length loc) [ '.'; '['; '{' ]
    in
    String.sub loc 0 cut
  in
  let diff ~kept full mine =
    List.filter
      (fun (k, v) -> kept k && List.assoc_opt k mine <> Some v)
      (List.sort_uniq compare full)
  in
  {
    Discovery.schema_names =
      diff ~kept:(fun k -> List.mem k schemas) full.schema_names n.schema_names;
    inline_names =
      diff
        ~kept:(fun k -> List.mem (owner k) schemas)
        full.inline_names n.inline_names;
    param_names =
      diff
        ~kept:(fun k ->
          match String.index_opt k ' ' with
          | Some i -> List.mem (String.sub k 0 i) keep
          | None -> false)
        full.param_names n.param_names;
  }

let union (a : Discovery.naming) (b : Discovery.naming) =
  let u x y = List.sort_uniq compare (x @ y) in
  {
    Discovery.schema_names = u a.schema_names b.schema_names;
    inline_names = u a.inline_names b.inline_names;
    param_names = u a.param_names b.param_names;
  }

let restrict ~keep ~schemas (r : Discovery.naming) =
  differences ~keep ~schemas r Discovery.no_naming

(* Written and read back, as from a file. *)
let reparse j = Yojson.Safe.from_string (to_string j)

(* The pruned document of [doc] for the methods [selected] (ids): with
   [results] (method id, annotated result type: Discovery name), and the
   API's status operation if any ([status_schema]: its schema, polled at
   its selfLink). Returns the document and what was added, with why. *)
let prune ?source ~results ~operation_names ~status_schema ~selected doc =
  let source =
    match source with
    | Some _ -> source
    | None -> Option.bind (member Discovery.record_member doc) (str "source")
  in
  let schemas = assoc "schemas" doc in
  let schema_of r = List.assoc_opt r schemas in
  let all = methods doc in
  let response m = Option.bind (member "response" m) (str "$ref") in
  let standard m =
    match response m with
    | Some r when Some r <> status_schema ->
        Option.fold ~none:false ~some:Discovery.is_standard_operation
          (schema_of r)
    | _ -> false
  in
  let selected_standard =
    List.filter (fun (id, _, _, m) -> List.mem id selected && standard m) all
  in
  let poll =
    if selected_standard = [] then []
    else
      match Discovery.standard_poller ~operation_names ~schema_of doc with
      | Some (_, Some (get, cancel)) ->
          let first =
            match selected_standard with (id, _, _, _) :: _ -> id | [] -> ""
          in
          List.filter
            (fun (id, _) -> not (List.mem id selected))
            (( get,
               Printf.sprintf "operations.get: polls the operations of %s" first
             )
            :: Option.to_list
                 (Option.map
                    (fun c ->
                      ( c,
                        Printf.sprintf
                          "operations.cancel: cancels the operations of %s"
                          first ))
                    cancel))
      | _ -> []
  in
  let keep =
    List.filter
      (fun id -> List.mem id selected || List.mem_assoc id poll)
      (List.map (fun (id, _, _, _) -> id) all)
  in
  (* The annotated results of the standard operations kept (as
     Discovery.convert types them: Typed when in the document). *)
  let roots =
    List.filter_map
      (fun (id, _, _, m) ->
        if List.mem id keep && standard m then
          match List.assoc_opt id results with
          | Some t when List.mem_assoc t schemas -> Some t
          | _ -> None
        else None)
      all
  in
  let full = (Discovery.convert doc).naming in
  let start = Discovery.fixed_naming doc in
  let rec loop i naming =
    let d = reparse (build ~source ~added:poll ~roots ~naming doc keep) in
    let kept_schemas = List.map fst (assoc "schemas" d) in
    let mine = (Discovery.convert d).naming in
    let diffs = differences ~keep ~schemas:kept_schemas full mine in
    if diffs = Discovery.no_naming then d
    else if i >= 10 then failwith "Subset.prune: names do not converge"
    else loop (i + 1) (union naming diffs)
  in
  let kept_schemas =
    List.map fst
      (assoc "schemas"
         (build ~source ~added:poll ~roots ~naming:Discovery.no_naming doc keep))
  in
  let d = loop 0 (restrict ~keep ~schemas:kept_schemas start) in
  (d, poll)

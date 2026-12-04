(* Live check of Gcloud_firestore, once for every runner, in the project
   GCLOUD_CHECK_PROJECT, on a named Native database: the one named by
   GCLOUD_CHECK_FIRESTORE_DATABASE (which must be named
   gcloud-ocaml-check-*, and is kept), or else one created here,
   gcloud-ocaml-check-RANDOM in europe-west1 (no delete protection, no
   point-in-time recovery), deleted at the end, also on failure. Never the
   (default) database. Documents go in collections named
   gcloud-ocaml-check-fs-RUNNER-RANDOM, deleted at the end, also on failure;
   then the collections at the top of the database are listed, to see that
   none of them is left.

   Checked: values (NaN, infinities, nanoseconds, vectors...), ids that
   need encoding in URLs (in gets, lists, query parents and collection
   ids), writes with preconditions, masks and transforms, single-field
   queries (no index to create), document cursors, limit_to_last, a query
   needing a composite index (FAILED_PRECONDITION), aggregations,
   transactions (an optimistic conflict retried, read-only at a time, a
   failure, a cancellation releasing the locks), batch_write; orders
   completed with inequality fields (opt-in,
   GCLOUD_CHECK_FIRESTORE_INDEXES=yes: four composite indexes created at
   the start, in the check's database, deleted with it); and the time and memory
   of a query of 1,000 documents of 1 KiB, whole and by pages. *)

module G = Gcloud_runtime
module Fs = Gcloud_firestore
module V1 = Gcloud_firestore_v1

module type RUNNER = sig
  include Fs.S

  val name : string
  val client : client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val now : unit -> float
  val run_op : 'a G.op -> 'a io
  val wait : 'a G.Operation.t -> 'a io

  val doc_ids : Fs.collection -> string list io
  (** Through the instance's stream. *)

  val cancel_in_transaction :
    Fs.database -> (transaction -> unit io) -> string io
  (** Runs a transaction doing [f], then waiting; cancels it once [f] is
      done; how it ended. *)
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline "Set GCLOUD_CHECK_PROJECT.";
      exit 2

let prefix = "gcloud-ocaml-check-"

(* The peak resident memory of this process (Linux), in KiB. *)
let vm_hwm () =
  match open_in "/proc/self/status" with
  | exception Sys_error _ -> -1
  | ic ->
      let rec go () =
        match input_line ic with
        | exception End_of_file -> -1
        | l when String.starts_with ~prefix:"VmHWM:" l ->
            Scanf.sscanf l "VmHWM: %d kB" Fun.id
        | _ -> go ()
      in
      let v = go () in
      close_in ic;
      v

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let project = project ()
  let () = Random.self_init ()
  let hex () = Printf.sprintf "%08x" (Random.bits () land 0xffffffff)
  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let failures = ref 0
  let fp = Fs.Field_path.of_string

  let check what b =
    if not b then (
      incr failures;
      pr "FAILED: %s" what)
    else pr "ok: %s" what

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let describe = function
    | Ok _ -> "ok"
    | Error e when Fs.is_not_found e -> "NOT_FOUND"
    | Error e when Fs.is_already_exists e -> "ALREADY_EXISTS"
    | Error (G.Error (Api { status = Some "FAILED_PRECONDITION"; message; _ }))
      ->
        (* The message, up to its link to create an index. *)
        let m =
          match String.index_opt message ':' with
          | Some i when i < String.length message - 1 -> String.sub message 0 i
          | _ -> message
        in
        "FAILED_PRECONDITION (" ^ m ^ ")"
    | Error e when Fs.is_aborted e -> "ABORTED"
    | Error (G.Error e) -> Format.asprintf "%a" G.pp_error e
    | Error e -> Printexc.to_string e

  let c = R.client

  let rec iter f = function
    | [] -> R.return ()
    | x :: l ->
        let* () = f x in
        iter f l

  let chunks n l =
    let rec go acc cur k = function
      | [] -> List.rev (if cur = [] then acc else List.rev cur :: acc)
      | x :: l ->
          if k = n then go (List.rev cur :: acc) [ x ] 1 l
          else go acc (x :: cur) (k + 1) l
    in
    go [] [] 0 l

  let field (d : Fs.document option) p =
    match d with Some d -> Fs.field d.fields (fp p) | None -> None

  let show_value = function
    | Some v -> Format.asprintf "%a" Fs.pp_value v
    | None -> "-"

  (* The documents written, to delete. *)
  let written = ref []

  let note d =
    if not (List.exists (Fs.equal_doc d) !written) then written := d :: !written

  let set ?merge ?transforms d f =
    note d;
    R.set ?merge ?transforms c d f

  (* Review 4, 2: the composite indexes the queries of [orders] need,
     created at the start, in the check's database (deleted with it):
     opt-in, GCLOUD_CHECK_FIRESTORE_INDEXES=yes, as the four indexes take
     about 7 minutes to build (403 s, live on 2026-12-04). *)
  let with_indexes =
    Sys.getenv_opt "GCLOUD_CHECK_FIRESTORE_INDEXES" = Some "yes"

  let create_indexes db group =
    let parent =
      Printf.sprintf "%s/collectionGroups/%s" (Fs.database_name db) group
    in
    let index fields =
      R.run_op
        (V1.Projects.Databases.Collection_groups.Indexes.create ~parent
           ~body:
             (V1.Index.make ~query_scope:COLLECTION
                ~fields:
                  (List.map
                     (fun (f, o) ->
                       V1.Index_field.make ~field_path:f ~value_mode:(Order o)
                         ())
                     fields)
                ())
           ())
    in
    if not with_indexes then R.return []
    else
      let* i1 = index [ ("x", ASCENDING); ("a", ASCENDING) ] in
      let* i2 = index [ ("x", DESCENDING); ("a", DESCENDING) ] in
      let* i3 =
        index [ ("x", ASCENDING); ("a", ASCENDING); ("b", ASCENDING) ]
      in
      (* limit_to_last runs the orders reversed. *)
      let* i4 =
        index [ ("x", DESCENDING); ("a", DESCENDING); ("b", DESCENDING) ]
      in
      R.return [ i1; i2; i3; i4 ]

  (* Review 4, 2: inequality fields completing explicit orders: the
     results of run_query, and the same through fold_query's pages, the
     document cursors and limit_to_last. *)
  let orders coll indexes =
    pr "== orders completed with inequality fields (review 4, 2)";
    let t0 = R.now () in
    let* () =
      List.fold_left
        (fun acc op ->
          let* () = acc in
          let* _ = R.wait op in
          R.return ())
        (R.return ()) indexes
    in
    pr "  4 composite indexes ready %.0f s after the check's start"
      (R.now () -. t0);
    let docs =
      [ ("d1", 3, 9); ("d2", 1, 8); ("d3", 2, 7); ("d4", 5, 6); ("d5", 4, 5) ]
    in
    let* () =
      List.fold_left
        (fun acc (id, a, b) ->
          let* () = acc in
          let d = Fs.doc coll id in
          note d;
          let* _ =
            R.set c d [ ("x", Fs.int 1); ("a", Fs.int a); ("b", Fs.int b) ]
          in
          R.return ())
        (R.return ()) docs
    in
    let ids l =
      String.concat " " (List.map (fun (d : Fs.document) -> Fs.doc_id d.doc) l)
    in
    let rec case name q expected =
      let* r = attempt (fun () -> run_case name q expected) in
      match r with
      | Ok () -> R.return ()
      | Error _ ->
          check (name ^ ": " ^ describe r) false;
          R.return ()
    and run_case name q expected =
      let* all = R.run_query c q in
      let n = List.length all in
      if n < 3 then failwith (Printf.sprintf "%d results" n);
      let fold n =
        let* l =
          R.fold_query ~page_size:n c q (fun l d -> R.return (d :: l)) []
        in
        R.return (List.rev l)
      in
      let* by1 = fold 1 in
      let* by2 = fold 2 in
      let nth = List.nth all in
      let* after = R.run_query c Fs.Query.(q |> start_after_document (nth 1)) in
      let* before =
        R.run_query c Fs.Query.(q |> end_before_document (nth (n - 1)))
      in
      let* last = R.run_query c Fs.Query.(q |> limit_to_last 2) in
      pr
        "  %s: %s | by 1: %s | by 2: %s | after the 2nd: %s | before the last: \
         %s | last 2: %s"
        name (ids all) (ids by1) (ids by2) (ids after) (ids before) (ids last);
      let drop n l = List.filteri (fun i _ -> i >= n) l in
      let take n l = List.filteri (fun i _ -> i < n) l in
      check
        (name ^ ": as documented, and the same by pages and cursors")
        (ids all = expected
        && ids by1 = expected
        && ids by2 = expected
        && ids after = ids (drop 2 all)
        && ids before = ids (take (n - 1) all)
        && ids last = ids (drop (n - 2) all));
      R.return ()
    in
    let open Fs.Query in
    let q = collection coll in
    let a = fp "a" and b = fp "b" and x = fp "x" in
    let* () =
      case "a > 0, order by x"
        (q |> where (Fs.Filter.gt a (Fs.int 0)) |> order_by x)
        "d2 d3 d1 d5 d4"
    in
    let* () =
      case "a > 0, order by x desc"
        (q
        |> where (Fs.Filter.gt a (Fs.int 0))
        |> order_by ~direction:Descending x)
        "d4 d5 d1 d3 d2"
    in
    let* () =
      case "b < 9 and a > 1, order by x"
        (q
        |> where (Fs.Filter.lt b (Fs.int 9))
        |> where (Fs.Filter.gt a (Fs.int 1))
        |> order_by x)
        "d3 d5 d4"
    in
    case "a > 0, order by a desc"
      (q
      |> where (Fs.Filter.gt a (Fs.int 0))
      |> order_by ~direction:Descending a)
      "d4 d5 d1 d3 d2"

  let checks db root =
    let coll id = Fs.collection db (root ^ "-" ^ id) in
    let* indexes = create_indexes db (root ^ "-ordered") in
    pr "== values";
    let vals = Fs.doc (coll "values") "all" in
    let ts =
      Option.get
        (Ptime.add_span
           (Option.get (Ptime.of_float_s 1.7e9))
           (Ptime.Span.v (0, 123_456_789_000L)))
    in
    let all : Fs.fields =
      [
        ("null", Null);
        ("t", Bool true);
        ("max", Int Int64.max_int);
        ("min", Int Int64.min_int);
        ("d", Double 0.1);
        ("nan", Double nan);
        ("inf", Double infinity);
        ("ninf", Double neg_infinity);
        ("ts", Timestamp ts);
        ("s", String "h\xc3\xa9 \xe2\x82\xac \"q\"");
        ("b", Bytes (String.init 256 Char.chr));
        ("r", Reference (Fs.doc (coll "x") "y"));
        ("g", Geo_point { latitude = 48.85; longitude = -2.35 });
        ("a", Array [ Fs.int 1; String "x"; Map [ ("k", Null) ] ]);
        ("m", Map [ ("z", Fs.int 1); ("a", Map []); ("odd key.`", Bool false) ]);
        ("v", Vector [ 0.25; -1.; 3. ]);
      ]
    in
    let* _ = set vals all in
    let* d = R.get c vals in
    let got = (Option.get d).fields in
    List.iter
      (fun (k, v) ->
        let v =
          match v with
          | Fs.Timestamp t -> Fs.Timestamp (Ptime.truncate ~frac_s:6 t)
          | v -> v
        in
        match List.assoc_opt k got with
        | Some w when Fs.equal_value v w -> ()
        | w ->
            check
              (Printf.sprintf "%s: %s, read %s" k (show_value (Some v))
                 (show_value w))
              false)
      all;
    check
      (Printf.sprintf "%d values read back equal (ts truncated to %s)"
         (List.length all)
         (show_value (List.assoc_opt "ts" got)))
      (List.length got = List.length all);
    pr "== ids";
    let odd = coll "odd" in
    let ids =
      [
        "pl+us";
        "x:commit";
        "sp ace";
        "(par)";
        "a=b&c";
        "%41";
        "\xc3\xa9t\xc3\xa9";
        "q?x#y";
        "x:runQuery";
      ]
    in
    let* () =
      iter
        (fun id ->
          let d = Fs.doc odd id in
          let* _ = set d [ ("id", String id) ] in
          let* r = R.get c d in
          check
            (Printf.sprintf "get %S" id)
            (match r with
            | Some { fields = [ ("id", String s) ]; doc; _ } ->
                s = id && Fs.doc_id doc = id
            | _ -> false);
          let sub = Fs.doc (Fs.subcollection d "sub") "s" in
          let* _ = set sub [ ("in", String id) ] in
          let* docs =
            R.run_query c (Fs.Query.collection (Fs.subcollection d "sub"))
          in
          let* cids =
            R.fold_collection_ids c (`Doc d) (fun a s -> R.return (s :: a)) []
          in
          check
            (Printf.sprintf "query and collection ids under %S" id)
            (List.length docs = 1 && cids = [ "sub" ]);
          R.return ())
        ids
    in
    let* l = R.doc_ids odd in
    check
      (Printf.sprintf "listed: %s" (String.concat " | " l))
      (List.sort compare l = List.sort compare ids);
    pr "== writes";
    let users = coll "users" in
    let alice = Fs.doc users "alice" in
    note alice;
    let* r =
      R.create c alice
        [
          ("name", String "Alice");
          ("age", Fs.int 30);
          ("address", Map [ ("city", String "Paris"); ("zip", String "75001") ]);
        ]
    in
    check "create" (r.update_time <> None);
    let* r = attempt (fun () -> R.create c alice [ ("x", Null) ]) in
    check
      ("create again: " ^ describe r)
      (match r with Error e -> Fs.is_already_exists e | _ -> false);
    let* r =
      attempt (fun () ->
          R.update c (Fs.doc users "nobody") [ (fp "x", Set Null) ])
    in
    check
      ("update missing: " ^ describe r)
      (match r with Error e -> Fs.is_not_found e | _ -> false);
    let* r =
      attempt (fun () ->
          R.update
            ~precondition:(Update_time (Option.get (Ptime.of_float_s 1e9)))
            c alice
            [ (fp "x", Set Null) ])
    in
    check
      ("update, stale update time: " ^ describe r)
      (match r with Error e -> Fs.is_failed_precondition e | _ -> false);
    let* _ =
      R.update c alice
        [
          (fp "address.city", Set (String "Lyon"));
          (fp "address.zip", Delete);
          (fp "`odd.name`", Set (Bool true));
        ]
    in
    let* d = R.get c alice in
    check "update nested, delete, quoted name"
      (field d "address" = Some (Map [ ("city", String "Lyon") ])
      && field d "`odd.name`" = Some (Bool true)
      && field d "name" = Some (String "Alice"));
    let* r =
      R.update c alice
        [
          (fp "n", Transform (Increment (Fs.int 5)));
          (fp "at", Transform Server_timestamp);
        ]
    in
    let* d = R.get c alice in
    check
      (Printf.sprintf "transforms only: results [%s], others kept"
         (String.concat ", "
            (List.map (fun v -> show_value (Some v)) r.transform_results)))
      (field d "n" = Some (Fs.int 5)
      && field d "name" = Some (String "Alice")
      &&
      match r.transform_results with
      | [ Int 5L; Timestamp _ ] -> true
      | _ -> false);
    let* _ =
      R.update c alice
        [
          (fp "n", Transform (Increment (Double 0.5)));
          (fp "hi", Transform (Maximum (Fs.int 3)));
          (fp "tags", Transform (Array_union [ String "a"; String "b" ]));
        ]
    in
    let* _ =
      R.update c alice [ (fp "tags", Transform (Array_remove [ String "a" ])) ]
    in
    let* d = R.get c alice in
    check
      (Printf.sprintf
         "increment by a double: %s, maximum: %s, array union then remove: %s"
         (show_value (field d "n"))
         (show_value (field d "hi"))
         (show_value (field d "tags")))
      (field d "n" = Some (Double 5.5)
      && field d "hi" = Some (Fs.int 3)
      && field d "tags" = Some (Array [ String "b" ]));
    let bob = Fs.doc users "bob" in
    let* _ =
      set bob [ ("name", String "Bob"); ("tags", Array [ String "a" ]) ]
    in
    let* _ =
      set ~merge:All bob
        [ ("age", Fs.int 40); ("address", Map [ ("city", String "Nice") ]) ]
    in
    let* d = R.get c bob in
    check "set, merge all"
      (field d "name" = Some (String "Bob")
      && field d "address.city" = Some (String "Nice"));
    let* _ =
      set
        ~merge:(Fields [ fp "name"; fp "age" ])
        bob
        [ ("name", String "Robert") ]
    in
    let* d = R.get c bob in
    check "set, merge fields (absent: removed)"
      (field d "name" = Some (String "Robert")
      && field d "age" = None
      && field d "tags" <> None);
    let* b = R.exists c alice in
    let* b' = R.exists c (Fs.doc users "nobody") in
    check "exists (an empty mask)" (b && not b');
    let* d = R.get ~mask:[ fp "address.city" ] c alice in
    check "get with a mask"
      (match d with
      | Some d -> d.fields = [ ("address", Map [ ("city", String "Lyon") ]) ]
      | None -> false);
    let* l = R.get_all c [ bob; Fs.doc users "nobody"; alice; bob ] in
    check "get_all"
      (List.map (fun (_, d) -> d <> None) l = [ true; false; true; true ]);
    let* d = R.get c bob in
    let t_before = Option.get (Option.get d).update_time in
    let* _ = R.update c bob [ (fp "name", Set (String "Bobby")) ] in
    let* old = R.get ~read_time:t_before c bob in
    check "get at an earlier time" (field old "name" = Some (String "Robert"));
    pr "== queries";
    let* () =
      iter
        (fun (id, age) ->
          let* _ =
            set (Fs.doc users id)
              [
                ("name", String id);
                ("age", Fs.int age);
                ( "tags",
                  Array [ String (if age mod 2 = 0 then "even" else "odd") ] );
              ]
          in
          R.return ())
        [ ("carol", 25); ("dave", 35); ("erin", 28); ("frank", 50) ]
    in
    let q = Fs.Query.collection users in
    let ids docs =
      String.concat " "
        (List.map (fun (d : Fs.document) -> Fs.doc_id d.doc) docs)
    in
    let query what q expected =
      let* r = attempt (fun () -> R.run_query c q) in
      (match r with
      | Ok docs ->
          check (Printf.sprintf "%s: %s" what (ids docs)) (ids docs = expected)
      | Error _ -> check (Printf.sprintf "%s: %s" what (describe r)) false);
      R.return ()
    in
    let* () =
      query "age >= 30"
        Fs.Query.(q |> where (Fs.Filter.ge (fp "age") (Fs.int 30)))
        "alice dave frank"
    in
    let* () =
      query "by age desc, limit 2"
        Fs.Query.(q |> order_by ~direction:Descending (fp "age") |> limit 2)
        "frank dave"
    in
    let* () =
      query "by age, limit_to_last 2, start_at 26, end_before 45"
        Fs.Query.(
          q
          |> order_by (fp "age")
          |> start_at [ Fs.int 26 ]
          |> end_before [ Fs.int 45 ]
          |> limit_to_last 2)
        "alice dave"
    in
    let* () =
      query "by age, offset 1, limit 2"
        Fs.Query.(q |> order_by (fp "age") |> offset 1 |> limit 2)
        "erin alice"
    in
    let* () =
      query "in"
        Fs.Query.(
          q
          |> where (Fs.Filter.in_ (fp "name") [ String "carol"; String "dave" ]))
        "carol dave"
    in
    let* () =
      query "not_in"
        Fs.Query.(
          q |> where (Fs.Filter.not_in (fp "age") [ Fs.int 25; Fs.int 35 ]))
        "erin alice frank"
    in
    let* () =
      query "array_contains"
        Fs.Query.(
          q |> where (Fs.Filter.array_contains (fp "tags") (String "even")))
        "erin frank"
    in
    let* () =
      query "or on one field"
        Fs.Query.(
          q
          |> where
               (Fs.Filter.or_
                  [
                    Fs.Filter.lt (fp "age") (Fs.int 26);
                    Fs.Filter.gt (fp "age") (Fs.int 45);
                  ]))
        "carol frank"
    in
    let* r =
      attempt (fun () ->
          R.run_query c
            Fs.Query.(
              q
              |> order_by ~direction:Descending Fs.Field_path.document_id
              |> limit 2))
    in
    pr "by name desc, limit 2: %s"
      (match r with Ok docs -> ids docs | Error _ -> describe r);
    let* docs =
      R.run_query c Fs.Query.(q |> where (Fs.Filter.lt (fp "age") (Fs.int 31)))
    in
    let erin =
      List.find (fun (d : Fs.document) -> Fs.doc_id d.doc = "erin") docs
    in
    let* () =
      query "age < 31, start_after_document erin (orders completed)"
        Fs.Query.(
          q
          |> where (Fs.Filter.lt (fp "age") (Fs.int 31))
          |> start_after_document erin)
        "alice"
    in
    let* docs =
      R.run_query c
        Fs.Query.(q |> where (Fs.Filter.ge (fp "age") (Fs.int 50)) |> select [])
    in
    check "select []: names only"
      (match docs with
      | [ d ] -> d.fields = [] && Fs.doc_id d.doc = "frank"
      | _ -> false);
    let* docs =
      R.run_query c
        Fs.Query.(
          q
          |> where (Fs.Filter.ge (fp "age") (Fs.int 50))
          |> select [ fp "age" ])
    in
    check "select age"
      (match docs with
      | [ d ] -> d.fields = [ ("age", Fs.int 50) ]
      | _ -> false);
    let* n =
      R.fold_query ~page_size:2 c
        Fs.Query.(q |> select [ fp "name" ] |> order_by (fp "age"))
        (fun acc (d : Fs.document) -> R.return (Fs.doc_id d.doc :: acc))
        []
    in
    check "fold_query by 2, select name, by age"
      (List.rev n = [ "carol"; "erin"; "alice"; "dave"; "frank" ]);
    let* r =
      attempt (fun () ->
          R.run_query c
            Fs.Query.(
              q
              |> where (Fs.Filter.eq (fp "name") (String "dave"))
              |> order_by (fp "age")))
    in
    check
      ("a query needing a composite index: " ^ describe r)
      (match r with Error e -> Fs.is_failed_precondition e | Ok _ -> false);
    let* r =
      attempt (fun () ->
          R.run_query c (Fs.Query.collection_group db (root ^ "-users")))
    in
    pr "collection group (no filter): %s"
      (match r with
      | Ok docs -> string_of_int (List.length docs) ^ " documents"
      | Error _ -> describe r);
    pr "== aggregations";
    let aggregate what aggs expected =
      let* r = attempt (fun () -> R.aggregate c q aggs) in
      (match r with
      | Ok a ->
          check
            (Printf.sprintf "%s: %s" what
               (String.concat ", "
                  (List.map (fun (k, v) -> k ^ "=" ^ show_value (Some v)) a)))
            (a = expected)
      | Error _ -> check (Printf.sprintf "%s: %s" what (describe r)) false);
      R.return ()
    in
    let* () = aggregate "count" [ ("n", Count None) ] [ ("n", Int 6L) ] in
    let* () =
      aggregate "sum, avg of a field"
        [ ("total", Sum (fp "age")); ("mean", Avg (fp "age")) ]
        [ ("total", Int 168L); ("mean", Double 33.6) ]
    in
    (* Together, the documents with an age only (6 users, 5 with an
       age). *)
    let* () =
      aggregate "count, sum, avg"
        [
          ("n", Count None); ("total", Sum (fp "age")); ("mean", Avg (fp "age"));
        ]
        [ ("n", Int 5L); ("total", Int 168L); ("mean", Double 33.6) ]
    in
    let* () =
      aggregate "avg of an absent field"
        [ ("none", Avg (fp "nope")) ]
        [ ("none", Null) ]
    in
    let* n = R.count ~up_to:3L c q in
    check (Printf.sprintf "count up to 3: %Ld" n) (n = 3L);
    pr "== commit, batch_write";
    let carol = Fs.doc users "carol" in
    let* r =
      attempt (fun () ->
          R.commit c db
            [
              Fs.Write.update carol [ (fp "age", Set (Fs.int 99)) ];
              Fs.Write.update (Fs.doc users "zed") [ (fp "a", Set Null) ];
            ])
    in
    let* d = R.get c carol in
    check ("atomic commit: " ^ describe r) (field d "age" = Some (Fs.int 25));
    note (Fs.doc users "gina");
    let* rs =
      R.batch_write c db
        [
          Fs.Write.create alice [ ("x", Null) ];
          Fs.Write.set (Fs.doc users "gina") [ ("name", String "gina") ];
          Fs.Write.delete ~precondition:(Exists true) (Fs.doc users "zed");
        ]
    in
    check
      (Printf.sprintf "batch_write: %s"
         (String.concat ", "
            (List.map
               (function
                 | Ok _ -> "ok"
                 | Error (e : G.api_error) ->
                     Printf.sprintf "%d %s" e.code
                       (Option.value ~default:"-" e.status))
               rs)))
      (match rs with
      | [
       Error { status = Some "ALREADY_EXISTS"; _ };
       Ok _;
       Error { status = Some "NOT_FOUND"; _ };
      ] ->
          true
      | _ -> false);
    pr "== transactions";
    let account = Fs.doc (coll "accounts") "a" in
    let* _ = set account [ ("balance", Fs.int 100) ] in
    let balance tx =
      let* d = R.Tx.get tx account in
      R.return (match field d "balance" with Some (Int n) -> n | _ -> -1L)
    in
    let fast = { G.Operation.initial = 0.1; multiplier = 2.; max_delay = 1. } in
    let attempts = ref 0 in
    let* r =
      R.run_transaction ~backoff:fast ~mode:Optimistic c db (fun tx ->
          incr attempts;
          let* b = balance tx in
          let* () =
            if !attempts = 1 then
              let* _ =
                R.update c account [ (fp "balance", Set (Fs.int 500)) ]
              in
              R.return ()
            else R.return ()
          in
          R.Tx.update tx account [ (fp "balance", Set (Int (Int64.sub b 10L))) ];
          R.return b)
    in
    let* d = R.get c account in
    check
      (Printf.sprintf
         "optimistic, a conflict: %d attempts, read %Ld, balance %s" !attempts r
         (show_value (field d "balance")))
      (!attempts = 2 && r = 500L && field d "balance" = Some (Fs.int 490));
    let* r =
      R.run_transaction ~mode:Pessimistic c db (fun tx ->
          let* b = balance tx in
          R.Tx.update tx account [ (fp "balance", Set (Int (Int64.sub b 10L))) ];
          R.return b)
    in
    check "pessimistic, no conflict" (r = 490L);
    let* d = R.get c account in
    let at = Option.get (Option.get d).update_time in
    let* _ = R.update c account [ (fp "balance", Set (Fs.int 7)) ] in
    let* b =
      R.run_read_only ~read_time:at c db (fun tx ->
          let* b = balance tx in
          let* docs = R.Tx.run_query tx (Fs.Query.collection users) in
          let* a =
            R.Tx.aggregate tx (Fs.Query.collection users) [ ("n", Count None) ]
          in
          pr "  in the read-only transaction: %d users, count %s"
            (List.length docs)
            (show_value (List.assoc_opt "n" a));
          R.return b)
    in
    check (Printf.sprintf "read-only at an earlier time: %Ld" b) (b = 480L);
    let* r =
      attempt (fun () ->
          R.run_transaction c db (fun tx ->
              let* _ = balance tx in
              failwith "the function fails"))
    in
    check
      ("a failure: " ^ describe r)
      (match r with Error (Failure _) -> true | _ -> false);
    let t0 = R.now () in
    let* _ = R.update c account [ (fp "after_failure", Set Null) ] in
    check
      (Printf.sprintf "then a write: %.1f s (the lock released by the rollback)"
         (R.now () -. t0))
      (R.now () -. t0 < 10.);
    let* how =
      R.cancel_in_transaction db (fun tx ->
          let* _ = balance tx in
          R.return ())
    in
    let t0 = R.now () in
    let* _ = R.update c account [ (fp "after_cancel", Set Null) ] in
    let dt = R.now () -. t0 in
    check
      (Printf.sprintf "cancelled (%s), then a write: %.1f s" how dt)
      (dt < 10.);
    let* () =
      if with_indexes then orders (coll "ordered") indexes else R.return ()
    in
    pr "== 1,000 documents of 1 KiB";
    let big = coll "big" in
    let docs =
      List.init 1000 (fun i -> Fs.doc big (Printf.sprintf "d%04d" i))
    in
    List.iter note docs;
    let filler = String.make 1024 'x' in
    let t0 = R.now () in
    let* () =
      iter
        (fun ws ->
          let* rs = R.batch_write c db ws in
          if List.exists Result.is_error rs then
            check "batch_write of 500" false;
          R.return ())
        (chunks 500
           (List.mapi
              (fun i d ->
                Fs.Write.set d [ ("i", Fs.int i); ("pad", String filler) ])
              docs))
    in
    pr "written in 2 batch_write: %.1f s" (R.now () -. t0);
    let m0 = vm_hwm () in
    let t0 = R.now () in
    let* all = R.run_query c (Fs.Query.collection big) in
    let m1 = vm_hwm () in
    check
      (Printf.sprintf
         "run_query, whole: %d documents in %.1f s; peak RSS %d -> %d KiB"
         (List.length all)
         (R.now () -. t0)
         m0 m1)
      (List.length all = 1000);
    let t0 = R.now () in
    let* n =
      R.fold_query ~page_size:100 c (Fs.Query.collection big)
        (fun n _ -> R.return (n + 1))
        0
    in
    check
      (Printf.sprintf
         "fold_query by 100: %d documents in %.1f s; peak RSS %d KiB" n
         (R.now () -. t0)
         (vm_hwm ()))
      (n = 1000);
    let t0 = R.now () in
    let* n =
      R.fold_query c (Fs.Query.collection big) (fun n _ -> R.return (n + 1)) 0
    in
    check
      (Printf.sprintf "fold_query by 500: %d documents in %.1f s" n
         (R.now () -. t0))
      (n = 1000);
    let* n = R.count c (Fs.Query.collection big) in
    check (Printf.sprintf "count: %Ld" n) (n = 1000L);
    R.return ()

  (* Every document written. *)
  let cleanup db =
    let all = !written in
    let* () =
      iter
        (fun ws ->
          let* rs = R.batch_write c db ws in
          if List.exists Result.is_error rs then check "cleanup's deletes" false;
          R.return ())
        (chunks 500 (List.map (fun d -> Fs.Write.delete d) all))
    in
    R.return (List.length all)

  let create_database id =
    pr "== creating the database %s (europe-west1)" id;
    let* op =
      R.run_op
        (V1.Projects.Databases.create ~parent:("projects/" ^ project)
           ~database_id:id
           ~body:
             (V1.Database.make ~location_id:"europe-west1"
                ~type_:FIRESTORE_NATIVE
                ~delete_protection_state:DELETE_PROTECTION_DISABLED
                ~point_in_time_recovery_enablement:
                  POINT_IN_TIME_RECOVERY_DISABLED ())
           ())
    in
    let t0 = R.now () in
    let* (d : V1.Database.t) = R.wait op in
    pr "created in %.0f s: %s, free tier %s, concurrency %s"
      (R.now () -. t0)
      d.name
      (match d.free_tier with Some b -> string_of_bool b | None -> "-")
      (V1.Database_concurrency_mode.to_string d.concurrency_mode);
    R.return ()

  let delete_database id =
    let name = Printf.sprintf "projects/%s/databases/%s" project id in
    let* op = R.run_op (V1.Projects.Databases.delete ~name ()) in
    let* _ = R.wait op in
    let* r =
      attempt (fun () -> R.run_op (V1.Projects.Databases.get ~name ()))
    in
    check
      ("database deleted (get: " ^ describe r ^ ")")
      (match r with Error e -> Fs.is_not_found e | Ok _ -> false);
    R.return ()

  let main () =
    let given = Sys.getenv_opt "GCLOUD_CHECK_FIRESTORE_DATABASE" in
    (match given with
    | Some d when not (String.starts_with ~prefix d) ->
        prerr_endline
          ("GCLOUD_CHECK_FIRESTORE_DATABASE must start with " ^ prefix);
        exit 2
    | _ -> ());
    let dbid = match given with Some d -> d | None -> prefix ^ hex () in
    let root = Printf.sprintf "%sfs-%s-%s" prefix R.name (hex ()) in
    pr "== %s: database %s, collections %s-*" R.name dbid root;
    let* () = if given = None then create_database dbid else R.return () in
    let db = Fs.database ~database:dbid project in
    let* r = attempt (fun () -> checks db root) in
    (match r with
    | Ok () -> ()
    | Error _ -> check ("the checks: " ^ describe r) false);
    let* r = attempt (fun () -> cleanup db) in
    (match r with
    | Ok n -> pr "deleted %d documents (and their subdocuments)" n
    | Error _ -> check ("cleanup: " ^ describe r) false);
    let* left =
      R.fold_collection_ids c (`Root db)
        (fun acc s ->
          R.return (if String.starts_with ~prefix:root s then s :: acc else acc))
        []
    in
    check ("collections left: " ^ String.concat " " left) (left = []);
    let* () =
      if given = None then (
        let* r = attempt (fun () -> delete_database dbid) in
        match r with
        | Ok () -> R.return ()
        | Error _ ->
            check ("delete the database: " ^ describe r) false;
            R.return ())
      else R.return ()
    in
    pr "== %s: %d failures" R.name !failures;
    R.return (if !failures = 0 then 0 else 1)
end

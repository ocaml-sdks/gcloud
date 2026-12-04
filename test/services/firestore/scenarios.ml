(* Every operation of Gcloud_firestore against Fake_firestore, written once
   for every runner; the output is the same for each, but for the
   cancellation, which each runner does its own way. *)

module G = Gcloud_runtime
module Fs = Gcloud_firestore
module Fake = Fake_firestore

module type RUNNER = sig
  include Fs.S

  val client : base_url:string -> client
  (** Its project is [p]; retries after 10 ms. *)

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  val doc_ids : client -> Fs.collection -> string list io
  (** Through the instance's stream. *)

  val run_op : client -> 'a G.op -> 'a io
  (** A generated operation, through the runner. *)

  val cancel_in_transaction :
    client -> Fs.database -> (transaction -> unit io) -> string io
  (** Runs a transaction doing [f], then waiting forever; cancels it once
      [f] is done; how it ended. *)
end

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let fp = Fs.Field_path.of_string
  let v = Format.asprintf "%a" Fs.pp_value

  let rec iter f = function
    | [] -> R.return ()
    | x :: rest ->
        let* () = f x in
        iter f rest

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let describe = function
    | Ok _ -> "ok"
    | Error e when Fs.is_not_found e -> "NOT_FOUND"
    | Error e when Fs.is_already_exists e -> "ALREADY_EXISTS"
    | Error e when Fs.is_failed_precondition e -> "FAILED_PRECONDITION"
    | Error e when Fs.is_aborted e -> "ABORTED"
    | Error (G.Error e) -> Format.asprintf "%a" G.pp_error e
    | Error (Invalid_argument m) -> "Invalid_argument: " ^ m
    | Error e -> Printexc.to_string e

  let fields l = String.concat ", " (List.map (fun (k, x) -> k ^ "=" ^ v x) l)

  let show = function
    | None -> "absent"
    | Some (d : Fs.document) -> Printf.sprintf "{%s}" (fields d.fields)

  let show_doc (d : Fs.document) =
    Printf.sprintf "%s {%s}" (Fs.doc_path d.doc) (fields d.fields)

  let paths docs =
    String.concat " " (List.map (fun (d : Fs.document) -> Fs.doc_id d.doc) docs)

  let result (r : Fs.write_result) =
    Printf.sprintf "updated %s, transforms [%s]"
      (match r.update_time with
      | Some t -> Ptime.to_rfc3339 ~tz_offset_s:0 t
      | None -> "-")
      (String.concat ", " (List.map v r.transform_results))

  let print_log fake =
    List.iter (pr "  %s") (Fake.log fake);
    Fake.clear_log fake

  let main server =
    let fake = Fake.create () in
    (* The targets as the fake receives them, as the backend sent them. *)
    let targets = ref [] in
    Fake_api.set_handler server (fun r ->
        targets := r.Fake_api.target :: !targets;
        Fake.handle fake r);
    let c = R.client ~base_url:(Fake_api.base_url server) in
    pr "== references";
    let* db = R.database c in
    pr "%s" (Fs.database_name db);
    let* other = R.database ~database:"other-db" c in
    pr "%s" (Fs.database_name other);
    let* r = attempt (fun () -> R.database ~database:"Bad_Id" c) in
    pr "database Bad_Id: %s" (describe r);
    let users = Fs.collection db "users" in
    let alice = Fs.doc users "alice" in
    let posts = Fs.subcollection alice "posts" in
    pr "%s | %s | %s" (Fs.doc_name alice) (Fs.collection_path posts)
      (Fs.doc_path (Fs.doc posts "p1"));
    (* Review 4, 3: project ids checked, and encoded in the paths the layer
       writes. *)
    List.iter
      (fun p ->
        pr "project %S: %s" p
          (match Fs.database p with
          | db ->
              (R.list_documents_op (Fs.collection db "c")).G.path ^ " | "
              ^ (R.list_documents_op
                   (Fs.collection (Fs.database ~database:"db-1" p) "c"))
                  .G.path
          | exception Invalid_argument m -> m))
      [
        "my-project-1";
        "example.com:my-project";
        "123456789012";
        "a?b";
        "a#b";
        "a%2Fb";
        "a b";
        "a\nb";
        "My-Project";
        "-ab";
        "ab-";
        ":ab";
        "a:b:c";
        "a.b";
      ];
    pr "== writes";
    let* r =
      R.create c alice
        [
          ("name", String "Alice");
          ("age", Fs.int 30);
          ("address", Map [ ("city", String "Paris"); ("zip", String "75001") ]);
        ]
    in
    pr "create: %s" (result r);
    let* r =
      attempt (fun () -> R.create c alice [ ("name", String "again") ])
    in
    pr "create again: %s" (describe r);
    let* d = R.get c alice in
    pr "get: %s" (show d);
    let* b = R.exists c alice in
    let* b' = R.exists c (Fs.doc users "nobody") in
    pr "exists %b, nobody %b" b b';
    let* _ =
      R.update c alice
        [
          (fp "age", Set (Fs.int 31));
          (fp "address.city", Set (String "Lyon"));
          (fp "address.zip", Delete);
          (fp "`odd.name`", Set (Bool true));
        ]
    in
    let* d = R.get c alice in
    pr "update: %s" (show d);
    let* d' = R.get ~mask:[ fp "address.city"; fp "`odd.name`" ] c alice in
    pr "masked: %s" (show d');
    let* r =
      attempt (fun () -> R.update c (Fs.doc users "bob") [ (fp "a", Set Null) ])
    in
    pr "update missing: %s" (describe r);
    let* r =
      attempt (fun () ->
          R.update ~precondition:(Update_time Ptime.epoch) c alice
            [ (fp "a", Set Null) ])
    in
    pr "update, stale update time: %s" (describe r);
    let* r =
      attempt (fun () ->
          R.update
            ~precondition:(Update_time (Option.get (Option.get d).update_time))
            c alice
            [ (fp "seen", Set (Bool true)) ])
    in
    pr "update, current update time: %s" (describe r);
    let* r = attempt (fun () -> R.update c alice []) in
    pr "update nothing: %s" (describe r);
    let* r =
      attempt (fun () ->
          R.update c alice
            [ (fp "address", Delete); (fp "address.city", Delete) ])
    in
    pr "update overlapping: %s" (describe r);
    let bob = Fs.doc users "bob" in
    let* _ =
      R.set c bob [ ("name", String "Bob"); ("tags", Array [ String "a" ]) ]
    in
    let* _ =
      R.set ~merge:All c bob
        [ ("age", Fs.int 40); ("address", Map [ ("city", String "Nice") ]) ]
    in
    let* d = R.get c bob in
    pr "set, merge all: %s" (show d);
    let* _ =
      R.set
        ~merge:(Fields [ fp "name"; fp "age" ])
        c bob
        [ ("name", String "Robert"); ("ignored", Bool true) ]
    in
    let* d = R.get c bob in
    pr "set, merge fields (age absent: removed): %s" (show d);
    let* _ = R.set c bob [ ("name", String "Bob") ] in
    let* d = R.get c bob in
    pr "set: %s" (show d);
    let ghost = Fs.doc users "ghost" in
    let* r = attempt (fun () -> R.delete c ghost) in
    pr "delete missing: %s" (describe r);
    let* r = attempt (fun () -> R.delete ~precondition:(Exists true) c ghost) in
    pr "delete missing, exists true: %s" (describe r);
    let temp = Fs.doc users "temp" in
    let* _ = R.create c temp [ ("a", Null) ] in
    let* r = attempt (fun () -> R.delete ~precondition:(Exists true) c temp) in
    let* d = R.get c temp in
    pr "delete, exists true: %s; then %s" (describe r) (show d);
    pr "== transforms";
    let counters = Fs.doc (Fs.collection db "counters") "c" in
    let* r =
      R.set
        ~transforms:
          [
            (fp "at", Server_timestamp);
            (fp "n", Increment (Fs.int 5));
            (fp "x", Increment (Double 0.5));
            (fp "hi", Maximum (Fs.int 3));
            (fp "tags", Array_union [ String "a"; String "b" ]);
          ]
        c counters
        [ ("tags", Array [ String "b"; String "c" ]) ]
    in
    pr "set with transforms: %s" (result r);
    let* r =
      R.update c counters
        [
          (fp "n", Transform (Increment (Fs.int 2)));
          (fp "hi", Transform (Maximum (Fs.int 1)));
          (fp "lo", Transform (Minimum (Fs.int (-1))));
          (fp "tags", Transform (Array_remove [ String "b" ]));
        ]
    in
    pr "update with transforms: %s" (result r);
    let* d = R.get c counters in
    pr "%s" (show d);
    pr "== values";
    let refd = Fs.doc_of_path db "users/alice/posts/p1" in
    let all : Fs.fields =
      [
        ("null", Null);
        ("t", Bool true);
        ("i", Int Int64.min_int);
        ("d", Double 1.5);
        ("nan", Double nan);
        ("inf", Double infinity);
        ("ninf", Double neg_infinity);
        ( "ts",
          Timestamp
            ( Option.get (Ptime.of_float_s 1.7e9) |> fun t ->
              Option.get (Ptime.add_span t (Ptime.Span.v (0, 123_456_789_000L)))
            ) );
        ("s", String "h\xc3\xa9 \"q\"");
        ("b", Bytes "\x00\xff\x80");
        ("r", Reference refd);
        ("g", Geo_point { latitude = 48.85; longitude = -2.35 });
        ("a", Array [ Fs.int 1; String "x"; Map [ ("k", Null) ] ]);
        ("m", Map [ ("z", Fs.int 1); ("a", Map []) ]);
        ("v", Vector [ 0.25; -1.; 3. ]);
      ]
    in
    let vals = Fs.doc (Fs.collection db "values") "all" in
    let* _ = R.set c vals all in
    let* d = R.get c vals in
    let d = Option.get d in
    pr "%s" (fields d.fields);
    pr "equal after the round trip (ts truncated to µs): %b"
      (List.for_all
         (fun (k, x) ->
           let x =
             match x with
             | Fs.Timestamp t -> Fs.Timestamp (Ptime.truncate ~frac_s:6 t)
             | x -> x
           in
           match List.assoc_opt k d.fields with
           | Some y -> Fs.equal_value x y
           | None -> false)
         all
      && List.length all = List.length d.fields);
    pr "== decode";
    let person =
      Fs.Decode.(
        let+ name = field "name" string
        and+ age = field "age" int
        and+ city = field "address" (record (field "city" string))
        and+ nick = field_opt "nick" string in
        (name, age, city, nick))
    in
    let* d = R.get c alice in
    (match Fs.Decode.document person (Option.get d) with
    | Ok (name, age, city, nick) ->
        pr "%s, %d, %s, %s" name age city (Option.value ~default:"-" nick)
    | Error m -> pr "error: %s" m);
    let* d = R.get c vals in
    pr "%s"
      (match
         Fs.Decode.document
           Fs.Decode.(field "a" (list (record (field "k" string))))
           (Option.get d)
       with
      | Ok _ -> "ok"
      | Error m -> m);
    pr "== special ids";
    let odd = Fs.collection db "odd ids" in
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
      ]
    in
    let* () =
      List.fold_left
        (fun acc id ->
          let* () = acc in
          let* _ = R.set c (Fs.doc odd id) [ ("id", String id) ] in
          let* d = R.get c (Fs.doc odd id) in
          (match d with
          | Some { fields = [ ("id", String s) ]; doc; _ }
            when s = id && Fs.doc_id doc = id ->
              ()
          | _ -> pr "%S: wrong" id);
          R.return ())
        (R.return ()) ids
    in
    let* _ =
      R.set c
        (Fs.doc (Fs.subcollection (Fs.doc odd "x:commit") "sub") "s1")
        [ ("in", String "sub") ]
    in
    let* l = R.doc_ids c odd in
    pr "listed: %s" (String.concat " | " l);
    let* n = R.count c (Fs.Query.collection odd) in
    pr "counted: %Ld" n;
    let* docs =
      R.run_query c
        (Fs.Query.collection (Fs.subcollection (Fs.doc odd "x:commit") "sub"))
    in
    pr "query under x:commit: %d" (List.length docs);
    let* r = attempt (fun () -> R.get c (Fs.doc users "a/b")) in
    pr "id with a slash: %s" (describe r);
    let* r = attempt (fun () -> R.get c (Fs.doc users "__x__")) in
    pr "reserved id: %s" (describe r);
    (* The generated operations, used directly, encode names as the layer
       does (Gcloud_runtime.path_strict): written by the layer, read by
       them; the target as received. *)
    pr "== special ids, through the generated operations";
    let module D = Gcloud_firestore_v1.Projects.Databases.Documents in
    let gen = Fs.collection db "gen ids" in
    let last_target () =
      match !targets with t :: _ -> t | [] -> "(no request)"
    in
    let* () =
      iter
        (fun id ->
          let d = Fs.doc gen id in
          let* _ = R.set c d [ ("id", String id) ] in
          let* r =
            attempt (fun () -> R.run_op c (D.get ~name:(Fs.doc_name d) ()))
          in
          pr "%S: %s -> %s" id (last_target ())
            (match r with
            | Ok (x : Gcloud_firestore_v1.Document.t) ->
                if x.name = Fs.doc_name d then "the document" else x.name
            | Error _ -> describe r);
          R.return ())
        (ids
        @ [
            "x:runQuery";
            "@!$&'()*,;=";
            "[b]{c}`|^\"<>\\";
            "%2F";
            "a%2Bb";
            "...";
          ])
    in
    let parent = Fs.doc_name (Fs.doc odd "x:commit") in
    let* r =
      attempt (fun () ->
          R.run_op c
            (D.run_query ~parent
               ~body:
                 (Gcloud_firestore_v1.Run_query_request.make
                    ~structured_query:
                      (Fs.Query.to_raw
                         (Fs.Query.collection
                            (Fs.subcollection (Fs.doc odd "x:commit") "sub")))
                    ())
               ()))
    in
    pr "run_query under x:commit: %s -> %s" (last_target ())
      (match r with
      | Ok l ->
          string_of_int
            (List.length
               (List.filter
                  (fun (x : Gcloud_firestore_v1.Run_query_response.t) ->
                    x.document <> None)
                  l))
      | Error _ -> describe r);
    let* r =
      attempt (fun () -> R.run_op c (D.list ~parent ~collection_id:"sub" ()))
    in
    pr "list under x:commit: %s -> %s" (last_target ())
      (match r with
      | Ok p -> string_of_int (List.length p.items)
      | Error _ -> describe r);
    let* r =
      attempt (fun () ->
          R.run_op c
            (D.list_collection_ids ~parent
               ~body:(Gcloud_firestore_v1.List_collection_ids_request.make ())
               ()))
    in
    pr "list_collection_ids under x:commit: %s -> %s" (last_target ())
      (match r with Ok p -> String.concat "," p.items | Error _ -> describe r);
    (* Deleted, so that the lists below are as before. *)
    let* gen_docs = R.run_query c (Fs.Query.collection gen) in
    let* _ =
      R.batch_write c db
        (List.map (fun (d : Fs.document) -> Fs.Write.delete d.doc) gen_docs)
    in
    List.iter
      (fun name ->
        pr "get %s: %s" name
          (match D.get ~name () with
          | op -> op.G.path
          | exception Invalid_argument m -> "Invalid_argument: " ^ m))
      [
        Fs.database_name db ^ "/documents/c/..";
        Fs.database_name db ^ "/documents/./x";
      ];
    pr "== get_all, read times";
    let* l = R.get_all c [ bob; Fs.doc users "nobody"; alice; bob ] in
    pr "%s"
      (String.concat ", "
         (List.map
            (fun (d, x) ->
              Fs.doc_id d ^ ":" ^ if x = None then "absent" else "found")
            l));
    let* r =
      attempt (fun () ->
          R.get_all c [ alice; Fs.doc (Fs.collection other "u") "x" ])
    in
    pr "two databases: %s" (describe r);
    let* d = R.get c bob in
    let t_before = Option.get (Option.get d).update_time in
    let* _ = R.update c bob [ (fp "name", Set (String "Bobby")) ] in
    let* old = R.get ~read_time:t_before c bob in
    let* now = R.get c bob in
    pr "at the earlier time: %s; now: %s" (show old) (show now);
    let* r =
      attempt (fun () -> R.get c (Fs.doc (Fs.collection other "u") "x"))
    in
    pr "another database: %s" (describe r);
    pr "== lists";
    let* () =
      List.fold_left
        (fun acc (id, n) ->
          let* () = acc in
          let* _ =
            R.set c (Fs.doc users id)
              ([
                 ("name", Fs.String id);
                 ("age", Fs.int n);
                 ( "tags",
                   Array [ String (if n mod 2 = 0 then "even" else "odd") ] );
               ]
              @ if id = "dave" then [ ("nick", Fs.Null) ] else [])
          in
          R.return ())
        (R.return ())
        [ ("carol", 25); ("dave", 35); ("erin", 28); ("frank", 50) ]
    in
    let* _ = R.set c (Fs.doc posts "p1") [ ("title", String "Hello") ] in
    let* n =
      R.fold_documents ~page_size:2 c users
        (fun acc d -> R.return (Fs.doc_id d.doc :: acc))
        []
    in
    pr "fold_documents: %s" (String.concat " " (List.rev n));
    let* ids =
      R.fold_collection_ids c (`Root db) (fun a s -> R.return (s :: a)) []
    in
    pr "collections: %s" (String.concat " " (List.rev ids));
    let* ids =
      R.fold_collection_ids c (`Doc alice) (fun a s -> R.return (s :: a)) []
    in
    pr "under alice: %s" (String.concat " " (List.rev ids));
    let* ids =
      R.fold_collection_ids ~page_size:1 c (`Root db)
        (fun a s -> R.return (s :: a))
        []
    in
    pr "collections, by 1: %s" (String.concat " " (List.rev ids));
    let below = Fs.doc (Fs.subcollection ghost "sub") "x" in
    let* _ = R.set c below [ ("a", Null) ] in
    let listed ?show_missing () =
      R.fold_documents ?show_missing c users
        (fun acc (d : Fs.document) ->
          R.return
            ((Fs.doc_id d.doc ^ if d.create_time = None then "(missing)" else "")
            :: acc))
        []
    in
    let* l = listed () in
    let* l' = listed ~show_missing:true () in
    pr "show_missing: %s; without: %s"
      (String.concat " " (List.rev l'))
      (String.concat " " (List.rev l));
    let* () = R.delete c below in
    pr "== queries";
    let q = Fs.Query.collection users in
    let run name q =
      let* r = attempt (fun () -> R.run_query c q) in
      (match r with
      | Ok docs -> pr "%s: %s" name (paths docs)
      | Error _ as e -> pr "%s: %s" name (describe e));
      R.return ()
    in
    let* () = run "all" q in
    let* () =
      run "age >= 30"
        Fs.Query.(q |> where (Fs.Filter.ge (fp "age") (Fs.int 30)))
    in
    let* () =
      run "age >= 30 desc, limit 2"
        Fs.Query.(
          q
          |> where (Fs.Filter.ge (fp "age") (Fs.int 30))
          |> order_by ~direction:Descending (fp "age")
          |> limit 2)
    in
    let* () =
      run "by age, limit_to_last 2"
        Fs.Query.(q |> order_by (fp "age") |> limit_to_last 2)
    in
    let* () =
      run "by age, offset 1, limit 2"
        Fs.Query.(q |> order_by (fp "age") |> offset 1 |> limit 2)
    in
    let* () =
      run "by age, start_after 28, end_at 40"
        Fs.Query.(
          q
          |> order_by (fp "age")
          |> start_after [ Fs.int 28 ]
          |> end_at [ Fs.int 40 ])
    in
    let* () =
      run "in, not_in"
        Fs.Query.(
          q
          |> where
               (Fs.Filter.in_ (fp "name")
                  [
                    String "bob"; String "carol"; String "dave"; String "Bobby";
                  ])
          |> where (Fs.Filter.not_in (fp "age") [ Fs.int 35 ]))
    in
    let* () =
      run "tags contains even, or age > 45"
        Fs.Query.(
          q
          |> where
               (Fs.Filter.or_
                  [
                    Fs.Filter.array_contains (fp "tags") (String "even");
                    Fs.Filter.gt (fp "age") (Fs.int 45);
                  ]))
    in
    let* () =
      run "eq Null" Fs.Query.(q |> where (Fs.Filter.eq (fp "nick") Null))
    in
    let* () =
      run "array_contains_any"
        Fs.Query.(
          q
          |> where
               (Fs.Filter.array_contains_any (fp "tags")
                  [ String "odd"; String "x" ]))
    in
    let* () =
      run "by __name__ desc"
        Fs.Query.(
          q
          |> order_by ~direction:Descending Fs.Field_path.document_id
          |> limit 3)
    in
    let* () =
      run "limit_to_last without order" Fs.Query.(q |> limit_to_last 2)
    in
    let* docs =
      R.run_query c
        Fs.Query.(
          q
          |> where (Fs.Filter.lt (fp "age") (Fs.int 31))
          |> select [ fp "age" ])
    in
    pr "select age, age < 31: %s" (String.concat "; " (List.map show_doc docs));
    let carol =
      List.find (fun (d : Fs.document) -> Fs.doc_id d.doc = "carol") docs
    in
    let* () =
      run "age < 31, start_after_document carol"
        Fs.Query.(
          q
          |> where (Fs.Filter.lt (fp "age") (Fs.int 31))
          |> start_after_document carol)
    in
    let* () =
      run "collection group posts" (Fs.Query.collection_group db "posts")
    in
    let* () =
      run "collection group posts under bob"
        (Fs.Query.collection_group ~parent:bob db "posts")
    in
    let* n =
      R.fold_query ~page_size:2 c
        Fs.Query.(q |> order_by (fp "age") |> offset 1 |> limit 4)
        (fun acc d -> R.return (Fs.doc_id d.doc :: acc))
        []
    in
    pr "fold_query by 2, offset 1, limit 4: %s" (String.concat " " (List.rev n));
    let* n =
      R.fold_query ~page_size:2 c
        Fs.Query.(q |> select [ fp "name" ] |> order_by (fp "age"))
        (fun acc d -> R.return (show_doc d :: acc))
        []
    in
    pr "fold_query by 2, select name, by age: %s"
      (String.concat "; " (List.rev n));
    let* n =
      R.fold_query ~page_size:2 c q (fun acc _ -> R.return (acc + 1)) 0
    in
    pr "fold_query by 2: %d" n;
    let* r =
      attempt (fun () ->
          R.fold_query c
            Fs.Query.(q |> order_by (fp "age") |> limit_to_last 1)
            (fun () _ -> R.return ())
            ())
    in
    pr "fold_query limit_to_last: %s" (describe r);
    pr "== aggregations";
    let* a =
      R.aggregate c q
        [
          ("n", Count None); ("total", Sum (fp "age")); ("mean", Avg (fp "age"));
        ]
    in
    pr "with a sum, the documents with the field only: %s" (fields a);
    let* a = R.aggregate c q [ ("n", Count None) ] in
    pr "count alone: %s" (fields a);
    let* a = R.aggregate c q [ ("none", Avg (fp "nope")) ] in
    pr "avg of an absent field: %s" (fields a);
    let* n = R.count ~up_to:3L c q in
    pr "count up to 3: %Ld" n;
    pr "== orders completed with inequality fields (review 4, 2)";
    let ord = Fs.collection db "ordered" in
    let* () =
      List.fold_left
        (fun acc (id, a, b) ->
          let* () = acc in
          let* _ =
            R.set c (Fs.doc ord id)
              [ ("x", Fs.int 1); ("a", Fs.int a); ("b", Fs.int b) ]
          in
          R.return ())
        (R.return ())
        [ ("d1", 3, 9); ("d2", 1, 8); ("d3", 2, 7); ("d4", 5, 6); ("d5", 4, 5) ]
    in
    let all_pages label q =
      let* one =
        R.fold_query ~page_size:1 c q (fun l d -> R.return (d :: l)) []
      in
      let* two =
        R.fold_query ~page_size:2 c q (fun l d -> R.return (d :: l)) []
      in
      let* docs = R.run_query c q in
      let* after =
        match docs with
        | _ :: d :: _ -> R.run_query c (Fs.Query.start_after_document d q)
        | _ -> R.return []
      in
      let* before =
        match List.rev docs with
        | _ :: d :: _ -> R.run_query c (Fs.Query.end_before_document d q)
        | _ -> R.return []
      in
      let* last = R.run_query c (Fs.Query.limit_to_last 2 q) in
      pr
        "%s: %s | by 1: %s | by 2: %s | after the 2nd: %s | before the 4th: %s \
         | last 2: %s"
        label (paths docs)
        (paths (List.rev one))
        (paths (List.rev two))
        (paths after) (paths before) (paths last);
      R.return ()
    in
    let a = fp "a" and b = fp "b" and x = fp "x" in
    let* () =
      all_pages "a > 0, order by x"
        Fs.Query.(
          collection ord |> where (Fs.Filter.gt a (Fs.int 0)) |> order_by x)
    in
    let* () =
      all_pages "a > 0, order by x desc"
        Fs.Query.(
          collection ord
          |> where (Fs.Filter.gt a (Fs.int 0))
          |> order_by ~direction:Descending x)
    in
    let* () =
      all_pages "b < 9 and a > 1, order by x"
        Fs.Query.(
          collection ord
          |> where (Fs.Filter.lt b (Fs.int 9))
          |> where (Fs.Filter.gt a (Fs.int 1))
          |> order_by x)
    in
    let* () =
      all_pages "a > 0, order by a desc"
        Fs.Query.(
          collection ord
          |> where (Fs.Filter.gt a (Fs.int 0))
          |> order_by ~direction:Descending a)
    in
    pr "== stream errors, retries";
    Fake.fault fake "runQuery"
      (Error_after_first (Fake.error_json 409 "Aborted mid-stream." "ABORTED"));
    let* () = run "an error after the first result" q in
    (* Review 4, 4: the generated operation fails too; and an error the
       layer cannot read strictly is still an error. *)
    Fake.fault fake "runQuery"
      (Error_after_first (Fake.error_json 409 "Aborted mid-stream." "ABORTED"));
    let* r =
      attempt (fun () ->
          R.run_op c
            (Gcloud_firestore_v1.Projects.Databases.Documents.run_query
               ~parent:(Fs.database_name db ^ "/documents")
               ~body:
                 (Gcloud_firestore_v1.Run_query_request.make
                    ~structured_query:(Fs.Query.to_raw q) ())
               ()))
    in
    pr "the generated run_query, an error after the first result: %s"
      (match r with
      | Ok l -> Printf.sprintf "%d elements, no error" (List.length l)
      | Error _ -> describe r);
    Fake.fault fake "runQuery"
      (Error_after_first
         {|{"error":{"code":409,"message":"m","status":"ABORTED","errors":[1]}}|});
    let* () = run "an error not read strictly after the first result" q in
    Fake.fault fake "runQuery"
      (Respond (Fake.error 503 "unavailable" "UNAVAILABLE"));
    let* () = run "after a 503 (retried)" Fs.Query.(q |> limit 1) in
    Fake.fault fake "batchGet"
      (Respond (Fake.error 503 "unavailable" "UNAVAILABLE"));
    let* d = R.get c alice in
    pr "get after a 503 (retried): %s" (if d = None then "absent" else "found");
    Fake.fault fake "commit"
      (Apply_then (Fake.error 503 "unavailable" "UNAVAILABLE"));
    let* r =
      attempt (fun () ->
          R.update c alice [ (fp "n", Transform (Increment (Fs.int 1))) ])
    in
    let* d = R.get c alice in
    pr "commit applied, answered 503 (not retried): %s; n = %s" (describe r)
      (match Fs.field (Option.get d).fields (fp "n") with
      | Some x -> v x
      | None -> "-");
    Fake.fault fake "commit"
      (Respond (Fake.error 429 "quota" "RESOURCE_EXHAUSTED"));
    let* r =
      attempt (fun () ->
          R.update c alice [ (fp "n", Transform (Increment (Fs.int 1))) ])
    in
    pr "commit after a 429 (retried): %s" (describe r);
    pr "== commit, batch_write";
    let carol = Fs.doc users "carol" in
    let* r =
      attempt (fun () ->
          R.commit c db
            [
              Fs.Write.update carol [ (fp "age", Set (Fs.int 99)) ];
              Fs.Write.update (Fs.doc users "zed")
                [ (fp "age", Set (Fs.int 1)) ];
            ])
    in
    let* d = R.get c carol in
    pr "atomic commit: %s; carol's age %s" (describe r)
      (match Fs.field (Option.get d).fields (fp "age") with
      | Some x -> v x
      | None -> "-");
    let* _, rs =
      R.commit c db
        [
          Fs.Write.update carol [ (fp "age", Set (Fs.int 26)) ];
          Fs.Write.delete (Fs.doc users "frank");
        ]
    in
    pr "commit: %d results" (List.length rs);
    let* rs =
      R.batch_write c db
        [
          Fs.Write.create alice [ ("x", Null) ];
          Fs.Write.set (Fs.doc users "gina") [ ("name", String "gina") ];
          Fs.Write.delete ~precondition:(Exists true) (Fs.doc users "zed");
        ]
    in
    pr "batch_write: %s"
      (String.concat ", "
         (List.map
            (function
              | Ok _ -> "ok"
              | Error (e : G.api_error) ->
                  Printf.sprintf "%d %s" e.code
                    (Option.value ~default:"-" e.status))
            rs));
    (* Review 4, 5: an answer without one status and one result per write
       is not read as successes. *)
    let* () =
      iter
        (fun (what, body) ->
          Fake.fault fake "batchWrite" (Respond (Fake_api.json body));
          let* r =
            attempt (fun () ->
                R.batch_write c db
                  [
                    Fs.Write.set (Fs.doc users "h1") [];
                    Fs.Write.set (Fs.doc users "h2") [];
                  ])
          in
          pr "batch_write, %s: %s" what
            (match r with
            | Ok l -> Printf.sprintf "%d answers" (List.length l)
            | Error _ -> describe r);
          R.return ())
        [
          ( "one result, one status",
            {|{"writeResults":[{"updateTime":"2024-01-01T00:00:00Z"}],"status":[{}]}|}
          );
          ("nothing", {|{}|});
          ( "results but no status",
            {|{"writeResults":[{"updateTime":"2024-01-01T00:00:00Z"},{"updateTime":"2024-01-01T00:00:00Z"}]}|}
          );
        ]
    in
    let* r =
      attempt (fun () ->
          R.commit c db
            [ Fs.Write.delete (Fs.doc (Fs.collection other "u") "x") ])
    in
    pr "commit to another database: %s" (describe r);
    pr "== transactions";
    let fast =
      { G.Operation.initial = 0.001; multiplier = 1.; max_delay = 0.001 }
    in
    let account = Fs.doc (Fs.collection db "accounts") "a" in
    let* _ = R.set c account [ ("balance", Fs.int 100) ] in
    let balance tx =
      let* d = R.Tx.get tx account in
      R.return
        (match Fs.field (Option.get d).fields (fp "balance") with
        | Some (Int n) -> n
        | _ -> -1L)
    in
    let* r =
      R.run_transaction ~mode:Optimistic c db (fun tx ->
          let* b = balance tx in
          R.Tx.update tx account [ (fp "balance", Set (Int (Int64.sub b 10L))) ];
          R.return b)
    in
    pr "no conflict: read %Ld" r;
    print_log fake;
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
    pr "a conflict: %d attempts, read %Ld; balance %s" !attempts r (show d);
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_transaction ~max_attempts:3 ~backoff:fast ~mode:Optimistic c db
            (fun tx ->
              let* _ = balance tx in
              let* _ =
                R.update c account
                  [ (fp "x", Transform (Increment (Fs.int 1))) ]
              in
              R.Tx.set tx account [ ("balance", Fs.int 0) ];
              R.return ()))
    in
    pr "always a conflict, 3 attempts: %s" (describe r);
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_transaction ~mode:Pessimistic c db (fun tx ->
              let* _ = balance tx in
              let* r =
                attempt (fun () -> R.update c account [ (fp "y", Set Null) ])
              in
              pr "  an outside write to a locked document: %s" (describe r);
              R.Tx.update tx account [ (fp "z", Set Null) ];
              R.return ()))
    in
    pr "pessimistic: %s" (describe r);
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_transaction c db (fun tx ->
              let* _ = balance tx in
              failwith "the function fails"))
    in
    pr "f fails: %s" (describe r);
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_transaction c db (fun tx ->
              R.Tx.set tx account [ ("balance", Fs.int 1) ];
              let* _ = balance tx in
              R.return ()))
    in
    pr "a read after a write: %s" (describe r);
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_transaction c db (fun tx ->
              R.Tx.update tx (Fs.doc users "zed") [ (fp "a", Set Null) ];
              R.return ()))
    in
    pr "the commit fails: %s" (describe r);
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_transaction ~max_attempts:0 c db (fun _ -> R.return ()))
    in
    pr "max_attempts 0: %s" (describe r);
    let* d = R.get c account in
    let t1 = Option.get (Option.get d).update_time in
    let* _ = R.update c account [ (fp "balance", Set (Fs.int 7)) ] in
    let* b =
      R.run_read_only ~read_time:t1 c db (fun tx ->
          let* b = balance tx in
          let* docs =
            R.Tx.run_query tx
              (Fs.Query.collection (Fs.collection db "accounts"))
          in
          let* a =
            R.Tx.aggregate tx (Fs.Query.collection users) [ ("n", Count None) ]
          in
          pr "  in the read-only transaction: %d accounts, %s users"
            (List.length docs) (fields a);
          R.return b)
    in
    pr "read-only at an earlier time: %Ld" b;
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_read_only c db (fun tx ->
              R.Tx.set tx account [];
              R.return ()))
    in
    pr "a write in a read-only transaction: %s" (describe r);
    print_log fake;
    let b = Fs.doc (Fs.collection db "accounts") "b" in
    let* () =
      R.run_transaction c db (fun tx ->
          let* l = R.Tx.get_all tx [ b; account ] in
          pr "  get_all: %s"
            (String.concat ", "
               (List.map (fun (d, x) -> Fs.doc_id d ^ ":" ^ show x) l));
          R.Tx.create tx b [ ("balance", Fs.int 0) ];
          R.return ())
    in
    let* d = R.get c b in
    pr "Tx.create: %s" (show d);
    let* r =
      attempt (fun () ->
          R.run_transaction c db (fun tx ->
              R.Tx.create tx b [];
              R.return ()))
    in
    pr "Tx.create of an existing document: %s" (describe r);
    let* () =
      R.run_transaction c db (fun tx ->
          R.Tx.delete ~precondition:(Exists true) tx b;
          R.return ())
    in
    let* d = R.get c b in
    pr "Tx.delete: %s" (show d);
    print_log fake;
    (* Review 4, 6: a handle used once its transaction has ended. *)
    let late = Fs.doc users "late" in
    let* tx = R.run_transaction c db (fun tx -> R.return tx) in
    let* w =
      attempt (fun () ->
          R.Tx.set tx late [ ("x", Fs.int 1) ];
          R.return ())
    in
    let* g = attempt (fun () -> R.Tx.get tx late) in
    let* d = R.get c late in
    pr "after the end: Tx.set %s, Tx.get %s; the document %s" (describe w)
      (describe g) (show d);
    let* tx = R.run_read_only c db (fun tx -> R.return tx) in
    let* q =
      attempt (fun () -> R.Tx.run_query tx (Fs.Query.collection users))
    in
    pr "after a read-only transaction: Tx.run_query %s" (describe q);
    print_log fake;
    let* how =
      R.cancel_in_transaction c db (fun tx ->
          let* _ = balance tx in
          R.return ())
    in
    pr "cancelled: %s" how;
    print_log fake;
    pr "requests: %d" (List.length (Fake_api.requests server));
    R.return ()
end

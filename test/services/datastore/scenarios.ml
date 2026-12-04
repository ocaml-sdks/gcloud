(* Every operation of Gcloud_datastore against Fake_datastore, written once
   for every runner; the output is the same for each, but for the
   cancellation, which each runner does its own way. The database is a
   named one, so every request must carry the routing header. *)

module G = Gcloud_runtime
module SM = Gcloud_runtime.String_map
module Ds = Gcloud_datastore
module V1 = Gcloud_datastore_v1
module Fake = Fake_datastore

module type RUNNER = sig
  include Ds.S

  val client : base_url:string -> client
  (** Its project is [p]; retries after 10 ms. *)

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val both : (unit -> 'a io) -> (unit -> 'b io) -> ('a * 'b) io

  val results : client -> Ds.Query.t -> Ds.entity_result list io
  (** Through the instance's stream. *)

  val cancel_in_transaction :
    client -> Ds.partition -> (transaction -> unit io) -> string io
  (** Runs a transaction doing [f], then waiting forever; cancels it once
      [f] is done; how it ended. *)
end

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let v = Format.asprintf "%a" Ds.pp_value
  let k = Format.asprintf "%a" Ds.pp_key
  let e = Format.asprintf "%a" Ds.pp_entity

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let describe = function
    | Ok _ -> "ok"
    | Error e when Ds.is_not_found e -> "NOT_FOUND"
    | Error e when Ds.is_already_exists e -> "ALREADY_EXISTS"
    | Error e when Ds.is_failed_precondition e -> "FAILED_PRECONDITION"
    | Error e when Ds.is_aborted e -> "ABORTED"
    | Error (G.Error (Api e)) when e.status = Some "INVALID_ARGUMENT" ->
        "INVALID_ARGUMENT: " ^ e.message
    | Error (G.Error e) -> Format.asprintf "%a" G.pp_error e
    | Error (Invalid_argument m) -> "Invalid_argument: " ^ m
    | Error e -> Printexc.to_string e

  let name key =
    match Ds.id key with
    | Some (Name s) -> s
    | Some (Id n) -> Int64.to_string n
    | None -> "?"

  let names (rs : Ds.entity_result list) =
    String.concat " "
      (List.map
         (fun (r : Ds.entity_result) -> name (Option.get r.entity.key))
         rs)

  let props (rs : Ds.entity_result list) =
    String.concat " "
      (List.map
         (fun (r : Ds.entity_result) ->
           name (Option.get r.entity.key) ^ e { r.entity with key = None })
         rs)

  let found = function
    | None -> "absent"
    | Some (r : Ds.entity_result) -> e { r.entity with key = None }

  let time = function
    | Some t -> Ptime.to_rfc3339 ~tz_offset_s:0 t
    | None -> "-"

  let result (r : Ds.mutation_result) =
    Printf.sprintf "%s version %Ld, created %s, updated %s%s%s" (k r.key)
      r.version (time r.create_time) (time r.update_time)
      (if r.conflict_detected then ", conflict detected" else "")
      (match r.transform_results with
      | [] -> ""
      | l -> ", transforms [" ^ String.concat ", " (List.map v l) ^ "]")

  let print_log fake =
    List.iter (pr "  %s") (Fake.log fake);
    Fake.clear_log fake

  let requests server = List.length (Fake_api.requests server)
  let emb props = Ds.Entity { key = None; properties = props; unindexed = [] }

  let main server =
    let fake = Fake.create ~database:"dsdb" () in
    Fake_api.set_handler server (Fake.handle fake);
    let c = R.client ~base_url:(Fake_api.base_url server) in
    pr "== partitions and keys";
    let* p = R.partition ~database:"dsdb" c in
    let* ns = R.partition ~database:"dsdb" ~namespace:"ns" c in
    pr "%s | %s"
      (Format.asprintf "%a" Ds.pp_partition p)
      (Format.asprintf "%a" Ds.pp_partition ns);
    let* d = R.partition ~database:"(default)" c in
    pr "(default): database %S" d.database;
    let task = Ds.key p [ ("Task", Name "t1") ] in
    let sub = Ds.child task "Sub" (Id 7L) in
    pr "%s | %s, parent %s; an incomplete key complete: %b" (k task) (k sub)
      (k (Option.get (Ds.parent sub)))
      (Ds.is_complete (Ds.incomplete ~parent:task p "Sub"));
    (match Ds.key p [ ("__Bad__", Name "x") ] with
    | _ -> pr "a reserved kind: accepted"
    | exception Invalid_argument m -> pr "a reserved kind: %s" m);
    pr "== values";
    let place = Ds.key ns [ ("Place", Id 1L) ] in
    let full =
      Ds.entity ~unindexed:[ "blob"; "arr" ]
        (Ds.key p [ ("V", Name "all") ])
        [
          ("null", Null);
          ("b", Bool true);
          ("i", Ds.int (-42));
          ("big", Int Int64.max_int);
          ("d", Double 1.5);
          ("nan", Double Float.nan);
          ("inf", Double Float.neg_infinity);
          ( "t",
            Timestamp
              (Option.get (Ptime.of_date_time ((2024, 2, 29), ((12, 0, 1), 0))))
          );
          ("s", String "h\xc3\xa9 \"q\"");
          ("blob", Blob "\x00\xff\x80");
          ("key", Key place);
          ("geo", Geo_point { latitude = 48.85; longitude = 2.35 });
          ("arr", Array [ Ds.int 1; String "x"; Null ]);
          ("empty", Array []);
          ( "emb",
            Entity
              {
                key = None;
                properties = [ ("city", String "Paris"); ("zip", Ds.int 75001) ];
                unindexed = [ "zip" ];
              } );
        ]
    in
    let* r = R.upsert c full in
    pr "upsert: %s" (result r);
    let* back = R.get c (Option.get full.key) in
    let back = Option.get back in
    pr "read back: %s" (e back.entity);
    pr "equal: %b; version %Ld, created %s"
      (Ds.equal_entity full back.entity)
      back.version (time back.create_time);
    let long = Ds.key p [ ("V", Name "long") ] in
    let* r =
      attempt (fun () ->
          R.upsert c
            (Ds.entity long [ ("long", String (String.make 2000 'x')) ]))
    in
    pr "an indexed string of 2,000 bytes: %s" (describe r);
    let* r =
      attempt (fun () ->
          R.upsert c
            (Ds.entity ~unindexed:[ "long" ] long
               [ ("long", String (String.make 2000 'x')) ]))
    in
    pr "unindexed: %s" (describe r);
    pr "== mutations";
    let ins = Ds.key p [ ("M", Name "ins") ] in
    let* r = R.insert c (Ds.entity ins [ ("n", Ds.int 1) ]) in
    pr "insert: %s" (result r);
    let* r = attempt (fun () -> R.insert c (Ds.entity ins [])) in
    pr "insert again: %s" (describe r);
    let nobody = Ds.key p [ ("M", Name "nobody") ] in
    let* r = attempt (fun () -> R.update c (Ds.entity nobody [])) in
    pr "update missing: %s" (describe r);
    let* r = R.delete c nobody in
    pr "delete missing: %s" (result r);
    let* read = R.get c ins in
    let read = Option.get read in
    let* _ = R.upsert c (Ds.entity ins [ ("n", Ds.int 2) ]) in
    let* r =
      R.upsert ~condition:(Version read.version) c
        (Ds.entity ins [ ("n", Ds.int 3) ])
    in
    let* now = R.get c ins in
    pr "a stale version, skip: %s; then %s" (result r) (found now);
    let* r =
      attempt (fun () ->
          R.upsert ~condition:(Version read.version) ~on_conflict:Fail c
            (Ds.entity ins [ ("n", Ds.int 3) ]))
    in
    pr "a stale version, fail: %s" (describe r);
    let* r =
      R.update
        ~condition:(Update_time (Option.get (Option.get now).update_time))
        c
        (Ds.entity ins [ ("n", Ds.int 4) ])
    in
    pr "the current update time: %s" (result r);
    let* r = R.delete ~condition:(Version read.version) c ins in
    let* now = R.get c ins in
    pr "delete, a stale version: conflict %b; then %s" r.conflict_detected
      (found now);
    let* r = attempt (fun () -> R.delete ~on_conflict:Fail c ins) in
    pr "on_conflict without condition: %s" (describe r);
    pr "== transforms and masks";
    let tk = Ds.key p [ ("M", Name "transforms") ] in
    let* _ =
      R.upsert c
        (Ds.entity tk
           [
             ("n", Ds.int 10);
             ("hi", Ds.int 5);
             ("tags", Array [ String "a"; String "b" ]);
             ("keep", Bool true);
           ])
    in
    let* r =
      R.update ~mask:[ "n" ]
        ~transforms:
          [
            ("n", Increment (Ds.int 2));
            ("at", Server_time);
            ("hi", Maximum (Ds.int 3));
            ("tags", Append_missing [ String "b"; String "c" ]);
            ("x", Increment (Double 0.5));
          ]
        c
        (Ds.entity tk [ ("n", Ds.int 100); ("keep", Bool false) ])
    in
    pr "transforms: %s" (result r);
    let* r = R.get c tk in
    pr "after mask [n] (n 100 then incremented, keep kept): %s" (found r);
    let* _ =
      R.update
        ~transforms:
          [ ("tags", Remove_all [ String "a" ]); ("lo", Minimum (Ds.int 1)) ]
        ~mask:[] c (Ds.entity tk [])
    in
    let* r = R.get c tk in
    pr "remove_all, minimum, an empty mask: %s" (found r);
    let mk = Ds.key p [ ("M", Name "mask") ] in
    let* _ =
      R.upsert c
        (Ds.entity mk [ ("a.b", Ds.int 1); ("a", emb [ ("b", Ds.int 2) ]) ])
    in
    let* _ =
      R.update ~mask:[ "a.b" ] c
        (Ds.entity mk [ ("a.b", Ds.int 10); ("a", emb [ ("b", Ds.int 20) ]) ])
    in
    let* r = R.get c mk in
    pr "mask a.b (the property b of a): %s" (found r);
    let* _ =
      R.update
        ~mask:[ Ds.property_path [ "a.b" ] ]
        c
        (Ds.entity mk [ ("a.b", Ds.int 10) ])
    in
    let* r = R.get c mk in
    pr "mask %s (the property a.b): %s" (Ds.property_path [ "a.b" ]) (found r);
    let* r = R.lookup ~mask:[ "a.b" ] c [ mk ] in
    pr "lookup with mask a.b: %s" (found (snd (List.hd r)));
    let* r =
      attempt (fun () -> R.update ~mask:[ "a\\.b" ] c (Ds.entity mk []))
    in
    pr "mask a\\.b: %s" (describe r);
    pr "== ids";
    let* r =
      R.insert c (Ds.entity (Ds.incomplete p "Auto") [ ("x", Ds.int 1) ])
    in
    pr "insert with an incomplete key: %s" (k r.key);
    let* ks =
      R.allocate_ids c
        [ Ds.incomplete p "Auto"; Ds.incomplete ~parent:task p "Auto" ]
    in
    pr "allocate_ids: %s" (String.concat ", " (List.map k ks));
    let* () = R.reserve_ids c [ Ds.key p [ ("Auto", Id 1005L) ] ] in
    let* ks =
      R.allocate_ids c [ Ds.incomplete p "Auto"; Ds.incomplete p "Auto" ]
    in
    pr "after reserving 1005: %s" (String.concat ", " (List.map k ks));
    let* r = attempt (fun () -> R.allocate_ids c [ task ]) in
    pr "allocate_ids of a complete key: %s" (describe r);
    let n = requests server in
    let* _ = R.allocate_ids c [] in
    let* _ = R.commit c [] in
    pr "no keys, no mutations: %d requests" (requests server - n);
    pr "== commits";
    let c1 = Ds.key p [ ("C", Name "c1") ] in
    let c2 = Ds.key p [ ("C", Name "c2") ] in
    let* r =
      attempt (fun () ->
          R.commit c
            [
              Ds.Mutation.upsert (Ds.entity c1 [ ("n", Ds.int 1) ]);
              Ds.Mutation.update (Ds.entity c2 [ ("n", Ds.int 1) ]);
            ])
    in
    let* g = R.get c c1 in
    pr "atomic, the second failing: %s; c1 %s" (describe r) (found g);
    let* r =
      attempt (fun () ->
          R.commit ~atomic:false c
            [
              Ds.Mutation.upsert (Ds.entity c1 [ ("n", Ds.int 1) ]);
              Ds.Mutation.update (Ds.entity c2 [ ("n", Ds.int 1) ]);
            ])
    in
    let* g = R.get c c1 in
    pr "non-atomic, the second failing: %s; c1 %s" (describe r) (found g);
    let* r =
      attempt (fun () ->
          R.commit ~atomic:false c
            [
              Ds.Mutation.upsert (Ds.entity c1 [ ("n", Ds.int 2) ]);
              Ds.Mutation.upsert (Ds.entity c1 [ ("n", Ds.int 3) ]);
            ])
    in
    pr "non-atomic, an entity twice: %s" (describe r);
    let* rs =
      R.commit c
        [
          Ds.Mutation.upsert (Ds.entity c1 [ ("n", Ds.int 2) ]);
          Ds.Mutation.upsert (Ds.entity c1 [ ("n", Ds.int 3) ]);
          Ds.Mutation.insert (Ds.entity (Ds.incomplete p "C") []);
          Ds.Mutation.delete c2;
        ]
    in
    let* g = R.get c c1 in
    pr "atomic, an entity twice: %d results (%s); c1 %s" (List.length rs)
      (String.concat ", "
         (List.map (fun (r : Ds.mutation_result) -> k r.key) rs))
      (found g);
    let other = Ds.partition ~database:"other" "p" in
    let* r =
      attempt (fun () ->
          R.commit c
            [
              Ds.Mutation.delete c1;
              Ds.Mutation.delete (Ds.key other [ ("C", Name "x") ]);
            ])
    in
    pr "two databases: %s" (describe r);
    pr "== lookups";
    let* l = R.lookup c [ tk; nobody; c1; tk ] in
    pr "in order, repeated, missing: %s"
      (String.concat ", "
         (List.map
            (fun (key, r) ->
              name key ^ ":" ^ if r = None then "missing" else "found")
            l));
    Fake.defer fake 2;
    let n = requests server in
    let* l = R.lookup c [ tk; nobody; c1 ] in
    pr "2 keys deferred: %d found, %d requests"
      (List.length (List.filter (fun (_, r) -> r <> None) l))
      (requests server - n);
    Fake.defer fake max_int;
    let n = requests server in
    let* r = attempt (fun () -> R.lookup c [ tk ]) in
    pr "always deferred: %s (%d requests)" (describe r) (requests server - n);
    Fake.defer fake 0;
    let many =
      List.init 1002 (fun i -> Ds.key p [ ("Many", Id (Int64.of_int (i + 1))) ])
    in
    let n = requests server in
    let* l = R.lookup c (tk :: many) in
    pr "1,003 keys: %d answers, %d requests" (List.length l)
      (requests server - n);
    let* r = attempt (fun () -> R.lookup c [ Ds.incomplete p "M" ]) in
    pr "an incomplete key: %s" (describe r);
    let* r =
      attempt (fun () -> R.lookup c [ tk; Ds.key other [ ("M", Name "x") ] ])
    in
    pr "two databases: %s" (describe r);
    pr "== queries";
    let parent = Ds.key p [ ("Q", Name "parent") ] in
    let* _ =
      R.commit c
        (Ds.Mutation.upsert
           (Ds.entity parent [ ("n", Ds.int 100); ("tag", String "parent") ])
        :: List.init 10 (fun i ->
            let key =
              if i < 3 then Ds.child parent "Q" (Name (Printf.sprintf "e%d" i))
              else Ds.key p [ ("Q", Name (Printf.sprintf "e%d" i)) ]
            in
            Ds.Mutation.upsert
              (Ds.entity
                 ~unindexed:(if i = 6 then [ "n" ] else [])
                 key
                 ([
                    ("n", Ds.int i);
                    ("tag", String (if i mod 2 = 0 then "even" else "odd"));
                    ("tags", Array [ Ds.int (i mod 3); Ds.int (i mod 4) ]);
                    ("e", emb [ ("city", Ds.int (i mod 2)) ]);
                  ]
                 @ if i = 5 then [ ("dotted.name", Bool true) ] else []))))
    in
    let q = Ds.Query.kind p "Q" in
    let run label q =
      let* r = attempt (fun () -> R.run_query c q) in
      (match r with
      | Ok rs -> pr "%s: %s" label (names rs)
      | Error _ -> pr "%s: %s" label (describe r));
      R.return ()
    in
    let open Ds.Filter in
    let where f = Ds.Query.where f q in
    let* () = run "all (by key: e0-e2 under parent)" q in
    let* () = run "n >= 7" (where (ge "n" (Ds.int 7))) in
    let* () =
      run "n desc, limit 3"
        Ds.Query.(q |> order_by ~direction:Descending "n" |> limit 3)
    in
    let* () =
      run "n in [2; 4; 6] (6 unindexed)"
        (where (in_ "n" [ Ds.int 2; Ds.int 4; Ds.int 6 ]))
    in
    let* () =
      run "tag not in [even]" (where (not_in "tag" [ String "even" ]))
    in
    let* () = run "tag <> parent" (where (ne "tag" (String "parent"))) in
    let* () = run "tags = 2 (an element)" (where (eq "tags" (Ds.int 2))) in
    let* () =
      run "tags > 2 and n < 9"
        (where (and_ [ gt "tags" (Ds.int 2); lt "n" (Ds.int 9) ]))
    in
    let* () =
      run "n = 8 or tag = parent"
        (where (or_ [ eq "n" (Ds.int 8); eq "tag" (String "parent") ]))
    in
    let* () = run "e.city = 1" (where (eq "e.city" (Ds.int 1))) in
    let* () =
      run
        (Printf.sprintf "%s = true" (Ds.property_path [ "dotted.name" ]))
        (where (eq (Ds.property_path [ "dotted.name" ]) (Bool true)))
    in
    let* () =
      run "dotted.name = true (names are not quoted in queries)"
        (where (eq "dotted.name" (Bool true)))
    in
    let* () = run "ancestor parent" (where (has_ancestor parent)) in
    let* () =
      run "kindless, ancestor parent"
        (Ds.Query.kindless p |> Ds.Query.where (has_ancestor parent))
    in
    let* () =
      run "__key__ > e7"
        (where (gt Ds.key_property (Key (Ds.key p [ ("Q", Name "e7") ]))))
    in
    let* () = run "n = \"7\" (another type)" (where (eq "n" (String "7"))) in
    let* () = run "offset 2, limit 3" Ds.Query.(q |> offset 2 |> limit 3) in
    let* () =
      run "offset 8 (skipped in batches of 3)" Ds.Query.(q |> offset 8)
    in
    let* rs =
      R.run_query c Ds.Query.(q |> project [ "n" ] |> order_by "n" |> limit 3)
    in
    pr "projection n: %s" (props rs);
    let* rs = R.run_query c Ds.Query.(q |> keys_only |> limit 2) in
    pr "keys only: %s" (props rs);
    let* rs =
      R.run_query c Ds.Query.(q |> distinct_on [ "tag" ] |> project [ "tag" ])
    in
    pr "distinct on tag: %s" (props rs);
    let* b = R.run_query_batch c Ds.Query.(q |> limit 4) in
    pr "a batch: %s, %s, skipped %d" (names b.results)
      (match b.more_results with
      | Not_finished -> "not finished"
      | More_after_limit -> "more after the limit"
      | More_after_cursor -> "more after the cursor"
      | No_more_results -> "no more results")
      b.skipped_results;
    let cursor = Option.get b.end_cursor in
    let* rs = R.run_query c Ds.Query.(q |> start_cursor cursor |> limit 4) in
    pr "from its end cursor, limit 4: %s" (names rs);
    let s = Ds.cursor_to_string cursor in
    pr "the cursor through a string: %b"
      (Ds.cursor_to_string (Result.get_ok (Ds.cursor_of_string s)) = s);
    let* rs = R.run_query c Ds.Query.(q |> end_cursor cursor) in
    pr "up to it: %s" (names rs);
    let third = Option.get (List.nth rs 2).cursor in
    let* rs = R.run_query c Ds.Query.(q |> start_cursor third |> limit 2) in
    pr "after the third result's cursor: %s" (names rs);
    let* n =
      R.fold_query c q (fun n (_ : Ds.entity_result) -> R.return (n + 1)) 0
    in
    let* rs = R.results c q in
    pr "fold_query: %d; the stream: %d" n (List.length rs);
    let* rs = R.run_query c (Ds.Query.kind ns "Q") in
    pr "in the namespace: [%s]" (names rs);
    let* _ = R.upsert c (Ds.entity (Ds.key ns [ ("Q", Name "in-ns") ]) []) in
    let* rs = R.run_query c (Ds.Query.kind ns "Q") in
    pr "after an upsert there: [%s]" (names rs);
    let* rs = R.run_query c (Ds.Query.kind p "__kind__") in
    pr "kinds: %s" (names rs);
    pr "== GQL";
    let value_of (b : V1.Gql_query_parameter.t option) =
      match b with
      | Some { parameter_type = Some (Value x) } ->
          Result.get_ok (Ds.value_of_raw x)
      | _ -> failwith "a binding missing"
    in
    Fake.register_gql fake "SELECT * FROM Q WHERE n >= @min" (fun g ->
        Ds.Query.to_raw
          (where (ge "n" (value_of (SM.find_opt "min" g.named_bindings)))));
    let* rs =
      R.run_gql ~allow_literals:false
        ~named:[ ("min", Value (Ds.int 2)) ]
        c p "SELECT * FROM Q WHERE n >= @min"
    in
    pr "a named binding, in batches of 3: %s" (names rs);
    Fake.register_gql fake "SELECT __key__ FROM Q WHERE tag = @1 LIMIT 2"
      (fun g ->
        Ds.Query.to_raw
          Ds.Query.(
            q
            |> where
                 (eq "tag" (value_of (List.nth_opt g.positional_bindings 0)))
            |> keys_only |> limit 2));
    let* rs =
      R.run_gql ~allow_literals:true ~positional:[ Value (String "odd") ] c p
        "SELECT __key__ FROM Q WHERE tag = @1 LIMIT 2"
    in
    pr "positional, keys only: %s" (props rs);
    (* Review 4, 9: literals refused by default; a name bound twice
       refused. *)
    let* r =
      attempt (fun () ->
          R.run_gql ~positional:[ Value (String "odd") ] c p
            "SELECT __key__ FROM Q WHERE tag = @1 LIMIT 2")
    in
    pr "a literal, by default: %s" (describe r);
    let* r =
      attempt (fun () ->
          R.run_gql
            ~named:[ ("min", Value (Ds.int 2)); ("min", Value (Ds.int 5)) ]
            c p "SELECT * FROM Q WHERE n >= @min")
    in
    pr "a name bound twice: %s"
      (match r with Ok rs -> names rs | Error _ -> describe r);
    let* r = attempt (fun () -> R.run_gql c p "SELECT nonsense") in
    pr "an unknown query: %s" (describe r);
    pr "== aggregations";
    let* a =
      R.aggregate c q
        [
          ("n", Count None);
          ("up", Count (Some 3L));
          ("sum", Sum "n");
          ("avg", Avg "n");
          ("none", Avg "nope");
        ]
    in
    pr "%s"
      (String.concat ", " (List.map (fun (name, x) -> name ^ "=" ^ v x) a));
    let* n = R.count c (where (eq "tag" (String "odd"))) in
    let* m = R.count ~up_to:2L c q in
    pr "count odd: %Ld; up to 2: %Ld" n m;
    pr "== retries";
    let unavailable () = Fake.error 503 "unavailable" "UNAVAILABLE" in
    Fake.fault fake "lookup" (Respond (unavailable ()));
    let* r = R.get c tk in
    pr "lookup after a 503 (retried): %s"
      (if r = None then "absent" else "found");
    Fake.fault fake "runQuery" (Respond (unavailable ()));
    let* () = run "runQuery after a 503 (retried)" Ds.Query.(q |> limit 2) in
    Fake.fault fake "runAggregationQuery" (Respond (unavailable ()));
    let* n = R.count c q in
    pr "count after a 503 (retried): %Ld" n;
    let increment () =
      R.update ~mask:[]
        ~transforms:[ ("n", Increment (Ds.int 1)) ]
        c (Ds.entity tk [])
    in
    Fake.fault fake "commit" (Apply_then (unavailable ()));
    let* r = attempt increment in
    let* g = R.get c tk in
    pr "a commit applied, answered 503 (not retried): %s; n %s" (describe r)
      (match g with
      | Some g -> v (Option.get (Ds.property g.entity "n"))
      | None -> "-");
    Fake.fault fake "commit"
      (Respond (Fake.error 429 "quota" "RESOURCE_EXHAUSTED"));
    let* r = attempt increment in
    pr "a commit after a 429 (retried): %s" (describe r);
    Fake.fault fake "allocateIds" (Respond (unavailable ()));
    let* r = attempt (fun () -> R.allocate_ids c [ Ds.incomplete p "Auto" ]) in
    pr "allocate_ids after a 503 (not retried): %s" (describe r);
    Fake.fault fake "reserveIds" (Respond (unavailable ()));
    let* r =
      attempt (fun () -> R.reserve_ids c [ Ds.key p [ ("Auto", Id 5000L) ] ])
    in
    pr "reserve_ids after a 503 (retried): %s" (describe r);
    pr "== transactions";
    let fast =
      { G.Operation.initial = 0.001; multiplier = 1.; max_delay = 0.001 }
    in
    let account = Ds.key p [ ("Account", Name "a") ] in
    let* _ = R.upsert c (Ds.entity account [ ("balance", Ds.int 100) ]) in
    let balance tx =
      let* r = R.Tx.get tx account in
      R.return
        (match r with
        | Some r -> (
            match Ds.property r.entity "balance" with
            | Some (Int n) -> n
            | _ -> -1L)
        | None -> -1L)
    in
    let set_balance tx b =
      R.Tx.upsert tx (Ds.entity account [ ("balance", Int b) ])
    in
    let* r =
      R.run_transaction c p (fun tx ->
          let* b = balance tx in
          set_balance tx (Int64.sub b 10L);
          R.return b)
    in
    pr "no conflict: read %Ld" r;
    print_log fake;
    (* Review 4, 1: a body without mutation still ends its transaction,
       which otherwise holds its locks until it expires. *)
    let* r = R.run_transaction c p balance in
    let* w =
      attempt (fun () -> R.upsert c (Ds.entity account [ ("balance", Int r) ]))
    in
    pr "a body without mutation (read %Ld), then a write outside: %s" r
      (describe w);
    print_log fake;
    Fake.set_pessimistic fake false;
    let attempts = ref 0 in
    let* r =
      R.run_transaction ~backoff:fast c p (fun tx ->
          incr attempts;
          let* b = balance tx in
          let* () =
            if !attempts = 1 then
              let* _ =
                R.upsert c (Ds.entity account [ ("balance", Ds.int 500) ])
              in
              R.return ()
            else R.return ()
          in
          set_balance tx (Int64.sub b 10L);
          R.return b)
    in
    let* g = R.get c account in
    pr "optimistic, a conflict: %d attempts, read %Ld; then %s" !attempts r
      (found g);
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_transaction ~max_attempts:3 ~backoff:fast c p (fun tx ->
              let* _ = balance tx in
              let* _ =
                R.update ~mask:[]
                  ~transforms:[ ("x", Increment (Ds.int 1)) ]
                  c (Ds.entity account [])
              in
              set_balance tx 0L;
              R.return ()))
    in
    pr "optimistic, always a conflict, 3 attempts: %s" (describe r);
    print_log fake;
    Fake.set_pessimistic fake true;
    let* r =
      attempt (fun () ->
          R.run_transaction c p (fun tx ->
              let* _ = balance tx in
              let* r =
                attempt (fun () ->
                    R.upsert c (Ds.entity account [ ("balance", Ds.int 0) ]))
              in
              pr "  an outside write to an entity it read: %s" (describe r);
              set_balance tx 1L;
              R.return ()))
    in
    pr "pessimistic: %s" (describe r);
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_transaction c p (fun tx ->
              let* _ = balance tx in
              failwith "the function fails"))
    in
    pr "f fails: %s" (describe r);
    print_log fake;
    let* r =
      R.run_transaction c p (fun tx ->
          set_balance tx 9L;
          balance tx)
    in
    let* g = R.get c account in
    pr "a read after a write: %Ld (the snapshot); then %s" r (found g);
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_transaction c p (fun tx ->
              R.Tx.update tx (Ds.entity nobody []);
              R.return ()))
    in
    pr "the commit fails: %s" (describe r);
    print_log fake;
    Fake.fault fake "beginTransaction" (Respond (unavailable ()));
    let* r = attempt (fun () -> R.run_transaction c p (fun _ -> R.return ())) in
    pr "begin answered 503 (not retried): %s" (describe r);
    let* r =
      attempt (fun () ->
          R.run_transaction ~max_attempts:0 c p (fun _ -> R.return ()))
    in
    pr "max_attempts 0: %s" (describe r);
    let* r =
      attempt (fun () ->
          R.run_transaction c p (fun tx ->
              R.Tx.insert tx (Ds.entity (Ds.incomplete p "Account") []);
              R.return ()))
    in
    pr "an incomplete key: %s" (describe r);
    let* r =
      attempt (fun () ->
          R.run_transaction c p (fun tx ->
              R.Tx.mutate tx
                (Ds.Mutation.delete (Ds.key other [ ("A", Name "x") ]));
              R.return ()))
    in
    pr "a key of another database: %s" (describe r);
    print_log fake;
    let* g = R.get c account in
    let t1 = Option.get (Option.get g).update_time in
    let* _ = R.upsert c (Ds.entity account [ ("balance", Ds.int 7) ]) in
    let* b =
      R.run_read_only ~read_time:t1 c p (fun tx ->
          let* b = balance tx in
          let* rs = R.Tx.run_query tx (Ds.Query.kind p "Account") in
          let* a = R.Tx.aggregate tx q [ ("n", Count None) ] in
          let* l = R.Tx.lookup tx [ account; nobody ] in
          pr "  in it: %d accounts, %s Q, %d looked up" (List.length rs)
            (v (List.assoc "n" a))
            (List.length l);
          R.return b)
    in
    pr "read-only at an earlier time: %Ld" b;
    let* b = R.run_read_only c p balance in
    pr "read-only now: %Ld" b;
    print_log fake;
    let* r =
      attempt (fun () ->
          R.run_read_only c p (fun tx ->
              set_balance tx 0L;
              R.return ()))
    in
    pr "a mutation in a read-only transaction: %s" (describe r);
    print_log fake;
    let b_key = Ds.key p [ ("Account", Name "b") ] in
    let* () =
      R.run_transaction c p (fun tx ->
          R.Tx.delete tx account;
          R.Tx.insert
            ~transforms:[ ("at", Server_time) ]
            tx (Ds.entity b_key []);
          R.return ())
    in
    let* l = R.lookup c [ account; b_key ] in
    pr "Tx.delete, Tx.insert: %s"
      (String.concat ", "
         (List.map
            (fun (key, r) ->
              name key ^ ":" ^ if r = None then "absent" else "found")
            l));
    print_log fake;
    (* Review 4, 6: a handle used once its transaction has ended. *)
    let late = Ds.key p [ ("Account", Name "late") ] in
    let* tx = R.run_transaction c p (fun tx -> R.return tx) in
    let* w =
      attempt (fun () ->
          R.Tx.upsert tx (Ds.entity late [ ("x", Ds.int 1) ]);
          R.return ())
    in
    let* g = attempt (fun () -> R.Tx.get tx late) in
    let* d = R.get c late in
    pr "after the end: Tx.upsert %s, Tx.get %s; the entity %s" (describe w)
      (describe g) (found d);
    let* tx = R.run_read_only c p (fun tx -> R.return tx) in
    let* q = attempt (fun () -> R.Tx.run_query tx (Ds.Query.kind p "Q")) in
    pr "after a read-only transaction: Tx.run_query %s" (describe q);
    print_log fake;
    let* how =
      R.cancel_in_transaction c p (fun tx ->
          let* _ = balance tx in
          R.return ())
    in
    pr "cancelled: %s" how;
    print_log fake;
    let last = List.hd (List.rev (Fake_api.requests server)) in
    pr "the routing header: %s"
      (Option.value ~default:"none"
         (List.assoc_opt "x-goog-request-params" last.headers));
    (* Review 4, not reviewed: the routing header on every request, once
       (the layer's functions take no headers, and its runner signature
       none: a caller cannot displace it). *)
    pr "requests without exactly one routing header: %d"
      (List.length
         (List.filter
            (fun (r : Fake_api.request) ->
              List.length
                (List.filter
                   (fun (k, _) ->
                     String.lowercase_ascii k = "x-goog-request-params")
                   r.headers)
              <> 1)
            (Fake_api.requests server)));
    pr "requests: %d" (requests server);
    (* Last: how many attempts depends on how the requests interleave. *)
    let* _ = R.upsert c (Ds.entity account [ ("balance", Ds.int 100) ]) in
    let transfer amount () =
      R.run_transaction ~backoff:fast c p (fun tx ->
          let* b = balance tx in
          set_balance tx (Int64.sub b amount);
          R.return ())
    in
    let* _ = R.both (transfer 10L) (transfer 20L) in
    let* g = R.get c account in
    pr "two concurrent transactions: %s" (found g);
    R.return ()
end

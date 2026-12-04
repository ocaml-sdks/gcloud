(* Live check of Gcloud_datastore, once for every runner, in the project
   GCLOUD_CHECK_PROJECT, on a named Datastore-mode database: the one named
   by GCLOUD_CHECK_DATASTORE_DATABASE (which must be named
   gcloud-ocaml-check-*, and is kept), or else one created here,
   gcloud-ocaml-check-RANDOM in europe-west1 (Datastore mode, no delete
   protection, no point-in-time recovery), deleted at the end, also on
   failure. Never the default database. Entities are of kinds
   gcloud-ocaml-check-ds-RUNNER-RANDOM*, in the default namespace and in the
   namespace gcloud-ocaml-check-ns, deleted at the end, also on failure;
   then the kinds of the database are listed (a __kind__ query), to see
   that none of them is left.

   Checked: values (NaN, infinities, nanoseconds, keys of other
   namespaces, embedded entities, unindexed properties, long strings, a
   meaning kept by a masked upsert and dropped by a whole one),
   what the answers' keys carry; inserts, updates and deletes and their
   statuses; conditions (version, update time; skip or fail); transforms;
   masks; allocated and reserved ids; atomic and non-atomic commits with a
   failing mutation; lookups with missing, repeated and 1,001 keys; queries
   (filters, orders, ancestors, projections, distinct on, keys only,
   cursors, offsets, limits, a composite index needed), batches and
   moreResults on 1,000 entities of 1 KiB (time and memory); GQL with
   bindings (a literal refused by default); aggregations; transactions
   (concurrent conflicting ones retried, read-only at a time, a failure
   and a cancellation releasing the locks, a body without mutation
   committed and so releasing them where a transaction left open does
   not, a handle used after its end refused, an incomplete key
   refused). The operations are counted, for
   the cost. *)

module G = Gcloud_runtime
module Ds = Gcloud_datastore
module V1 = Gcloud_datastore_v1
module Admin = Gcloud_firestore_v1

module type RUNNER = sig
  include Ds.S

  val name : string
  val client : client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val now : unit -> float
  val run_op : 'a G.op -> 'a io
  val wait : 'a G.Operation.t -> 'a io
  val both : (unit -> 'a io) -> (unit -> 'b io) -> ('a * 'b) io

  val result_count : Ds.Query.t -> int io
  (** Through the instance's stream. *)

  val cancel_in_transaction :
    Ds.partition -> (transaction -> unit io) -> string io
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
    | Error (G.Error (Api { status = Some s; message; code; _ })) ->
        let m =
          if String.length message > 160 then String.sub message 0 160 ^ "..."
          else message
        in
        Printf.sprintf "%d %s (%s)" code s m
    | Error (G.Error e) -> Format.asprintf "%a" G.pp_error e
    | Error e -> Printexc.to_string e

  let status = function
    | Error (G.Error (Api { status = Some s; _ })) -> s
    | Ok _ -> "ok"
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

  let show v = Format.asprintf "%a" Ds.pp_value v

  let prop (r : Ds.entity_result option) name =
    match r with
    | Some r -> (
        match Ds.property r.entity name with Some v -> show v | None -> "-")
    | None -> "absent"

  (* Operations, counted as Datastore bills them: an entity read per entity
     found or missing in a lookup and per result of a query (at least one
     per query), a write per insert, upsert or update, a delete per
     delete. *)
  let reads = ref 0
  let writes = ref 0
  let deletes = ref 0
  let small_ops = ref 0
  let requests = ref 0

  let count_mutations ms =
    incr requests;
    List.iter
      (fun m ->
        match (Ds.Mutation.to_raw m).operation with
        | Some (Delete _) -> incr deletes
        | _ -> incr writes)
      ms

  let count_reads n =
    incr requests;
    reads := !reads + max 1 n

  (* The keys written (top level), to delete. *)
  let written : Ds.key list ref = ref []

  let note k =
    if not (List.exists (Ds.equal_key k) !written) then written := k :: !written

  let commit ?atomic ms =
    count_mutations ms;
    let* rs = R.commit ?atomic c ms in
    List.iter (fun (r : Ds.mutation_result) -> note r.key) rs;
    R.return rs

  let one m =
    let* rs = commit [ m ] in
    R.return (List.hd rs)

  let upsert ?mask ?transforms ?condition ?on_conflict e =
    one (Ds.Mutation.upsert ?mask ?transforms ?condition ?on_conflict e)

  let lookup ?read ?mask keys =
    let* l = R.lookup ?read ?mask c keys in
    count_reads (List.length l);
    R.return l

  let get ?mask k =
    let* l = lookup ?mask [ k ] in
    R.return (snd (List.hd l))

  let run_query q =
    let* l = R.run_query c q in
    count_reads (List.length l);
    R.return l

  let ids (l : Ds.entity_result list) =
    String.concat " "
      (List.map
         (fun (r : Ds.entity_result) ->
           match r.entity.key with
           | Some k -> (
               match Ds.id k with
               | Some (Name n) -> n
               | Some (Id i) -> Int64.to_string i
               | None -> "?")
           | None -> "(no key)")
         l)

  let checks p ns kind =
    let key name = Ds.key p [ (kind, Name name) ] in
    pr "== values";
    let ts = Ptime.of_float_s 1700000000.123456789 |> Option.get in
    let long = String.make 2000 'x' in
    let other_ns = Ds.key ns [ (kind, Id 42L) ] in
    let embedded =
      {
        Ds.key = None;
        properties = [ ("city", String "Paris"); ("zip", String "75001") ];
        unindexed = [ "zip" ];
      }
    in
    let v1 = key "values" in
    let all : (string * Ds.value) list =
      [
        ("null", Null);
        ("t", Bool true);
        ("imin", Int Int64.min_int);
        ("imax", Int Int64.max_int);
        ("d", Double 1.5);
        ("nan", Double nan);
        ("inf", Double infinity);
        ("ninf", Double neg_infinity);
        ("ts", Timestamp ts);
        ("s", String "h\xc3\xa9 \"q\" \xf0\x9f\x98\x80");
        ("long", String long);
        ("b", Blob (String.init 256 Char.chr));
        ("k", Key other_ns);
        ("g", Geo_point { latitude = 48.85; longitude = 2.35 });
        ("a", Array [ Int 1L; String "x"; Null; Entity embedded ]);
        ("empty", Array []);
        ("e", Entity embedded);
        ("ek", Entity { embedded with key = Some (key "inner") });
        ("dotted.name", String "dot");
      ]
    in
    let e = Ds.entity ~unindexed:[ "long"; "b"; "a" ] v1 all in
    let* _ = upsert e in
    let* r = get v1 in
    let back = (Option.get r).entity in
    let expected =
      {
        e with
        properties =
          List.map
            (function
              | "ts", _ -> ("ts", Ds.Timestamp (Ptime.truncate ~frac_s:6 ts))
              | x -> x)
            all;
      }
    in
    check "values read back equal (timestamp to the microsecond)"
      (Ds.equal_entity back expected);
    if not (Ds.equal_entity back expected) then
      pr "  read: %s" (Format.asprintf "%a" Ds.pp_entity back);
    pr "  unindexed read back: %s" (String.concat " " back.unindexed);
    (* What the answer's keys carry, raw. *)
    let* (raw : V1.Lookup_response.t) =
      R.run_op
      @@ G.with_headers (Ds.routing_header p)
      @@ V1.Projects.lookup ~project_id:project
           ~body:
             (V1.Lookup_request.make ~database_id:p.database
                ~keys:[ Ds.key_to_raw v1 ]
                ())
           ()
    in
    count_reads 1;
    (match raw.found with
    | [ { entity = Some { key = Some k; properties }; _ } ] -> (
        let part (k : V1.Key.t) =
          match k.partition_id with
          | Some p ->
              Printf.sprintf "project %s, database %S, namespace %S"
                (if p.project_id = project then "as asked"
                 else if p.project_id = "" then "absent"
                 else "other")
                p.database_id p.namespace_id
          | None -> "no partitionId"
        in
        pr "  a found entity's key: %s" (part k);
        (match G.String_map.find_opt "k" properties with
        | Some { value_type = Some (Key_value k); _ } ->
            pr "  a key value's key: %s" (part k)
        | _ -> ());
        match G.String_map.find_opt "a" properties with
        | Some v ->
            pr "  the unindexed array as read: %s"
              (match Jsont_bytesrw.encode_string V1.Value.jsont v with
              | Ok s -> if String.length s > 200 then String.sub s 0 200 else s
              | Error e -> e)
        | None -> ())
    | _ -> check "raw lookup: one found entity" false);
    let* r =
      attempt (fun () ->
          upsert (Ds.entity (key "long-indexed") [ ("long", String long) ]))
    in
    pr "an indexed string of 2,000 bytes: %s" (describe r);
    (* Review 4, 10: a value with a meaning (as NDB writes a compressed
       blob: 22), written raw; a masked upsert of another property keeps
       it, a whole upsert drops it. *)
    let mk = key "meaning" in
    let raw_meaning () =
      let* (raw : V1.Lookup_response.t) =
        R.run_op
        @@ G.with_headers (Ds.routing_header p)
        @@ V1.Projects.lookup ~project_id:project
             ~body:
               (V1.Lookup_request.make ~database_id:p.database
                  ~keys:[ Ds.key_to_raw mk ]
                  ())
             ()
      in
      count_reads 1;
      R.return
        (match raw.found with
        | [ { entity = Some e; _ } ] -> (
            match G.String_map.find_opt "z" e.properties with
            | Some v -> string_of_int v.meaning
            | None -> "no property")
        | _ -> "not found")
    in
    let* (_ : V1.Commit_response.t) =
      R.run_op
      @@ G.with_headers (Ds.routing_header p)
      @@ V1.Projects.commit ~project_id:project
           ~body:
             (V1.Commit_request.make ~database_id:p.database
                ~mode:NON_TRANSACTIONAL
                ~mutations:
                  [
                    V1.Mutation.make
                      ~operation:
                        (Upsert
                           (V1.Entity.make ~key:(Ds.key_to_raw mk)
                              ~properties:
                                (G.String_map.singleton "z"
                                   (V1.Value.make ~meaning:22
                                      ~exclude_from_indexes:true
                                      ~value_type:(Blob_value "x\156\003\000")
                                      ()))
                              ()))
                      ();
                  ]
                ())
           ()
    in
    let* m0 = raw_meaning () in
    let* _ = upsert ~mask:[ "n" ] (Ds.entity mk [ ("n", Ds.int 1) ]) in
    let* m1 = raw_meaning () in
    let* g = get mk in
    let* _ = upsert (Option.get g).entity in
    let* m2 = raw_meaning () in
    pr
      "a meaning: written %s; after a masked upsert %s; after a whole upsert \
       of what was read %s"
      m0 m1 m2;
    check "a masked upsert keeps a meaning, a whole one drops it"
      (m0 = "22" && m1 = "22" && m2 = "0");
    pr "== mutations";
    let ins = key "ins" in
    let* r =
      attempt (fun () ->
          one (Ds.Mutation.insert (Ds.entity ins [ ("n", Ds.int 1) ])))
    in
    check "insert" (r |> Result.is_ok);
    let* r =
      attempt (fun () ->
          one (Ds.Mutation.insert (Ds.entity ins [ ("n", Ds.int 2) ])))
    in
    pr "insert again: %s" (describe r);
    check "insert again: ALREADY_EXISTS"
      (match r with Error e -> Ds.is_already_exists e | Ok _ -> false);
    let* r =
      attempt (fun () ->
          one (Ds.Mutation.update (Ds.entity (key "nobody") [ ("n", Null) ])))
    in
    pr "update missing: %s" (describe r);
    check "update missing: NOT_FOUND"
      (match r with Error e -> Ds.is_not_found e | Ok _ -> false);
    let* r = attempt (fun () -> one (Ds.Mutation.delete (key "nobody"))) in
    pr "delete missing: %s" (describe r);
    let* r0 = get ins in
    let r0 = Option.get r0 in
    let* m = upsert (Ds.entity ins [ ("n", Ds.int 3) ]) in
    pr "versions: read %Ld, after an upsert %Ld (update time %b)" r0.version
      m.version (m.update_time <> None);
    let* m =
      upsert ~condition:(Version r0.version) (Ds.entity ins [ ("n", Ds.int 4) ])
    in
    let* r = get ins in
    pr "upsert, stale version, skip: conflict_detected %b; n %s"
      m.conflict_detected (prop r "n");
    check "a stale version skipped" (m.conflict_detected && prop r "n" = "3");
    let* res =
      attempt (fun () ->
          upsert ~condition:(Version r0.version) ~on_conflict:Fail
            (Ds.entity ins [ ("n", Ds.int 5) ]))
    in
    pr "upsert, stale version, fail: %s" (describe res);
    let* cur = get ins in
    let cur = Option.get cur in
    let* m =
      upsert
        ~condition:(Update_time (Option.get cur.update_time))
        (Ds.entity ins [ ("n", Ds.int 6) ])
    in
    let* r = get ins in
    check "upsert, current update time: applied"
      ((not m.conflict_detected) && prop r "n" = "6");
    let* m = one (Ds.Mutation.delete ~condition:(Version r0.version) ins) in
    let* r = get ins in
    pr "delete, stale version: conflict_detected %b, %s" m.conflict_detected
      (match r with Some _ -> "kept" | None -> "deleted");
    pr "== transforms and masks";
    let tk = key "transforms" in
    let* _ =
      upsert
        (Ds.entity tk
           [
             ("n", Ds.int 1);
             ("hi", Ds.int 5);
             ("tags", Array [ String "a" ]);
             ("keep", Bool true);
           ])
    in
    let* m =
      upsert ~mask:[ "n" ]
        ~transforms:
          [
            ("n", Increment (Ds.int 2));
            ("at", Server_time);
            ("hi", Maximum (Ds.int 3));
            ("tags", Append_missing [ String "a"; String "b" ]);
            ("x", Increment (Double 0.5));
          ]
        (Ds.entity tk [ ("n", Ds.int 10) ])
    in
    pr "transform results: %s"
      (String.concat ", " (List.map show m.transform_results));
    let* r = get tk in
    pr
      "after mask [n] and transforms: n %s, hi %s, tags %s, keep %s, x %s, at \
       %s"
      (prop r "n") (prop r "hi") (prop r "tags") (prop r "keep") (prop r "x")
      (match r with
      | Some r -> (
          match Ds.property r.entity "at" with
          | Some (Timestamp _) -> "a timestamp"
          | _ -> "-")
      | None -> "-");
    check "mask and transforms: n 12, keep kept"
      (prop r "n" = "12" && prop r "keep" = "true");
    let dk = key "dotted" in
    let* _ =
      upsert
        (Ds.entity dk
           [
             ("a.b", Ds.int 1);
             ( "a",
               Entity
                 {
                   key = None;
                   properties = [ ("b", Ds.int 2) ];
                   unindexed = [];
                 } );
           ])
    in
    let try_mask name =
      let* r =
        attempt (fun () ->
            upsert ~mask:[ name ]
              (Ds.entity dk
                 [
                   ("a.b", Ds.int 10);
                   ( "a",
                     Entity
                       {
                         key = None;
                         properties = [ ("b", Ds.int 20) ];
                         unindexed = [];
                       } );
                 ]))
      in
      let* g = get dk in
      pr "mask %S: %s; then a.b %s, a %s" name (status r) (prop g "a.b")
        (prop g "a");
      R.return ()
    in
    let* () = try_mask "a.b" in
    let* () = try_mask "`a.b`" in
    let* () = try_mask "a\\.b" in
    let* r =
      attempt (fun () ->
          run_query
            (Ds.Query.where
               (Ds.Filter.eq
                  (Ds.property_path [ "dotted.name" ])
                  (String "dot"))
               (Ds.Query.kind p kind)))
    in
    pr "a filter on %s: %s"
      (Ds.property_path [ "dotted.name" ])
      (match r with
      | Ok l -> string_of_int (List.length l) ^ " result"
      | Error _ -> status r);
    let* r =
      attempt (fun () ->
          run_query
            (Ds.Query.where
               (Ds.Filter.eq "dotted.name" (String "dot"))
               (Ds.Query.kind p kind)))
    in
    pr "a filter on dotted.name: %s"
      (match r with
      | Ok l -> string_of_int (List.length l) ^ " result"
      | Error _ -> status r);
    let* r =
      attempt (fun () ->
          run_query
            (Ds.Query.where
               (Ds.Filter.eq
                  (Ds.property_path [ "e"; "city" ])
                  (String "Paris"))
               (Ds.Query.kind p kind)))
    in
    check "a filter on e.city (embedded): 1"
      (match r with Ok l -> List.length l = 1 | Error _ -> false);
    pr "== ids";
    let* m =
      one
        (Ds.Mutation.insert
           (Ds.entity (Ds.incomplete p kind) [ ("auto", Bool true) ]))
    in
    pr "insert with an incomplete key: completed %b" (Ds.is_complete m.key);
    check "an incomplete key completed" (Ds.is_complete m.key);
    let* ks =
      R.allocate_ids c [ Ds.incomplete p kind; Ds.incomplete ~parent:v1 p kind ]
    in
    incr requests;
    check "allocate_ids: two complete keys"
      (List.length ks = 2 && List.for_all Ds.is_complete ks);
    let* r =
      attempt (fun () -> R.reserve_ids c [ Ds.key p [ (kind, Id 999999L) ] ])
    in
    incr requests;
    pr "reserve_ids: %s" (describe r);
    pr "== commits";
    let ca = key "atomic-a" in
    let* r =
      attempt (fun () ->
          commit
            [
              Ds.Mutation.upsert (Ds.entity ca [ ("n", Ds.int 1) ]);
              Ds.Mutation.update (Ds.entity (key "nobody2") [ ("n", Ds.int 1) ]);
            ])
    in
    let* g = get ca in
    pr "atomic commit, the second failing: %s; the first %s" (status r)
      (match g with Some _ -> "written" | None -> "not written");
    check "atomic: none written" (Result.is_error r && g = None);
    let cb = key "nonatomic-b" in
    let* r =
      attempt (fun () ->
          commit ~atomic:false
            [
              Ds.Mutation.upsert (Ds.entity cb [ ("n", Ds.int 1) ]);
              Ds.Mutation.update (Ds.entity (key "nobody3") [ ("n", Ds.int 1) ]);
            ])
    in
    let* g = get cb in
    pr "non-atomic commit, the second failing: %s; the first %s" (status r)
      (match g with Some _ -> "written" | None -> "not written");
    note cb;
    let* r =
      attempt (fun () ->
          commit ~atomic:false
            [
              Ds.Mutation.upsert (Ds.entity cb [ ("n", Ds.int 1) ]);
              Ds.Mutation.upsert (Ds.entity cb [ ("n", Ds.int 2) ]);
            ])
    in
    pr "non-atomic commit, an entity twice: %s" (status r);
    let* r =
      attempt (fun () ->
          commit
            [
              Ds.Mutation.upsert (Ds.entity cb [ ("n", Ds.int 1) ]);
              Ds.Mutation.upsert (Ds.entity cb [ ("n", Ds.int 3) ]);
            ])
    in
    let* g = get cb in
    pr "atomic commit, an entity twice: %s; n %s" (status r) (prop g "n");
    pr "== lookups";
    let* l = lookup [ v1; key "nobody"; tk; v1 ] in
    pr "lookup: %s"
      (String.concat ", "
         (List.map
            (fun (k, r) ->
              Format.asprintf "%a:%s" Ds.pp_key k
                (if r = None then "missing" else "found"))
            l));
    check "lookup in order, repeated, missing"
      (List.map (fun (_, r) -> r <> None) l = [ true; false; true; true ]);
    let many = List.init 1001 (fun i -> key (Printf.sprintf "many-%d" i)) in
    let t0 = R.now () in
    let* l = lookup (v1 :: many) in
    pr "lookup of 1,002 keys (1,001 missing): %d answers in %.1f s"
      (List.length l)
      (R.now () -. t0);
    check "1,002 answers" (List.length l = 1002);
    let* r = attempt (fun () -> R.lookup ~mask:[ "s"; "e.city" ] c [ v1 ]) in
    (match r with
    | Ok [ (_, Some r) ] ->
        pr "lookup with mask [s; e.city]: %s"
          (Format.asprintf "%a" Ds.pp_entity r.entity)
    | _ -> pr "lookup with mask: %s" (describe r));
    pr "== queries";
    let qk = kind ^ "-q" in
    let parent = Ds.key p [ (qk, Name "parent") ] in
    let* _ =
      commit
        (Ds.Mutation.upsert (Ds.entity parent [ ("n", Ds.int (-1)) ])
        :: List.init 10 (fun i ->
            let k =
              if i < 3 then Ds.child parent qk (Name (Printf.sprintf "e%d" i))
              else Ds.key p [ (qk, Name (Printf.sprintf "e%d" i)) ]
            in
            Ds.Mutation.upsert
              (Ds.entity k
                 [
                   ("n", Ds.int i);
                   ("tag", String (if i mod 2 = 0 then "even" else "odd"));
                   ("at", Timestamp ts);
                   ( "tags",
                     Array [ String "t"; String (string_of_int (i mod 3)) ] );
                 ])))
    in
    let q = Ds.Query.kind p qk in
    let run name q =
      let* r = attempt (fun () -> run_query q) in
      (match r with
      | Ok l -> pr "%s: %s" name (ids l)
      | Error _ -> pr "%s: %s" name (describe r));
      R.return r
    in
    let expect name q want =
      let* r = run name q in
      check name (match r with Ok l -> ids l = want | Error _ -> false);
      R.return ()
    in
    let* () =
      expect "n >= 7 (by key)"
        (Ds.Query.where (Ds.Filter.ge "n" (Ds.int 7)) q)
        "e7 e8 e9"
    in
    let* () =
      expect "order by n desc, limit 3"
        Ds.Query.(q |> order_by ~direction:Descending "n" |> limit 3)
        "e9 e8 e7"
    in
    let* () =
      expect "in [2; 4] (by key: e2 is under parent)"
        (Ds.Query.where (Ds.Filter.in_ "n" [ Ds.int 2; Ds.int 4 ]) q)
        "e4 e2"
    in
    let* () =
      expect "not_in, ne need an order on the property"
        Ds.Query.(
          q
          |> where
               (Ds.Filter.not_in "n"
                  [ Ds.int (-1); Ds.int 0; Ds.int 1; Ds.int 2; Ds.int 3 ])
          |> order_by "n" |> limit 2)
        "e4 e5"
    in
    let* () =
      expect "tags = 2 (array)"
        (Ds.Query.where (Ds.Filter.eq "tags" (String "2")) q)
        "e5 e8 e2"
    in
    let* () =
      expect "ancestor"
        (Ds.Query.where (Ds.Filter.has_ancestor parent) q)
        "parent e0 e1 e2"
    in
    let* _ =
      run "kindless, ancestor"
        (Ds.Query.where (Ds.Filter.has_ancestor parent) (Ds.Query.kindless p))
    in
    let* () =
      expect "or"
        (Ds.Query.where
           (Ds.Filter.or_
              [ Ds.Filter.eq "n" (Ds.int 1); Ds.Filter.eq "n" (Ds.int 8) ])
           q)
        "e8 e1"
    in
    let* () =
      expect "key > e7"
        (Ds.Query.where
           (Ds.Filter.gt Ds.key_property (Key (Ds.key p [ (qk, Name "e7") ])))
           q)
        "e8 e9 parent e0 e1 e2"
    in
    let* () =
      expect "offset 2, limit 3"
        Ds.Query.(q |> order_by "n" |> offset 2 |> limit 3)
        "e1 e2 e3"
    in
    let* r = run "projection at" Ds.Query.(q |> project [ "at" ] |> limit 2) in
    (match r with
    | Ok (x :: _) ->
        pr "  a projection result: %s"
          (Format.asprintf "%a" Ds.pp_entity x.entity);
        let t =
          Ds.Decode.(value timestamp)
            (Option.value ~default:Ds.Null (Ds.property x.entity "at"))
        in
        check "a projected timestamp decodes"
          (t = Ok (Ptime.truncate ~frac_s:6 ts))
    | _ -> ());
    let* r =
      run "keys only"
        Ds.Query.(q |> keys_only |> where (Ds.Filter.lt "n" (Ds.int 2)))
    in
    (match r with
    | Ok (x :: _) ->
        pr "  a keys-only result: %s"
          (Format.asprintf "%a" Ds.pp_entity x.entity)
    | _ -> ());
    let* _ =
      run "distinct on tag"
        Ds.Query.(
          q |> project [ "tag" ] |> distinct_on [ "tag" ] |> order_by "tag")
    in
    let* r =
      run "tag = even, order by n (composite index)"
        Ds.Query.(
          q |> where (Ds.Filter.eq "tag" (String "even")) |> order_by "n")
    in
    pr "  %s" (status r);
    let* b = R.run_query_batch c Ds.Query.(q |> order_by "n" |> limit 4) in
    count_reads (List.length b.results);
    let* b2 =
      R.run_query_batch c
        Ds.Query.(
          q |> order_by "n" |> limit 4 |> start_cursor (Option.get b.end_cursor))
    in
    count_reads (List.length b2.results);
    pr "cursors: %s | %s; more_results %s" (ids b.results) (ids b2.results)
      (match b2.more_results with
      | Not_finished -> "NOT_FINISHED"
      | More_after_limit -> "MORE_RESULTS_AFTER_LIMIT"
      | More_after_cursor -> "MORE_RESULTS_AFTER_CURSOR"
      | No_more_results -> "NO_MORE_RESULTS");
    check "cursors continue" (ids b2.results = "e3 e4 e5 e6");
    let c0 = Option.get b.end_cursor in
    check "a cursor through its string"
      (Ds.cursor_of_string (Ds.cursor_to_string c0) = Ok c0);
    let* n =
      R.result_count Ds.Query.(q |> where (Ds.Filter.ge "n" (Ds.int 0)))
    in
    count_reads n;
    check "the instance's stream: 10" (n = 10);
    pr "== GQL";
    let* r =
      attempt (fun () ->
          R.run_gql ~allow_literals:false
            ~named:[ ("min", Value (Ds.int 7)) ]
            c p
            (Printf.sprintf "SELECT * FROM `%s` WHERE n >= @min ORDER BY n" qk))
    in
    (match r with
    | Ok l -> check ("GQL named: " ^ ids l) (ids l = "e7 e8 e9")
    | Error _ -> check ("GQL named: " ^ describe r) false);
    let positional =
      Printf.sprintf "SELECT __key__ FROM `%s` WHERE tag = @1 LIMIT 2" qk
    in
    let* r =
      attempt (fun () ->
          R.run_gql ~allow_literals:true ~positional:[ Value (String "odd") ] c
            p positional)
    in
    (match r with
    | Ok l -> check ("GQL positional, keys: " ^ ids l) (List.length l = 2)
    | Error _ -> check ("GQL positional: " ^ describe r) false);
    (* Review 4, 9: allow_literals false by default. *)
    let* r =
      attempt (fun () ->
          R.run_gql ~positional:[ Value (String "odd") ] c p positional)
    in
    check
      ("GQL: a literal (LIMIT 2) refused by default: " ^ describe r)
      (match r with
      | Error (G.Error (Api { status = Some "INVALID_ARGUMENT"; _ })) -> true
      | _ -> false);
    let* (raw : V1.Run_query_response.t) =
      R.run_op
      @@ G.with_headers (Ds.routing_header p)
      @@ V1.Projects.run_query ~project_id:project
           ~body:
             (V1.Run_query_request.make ~database_id:p.database
                ~partition_id:(Ds.partition_to_raw p)
                ~query_type:
                  (Gql_query
                     (V1.Gql_query.make ~allow_literals:true
                        ~query_string:
                          (Printf.sprintf "SELECT * FROM `%s` LIMIT 1" qk)
                        ()))
                ())
           ()
    in
    count_reads 1;
    pr "  a GQL answer has the parsed query: %b" (raw.query <> None);
    pr "== aggregations";
    let* a =
      R.aggregate c q
        [
          ("n", Count None);
          ("up", Count (Some 3L));
          ("sum", Sum "n");
          ("avg", Avg "n");
        ]
    in
    incr requests;
    pr "count, count up to 3, sum, avg: %s"
      (String.concat ", " (List.map (fun (k, v) -> k ^ "=" ^ show v) a));
    let* n = R.count c q in
    incr requests;
    check (Printf.sprintf "count alone: %Ld" n) (n = 11L);
    let* r = attempt (fun () -> R.aggregate c q [ ("s", Sum "tag") ]) in
    pr "sum of strings: %s"
      (match r with
      | Ok l -> String.concat ", " (List.map (fun (k, v) -> k ^ "=" ^ show v) l)
      | Error _ -> describe r);
    pr "== transactions";
    let acct = key "account" in
    let* _ = upsert (Ds.entity acct [ ("balance", Ds.int 100) ]) in
    let balance tx =
      let* r = R.Tx.get tx acct in
      R.return
        (match r with
        | Some r -> (
            match Ds.property r.entity "balance" with
            | Some (Int n) -> n
            | _ -> -1L)
        | None -> -1L)
    in
    let attempts = ref 0 in
    let t0 = R.now () in
    let transfer amount () =
      R.run_transaction c p (fun tx ->
          incr attempts;
          let* b = balance tx in
          R.Tx.upsert tx
            (Ds.entity acct [ ("balance", Int (Int64.sub b amount)) ]);
          R.return b)
    in
    let* r = attempt (fun () -> R.both (transfer 10L) (transfer 20L)) in
    let* g = get acct in
    pr "two concurrent transactions: %s, %d attempts in all, %.1f s; balance %s"
      (status r) !attempts
      (R.now () -. t0)
      (prop g "balance");
    check "both committed, one after a retry: balance 70"
      (Result.is_ok r && prop g "balance" = "70");
    let* t1 = get acct in
    let t1 = Option.get (Option.get t1).update_time in
    let* _ = upsert (Ds.entity acct [ ("balance", Ds.int 7) ]) in
    let* b =
      R.run_read_only ~read_time:t1 c p (fun tx ->
          let* b = balance tx in
          let* l =
            R.Tx.run_query tx (Ds.Query.where (Ds.Filter.has_ancestor parent) q)
          in
          pr "  in the read-only transaction: %d results of an ancestor query"
            (List.length l);
          R.return b)
    in
    check (Printf.sprintf "read-only at an earlier time: %Ld" b) (b = 70L);
    let* r =
      attempt (fun () ->
          R.run_transaction c p (fun tx ->
              let* _ = balance tx in
              failwith "the function fails"))
    in
    pr "a failing function: %s" (describe r);
    let t0 = R.now () in
    let* r =
      attempt (fun () -> upsert (Ds.entity acct [ ("balance", Ds.int 8) ]))
    in
    pr "a write right after: %s in %.1f s" (status r) (R.now () -. t0);
    check "the lock released at once" (Result.is_ok r && R.now () -. t0 < 5.);
    (* Review 4, 1, the bug as it was: a read-write transaction that reads
       an entity and is never ended (begun and read through the generated
       layer), then a plain write of that entity. *)
    let orphan = key "orphan" in
    let* _ = upsert (Ds.entity orphan [ ("n", Ds.int 0) ]) in
    let* (b : V1.Begin_transaction_response.t) =
      R.run_op
      @@ G.with_headers (Ds.routing_header p)
      @@ V1.Projects.begin_transaction ~project_id:project
           ~body:(V1.Begin_transaction_request.make ~database_id:p.database ())
           ()
    in
    let* (_ : V1.Lookup_response.t) =
      R.run_op
      @@ G.with_headers (Ds.routing_header p)
      @@ V1.Projects.lookup ~project_id:project
           ~body:
             (V1.Lookup_request.make ~database_id:p.database
                ~keys:[ Ds.key_to_raw orphan ]
                ~read_options:
                  (V1.Read_options.make
                     ~consistency_type:(Transaction b.transaction) ())
                ())
           ()
    in
    count_reads 1;
    let t0 = R.now () in
    let* r =
      attempt (fun () -> upsert (Ds.entity orphan [ ("n", Ds.int 1) ]))
    in
    pr "a transaction left open after a read, then a write: %s in %.1f s"
      (describe r)
      (R.now () -. t0);
    (* Ended now (its lock would stop the cleanup's commits until it
       expires). *)
    let* (_ : V1.Rollback_response.t) =
      R.run_op
      @@ G.with_headers (Ds.routing_header p)
      @@ V1.Projects.rollback ~project_id:project
           ~body:
             (V1.Rollback_request.make ~database_id:p.database
                ~transaction:b.transaction ())
           ()
    in
    (* Review 4, 1: a body that only reads; its transaction committed all
       the same (the database is PESSIMISTIC: an open one would hold its
       read lock, and the write below would wait, then fail). *)
    let* b = R.run_transaction c p balance in
    let t0 = R.now () in
    let* r =
      attempt (fun () -> upsert (Ds.entity acct [ ("balance", Ds.int 8) ]))
    in
    pr "a body without mutation (read %Ld), then a write: %s in %.1f s" b
      (status r)
      (R.now () -. t0);
    check "a body without mutation ends its transaction"
      (Result.is_ok r && R.now () -. t0 < 5.);
    let* b = R.run_read_only c p balance in
    let t0 = R.now () in
    let* r =
      attempt (fun () -> upsert (Ds.entity acct [ ("balance", Ds.int 8) ]))
    in
    pr
      "a read-only transaction (read %Ld, committed), then a write: %s in %.1f \
       s"
      b (status r)
      (R.now () -. t0);
    check "a read-only transaction's commit accepted"
      (Result.is_ok r && R.now () -. t0 < 5.);
    (* Review 4, 6: the handle once its transaction has ended. *)
    let* tx = R.run_transaction c p (fun tx -> R.return tx) in
    let* r = attempt (fun () -> R.Tx.get tx acct) in
    check
      ("a handle after its transaction: " ^ describe r)
      (match r with Error (Invalid_argument _) -> true | _ -> false);
    let* how =
      R.cancel_in_transaction p (fun tx ->
          let* _ = balance tx in
          R.return ())
    in
    pr "cancelled: %s" how;
    let t0 = R.now () in
    let* r =
      attempt (fun () -> upsert (Ds.entity acct [ ("balance", Ds.int 9) ]))
    in
    pr "a write right after the cancellation: %s in %.1f s" (status r)
      (R.now () -. t0);
    let* r =
      attempt (fun () ->
          R.run_transaction c p (fun tx ->
              R.Tx.insert tx (Ds.entity (Ds.incomplete p kind) []);
              R.return ()))
    in
    check
      ("an incomplete key in a transaction: " ^ describe r)
      (match r with Error (Invalid_argument _) -> true | _ -> false);
    let* r =
      attempt (fun () ->
          R.run_transaction c p (fun tx ->
              R.Tx.upsert tx (Ds.entity acct [ ("balance", Ds.int 1) ]);
              let* b = balance tx in
              R.return b))
    in
    pr "a read after a write in a transaction: %s"
      (match r with Ok b -> Int64.to_string b | Error _ -> describe r);
    pr "== namespace";
    let nk = Ds.key ns [ (kind, Name "in-ns") ] in
    let* _ = upsert (Ds.entity nk [ ("n", Ds.int 1) ]) in
    let* l = run_query (Ds.Query.kind ns kind) in
    check "a query in the namespace: 1" (List.length l = 1);
    let* l =
      run_query
        (Ds.Query.where (Ds.Filter.eq "n" (Ds.int 1)) (Ds.Query.kind p qk))
    in
    check "the default namespace's: e1 only" (ids l = "e1");
    pr "== 1,000 entities of 1 KiB";
    let bk = kind ^ "-bulk" in
    let payload = String.make 1024 'p' in
    let bulk =
      List.init 1000 (fun i -> Ds.key p [ (bk, Id (Int64.of_int (i + 1))) ])
    in
    let t0 = R.now () in
    let* () =
      iter
        (fun ks ->
          let* _ =
            commit ~atomic:false
              (List.map
                 (fun k ->
                   Ds.Mutation.upsert
                     (Ds.entity ~unindexed:[ "p" ] k
                        [ ("p", String payload); ("i", Ds.int 0) ]))
                 ks)
          in
          R.return ())
        (chunks 500 bulk)
    in
    pr "written in 2 commits: %.1f s" (R.now () -. t0);
    let bq = Ds.Query.kind p bk in
    let rec batches q n acc =
      let* b = R.run_query_batch c q in
      count_reads (List.length b.results);
      let acc = (List.length b.results, b.more_results) :: acc in
      match Ds.next_query q b with
      | Ok (Some q) -> batches q (n + 1) acc
      | Ok None -> R.return (List.rev acc)
      | Error m -> failwith m
    in
    let h0 = vm_hwm () in
    let t0 = R.now () in
    let* bs = batches bq 1 [] in
    let total = List.fold_left (fun a (n, _) -> a + n) 0 bs in
    pr
      "batches of a query of all: %s (%d results, %.1f s; peak RSS %d -> %d \
       KiB)"
      (String.concat " "
         (List.map
            (fun (n, m) ->
              Printf.sprintf "%d%s" n (if m = Ds.Not_finished then "+" else ""))
            bs))
      total
      (R.now () -. t0)
      h0 (vm_hwm ());
    check "1,000 results" (total = 1000);
    let* bs = batches Ds.Query.(bq |> limit 700) 1 [] in
    pr "with limit 700: %s"
      (String.concat " "
         (List.map
            (fun (n, m) ->
              Printf.sprintf "%d%s" n (if m = Ds.Not_finished then "+" else ""))
            bs));
    let* bs = batches Ds.Query.(bq |> offset 600 |> limit 100) 1 [] in
    pr "with offset 600, limit 100: %s"
      (String.concat " "
         (List.map
            (fun (n, m) ->
              Printf.sprintf "%d%s" n (if m = Ds.Not_finished then "+" else ""))
            bs));
    let t0 = R.now () in
    let* n = R.fold_query c bq (fun n _ -> R.return (n + 1)) 0 in
    count_reads n;
    pr "fold_query: %d in %.1f s" n (R.now () -. t0);
    let* n = R.count c bq in
    incr requests;
    check "count 1,000" (n = 1000L);
    List.iter note bulk;
    R.return ()

  (* Every entity of the kinds of the check, in both partitions, deleted. *)
  let cleanup p ns kind =
    let kinds = [ kind; kind ^ "-q"; kind ^ "-bulk" ] in
    let* found =
      R.fold_query c
        (Ds.Query.keys_only (Ds.Query.kindless p))
        (fun acc (r : Ds.entity_result) ->
          match r.entity.key with
          | Some k when List.mem (Ds.kind k) kinds -> R.return (k :: acc)
          | _ -> R.return acc)
        []
    in
    let* found_ns =
      R.fold_query c
        (Ds.Query.keys_only (Ds.Query.kind ns kind))
        (fun acc (r : Ds.entity_result) ->
          match r.entity.key with
          | Some k -> R.return (k :: acc)
          | None -> R.return acc)
        []
    in
    let all = List.sort_uniq Ds.compare_key (found @ found_ns @ !written) in
    let* () =
      iter
        (fun ks ->
          let* _ = commit ~atomic:false (List.map Ds.Mutation.delete ks) in
          R.return ())
        (chunks 500 all)
    in
    R.return (List.length all)

  let admin_name id = Printf.sprintf "projects/%s/databases/%s" project id

  let create_database id =
    pr "== creating the database %s (europe-west1, Datastore mode)" id;
    let* op =
      R.run_op
        (Admin.Projects.Databases.create ~parent:("projects/" ^ project)
           ~database_id:id
           ~body:
             (Admin.Database.make ~location_id:"europe-west1"
                ~type_:DATASTORE_MODE
                ~delete_protection_state:DELETE_PROTECTION_DISABLED
                ~point_in_time_recovery_enablement:
                  POINT_IN_TIME_RECOVERY_DISABLED ())
           ())
    in
    let t0 = R.now () in
    let* (d : Admin.Database.t) = R.wait op in
    pr "created in %.0f s: free tier %s, concurrency %s"
      (R.now () -. t0)
      (match d.free_tier with Some b -> string_of_bool b | None -> "-")
      (Admin.Database_concurrency_mode.to_string d.concurrency_mode);
    R.return ()

  let delete_database id =
    let name = admin_name id in
    let* op = R.run_op (Admin.Projects.Databases.delete ~name ()) in
    let* _ = R.wait op in
    let* r =
      attempt (fun () -> R.run_op (Admin.Projects.Databases.get ~name ()))
    in
    check
      ("database deleted (get: " ^ describe r ^ ")")
      (match r with Error e -> Ds.is_not_found e | Ok _ -> false);
    R.return ()

  let main () =
    let given = Sys.getenv_opt "GCLOUD_CHECK_DATASTORE_DATABASE" in
    (match given with
    | Some d when not (String.starts_with ~prefix d) ->
        prerr_endline
          ("GCLOUD_CHECK_DATASTORE_DATABASE must start with " ^ prefix);
        exit 2
    | _ -> ());
    let dbid = match given with Some d -> d | None -> prefix ^ hex () in
    let kind = Printf.sprintf "%sds-%s-%s" prefix R.name (hex ()) in
    pr "== %s: database %s, kinds %s*" R.name dbid kind;
    (* Everything after the creation is caught, so that the database is
       deleted whatever fails (a failed creation included: it may have
       made the database). *)
    let* r =
      attempt (fun () ->
          let* () =
            if given = None then create_database dbid else R.return ()
          in
          let p = Ds.partition ~database:dbid project in
          let ns =
            Ds.partition ~database:dbid ~namespace:(prefix ^ "ns") project
          in
          let* r = attempt (fun () -> checks p ns kind) in
          (match r with
          | Ok () -> ()
          | Error _ -> check ("the checks: " ^ describe r) false);
          let* r = attempt (fun () -> cleanup p ns kind) in
          (match r with
          | Ok n -> pr "deleted %d entities" n
          | Error _ -> check ("cleanup: " ^ describe r) false);
          let* left =
            attempt (fun () ->
                R.fold_query c
                  (Ds.Query.keys_only (Ds.Query.kind p "__kind__"))
                  (fun acc (r : Ds.entity_result) ->
                    match Option.map Ds.id r.entity.key with
                    | Some (Some (Name k))
                      when String.starts_with ~prefix:kind k ->
                        R.return (k :: acc)
                    | _ -> R.return acc)
                  [])
          in
          (match left with
          | Ok left ->
              check ("kinds left: " ^ String.concat " " left) (left = [])
          | Error _ -> check ("kinds left: " ^ describe left) false);
          pr
            "operations (as counted here): %d requests, %d entity reads, %d \
             writes, %d deletes, %d small"
            !requests !reads !writes !deletes !small_ops;
          R.return ())
    in
    (match r with
    | Ok () -> ()
    | Error _ -> check ("the check: " ^ describe r) false);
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

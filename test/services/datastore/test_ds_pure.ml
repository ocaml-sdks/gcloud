(* Gcloud_datastore without I/O: values and entities through the API's
   JSON and back (in their normal form), keys and names against the rules,
   property paths printed and parsed back, cursors through strings,
   mutations, filters and queries as sent, the paging rule, decoders'
   errors. Random cases from a fixed LCG seed (bounded counts and
   depths). *)

module Ds = Gcloud_datastore
module V1 = Gcloud_datastore_v1
module SM = Gcloud_runtime.String_map

let pr fmt = Printf.printf (fmt ^^ "\n%!")

let encode c v =
  match Jsont_bytesrw.encode_string c v with Ok s -> s | Error e -> failwith e

let decode c s = Jsont_bytesrw.decode_string c s

(* A 31-bit LCG (glibc's constants), seeded. *)
let state = ref 12345

let rand n =
  state := ((!state * 1103515245) + 12345) land 0x7fffffff;
  (!state lsr 8) mod n

let pick a = a.(rand (Array.length a))
let p = Ds.partition ~database:"db-1" "p"
let ns = Ds.partition ~database:"db-1" ~namespace:"n.s-1" "p"

let show f =
  match f () with
  | s -> s
  | exception Invalid_argument m -> "Invalid_argument: " ^ m

let v = Format.asprintf "%a" Ds.pp_value
let k = Format.asprintf "%a" Ds.pp_key
let e_str = Format.asprintf "%a" Ds.pp_entity

(* Random values *)

let random_string () =
  let chars =
    [|
      "a";
      "Z";
      "0";
      " ";
      ".";
      "`";
      "\\";
      "\"";
      "\xc3\xa9";
      "\xe2\x82\xac";
      "\n";
      "/";
    |]
  in
  String.concat "" (List.init (rand 6) (fun _ -> pick chars))

let random_name () = match random_string () with "" -> "x" | s -> s
let random_bytes () = String.init (rand 6) (fun _ -> Char.chr (rand 256))

let random_float () =
  pick
    [|
      0.;
      -0.5;
      1e300;
      -1e-300;
      Float.nan;
      Float.infinity;
      Float.neg_infinity;
      float (rand 1000) /. 7.;
      0.1;
    |]

let random_time () =
  (* Nanoseconds: written truncated to microseconds. *)
  let s = float (rand 2_000_000_000) +. (float (rand 1_000_000_000) *. 1e-9) in
  Option.get (Ptime.of_float_s s)

let random_key () =
  let part = pick [| p; ns |] in
  let elt () =
    ( pick [| "K"; "Kind"; "\xc3\xa9t\xc3\xa9"; "a b" |],
      if rand 2 = 0 then Ds.Id (Int64.of_int (1 + rand 1_000_000))
      else Name (random_name ()) )
  in
  Ds.key part (List.init (1 + rand 3) (fun _ -> elt ()))

let rec random_value depth : Ds.value =
  match rand (if depth > 2 then 9 else 11) with
  | 0 -> Null
  | 1 -> Bool (rand 2 = 0)
  | 2 -> Int (Int64.of_int (rand 1_000_000 - 500_000))
  | 3 -> Double (random_float ())
  | 4 -> Timestamp (random_time ())
  | 5 -> String (random_string ())
  | 6 -> Blob (random_bytes ())
  | 7 -> Key (random_key ())
  | 8 ->
      Geo_point
        {
          latitude = float (rand 180) -. 90.;
          longitude = float (rand 360) -. 180.;
        }
  | 9 ->
      Array
        (List.init (rand 4) (fun _ ->
             match random_value (depth + 1) with Array _ -> Ds.Null | x -> x))
  | _ -> Entity (random_entity ~key:(rand 3 = 0) (depth + 1))

and random_entity ?(key = true) depth : Ds.entity =
  let names =
    List.sort_uniq String.compare (List.init (rand 5) (fun _ -> random_name ()))
  in
  {
    key = (if key then Some (random_key ()) else None);
    properties = List.map (fun n -> (n, random_value depth)) names;
    unindexed =
      (List.filter (fun _ -> rand 3 = 0) names
      @ if rand 4 = 0 then [ "not-a-property" ] else []);
  }

(* The form an entity is read back in: times to the microsecond; the
   unindexed names of properties that exist and do not hold an empty
   array (which carries no flag). *)
let rec normal_value : Ds.value -> Ds.value = function
  | Timestamp t -> Timestamp (Ptime.truncate ~frac_s:6 t)
  | Array l -> Array (List.map normal_value l)
  | Entity e -> Entity (normal_entity e)
  | x -> x

and normal_entity (e : Ds.entity) =
  {
    e with
    properties = List.map (fun (n, x) -> (n, normal_value x)) e.properties;
    unindexed =
      List.filter
        (fun n ->
          match Ds.property e n with
          | None | Some (Array []) -> false
          | Some _ -> true)
        e.unindexed;
  }

let through_json (e : Ds.entity) =
  let s = encode V1.Entity.jsont (Ds.entity_to_raw e) in
  Result.bind (decode V1.Entity.jsont s) Ds.entity_of_raw

let values () =
  pr "== values and entities through JSON";
  let n = 500 in
  let failures = ref 0 in
  for _ = 1 to n do
    let e = random_entity 0 in
    match through_json e with
    | Ok back when Ds.equal_entity back (normal_entity e) -> ()
    | Ok back ->
        incr failures;
        if !failures <= 3 then
          pr "  differs: %s\n  read back: %s" (e_str e) (e_str back)
    | Error m ->
        incr failures;
        if !failures <= 3 then pr "  error: %s" m
  done;
  pr "%d random entities: %d failures" n !failures;
  let e =
    Ds.entity ~unindexed:[ "arr"; "emb"; "empty" ]
      (Ds.key p [ ("K", Name "k") ])
      [
        ("arr", Array [ Ds.int 1; String "x" ]);
        ( "emb",
          Entity
            { key = None; properties = [ ("a", Ds.int 1) ]; unindexed = [] } );
        ("empty", Array []);
        ("nan", Double Float.nan);
        ("t", Timestamp (Option.get (Ptime.of_float_s 1.123456789)));
      ]
  in
  pr "as sent: %s" (encode V1.Entity.jsont (Ds.entity_to_raw e));
  pr "read back: %s"
    (match through_json e with Ok back -> e_str back | Error m -> m);
  let mixed =
    {|{"properties":{"a":{"arrayValue":{"values":[{"integerValue":"1","excludeFromIndexes":true},{"integerValue":"2"}]}}}}|}
  in
  (* Such an array (written by another client) does not make the entity
     unreadable: indexed, as most of its elements were. *)
  pr "an array of indexed and unindexed elements: %s"
    (match Result.bind (decode V1.Entity.jsont mixed) Ds.entity_of_raw with
    | Ok e -> "read, unindexed [" ^ String.concat "; " e.unindexed ^ "]"
    | Error m -> m);
  let all_unindexed =
    {|{"properties":{"a":{"arrayValue":{"values":[{"integerValue":"1","excludeFromIndexes":true},{"integerValue":"2","excludeFromIndexes":true}]}},"m":{"meaning":22,"blobValue":"eJw=","excludeFromIndexes":true}}}|}
  in
  pr "all unindexed, and a meaning: %s"
    (match
       Result.bind (decode V1.Entity.jsont all_unindexed) Ds.entity_of_raw
     with
    | Ok e ->
        "read, unindexed ["
        ^ String.concat "; " e.unindexed
        ^ "]; written back: "
        ^ encode V1.Entity.jsont (Ds.entity_to_raw e)
    | Error m -> m);
  pr "an array in an array: %s"
    (show (fun () ->
         ignore (Ds.value_to_raw (Array [ Array [] ]));
         "accepted"));
  pr "a property twice: %s"
    (show (fun () ->
         ignore
           (Ds.entity_to_raw
              (Ds.entity
                 (Ds.key p [ ("K", Id 1L) ])
                 [ ("a", Null); ("a", Null) ]));
         "accepted"));
  List.iter
    (fun (what, s) ->
      pr "a key %s: %s" what
        (match Result.bind (decode V1.Key.jsont s) Ds.key_of_raw with
        | Ok key -> k key
        | Error m -> m))
    [
      ("without project", {|{"path":[{"kind":"K","id":"1"}]}|});
      ( "with an incomplete ancestor",
        {|{"partitionId":{"projectId":"p"},"path":[{"kind":"K"},{"kind":"L","name":"x"}]}|}
      );
      ( "of the default database",
        {|{"partitionId":{"projectId":"p"},"path":[{"kind":"K","id":"5"}]}|} );
    ]

let keys () =
  pr "== keys and names";
  let n = 300 in
  let failures = ref 0 in
  for _ = 1 to n do
    let key = random_key () in
    let s = encode V1.Key.jsont (Ds.key_to_raw key) in
    match Result.bind (decode V1.Key.jsont s) Ds.key_of_raw with
    | Ok back when Ds.equal_key back key -> ()
    | _ -> incr failures
  done;
  pr "%d random keys through JSON: %d failures" n !failures;
  let try_key what f = pr "%s: %s" what (show (fun () -> k (f ()))) in
  try_key "a key" (fun () -> Ds.key p [ ("K", Id 1L); ("L", Name "x") ]);
  try_key "an empty path" (fun () -> Ds.key p []);
  try_key "kind __x" (fun () -> Ds.key p [ ("__x", Id 1L) ]);
  try_key "an empty kind" (fun () -> Ds.key p [ ("", Id 1L) ]);
  try_key "id 0" (fun () -> Ds.key p [ ("K", Id 0L) ]);
  try_key "a negative id" (fun () -> Ds.key p [ ("K", Id (-3L)) ]);
  try_key "name __x__" (fun () -> Ds.key p [ ("K", Name "__x__") ]);
  try_key "name __x" (fun () -> Ds.key p [ ("K", Name "__x") ]);
  try_key "an empty name" (fun () -> Ds.key p [ ("K", Name "") ]);
  try_key "a name of 1,501 bytes" (fun () ->
      Ds.key p [ ("K", Name (String.make 1501 'a')) ]);
  try_key "a name not UTF-8" (fun () -> Ds.key p [ ("K", Name "\xff") ]);
  pr "100 elements: %s"
    (show (fun () ->
         string_of_int
           (List.length
              (Ds.path (Ds.key p (List.init 100 (fun _ -> ("K", Ds.Id 1L))))))));
  try_key "101 elements" (fun () ->
      Ds.key p (List.init 101 (fun _ -> ("K", Ds.Id 1L))));
  try_key "an incomplete key under a parent" (fun () ->
      Ds.incomplete ~parent:(Ds.key p [ ("K", Id 1L) ]) p "L");
  try_key "under an incomplete parent" (fun () ->
      Ds.child (Ds.incomplete p "K") "L" (Id 1L));
  try_key "a parent of another partition" (fun () ->
      Ds.incomplete ~parent:(Ds.key ns [ ("K", Id 1L) ]) p "L");
  let try_partition what f =
    pr "%s: %s" what
      (show (fun () -> Format.asprintf "%a" Ds.pp_partition (f ())))
  in
  try_partition "database (default)" (fun () ->
      Ds.partition ~database:"(default)" "p");
  try_partition "database Bad" (fun () -> Ds.partition ~database:"Bad" "p");
  try_partition "database ab-" (fun () -> Ds.partition ~database:"ab-" "p");
  try_partition "namespace __x__" (fun () ->
      Ds.partition ~namespace:"__x__" "p");
  try_partition "namespace a/b" (fun () -> Ds.partition ~namespace:"a/b" "p");
  try_partition "project \"\"" (fun () -> Ds.partition "");
  pr "routing headers: %s | %s"
    (snd (List.hd (Ds.routing_header (Ds.partition "my-proj"))))
    (snd (List.hd (Ds.routing_header (Ds.partition ~database:"db-1" "p:q"))));
  let a = Ds.key p [ ("K", Id 2L) ] and b = Ds.key p [ ("K", Name "a") ] in
  pr "parent %s; kind %s; incomplete complete %b"
    (match Ds.parent (Ds.child a "L" (Id 1L)) with
    | Some x -> k x
    | None -> "-")
    (Ds.kind b)
    (Ds.is_complete (Ds.incomplete p "K"))

(* Property paths, parsed back as Datastore reads them (Firestore's field
   path syntax). *)
let parse_path s =
  let n = String.length s in
  let rec seg i acc =
    if i < n && s.[i] = '`' then
      let b = Buffer.create 8 in
      let rec q j =
        if j >= n then failwith "unclosed"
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
      next j (String.sub s i (j - i) :: acc)
  and next j acc =
    if j >= n then List.rev acc
    else if s.[j] = '.' then seg (j + 1) acc
    else failwith "garbage"
  in
  seg 0 []

let paths () =
  pr "== property paths";
  List.iter
    (fun l ->
      pr "[%s] -> %s" (String.concat "; " l)
        (show (fun () -> Ds.property_path l)))
    [
      [ "a" ];
      [ "a"; "b" ];
      [ "a.b" ];
      [ "_x1"; "1x" ];
      [ "back`tick"; "back\\slash" ];
      [ "\xc3\xa9t\xc3\xa9" ];
      [ "__key__" ];
      [];
      [ "a"; "" ];
    ];
  let n = 300 in
  let failures = ref 0 in
  for _ = 1 to n do
    let l = List.init (1 + rand 3) (fun _ -> random_name ()) in
    match parse_path (Ds.property_path l) with
    | back when back = l -> ()
    | _ | (exception Failure _) -> incr failures
  done;
  pr "%d random paths parsed back: %d failures" n !failures

let cursors () =
  pr "== cursors";
  let n = 200 in
  let failures = ref 0 in
  for _ = 1 to n do
    let c = Ds.cursor_of_raw (random_bytes ()) in
    match Ds.cursor_of_string (Ds.cursor_to_string c) with
    | Ok back when Ds.cursor_to_raw back = Ds.cursor_to_raw c -> ()
    | _ -> incr failures
  done;
  pr "%d random cursors through strings: %d failures" n !failures;
  pr "\\x00\\xff\\x80a: %s"
    (Ds.cursor_to_string (Ds.cursor_of_raw "\x00\xff\x80a"));
  List.iter
    (fun s ->
      pr "%S: %s" s
        (match Ds.cursor_of_string s with
        | Ok c -> Printf.sprintf "%S" (Ds.cursor_to_raw c)
        | Error m -> m))
    [ "AP-AYQ"; "AP-AYQ=="; "not base64!"; "" ]

let sent () =
  pr "== mutations, filters and queries as sent";
  let key = Ds.key p [ ("K", Name "k") ] in
  let e = Ds.entity key [ ("n", Ds.int 1) ] in
  let m what x =
    pr "%s: %s" what (encode V1.Mutation.jsont (Ds.Mutation.to_raw x))
  in
  m "insert" (Ds.Mutation.insert e);
  m "upsert, mask, transforms, version, fail"
    (Ds.Mutation.upsert
       ~mask:[ "n"; Ds.property_path [ "a.b" ] ]
       ~transforms:
         [
           ("t", Server_time);
           ("n", Increment (Ds.int 2));
           ("x", Maximum (Double 1.5));
           ("y", Minimum (Ds.int 0));
           ("tags", Append_missing [ String "a" ]);
           ("tags", Remove_all [ String "b" ]);
         ]
       ~condition:(Version 7L) ~on_conflict:Fail e);
  m "update, update time"
    (Ds.Mutation.update
       ~condition:(Update_time (Option.get (Ptime.of_float_s 1.5)))
       e);
  m "delete" (Ds.Mutation.delete key);
  let refused what f =
    pr "%s: %s" what
      (show (fun () ->
           ignore (f ());
           "accepted"))
  in
  refused "an update of an incomplete key" (fun () ->
      Ds.Mutation.update (Ds.entity (Ds.incomplete p "K") []));
  refused "a delete of an incomplete key" (fun () ->
      Ds.Mutation.delete (Ds.incomplete p "K"));
  refused "an insert without key" (fun () ->
      Ds.Mutation.insert { key = None; properties = []; unindexed = [] });
  refused "on_conflict without condition" (fun () ->
      Ds.Mutation.upsert ~on_conflict:Skip e);
  let q =
    Ds.Query.(
      kind ns "K"
      |> where (Ds.Filter.ge "n" (Ds.int 1))
      |> where (Ds.Filter.in_ "tag" [ String "a"; String "b" ])
      |> where
           (Ds.Filter.or_
              [ Ds.Filter.has_ancestor key; Ds.Filter.not_in "x" [ Null ] ])
      |> order_by ~direction:Descending "n"
      |> project [ "n"; "tag" ]
      |> distinct_on [ "tag" ]
      |> start_cursor (Ds.cursor_of_raw "\x01")
      |> limit 5 |> offset 2)
  in
  pr "a query: %s" (encode V1.Query.jsont (Ds.Query.to_raw q));
  pr "keys only, limit 0: %s"
    (encode V1.Query.jsont
       Ds.Query.(to_raw (kindless p |> keys_only |> limit 0)));
  pr "and_ of one: %s"
    (encode V1.Filter.jsont
       (Ds.Filter.to_raw (Ds.Filter.and_ [ Ds.Filter.eq "a" (Bool true) ])));
  refused "in_ []" (fun () -> Ds.Filter.in_ "a" []);
  refused "or_ []" (fun () -> Ds.Filter.or_ []);
  refused "has_ancestor of an incomplete key" (fun () ->
      Ds.Filter.has_ancestor (Ds.incomplete p "K"));
  refused "a negative limit" (fun () ->
      Ds.Query.limit (-1) (Ds.Query.kindless p))

let paging () =
  pr "== the paging rule (next_query)";
  let q = Ds.Query.(kind p "K" |> offset 5 |> limit 10) in
  let batch ?(n = 0) ?(skipped = 0) ?(cursor = Some "c1") more : Ds.batch =
    {
      results =
        List.init n (fun _ ->
            {
              Ds.entity = { key = None; properties = []; unindexed = [] };
              version = 0L;
              create_time = None;
              update_time = None;
              cursor = None;
            });
      end_cursor = Option.map Ds.cursor_of_raw cursor;
      more_results = more;
      skipped_results = skipped;
      read_time = None;
    }
  in
  let next what q b =
    pr "%s: %s" what
      (match Ds.next_query q b with
      | Ok None -> "done"
      | Ok (Some q) ->
          let raw = Ds.Query.to_raw q in
          Printf.sprintf "from %S, offset %d, limit %s" raw.start_cursor
            raw.offset
            (match raw.limit with Some l -> string_of_int l | None -> "none")
      | Error m -> "error: " ^ m)
  in
  next "offset 5, limit 10; 3 skipped, not finished" q
    (batch ~skipped:3 Not_finished);
  next "5 skipped, 4 results, not finished" q
    (batch ~skipped:5 ~n:4 Not_finished);
  next "limit 10; 10 results, not finished"
    Ds.Query.(kind p "K" |> limit 10)
    (batch ~n:10 Not_finished);
  next "no limit; 3 results" (Ds.Query.kind p "K") (batch ~n:3 Not_finished);
  next "more after the limit" q (batch ~n:10 More_after_limit);
  next "more after the cursor" q (batch ~n:1 More_after_cursor);
  next "no more results" q (batch No_more_results);
  next "not finished, no cursor" q (batch ~cursor:None ~n:1 Not_finished);
  next "not finished, no progress" (Ds.Query.kind p "K")
    (batch ~cursor:(Some "") Not_finished)

let decoders () =
  pr "== decoders";
  let e =
    Ds.entity
      (Ds.key p [ ("K", Name "k") ])
      [
        ("name", String "Ann");
        ("age", Ds.int 30);
        ("at", Int 1_700_000_000_123_456L);
        ("tags", Array [ String "a"; Ds.int 2 ]);
        ( "address",
          Entity
            {
              key = None;
              properties = [ ("city", String "Paris") ];
              unindexed = [];
            } );
        ("nick", Null);
      ]
  in
  let open Ds.Decode in
  let person =
    let+ key = key
    and+ name = property "name" string
    and+ age = property "age" int
    and+ at = property "at" timestamp
    and+ city = property "address" (embedded (property "city" string))
    and+ nick = property_opt "nick" string
    and+ zip = property_opt "zip" int in
    Printf.sprintf "%s: %s, %d, %s, %s, %s, %s" (k key) name age
      (Ptime.to_rfc3339 ~frac_s:6 at)
      city
      (Option.value ~default:"-" nick)
      (match zip with Some z -> string_of_int z | None -> "-")
  in
  pr "%s" (match entity person e with Ok s -> s | Error m -> m);
  let fail what d =
    pr "%s: %s" what (match entity d e with Ok _ -> "ok" | Error m -> m)
  in
  fail "tags as strings" (property "tags" (list string));
  fail "city as an int" (property "address" (embedded (property "city" int)));
  fail "an absent property" (property "zip" int);
  fail "name as a key" (property "name" key_value);
  pr "a value: %s"
    (match
       value (list (option float)) (Array [ Ds.int 1; Null; Double 2.5 ])
     with
    | Ok l ->
        String.concat ", "
          (List.map (function Some f -> string_of_float f | None -> "-") l)
    | Error m -> m);
  pr "%s" (v (Array [ Double 0.1; Double 1e300; Timestamp Ptime.epoch ]))

let wire () =
  pr "== wire shapes of the API";
  let pe = V1.Path_element.make ~kind:"K" ~id_type:(Id 5629499534213120L) () in
  let key =
    V1.Key.make
      ~partition_id:(V1.Partition_id.make ~project_id:"p" ~database_id:"" ())
      ~path:[ pe; V1.Path_element.make ~kind:"L" () ]
      ()
  in
  pr "key: %s" (encode V1.Key.jsont key);
  pr "commit: %s"
    (encode V1.Commit_request.jsont
       (V1.Commit_request.make
          ~mutations:
            [
              V1.Mutation.make
                ~operation:
                  (Upsert
                     (V1.Entity.make ~key
                        ~properties:
                          (SM.empty
                          |> SM.add "n"
                               (V1.Value.make ~value_type:Null_value
                                  ~exclude_from_indexes:true ())
                          |> SM.add "d"
                               (V1.Value.make
                                  ~value_type:(Double_value Float.nan) ()))
                        ()))
                ~conflict_detection_strategy:(Base_version 7L) ();
            ]
          ~transaction_selector:(Transaction "\x01\xfe") ()));
  pr "begin: %s"
    (encode V1.Begin_transaction_request.jsont
       (V1.Begin_transaction_request.make ~database_id:"d"
          ~transaction_options:
            (V1.Transaction_options.make
               ~mode:
                 (Read_write
                    (V1.Read_write.make ~previous_transaction:"\x80" ()))
               ())
          ()));
  pr "a batch: %s"
    (match
       decode V1.Query_result_batch.jsont
         {|{"entityResultType":"FULL","entityResults":[{"entity":{"key":{"partitionId":{"projectId":"p","databaseId":"d"},"path":[{"kind":"K","name":"a"}]},"properties":{"d":{"doubleValue":"Infinity"},"b":{"blobValue":"AP8="}}},"version":"12","cursor":"AQ=="}],"endCursor":"AQ==","moreResults":"NOT_FINISHED","skippedResults":0}|}
     with
    | Error m -> m
    | Ok b -> (
        match b.entity_results with
        | [ r ] ->
            Printf.sprintf "%s, version %Ld, cursor %S, more %s"
              (match Option.map Ds.entity_of_raw r.entity with
              | Some (Ok e) -> e_str e
              | Some (Error m) -> m
              | None -> "-")
              r.version r.cursor
              (encode V1.Query_result_batch_more_results.jsont b.more_results)
        | _ -> "?"))

let () =
  values ();
  keys ();
  paths ();
  cursors ();
  sent ();
  paging ();
  decoders ();
  wire ()

(* The rollback after a failure, which runs protected from cancellation, is
   bounded: on a virtual clock, against a server that answers each attempt as it
   times out, with a 429 and Retry-After: 60 (rate limits are retried even when
   not idempotent). *)
module Virtual = struct
  type 'a io = 'a
  type state = { mutable now : float; mutable log : string list }

  (* The virtual clock and log, shared by the clients that Client.with_
     derives, with their timeout and policy. *)
  type client = {
    s : state;
    timeout : float option;
    retry : Gcloud_runtime.Retry.t option;
  }

  module Client = struct
    let with_ ?timeout ?retry ?headers:_ ?follow_redirects:_ ?base_url:_
        ?credentials:_ ?on_response:_ ?on_retry:_ ?verdict:_ c =
      {
        c with
        timeout = (match timeout with Some _ -> timeout | None -> c.timeout);
        retry = (match retry with Some _ -> retry | None -> c.retry);
      }
  end

  let return x = x
  let bind x f = f x
  let fail = raise
  let catch f h = match f () with v -> v | exception e -> h e
  let sleep c d = c.s.now <- c.s.now +. d
  let now c = c.s.now
  let default_project _ = Some "p"
  let protect f ~finally = Fun.protect ~finally f
  let with_response_body _ _ _ = failwith "with_response_body"

  let on_failure f cleanup =
    match f () with
    | v -> v
    | exception e ->
        (try cleanup e with _ -> ());
        raise e

  let run ({ s = c; timeout; retry } : client) (op : _ Gcloud_runtime.op) =
    let retry = Option.value retry ~default:Gcloud_runtime.Retry.default in
    let verb =
      match String.rindex_opt op.path ':' with
      | Some i -> String.sub op.path (i + 1) (String.length op.path - i - 1)
      | None -> op.path
    in
    let timeout = Option.value ~default:60. timeout in
    match (verb, op.response) with
    | "beginTransaction", Gcloud_runtime.Json codec ->
        c.log <- "begin" :: c.log;
        Result.get_ok
          (Gcloud_runtime.decode_json codec {|{"transaction":"dHgx"}|})
    | _ ->
        let attempts = 1 + retry.max_retries in
        let t0 = c.now in
        c.now <-
          c.now
          +. (float attempts *. timeout)
          +. (float (attempts - 1) *. retry.max_retry_after);
        c.log <-
          Printf.sprintf "%s: %d attempt(s), %.0f s" verb attempts (c.now -. t0)
          :: c.log;
        raise
          (Gcloud_runtime.Error
             (Api
                {
                  code = 504;
                  message = "no answer";
                  status = Some "DEADLINE_EXCEEDED";
                  details = [];
                  errors = [];
                }))
end

let () =
  pr "== the protected rollback, on a virtual clock";
  let module L = Ds.Make (Virtual) in
  let c = { Virtual.now = 0.; log = [] } in
  (match
     L.run_transaction { s = c; timeout = None; retry = None } p (fun _ ->
         failwith "the body fails")
   with
  | _ -> ()
  | exception e -> pr "run_transaction: %s" (Printexc.to_string e));
  List.iter (pr "  %s") (List.rev c.log);
  pr "  the failure after %.0f s" c.now

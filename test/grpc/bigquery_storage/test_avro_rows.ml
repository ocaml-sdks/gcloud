(* Gcloud_bigquery_storage.Avro: BigQuery's Avro rows as Gcloud_bigquery's
   values. Every type of BigQuery's mapping, written by hand (Avro_enc);
   rows BigQuery sent (avro/: a few rows of a table of every type read
   through the Storage Read API, and the same rows from tabledata.list);
   schemas outside the mapping; malformed rows, and the fixture's bytes
   changed at random: an error, never an exception nor an allocation
   larger than the block. *)

module A = Gcloud_bigquery_storage.Avro
module B = Gcloud_bigquery
module V = B.Value
module E = Avro_enc

let checks = ref 0

let check name b =
  incr checks;
  if not b then failwith ("check failed: " ^ name)

let read f = In_channel.with_open_bin f In_channel.input_all

let schema fields =
  Printf.sprintf {|{"type":"record","name":"__root__","fields":[%s]}|}
    (String.concat ","
       (List.map
          (fun (n, t) -> Printf.sprintf {|{"name":%S,"type":%s}|} n t)
          fields))

let compile s =
  match A.of_schema s with Ok t -> t | Error e -> failwith ("schema: " ^ e)

let decode1 t data =
  match A.decode ~rows:1 t data with
  | Ok [ r ] -> r
  | Ok _ -> failwith "not one row"
  | Error e -> failwith e

let value r n = Option.get (B.Row.get r n)
let eq name a b = check name (V.equal a b)

let ptime s =
  match Ptime.of_rfc3339 s with Ok (t, _, _) -> t | Error _ -> assert false

(* {1 Every type} *)

let range_date =
  {|{"type":"record","namespace":"google.sqlType","name":"RANGE_DATE","sqlType":"RANGE","fields":[{"name":"start","type":["null",{"type":"int","logicalType":"date"}]},{"name":"end","type":["null",{"type":"int","logicalType":"date"}]}]}|}

let interval =
  {|{"type":"record","namespace":"google.sqlType","name":"INTERVAL","fields":[{"name":"months","type":"int"},{"name":"days","type":"int"},{"name":"microseconds","type":"long"}]}|}

let all_types =
  schema
    [
      ("b", {|["null","boolean"]|});
      ("i", {|"long"|});
      ("f", {|["null","double"]|});
      ( "n",
        {|["null",{"type":"bytes","logicalType":"decimal","precision":38,"scale":9}]|}
      );
      ( "bn",
        {|["null",{"type":"bytes","logicalType":"decimal","precision":77,"scale":38}]|}
      );
      ("s", {|["null","string"]|});
      ("byt", {|["null","bytes"]|});
      ("ts", {|["null",{"type":"long","logicalType":"timestamp-micros"}]|});
      ("d", {|["null",{"type":"int","logicalType":"date"}]|});
      ("t", {|["null",{"type":"long","logicalType":"time-micros"}]|});
      ("dt", {|["null",{"type":"string","logicalType":"datetime"}]|});
      ("g", {|["null",{"type":"string","sqlType":"GEOGRAPHY"}]|});
      ("j", {|["null",{"type":"string","sqlType":"JSON"}]|});
      ("iv", {|["null",|} ^ interval ^ "]");
      ("r", {|["null",|} ^ range_date ^ "]");
      ("r2", {|["null","google.sqlType.RANGE_DATE"]|});
      ("arr", {|{"type":"array","items":"long"}|});
      ( "st",
        {|["null",{"type":"record","name":"__s_0","fields":[{"name":"x","type":["null","long"]},{"name":"ys","type":{"type":"array","items":"double"}},{"name":"in","type":["null",{"type":"record","name":"__s_1","fields":[{"name":"c","type":"string"}]}]}]}]|}
      );
      ( "arr_st",
        {|{"type":"array","items":{"type":"record","name":"__s_2","fields":[{"name":"x","type":["null","long"]}]}}|}
      );
      ("weird", {|["null","string"]|});
    ]

let test_types () =
  let t = compile all_types in
  let columns = A.schema t in
  check "columns" (List.length columns = 20);
  let ty n = (List.find (fun (f : B.Type.field) -> f.name = n) columns).type_ in
  check "NUMERIC" (ty "n" = Numeric);
  check "BIGNUMERIC" (ty "bn" = Bignumeric);
  check "DATETIME" (ty "dt" = Datetime);
  check "INTERVAL" (ty "iv" = Interval);
  check "RANGE" (ty "r" = Range Date && ty "r2" = Range Date);
  check "REQUIRED"
    (List.find (fun (f : B.Type.field) -> f.name = "i") columns).required;
  let row =
    E.to_string (fun b ->
        E.some b (fun b -> E.boolean b true);
        E.long b (-42L);
        E.some b (fun b -> E.double b 1.5);
        E.some b (fun b -> E.decimal b (Z.of_string "-123456000000"));
        E.some b (fun b ->
            E.decimal b
              (Z.of_string
                 "5789604461865809771178549250434395392663499233282028201972879200395656481996"));
        E.some b (fun b -> E.string b "héllo");
        E.some b (fun b -> E.string b "\000\255");
        E.some b (fun b -> E.long b 1704164645123456L);
        E.some b (fun b -> E.int b (-719162));
        E.some b (fun b -> E.long b 86_399_999_999L);
        E.some b (fun b -> E.string b "2024-01-02T03:04:05.123456");
        E.some b (fun b -> E.string b "POINT(1 2)");
        E.some b (fun b -> E.string b {|{"a":1}|});
        E.some b (fun b ->
            E.int b (-18);
            E.int b 0;
            E.long b (-1_500_000L));
        E.some b (fun b ->
            E.some b (fun b -> E.int b 19723);
            E.null b);
        E.null b;
        E.array b E.long [ 1L; -2L; Int64.max_int ];
        E.some b (fun b ->
            E.null b;
            E.array b E.double [ 0.5 ];
            E.some b (fun b -> E.string b "c"));
        E.array b (fun b x -> E.some b (fun b -> E.long b x)) [ 7L; 8L ];
        E.null b)
  in
  let r = decode1 t row in
  eq "BOOL" (value r "b") (Bool true);
  eq "INT64" (value r "i") (Int64 (-42L));
  eq "FLOAT64" (value r "f") (Float 1.5);
  eq "NUMERIC" (value r "n") (Numeric "-123.456");
  eq "BIGNUMERIC" (value r "bn")
    (Numeric
       "57896044618658097711785492504343953926.63499233282028201972879200395656481996");
  eq "STRING" (value r "s") (String "héllo");
  eq "BYTES" (value r "byt") (Bytes "\000\255");
  eq "TIMESTAMP" (value r "ts")
    (Timestamp (ptime "2024-01-02T03:04:05.123456Z"));
  eq "DATE" (value r "d") (Date (1, 1, 1));
  eq "TIME" (value r "t")
    (Time { hour = 23; minute = 59; second = 59; nanosecond = 999_999_000 });
  eq "DATETIME" (value r "dt")
    (Datetime
       {
         date = (2024, 1, 2);
         time = { hour = 3; minute = 4; second = 5; nanosecond = 123_456_000 };
       });
  eq "GEOGRAPHY" (value r "g") (Geography "POINT(1 2)");
  eq "JSON" (value r "j") (Json {|{"a":1}|});
  eq "INTERVAL" (value r "iv")
    (Interval
       { months = -18; days = 0; seconds = -1L; nanoseconds = -500_000_000 });
  eq "RANGE" (value r "r") (Range { start = Date (2024, 1, 1); end_ = Null });
  eq "RANGE NULL" (value r "r2") Null;
  eq "ARRAY" (value r "arr")
    (Array [ Int64 1L; Int64 (-2L); Int64 Int64.max_int ]);
  eq "STRUCT" (value r "st")
    (Struct
       [
         ("x", Null);
         ("ys", Array [ Float 0.5 ]);
         ("in", Struct [ ("c", String "c") ]);
       ]);
  eq "ARRAY<STRUCT>" (value r "arr_st")
    (Array [ Struct [ ("x", Int64 7L) ]; Struct [ ("x", Int64 8L) ] ]);
  eq "NULL" (value r "weird") Null;
  (* Two rows, then none. *)
  let one = E.to_string (fun b -> E.long b 1L)
  and sch = schema [ ("i", {|"long"|}) ] in
  let t = compile sch in
  check "two rows"
    (match A.decode ~rows:2 t (one ^ one) with
    | Ok [ _; _ ] -> true
    | _ -> false);
  check "no rows" (A.decode ~rows:0 t "" = Ok []);
  check "rows counted"
    (match A.decode t (one ^ one ^ one) with
    | Ok l -> List.length l = 3
    | _ -> false);
  check "fold" (A.fold t (one ^ one) (fun n _ -> n + 1) 0 = Ok 2)

(* Decimals: zero, signs, scales, the extremes of NUMERIC. *)
let test_decimals () =
  let t =
    compile
      (schema
         [
           ( "n",
             {|{"type":"bytes","logicalType":"decimal","precision":38,"scale":9}|}
           );
         ])
  in
  List.iter
    (fun (unscaled, text) ->
      let r =
        decode1 t (E.to_string (fun b -> E.decimal b (Z.of_string unscaled)))
      in
      eq ("decimal " ^ text) (value r "n") (Numeric text))
    [
      ("0", "0");
      ("1", "0.000000001");
      ("-1", "-0.000000001");
      ("1000000000", "1");
      ("-2500000000", "-2.5");
      ("127", "0.000000127");
      ("128", "0.000000128");
      ("-128", "-0.000000128");
      ( "99999999999999999999999999999999999999",
        "99999999999999999999999999999.999999999" );
      ( "-99999999999999999999999999999999999999",
        "-99999999999999999999999999999.999999999" );
    ];
  (* An empty decimal is zero. *)
  eq "empty decimal" (value (decode1 t "\000") "n") (Numeric "0")

(* Column names: displayName when there is one. *)
let test_names () =
  let t =
    compile
      {|{"type":"record","name":"__root__","fields":[{"name":"_x2D_a","displayName":"-a","type":"long"}]}|}
  in
  check "display name"
    (match A.schema t with [ f ] -> f.name = "-a" | _ -> false);
  check "row name" (B.Row.get (decode1 t "\002") "-a" = Some (Int64 1L))

(* {1 Schemas outside the mapping} *)

let test_schemas () =
  List.iter
    (fun (name, s) ->
      check ("refused: " ^ name) (Result.is_error (A.of_schema s)))
    [
      ("not JSON", "{");
      ("not a record", {|"long"|});
      ("a map", schema [ ("m", {|{"type":"map","values":"long"}|}) ]);
      ( "an enum",
        schema [ ("e", {|{"type":"enum","name":"E","symbols":["A"]}|}) ] );
      ("a union of three", schema [ ("u", {|["null","long","string"]|}) ]);
      ("a union without null", schema [ ("u", {|["long","string"]|}) ]);
      ("an unknown name", schema [ ("u", {|"google.sqlType.NOPE"|}) ]);
      ( "an empty record",
        schema [ ("r", {|{"type":"record","name":"R","fields":[]}|}) ] );
      ("a fixed", schema [ ("x", {|{"type":"fixed","name":"F","size":4}|}) ]);
      ("a float", schema [ ("x", {|"float"|}) ]);
      ( "a huge scale",
        schema
          [
            ( "n",
              {|{"type":"bytes","logicalType":"decimal","precision":38,"scale":1e9}|}
            );
          ] );
    ]

(* {1 Malformed rows} *)

let errors name t ?rows data =
  match A.decode ?rows t data with
  | Ok _ -> check (name ^ ": an error") false
  | Error _ -> incr checks
  | exception e -> check (name ^ ": " ^ Printexc.to_string e) false

let test_malformed () =
  let long = compile (schema [ ("i", {|"long"|}) ]) in
  let str = compile (schema [ ("s", {|"string"|}) ]) in
  let arr = compile (schema [ ("a", {|{"type":"array","items":"long"}|}) ]) in
  let nul = compile (schema [ ("s", {|["null","string"]|}) ]) in
  let dec =
    compile
      (schema
         [
           ( "n",
             {|{"type":"bytes","logicalType":"decimal","precision":38,"scale":9}|}
           );
         ])
  in
  let date =
    compile (schema [ ("d", {|{"type":"int","logicalType":"date"}|}) ])
  in
  let time =
    compile (schema [ ("t", {|{"type":"long","logicalType":"time-micros"}|}) ])
  in
  let ts =
    compile
      (schema [ ("t", {|{"type":"long","logicalType":"timestamp-micros"}|}) ])
  in
  let dbl = compile (schema [ ("f", {|"double"|}) ]) in
  let iv = compile (schema [ ("iv", interval) ]) in
  let dt =
    compile (schema [ ("dt", {|{"type":"string","logicalType":"datetime"}|}) ])
  in
  errors "truncated varint" long "\x80";
  errors "varint of 11 bytes" long (String.make 10 '\xff' ^ "\x01");
  errors "truncated string" str "\x0aab";
  errors "negative length" str "\x01";
  errors "length beyond the block" str "\xfe\xff\xff\xff\x0f";
  errors "huge array count" arr (E.to_string (fun b -> E.int b 100_000_000));
  errors "array count beyond the block" arr "\x06\x02\x02";
  errors "negative array count" arr
    (E.to_string (fun b ->
         E.int b (-1);
         E.int b 1;
         E.long b 1L;
         E.int b 0));
  errors "union index 2" nul "\x04";
  errors "negative union index" nul "\x01";
  errors "decimal of 100 bytes" dec
    (E.to_string (fun b -> E.string b (String.make 100 '\001')));
  errors "date beyond int32" date
    (E.to_string (fun b -> E.long b 0x1_0000_0000L));
  errors "date beyond Ptime" date (E.to_string (fun b -> E.int b 2_000_000_000));
  errors "time beyond a day" time
    (E.to_string (fun b -> E.long b 86_400_000_000L));
  errors "negative time" time (E.to_string (fun b -> E.long b (-1L)));
  errors "timestamp beyond Ptime" ts
    (E.to_string (fun b -> E.long b Int64.max_int));
  errors "truncated double" dbl "\000\000\000";
  errors "interval month beyond int32" iv
    (E.to_string (fun b ->
         E.long b 0x1_0000_0000L;
         E.int b 0;
         E.long b 0L));
  errors "malformed datetime" dt
    (E.to_string (fun b -> E.string b "2024-13-45T99"));
  errors "fewer rows than said" long ~rows:2 "\x02";
  errors "more rows than said" long ~rows:1 "\x02\x02";
  errors "bytes after the rows" str ~rows:1 "\x02a\x00\x00\x00";
  errors "rows beyond the block" long ~rows:1_000_000 "\x02";
  errors "negative rows" long ~rows:(-1) ""

(* {1 BigQuery's rows} *)

let fixture_dir = "avro"

let test_bigquery () =
  let t = compile (read (Filename.concat fixture_dir "schema.json")) in
  let data = read (Filename.concat fixture_dir "rows.bin") in
  let expected = read (Filename.concat fixture_dir "rows.txt") in
  match A.decode t data with
  | Error e -> check ("BigQuery's rows: " ^ e) false
  | Ok rows ->
      let text =
        String.concat ""
          (List.map (fun r -> Format.asprintf "%a@." B.Row.pp r) rows)
      in
      check "BigQuery's rows, as tabledata.list's" (text = expected)

(* The fixture's bytes changed at random (a fixed seed): an error or rows,
   never an exception; each decode bounded by the block's size. *)
let test_mutations () =
  let t = compile (read (Filename.concat fixture_dir "schema.json")) in
  let data = read (Filename.concat fixture_dir "rows.bin") in
  let n = String.length data in
  let st = Random.State.make [| 42 |] in
  let ok = ref 0 and err = ref 0 in
  for _ = 1 to 3000 do
    let b = Bytes.of_string data in
    for _ = 1 to 1 + Random.State.int st 4 do
      let i = Random.State.int st n in
      Bytes.set b i
        (match Random.State.int st 4 with
        | 0 -> '\xff'
        | 1 -> '\x80'
        | 2 -> Char.chr (Random.State.int st 256)
        | _ -> '\x00')
    done;
    let cut = if Random.State.bool st then n else Random.State.int st n in
    let d = Bytes.sub_string b 0 cut in
    match A.decode t d with
    | Ok _ -> incr ok
    | Error _ -> incr err
    | exception e -> check ("mutated rows: " ^ Printexc.to_string e) false
  done;
  check "mutations decoded or refused" (!ok + !err = 3000 && !err > 0)

let () =
  test_types ();
  test_decimals ();
  test_names ();
  test_schemas ();
  test_malformed ();
  test_bigquery ();
  test_mutations ();
  Printf.printf "avro rows: %d checks passed\n" !checks

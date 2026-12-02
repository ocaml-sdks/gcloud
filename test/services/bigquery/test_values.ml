(* Gcloud_bigquery's pure part: rows of real responses (fixtures/, from
   live runs of 2026-12-03, anonymised) decoded in the three timestamp
   forms, the value parsers' edge cases, decoders and their errors,
   parameters as sent, schemas. *)

module B = Gcloud_bigquery
module V2 = Gcloud_bigquery_v2

let pr fmt = Printf.printf (fmt ^^ "\n%!")
let value v = Format.asprintf "%a" B.Value.pp v

let read file =
  In_channel.with_open_bin
    (Filename.concat "fixtures" file)
    In_channel.input_all

let decode codec s =
  match Jsont_bytesrw.decode_string codec s with
  | Ok v -> v
  | Error e -> failwith e

let json codec v =
  match Jsont_bytesrw.encode_string codec v with Ok s -> s | Error e -> e

let rows_of file =
  let r = decode V2.Query_response.jsont (read file) in
  let schema = B.Schema.of_raw (Option.get r.schema) in
  ( schema,
    List.map
      (fun row ->
        match B.Row.of_raw schema row with Ok r -> r | Error e -> failwith e)
      (Option.get r.rows) )

let fixtures () =
  pr "== Rows of jobs.query responses (every type)";
  let schema, rows = rows_of "query_int64_ts.json" in
  pr "schema: %s" (Format.asprintf "%a" B.Schema.pp schema);
  let row = List.hd rows in
  List.iter (fun (n, v) -> pr "  %-10s %s" n (value v)) (B.Row.to_list row);
  let _, default_rows = rows_of "query_default_ts.json" in
  let d = List.hd default_rows in
  pr "default form (seconds as floats): the same values: %b"
    (List.for_all2
       (fun (n, a) (m, b) -> n = m && B.Value.equal a b)
       (B.Row.to_list row) (B.Row.to_list d));
  let _, iso = rows_of "query_iso_ts.json" in
  List.iter
    (fun (n, v) -> pr "  ISO 8601: %-4s %s" n (value v))
    (B.Row.to_list (List.hd iso));
  let r = decode V2.Query_response.jsont (read "dry_run.json") in
  pr "dry run: jobComplete %b, job reference without job id: %b, bytes %Ld"
    (r.job_complete = Some true)
    (Option.bind r.job_reference B.job_ref_of_raw = None)
    (Option.get r.total_bytes_processed);
  let j = decode V2.Job.jsont (read "job_failed.json") in
  match j.status with
  | Some { error_result = Some e; errors = Some l; state } ->
      pr "failed job: state %s, errorResult %s/%s, %d errors" (Option.get state)
        (Option.get e.reason) (Option.get e.message) (List.length l)
  | _ -> pr "failed job: no errorResult?"

let parsers () =
  pr "== Parsers";
  let ts s =
    match B.Value.of_json Timestamp (Some (Jsont.Json.string s)) with
    | Ok v -> value v
    | Error e -> "Error: " ^ e
  in
  List.iter
    (fun s -> pr "  TIMESTAMP %-24s %s" s (ts s))
    [
      "1704164645123456";
      "-1";
      "0";
      "1.704164645123456E9";
      "-1.0E-6";
      "1704164645.5";
      "1.5e-7";
      "253402300799999999";
      "2.534023008E11";
      "2024-01-02T03:04:05.123456789012Z";
      "2024-01-02 03:04:05+02:00";
      "abc";
      "1e";
    ];
  let one ty s =
    match B.Value.of_json ty (Some (Jsont.Json.string s)) with
    | Ok v -> value v
    | Error e -> "Error: " ^ e
  in
  List.iter
    (fun (ty, s) -> pr "  %-16s %-28S %s" (B.Type.to_string ty) s (one ty s))
    B.Type.
      [
        (Int64, "-9223372036854775808");
        (Int64, "9223372036854775808");
        (Int64, "1e3");
        (Float64, "NaN");
        (Float64, "-Infinity");
        (Float64, "1.0E300");
        (Float64, "x");
        (Bool, "true");
        (Bool, "TRUE");
        (Bytes, "AP8=");
        (Bytes, "AP8");
        (Bytes, "*");
        (Date, "2024-02-29");
        (Date, "2023-02-29");
        (Time, "03:04:05");
        (Time, "03:04:05.1");
        (Time, "23:59:59.999999999");
        (Time, "24:00:00");
        (Datetime, "2024-01-02T03:04:05.123456");
        (Datetime, "2024-01-02 03:04:05");
        (Interval, "1-2 3 4:5:6.789");
        (Interval, "0-0 -5 0:0:0");
        (Interval, "-1-6 0 -0:0:1.5");
        (Interval, "-10000-0 -3660000 -87840000:0:0");
        (Interval, "1-2 3");
        (Range Date, "[2024-01-01, UNBOUNDED)");
        (Range Timestamp, "[1704067200000000, 1706745600000000)");
        (Range Datetime, "[UNBOUNDED, UNBOUNDED)");
        (Range Date, "(2024-01-01, 2024-01-02)");
        (Numeric, "-1.5");
        (Other "FUTURE", "x");
      ];
  let structs =
    [
      (B.Type.Struct [ B.Type.field "a" Int64 ], {|{"f":[{"v":"1"},{"v":"2"}]}|});
      (B.Type.Array Int64, {|[{"v":"1"},{"v":null}]|});
      (B.Type.Array Int64, {|"1"|});
      (B.Type.Struct [ B.Type.field "a" Int64 ], {|[]|});
    ]
  in
  List.iter
    (fun (ty, j) ->
      pr "  %-16s %-28s %s" (B.Type.to_string ty) j
        (match B.Value.of_json ty (Some (decode Jsont.json j)) with
        | Ok v -> value v
        | Error e -> "Error: " ^ e))
    structs;
  List.iter
    (fun i -> pr "  interval round trip %s" (B.Value.interval_to_string i))
    B.Value.
      [
        { months = 14; days = 3; seconds = 14_706L; nanoseconds = 789_000_000 };
        { months = -18; days = 0; seconds = -1L; nanoseconds = -500_000_000 };
        { months = 0; days = 0; seconds = 0L; nanoseconds = 1 };
      ]

let to_json () =
  pr "== Values as insertAll's JSON";
  let ts =
    Result.get_ok
      (Gcloud_runtime.date_time_of_string "2024-01-02T03:04:05.1234567Z")
  in
  let r =
    B.insert_row ~insert_id:"x"
      B.Value.
        [
          ("null", Null);
          ("b", Bool true);
          ("i", Int64 Int64.max_int);
          ("f", Float 0.1);
          ("nan", Float Float.nan);
          ("n", Numeric "1.5");
          ("by", Bytes "\x00\xff");
          ("ts", Timestamp ts);
          ("d", Date (2024, 1, 2));
          ("t", Time { hour = 1; minute = 2; second = 3; nanosecond = 4000 });
          ( "dt",
            Datetime
              {
                date = (2024, 1, 2);
                time = { hour = 1; minute = 2; second = 3; nanosecond = 0 };
              } );
          ( "iv",
            Interval { months = 1; days = 2; seconds = 3L; nanoseconds = 0 } );
          ("r", Range { start = Date (2024, 1, 1); end_ = Null });
          ("a", Array [ String "x" ]);
          ("s", Struct [ ("x", Int64 1L) ]);
        ]
  in
  pr "%s" (json Jsont.json r.json)

let decoders () =
  pr "== Decoders";
  let _, rows = rows_of "query_int64_ts.json" in
  let row = List.hd rows in
  let d =
    B.Row.(
      let+ i = col "i" int64
      and+ f = col "f" float
      and+ s = pos 12 string
      and+ arr = col "arr" (list int)
      and+ st = col "st" (struct_ (both (col "x" int) (pos 1 string)))
      and+ nested = col "st_nested" (struct_ (col "b" (struct_ (col "c" int))))
      and+ bnull = col "b_null" (option bool)
      and+ stnull = col "st_null" (option (struct_ (col "a" int)))
      and+ r = col "r_date" (range date)
      and+ ys = col "arr_st" (list (struct_ (col "ys" (list float)))) in
      (i, f, s, arr, st, nested, bnull, stnull, r, ys))
  in
  (match B.Row.decode d row with
  | Ok (i, f, s, arr, (x, y), c, bnull, stnull, (r0, r1), ys) ->
      pr
        "  i=%Ld f=%g s=%S arr=[%s] st=(%d,%s) c=%d b_null=%s st_null=%s \
         r=(%s,%s) ys=%s"
        i f s
        (String.concat ";" (List.map string_of_int arr))
        x y c
        (match bnull with None -> "None" | Some b -> string_of_bool b)
        (match stnull with None -> "None" | Some _ -> "Some")
        (match r0 with
        | Some (y, m, d) -> Printf.sprintf "%d-%d-%d" y m d
        | None -> "-")
        (match r1 with Some _ -> "Some" | None -> "None")
        (String.concat "|"
           (List.map
              (fun l -> String.concat ";" (List.map string_of_float l))
              ys))
  | Error e -> pr "  Error %s" e);
  let errs : (string * string B.Row.decoder) list =
    B.Row.
      [
        ("missing column", col "nope" string);
        ("wrong type", col "i" string);
        ("null", map string_of_bool (col "b_null" bool));
        ("int range", map string_of_int (col "i_min" int));
        ( "nested",
          map
            (fun l -> String.concat "," (List.concat l))
            (col "arr_st" (list (struct_ (col "ys" (list string))))) );
        ( "struct field",
          col "st_nested" (struct_ (col "b" (struct_ (col "c" string)))) );
        ("position", pos 99 string);
        ( "custom",
          col "s"
            (custom "a short string" (function
              | B.Value.String s when String.length s < 3 -> Some s
              | _ -> None)) );
      ]
  in
  List.iter
    (fun (what, d) ->
      pr "  %-15s %s" what
        (match B.Row.decode d row with Ok s -> "Ok " ^ s | Error e -> e))
    errs

let params () =
  pr "== Parameters as sent";
  let ts =
    Result.get_ok
      (Gcloud_runtime.date_time_of_string "2024-01-02T03:04:05.123456789Z")
  in
  let st =
    B.Type.Struct [ B.Type.field "x" Int64; B.Type.field "y" (Array String) ]
  in
  let l =
    B.Param.
      [
        ("bool", bool false);
        ("int", int64 (-5L));
        ("float", float 0.1);
        ("nan", float Float.nan);
        ("inf", float Float.infinity);
        ("numeric", numeric "1.25");
        ("bignumeric", bignumeric "1e38");
        ("string", string "a\"b");
        ("bytes", bytes "\x00\xff");
        ("timestamp", timestamp ts);
        ("date", date (2024, 2, 29));
        ( "time",
          time { hour = 1; minute = 2; second = 3; nanosecond = 400_000_000 } );
        ( "datetime",
          datetime
            {
              date = (2024, 1, 2);
              time = { hour = 1; minute = 2; second = 3; nanosecond = 0 };
            } );
        ("geography", geography "POINT(1 2)");
        ("json", json "{\"a\":1}");
        ( "interval",
          interval
            { months = -18; days = 3; seconds = 1L; nanoseconds = 500_000_000 }
        );
        ("range", range Date (Date (2024, 1, 1)) Null);
        ("array", array Int64 [ int64 1L; int64 2L ]);
        ("empty", array String []);
        ( "struct",
          struct_ [ ("x", int64 1L); ("y", array String [ string "s" ]) ] );
        ( "array_struct",
          array st [ v st (Struct [ ("x", Int64 1L); ("y", Array []) ]) ] );
        ("null", null Int64);
        ("null_struct", null st);
      ]
  in
  List.iter
    (fun (n, p) ->
      pr "  %s" (json V2.Query_parameter.jsont (B.Param.to_raw ~name:n p)))
    l;
  pr "  positional: %s"
    (json V2.Query_parameter.jsont (B.Param.to_raw (B.Param.int 3)));
  List.iter
    (fun (what, f) ->
      pr "  %s: %s" what
        (match f () with
        | (_ : B.Param.t) -> "accepted"
        | exception Invalid_argument m -> m))
    [
      ("v mismatch", fun () -> B.Param.v Int64 (String "x"));
      ("array of mixed", fun () -> B.Param.array Int64 [ B.Param.string "x" ]);
      ("array with NULL", fun () -> B.Param.array Int64 [ B.Param.null Int64 ]);
      ("range of INT64", fun () -> B.Param.range Int64 (Int64 1L) Null);
    ]

let schemas () =
  pr "== Schemas";
  let s : B.Schema.t =
    B.Type.
      [
        field ~required:true ~description:"the key" "id" Int64;
        field "tags" (Array String);
        field "point" (Struct [ field "x" Float64; field "ys" (Array Int64) ]);
        field "during" (Range Timestamp);
      ]
  in
  let raw = B.Schema.to_raw s in
  pr "  %s" (json V2.Table_schema.jsont raw);
  pr "  read back equal: %b" (B.Schema.of_raw raw = s);
  (match B.Schema.to_raw [ B.Type.field "aa" (Array (Array Int64)) ] with
  | _ -> pr "  array of arrays accepted?"
  | exception Invalid_argument m -> pr "  %s" m);
  pr "  legacy names: %s"
    (String.concat ", "
       (List.map
          (fun n -> B.Type.to_string (B.Type.of_name n))
          [
            "INTEGER";
            "FLOAT";
            "BOOLEAN";
            "RECORD";
            "BIGDECIMAL";
            "DECIMAL";
            "GEOGRAPHY";
            "STRANGE";
          ]))

let () =
  fixtures ();
  parsers ();
  to_json ();
  decoders ();
  params ();
  schemas ()

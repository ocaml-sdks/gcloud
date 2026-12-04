(* Live checks of Gcloud_bigquery, once for every runner, in the project
   GCLOUD_CHECK_PROJECT: queries of literals of every type (decoded against
   the expected values), the three timestamp forms, parameters of every
   type round-tripped, a dry run, a query of a public dataset in pages
   (maximum_bytes_billed set), a cap too small, a slow job polled, a job
   failing while polled, a job cancelled; a dataset
   gcloud_ocaml_check_RUNNER_RANDOM (dataset ids take no hyphen) with a
   table, streaming inserts (one row refused), a load job from an
   in-memory NDJSON string through the media upload, the rows read back by
   a query and by tabledata.list in pages; everything deleted at the end,
   also on failure (the dataset with its contents, the query jobs
   created). Every query of stored data has maximum_bytes_billed. *)

module B = Gcloud_bigquery
module V2 = Gcloud_bigquery_v2
module G = Gcloud_runtime

module type IO = sig
  type 'a t

  val name : string
  val return : 'a -> 'a t
  val bind : 'a t -> ('a -> 'b t) -> 'b t
  val catch : (unit -> 'a t) -> (exn -> 'a t) -> 'a t
  val fail : exn -> 'a t
  val sleep : float -> unit t
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline
        "Set GCLOUD_CHECK_PROJECT to the project to create and delete \
         resources in.";
      exit 2

(* Public data, 6 MB: billed as 10 MB, the minimum. *)
let shakespeare = "bigquery-public-data.samples.shakespeare"
let cap = 50_000_000L

module Make
    (Io : IO)
    (Bq : B.S with type 'a io = 'a Io.t)
    (X : sig
      val client : Bq.client
      val run : 'a G.op -> 'a Io.t

      val rows : Bq.t -> B.page -> B.Row.t list Io.t
      (** Through the instance's stream. *)
    end) =
struct
  let ( let* ) = Io.bind
  let project = project ()
  let () = Random.self_init ()
  let suffix = Printf.sprintf "%s_%08x" Io.name (Random.bits () land 0xffffffff)
  let dataset = "gcloud_ocaml_check_" ^ suffix
  let bq = Bq.v ~project X.client
  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let failures = ref 0

  let check what ok =
    if ok then pr "  ok: %s" what
    else (
      incr failures;
      pr "  FAILED: %s" what)

  let rec iter f = function
    | [] -> Io.return ()
    | x :: l -> Io.bind (f x) (fun () -> iter f l)

  let attempt f =
    Io.catch
      (fun () -> Io.bind (f ()) (fun v -> Io.return (Ok v)))
      (fun e -> Io.return (Error e))

  let jobs = ref []

  let note_job (r : B.query_result) =
    match r.job with Some j -> jobs := j :: !jobs | None -> ()

  let query ?params ?page_size ?timeout ?request ?(maximum_bytes_billed = cap)
      sql =
    let* r =
      Bq.query ?params ?page_size ?timeout ?request ~maximum_bytes_billed
        ~labels:[ ("gcloud-ocaml-check", suffix) ]
        bq sql
    in
    note_job r;
    Io.return r

  let section name f =
    pr "== %s" name;
    let* r = attempt f in
    (match r with
    | Ok () -> ()
    | Error e ->
        incr failures;
        pr "  FAILED with %s" (Printexc.to_string e));
    Io.return ()

  let show_row (r : B.Row.t) =
    List.iter
      (fun (n, v) -> pr "    %-10s %s" n (Format.asprintf "%a" B.Value.pp v))
      (B.Row.to_list r)

  let ptime s = Result.get_ok (G.date_time_of_string s)

  let tm h m s ns : B.Value.time =
    { hour = h; minute = m; second = s; nanosecond = ns }

  (* Every type, as literals: what the row decoding must give. *)
  let literals : (string * string * B.Value.t) list =
    let open B.Value in
    [
      ("b", "TRUE", Bool true);
      ("b_null", "CAST(NULL AS BOOL)", Null);
      ("i", "42", Int64 42L);
      ("i_min", "-9223372036854775808", Int64 Int64.min_int);
      ("i_max", "9223372036854775807", Int64 Int64.max_int);
      ("f", "1.5", Float 1.5);
      ("f_tenth", "0.1", Float 0.1);
      ("f_nan", "CAST('NaN' AS FLOAT64)", Float Float.nan);
      ("f_inf", "CAST('inf' AS FLOAT64)", Float Float.infinity);
      ("f_ninf", "CAST('-inf' AS FLOAT64)", Float Float.neg_infinity);
      ("f_big", "1e300", Float 1e300);
      ("n", "NUMERIC '-123.456'", Numeric "-123.456");
      ( "bn",
        "BIGNUMERIC '1.23456789012345678901234567890123456789'",
        Numeric "1.23456789012345678901234567890123456789" );
      ("s", "'h\\u00e9llo \"q\" \\n'", String "h\xc3\xa9llo \"q\" \n");
      ("byt", "b'\\x00\\xff\\x10'", Bytes "\x00\xff\x10");
      ( "ts",
        "TIMESTAMP '2024-01-02 03:04:05.123456 UTC'",
        Timestamp (ptime "2024-01-02T03:04:05.123456Z") );
      ( "ts_neg",
        "TIMESTAMP '1969-12-31 23:59:59.999999 UTC'",
        Timestamp (ptime "1969-12-31T23:59:59.999999Z") );
      ( "ts_max",
        "TIMESTAMP '9999-12-31 23:59:59.999999 UTC'",
        Timestamp (ptime "9999-12-31T23:59:59.999999Z") );
      ("d", "DATE '2024-02-29'", Date (2024, 2, 29));
      ("t", "TIME '03:04:05.123456'", Time (tm 3 4 5 123_456_000));
      ("t0", "TIME '23:59:59'", Time (tm 23 59 59 0));
      ( "dt",
        "DATETIME '2024-01-02 03:04:05.123456'",
        Datetime { date = (2024, 1, 2); time = tm 3 4 5 123_456_000 } );
      ("g", "ST_GEOGPOINT(1.5, 2.5)", Geography "POINT(1.5 2.5)");
      ( "j",
        "JSON '{\"a\":[1,2,{\"b\":null}],\"big\":12345678901234567890}'",
        Json "{\"a\":[1,2,{\"b\":null}],\"big\":12345678901234567890}" );
      ( "iv",
        "INTERVAL '1-2 3 4:5:6.789' YEAR TO SECOND",
        Interval
          {
            months = 14;
            days = 3;
            seconds = 14_706L;
            nanoseconds = 789_000_000;
          } );
      ( "iv_neg",
        "INTERVAL -5 DAY",
        Interval { months = 0; days = -5; seconds = 0L; nanoseconds = 0 } );
      ( "iv_negym",
        "INTERVAL '-1-6 0 -0:0:1.5' YEAR TO SECOND",
        Interval
          { months = -18; days = 0; seconds = -1L; nanoseconds = -500_000_000 }
      );
      ( "iv_max",
        "INTERVAL '10000-0 3660000 87840000:0:0' YEAR TO SECOND",
        Interval
          {
            months = 120000;
            days = 3660000;
            seconds = 316_224_000_000L;
            nanoseconds = 0;
          } );
      ( "r_date",
        "RANGE(DATE '2024-01-01', NULL)",
        Range { start = Date (2024, 1, 1); end_ = Null } );
      ( "r_ts",
        "RANGE<TIMESTAMP> '[2024-01-01 00:00:00, 2024-02-01 00:00:00)'",
        Range
          {
            start = Timestamp (ptime "2024-01-01T00:00:00Z");
            end_ = Timestamp (ptime "2024-02-01T00:00:00Z");
          } );
      ( "r_dt",
        "RANGE<DATETIME> '[UNBOUNDED, 2024-02-01 00:00:00)'",
        Range
          {
            start = Null;
            end_ = Datetime { date = (2024, 2, 1); time = tm 0 0 0 0 };
          } );
      ("arr", "[1, 2, 3]", Array [ Int64 1L; Int64 2L; Int64 3L ]);
      ("arr_empty", "ARRAY<STRING>[]", Array []);
      ( "st",
        "STRUCT(1 AS x, 'a' AS y)",
        Struct [ ("x", Int64 1L); ("y", String "a") ] );
      ( "arr_st",
        "[STRUCT(1 AS x, [1.5, 2.5] AS ys)]",
        Array
          [ Struct [ ("x", Int64 1L); ("ys", Array [ Float 1.5; Float 2.5 ]) ] ]
      );
      ("st_nullx", "STRUCT(CAST(NULL AS INT64) AS x)", Struct [ ("x", Null) ]);
      ("st_null", "CAST(NULL AS STRUCT<a INT64>)", Null);
      ( "st_nested",
        "STRUCT(STRUCT(1 AS c) AS b)",
        Struct [ ("b", Struct [ ("c", Int64 1L) ]) ] );
    ]

  let sql_of l =
    "SELECT "
    ^ String.concat ", " (List.map (fun (n, e, _) -> e ^ " AS " ^ n) l)

  let literal_sql = sql_of literals

  let check_literals ?(except = []) (r : B.query_result) =
    match r.page.rows with
    | [ row ] ->
        List.iter
          (fun (n, _, expected) ->
            if not (List.mem n except) then
              match B.Row.get row n with
              | Some v when B.Value.equal v expected -> ()
              | Some v ->
                  incr failures;
                  pr "  FAILED: %s is %s, expected %s" n
                    (Format.asprintf "%a" B.Value.pp v)
                    (Format.asprintf "%a" B.Value.pp expected)
              | None ->
                  incr failures;
                  pr "  FAILED: no column %s" n)
          literals;
        check "every literal decoded as expected" true
    | _ -> check "one row" false

  let types () =
    let* r = query literal_sql in
    pr "  schema: %s" (Format.asprintf "%a" B.Schema.pp r.page.schema);
    (match r.page.rows with [ row ] -> show_row row | _ -> ());
    check_literals r;
    check "bytes billed 0" (r.bytes_billed = Some 0L);
    (* The default timestamp form: seconds as a FLOAT64's text, which
       loses digits (9999-12-31 23:59:59.999999 is 2.534023008E11, the
       first instant of the year 10000): requests set
       useInt64Timestamp. *)
    let lossy = "SELECT TIMESTAMP '9999-12-31 23:59:59.999999 UTC' AS ts_max" in
    let* r =
      attempt (fun () ->
          query ~request:(fun q -> { q with format_options = None }) lossy)
    in
    (match r with
    | Error e -> pr "  the default form: %s" (Printexc.to_string e)
    | Ok _ -> check "the default form of 9999-12-31 is not exact" false);
    let* r =
      query
        ~request:(fun q -> { q with format_options = None })
        (sql_of (List.filter (fun (n, _, _) -> n <> "ts_max") literals))
    in
    check_literals ~except:[ "ts_max" ] r;
    pr "  (with the default form, seconds as floats, ts_max left out)";
    let* r =
      query
        ~request:(fun q ->
          {
            q with
            format_options =
              Some
                (V2.Data_format_options.make
                   ~timestamp_output_format:ISO8601_STRING ());
          })
        literal_sql
    in
    check_literals r;
    pr "  (with ISO 8601 timestamps)";
    (* Sub-microsecond intervals: kept or refused? *)
    let* iv =
      attempt (fun () ->
          query "SELECT INTERVAL '0:0:0.123456789' HOUR TO SECOND AS iv")
    in
    (match iv with
    | Ok q -> (
        match q.page.rows with
        | [ row ] ->
            pr "  INTERVAL '0:0:0.123456789' reads as %s"
              (Format.asprintf "%a" B.Value.pp
                 (Option.get (B.Row.get row "iv")))
        | _ -> ())
    | Error e ->
        pr "  INTERVAL with 9 fractional digits: %s" (Printexc.to_string e));
    (* A typed decoder. *)
    let d =
      B.Row.(
        let+ i = col "i" int64
        and+ s = col "s" string
        and+ arr = col "arr" (list int)
        and+ st = col "st" (struct_ (both (col "x" int) (col "y" string)))
        and+ bn = col "b_null" (option bool)
        and+ r = col "r_date" (range date) in
        (i, s, arr, st, bn, r))
    in
    (match r.page.rows with
    | [ row ] ->
        check "a typed decoder"
          (B.Row.decode d row
          = Ok
              ( 42L,
                "h\xc3\xa9llo \"q\" \n",
                [ 1; 2; 3 ],
                (1, "a"),
                None,
                (Some (2024, 1, 1), None) ))
    | _ -> ());
    (match r.page.rows with
    | [ row ] ->
        let e =
          B.Row.decode
            B.Row.(col "arr_st" (list (struct_ (col "ys" (list string)))))
            row
        in
        pr "  a decoder error: %s"
          (match e with Error m -> m | Ok _ -> "(none)");
        check "its message"
          (e
         = Error "column \"arr_st[0].ys[0]\": expected STRING, got FLOAT64 1.5"
          )
    | _ -> ());
    Io.return ()

  let params () =
    let open B in
    let ts = ptime "2024-01-02T03:04:05.123456Z" in
    let st_t = Type.Struct [ Type.field "x" Int64; Type.field "y" String ] in
    let named : (string * Param.t) list =
      [
        ("b", Param.bool true);
        ("i", Param.int64 Int64.min_int);
        ("f", Param.float 0.1);
        ("f_nan", Param.float Float.nan);
        ("f_inf", Param.float Float.infinity);
        ("f_ninf", Param.float Float.neg_infinity);
        ("n", Param.numeric "-123.456");
        ("bn", Param.bignumeric "1.23456789012345678901234567890123456789");
        ("s", Param.string "h\xc3\xa9llo \"q\" \n");
        ("byt", Param.bytes "\x00\xff\x10");
        ("ts", Param.timestamp ts);
        ("d", Param.date (2024, 2, 29));
        ("t", Param.time (tm 3 4 5 123_456_000));
        ( "dt",
          Param.datetime { date = (2024, 1, 2); time = tm 3 4 5 123_456_000 } );
        ("g", Param.geography "POINT(1.5 2.5)");
        ("j", Param.json "{\"a\":[1,2,{\"b\":null}]}");
        ( "iv",
          Param.interval
            { months = -18; days = 3; seconds = 1L; nanoseconds = 500_000_000 }
        );
        ("r", Param.range Date (Date (2024, 1, 1)) Null);
        ("r_ts", Param.range Timestamp Null (Timestamp ts));
        ("arr", Param.array Int64 [ Param.int64 1L; Param.int64 2L ]);
        ("arr_empty", Param.array String []);
        ("st", Param.struct_ [ ("x", Param.int64 1L); ("y", Param.string "a") ]);
        ( "arr_st",
          Param.array st_t
            [ Param.v st_t (Struct [ ("x", Int64 2L); ("y", String "b") ]) ] );
        ("null_i", Param.null Int64);
        ("null_s", Param.null String);
        ("null_ts", Param.null Timestamp);
        ("null_st", Param.null st_t);
      ]
    in
    let sql =
      "SELECT "
      ^ String.concat ", " (List.map (fun (n, _) -> "@" ^ n ^ " AS " ^ n) named)
    in
    let* r = query ~params:(`Named named) sql in
    (match r.page.rows with
    | [ row ] ->
        List.iter
          (fun (n, (p : Param.t)) ->
            match Row.get row n with
            | Some v when Value.equal v p.value -> ()
            | v ->
                incr failures;
                pr "  FAILED: @%s came back as %s, sent %s" n
                  (match v with
                  | Some v -> Format.asprintf "%a" Value.pp v
                  | None -> "nothing")
                  (Format.asprintf "%a" Value.pp p.value))
          named;
        check
          (Printf.sprintf "%d named parameters round-tripped"
             (List.length named))
          true
    | _ -> check "one row" false);
    let* r =
      query
        ~params:
          (`Positional [ Param.int 7; Param.string "x"; Param.null Float64 ])
        "SELECT ? + 1 AS a, CONCAT(?, 'y') AS b, ? AS c"
    in
    (match r.page.rows with
    | [ row ] ->
        check "positional parameters"
          (Row.to_list row
          = [ ("a", Value.Int64 8L); ("b", String "xy"); ("c", Null) ])
    | _ -> check "one row" false);
    Io.return ()

  let public () =
    let* e = Bq.dry_run bq ("SELECT word FROM `" ^ shakespeare ^ "`") in
    pr "  dry run: %Ld bytes, schema %s" e.bytes_processed
      (Format.asprintf "%a" B.Schema.pp e.schema);
    check "dry run: bytes processed > 0" (e.bytes_processed > 0L);
    let* r =
      query ~page_size:10
        ("SELECT word, word_count FROM `" ^ shakespeare
       ^ "` WHERE corpus = 'hamlet' ORDER BY word_count DESC, word LIMIT 25")
    in
    pr
      "  total rows %s, first page %d rows, bytes processed %s, billed %s, \
       cache hit %b"
      (Option.fold ~none:"?" ~some:Int64.to_string r.page.total_rows)
      (List.length r.page.rows)
      (Option.fold ~none:"?" ~some:Int64.to_string r.bytes_processed)
      (Option.fold ~none:"?" ~some:Int64.to_string r.bytes_billed)
      r.cache_hit;
    let* all = X.rows bq r.page in
    let words =
      List.map
        (B.Row.decode_exn
           B.Row.(both (col "word" string) (col "word_count" int)))
        all
    in
    pr "  %d rows over pages of 10; first %s" (List.length words)
      (String.concat ", "
         (List.map
            (fun (w, n) -> Printf.sprintf "%s %d" w n)
            (List.filteri (fun i _ -> i < 3) words)));
    check "25 rows in 3 pages" (List.length words = 25 && r.page.next <> None);
    let* folded = Bq.fold_rows bq (fun n _ -> Io.return (n + 1)) 0 r.page in
    check "fold_rows" (folded = 25);
    let* res =
      attempt (fun () ->
          query ~maximum_bytes_billed:1000L
            ("SELECT COUNT(*) FROM `" ^ shakespeare ^ "` WHERE word LIKE 'a%'"))
    in
    (match res with
    | Error (G.Error (Api e)) ->
        pr "  cap of 1000 bytes: HTTP %d %s (%s)" e.code e.message
          (Option.value (G.error_reason e) ~default:"");
        check "cap: bytesBilledLimitExceeded"
          (G.error_reason e = Some "bytesBilledLimitExceeded")
    | Error (B.Job_failed f) ->
        pr "  cap: %s" (Format.asprintf "%a" B.pp_job_failure f);
        check "cap: bytesBilledLimitExceeded"
          (f.error.reason = Some "bytesBilledLimitExceeded")
    | Error e -> check ("cap: " ^ Printexc.to_string e) false
    | Ok _ -> check "cap: refused" false);
    Io.return ()

  (* About 10^9 rows of arithmetic, no table: some seconds of slots, no
     bytes. *)
  let slow_sql =
    "SELECT COUNT(*) AS n FROM UNNEST(GENERATE_ARRAY(1, 1000000)) AS x, \
     UNNEST(GENERATE_ARRAY(1, 1000)) AS y WHERE MOD(x * y, 7) = 3"

  let no_cache (q : V2.Query_request.t) =
    { q with use_query_cache = Some false }

  let jobs_ () =
    let* r = query ~timeout:1. ~request:no_cache slow_sql in
    (match r.page.rows with
    | [ row ] ->
        pr "  slow job %s: n = %s"
          (match r.job with Some j -> j.job_id | None -> "?")
          (Format.asprintf "%a" B.Value.pp (Option.get (B.Row.get row "n")))
    | _ -> ());
    check "slow job polled to completion"
      (r.page.rows <> [] && r.statement_type = Some "SELECT");
    let* res =
      attempt (fun () ->
          query ~timeout:1. ~request:no_cache
            ("SELECT IF(n > 0, ERROR(CONCAT('late failure ', CAST(n AS \
              STRING))), 0) AS z FROM (" ^ slow_sql ^ ")"))
    in
    (match res with
    | Error (B.Job_failed f) ->
        jobs := f.job :: !jobs;
        pr "  %s" (Format.asprintf "%a" B.pp_job_failure f);
        check "a job failing while polled: Job_failed"
          (f.error.reason = Some "invalidQuery")
    | Error e -> check ("failing job: " ^ Printexc.to_string e) false
    | Ok _ -> check "failing job: failed" false);
    let* res = attempt (fun () -> query "SELECT ERROR('at once')") in
    (match res with
    | Error (G.Error (Api e)) ->
        pr "  a query failing at once: HTTP %d %s" e.code e.message;
        check "refused by jobs.query: Gcloud_runtime.Error" (e.code = 400)
    | Error e -> check ("at once: " ^ Printexc.to_string e) false
    | Ok _ -> check "at once: failed" false);
    (* A job started with the generated API, cancelled, waited for. *)
    let cfg =
      V2.Job_configuration.make
        ~query:
          (V2.Job_configuration_query.make ~query:slow_sql ~use_legacy_sql:false
             ~use_query_cache:false ())
        ~labels:(G.String_map.singleton "gcloud-ocaml-check" suffix)
        ()
    in
    let* j =
      X.run
        (V2.Jobs.insert ~project_id:project
           ~body:(V2.Job.make ~configuration:cfg ())
           ())
    in
    let jr = Bq.job_ref j in
    jobs := jr :: !jobs;
    let* () = Bq.cancel_job bq jr in
    let* res = attempt (fun () -> Bq.wait_job ~deadline:120. bq jr) in
    (match res with
    | Error (B.Job_failed f) ->
        pr "  cancelled: %s" (Format.asprintf "%a" B.pp_job_failure f);
        check "cancelled job: reason stopped" (f.error.reason = Some "stopped")
    | Ok j ->
        pr "  cancelled job completed first (%s)"
          (Option.value ~default:"?" (Option.bind j.status (fun s -> s.state)));
        check "cancelled or done" true
    | Error e -> check ("cancel: " ^ Printexc.to_string e) false);
    Io.return ()

  let schema : B.Schema.t =
    B.Type.
      [
        field ~required:true "id" Int64;
        field "name" String;
        field "score" Float64;
        field "ts" Timestamp;
        field "tags" (Array String);
        field "point" (Struct [ field "x" Int64; field "y" Int64 ]);
      ]

  let ndjson =
    String.concat "\n"
      (List.init 5 (fun i ->
           Printf.sprintf
             {|{"id": %d, "name": "loaded %d", "score": %d.5, "ts": "2024-01-0%dT00:00:00Z", "tags": ["a", "b"], "point": {"x": %d, "y": -%d}}|}
             (100 + i) i i (i + 1) i i))
    ^ "\n"

  let table_rows () =
    let* d =
      Bq.create_dataset ~description:"gcloud-ocaml live check"
        ~labels:[ ("gcloud-ocaml-check", "1") ]
        bq dataset
    in
    pr "  dataset %s (location %s)" dataset
      (Option.value d.location ~default:"?");
    let* _ = Bq.create_table bq ~dataset ~schema "t" in
    let* tables = Bq.list_tables bq ~dataset in
    check "the table listed" (List.length tables = 1);
    let* g = Bq.get_table bq ~dataset "t" in
    check "get_table"
      (match g with
      | Some t -> Option.map B.Schema.of_raw t.schema = Some schema
      | None -> false);
    let* g = Bq.get_table bq ~dataset "nope" in
    check "get_table of a missing table: None" (g = None);
    let row i =
      B.insert_row
        ~insert_id:(Printf.sprintf "row-%d" i)
        B.Value.
          [
            ("id", Int64 (Int64.of_int i));
            ("name", String (Printf.sprintf "streamed %d" i));
            ("score", Float (float_of_int i /. 4.));
            ("ts", Timestamp (ptime "2024-03-04T05:06:07.000008Z"));
            ("tags", Array [ String "x" ]);
            ("point", Struct [ ("x", Int64 1L); ("y", Int64 2L) ]);
          ]
    in
    let bad =
      B.insert_row ~insert_id:"bad" B.Value.[ ("id", String "not a number") ]
    in
    (* A new table may answer 404 to insertAll for a while. *)
    let rec insert n =
      let* r =
        attempt (fun () ->
            Bq.insert_all ~skip_invalid_rows:true bq ~dataset "t"
              [ row 1; bad; row 2; row 3 ])
      in
      match r with
      | Error e when B.is_not_found e && n > 0 ->
          pr "  insertAll: 404, again in 5 s";
          let* () = Io.sleep 5. in
          insert (n - 1)
      | Error e -> Io.fail e
      | Ok errs -> Io.return errs
    in
    let* errs = insert 12 in
    List.iter
      (fun (e : B.insert_error) ->
        pr "  row %d not inserted: %s" e.index
          (String.concat "; "
             (List.map
                (fun (p : V2.Error_proto.t) ->
                  Option.value p.reason ~default:""
                  ^ ": "
                  ^ Option.value p.message ~default:"")
                e.errors)))
      errs;
    check "insertAll: the bad row (1) refused, the others inserted"
      (List.map (fun (e : B.insert_error) -> e.index) errs = [ 1 ]);
    let* j =
      Bq.load ~format:Ndjson
        ~labels:[ ("gcloud-ocaml-check", suffix) ]
        bq ~dataset "t" (Bq.String ndjson)
    in
    let jr = Bq.job_ref j in
    jobs := jr :: !jobs;
    let out =
      Option.bind j.statistics (fun (s : V2.Job_statistics.t) ->
          Option.bind s.load (fun (l : V2.Job_statistics3.t) -> l.output_rows))
    in
    pr "  load job %s: %s rows" jr.job_id
      (Option.fold ~none:"?" ~some:Int64.to_string out);
    check "load job: 5 rows" (out = Some 5L);
    let* r =
      query
        ("SELECT id, name, score, ts, tags, point FROM `" ^ project ^ "."
       ^ dataset ^ ".t` ORDER BY id")
    in
    let rows = r.page.rows in
    pr "  query back: %d rows, %s bytes billed" (List.length rows)
      (Option.fold ~none:"?" ~some:Int64.to_string r.bytes_billed);
    List.iter show_row (List.filteri (fun i _ -> i = 0 || i = 3) rows);
    check "8 rows (3 streamed, 5 loaded)" (List.length rows = 8);
    let* page = Bq.list_rows ~page_size:3 bq ~dataset "t" in
    let* all = X.rows bq page in
    pr "  tabledata.list, pages of 3: %d rows (total %s)" (List.length all)
      (Option.fold ~none:"?" ~some:Int64.to_string page.total_rows);
    check "tabledata.list: the 5 loaded rows at least" (List.length all >= 5);
    let* page =
      Bq.list_rows ~selected_fields:[ "name"; "id" ] bq ~dataset "t"
    in
    (match page.rows with
    | r :: _ ->
        pr "  selected fields: %s" (String.concat ", " (B.Row.columns r));
        check "selected fields: columns in the table's order"
          (B.Row.columns r = [ "id"; "name" ]
          &&
          match B.Row.get r "id" with
          | Some (B.Value.Int64 _) -> true
          | _ -> false)
    | [] -> check "selected fields: rows" false);
    let* () = Bq.delete_table bq ~dataset "t" in
    Io.return ()

  (* Non-finite FLOAT64 values. What the REST API sends in rows (the raw
     cells of jobs.query through the generated API, then the typed rows);
     rows written by insertAll and read back; and a double member of a
     generated type written from user input: a view's differential privacy
     policy (V2.Differential_privacy_policy, through Gcloud_runtime.double,
     which writes proto3 JSON's "NaN", "Infinity", "-Infinity"), a finite
     baseline first. Runs in the dataset of [table_rows]. *)
  let raw_cells (rows : V2.Table_row.t list option) =
    List.map
      (fun (r : V2.Table_row.t) ->
        List.map
          (fun (c : V2.Table_cell.t) ->
            match c.v with
            | None -> "(none)"
            | Some j -> (
                match Jsont_bytesrw.encode_string Jsont.json j with
                | Ok s -> s
                | Error e -> e))
          (Option.value ~default:[] r.f))
      (Option.value ~default:[] rows)

  let non_finite =
    [
      ("f_nan", Float.nan);
      ("f_inf", Float.infinity);
      ("f_ninf", Float.neg_infinity);
      ("f", 1.5);
    ]

  let doubles () =
    let sql =
      "SELECT CAST('nan' AS FLOAT64) AS f_nan, CAST('inf' AS FLOAT64) AS \
       f_inf, CAST('-inf' AS FLOAT64) AS f_ninf, 1.5 AS f"
    in
    let* (q : V2.Query_response.t) =
      X.run
        (V2.Jobs.query ~project_id:project
           ~body:(V2.Query_request.make ~query:sql ~use_legacy_sql:false ())
           ())
    in
    Option.iter
      (fun r -> Option.iter (fun j -> jobs := j :: !jobs) (B.job_ref_of_raw r))
      q.job_reference;
    let cells = raw_cells q.rows in
    pr "  jobs.query, the raw cells (f_nan, f_inf, f_ninf, f): %s"
      (String.concat " | " (List.map (String.concat ", ") cells));
    check "the cells are the strings NaN, Infinity, -Infinity, 1.5"
      (cells = [ [ {|"NaN"|}; {|"Infinity"|}; {|"-Infinity"|}; {|"1.5"|} ] ]);
    let* r = query sql in
    (match r.page.rows with
    | [ row ] ->
        show_row row;
        check "typed: NaN, infinity, -infinity, 1.5"
          (List.for_all
             (fun (n, f) ->
               B.Row.get row n = Some (B.Value.Float f)
               || Float.is_nan f
                  &&
                  match B.Row.get row n with
                  | Some (B.Value.Float g) -> Float.is_nan g
                  | _ -> false)
             non_finite);
        let d =
          B.Row.(
            let+ a = col "f_nan" float
            and+ b = col "f_inf" float
            and+ c = col "f_ninf" float in
            (a, b, c))
        in
        check "a typed decoder (Row.float)"
          (match B.Row.decode d row with
          | Ok (a, b, c) ->
              Float.is_nan a && b = Float.infinity && c = Float.neg_infinity
          | Error _ -> false)
    | _ -> check "one row" false);
    (* Written by insertAll (the layer writes the strings), read back. *)
    let schema =
      B.Type.[ field ~required:true "id" Int64; field "f" Float64 ]
    in
    let* _ = Bq.create_table bq ~dataset ~schema "fl" in
    let rows =
      List.mapi
        (fun i (_, f) ->
          B.insert_row ~insert_id:(Printf.sprintf "fl-%d" i)
            B.Value.[ ("id", Int64 (Int64.of_int i)); ("f", Float f) ])
        non_finite
    in
    let rec insert n =
      let* r = attempt (fun () -> Bq.insert_all bq ~dataset "fl" rows) in
      match r with
      | Error e when B.is_not_found e && n > 0 ->
          pr "  insertAll: 404, again in 5 s";
          let* () = Io.sleep 5. in
          insert (n - 1)
      | Error e -> Io.fail e
      | Ok errs -> Io.return errs
    in
    let* errs = insert 12 in
    check "insertAll of NaN, Infinity, -Infinity, 1.5: no row refused"
      (errs = []);
    let sql_back =
      "SELECT f FROM `" ^ project ^ "." ^ dataset ^ ".fl` ORDER BY id"
    in
    let* (q : V2.Query_response.t) =
      X.run
        (V2.Jobs.query ~project_id:project
           ~body:
             (V2.Query_request.make ~query:sql_back ~use_legacy_sql:false
                ~maximum_bytes_billed:cap ())
           ())
    in
    Option.iter
      (fun r -> Option.iter (fun j -> jobs := j :: !jobs) (B.job_ref_of_raw r))
      q.job_reference;
    let cells = raw_cells q.rows in
    pr "  read back, the raw cells: %s"
      (String.concat " | " (List.map (String.concat ", ") cells));
    check "read back: NaN, Infinity, -Infinity, 1.5"
      (cells
      = [
          [ {|"NaN"|} ]; [ {|"Infinity"|} ]; [ {|"-Infinity"|} ]; [ {|"1.5"|} ];
        ]);
    (* A generated double member, written then read. *)
    let view id dp =
      V2.Table.make
        ~table_reference:
          (V2.Table_reference.make ~project_id:project ~dataset_id:dataset
             ~table_id:id ())
        ~view:
          (V2.View_definition.make ~query:"SELECT 1 AS id, 2.5 AS x"
             ~use_legacy_sql:false
             ~privacy_policy:
               (V2.Privacy_policy.make ~differential_privacy_policy:dp ())
             ())
        ()
    in
    let dp ?(epsilon_budget = 10.) ?(delta_budget = 1e-3) () =
      V2.Differential_privacy_policy.make ~privacy_unit_column:"id"
        ~max_epsilon_per_query:1. ~delta_per_query:1e-5
        ~max_groups_contributed:1L ~epsilon_budget ~delta_budget ()
    in
    let member n : Jsont.json -> Jsont.json option = function
      | Object (ms, _) ->
          Option.map snd (List.find_opt (fun ((m, _), _) -> m = n) ms)
      | _ -> None
    in
    let rec path l j =
      match l with [] -> Some j | n :: l -> Option.bind (member n j) (path l)
    in
    let show j =
      match j with
      | None -> "(absent)"
      | Some j -> (
          match Jsont_bytesrw.encode_string Jsont.json j with
          | Ok s -> s
          | Error e -> e)
    in
    let policy = [ "view"; "privacyPolicy"; "differentialPrivacyPolicy" ] in
    let* () =
      iter
        (fun (id, what, (p : V2.Differential_privacy_policy.t)) ->
          let sent =
            match Jsont.Json.encode V2.Differential_privacy_policy.jsont p with
            | Ok j -> j
            | Error e -> failwith e
          in
          let* r =
            attempt (fun () ->
                X.run
                  (V2.Tables.insert ~project_id:project ~dataset_id:dataset
                     ~body:(view id p) ()))
          in
          (match r with
          | Error e ->
              pr "  view %s, %s: sent epsilonBudget %s, deltaBudget %s: %s" id
                what
                (show (member "epsilonBudget" sent))
                (show (member "deltaBudget" sent))
                (Printexc.to_string e)
          | Ok _ ->
              pr
                "  view %s, %s: created (sent epsilonBudget %s, deltaBudget %s)"
                id what
                (show (member "epsilonBudget" sent))
                (show (member "deltaBudget" sent)));
          match r with
          | Error _ -> Io.return ()
          | Ok _ ->
              let get =
                V2.Tables.get ~project_id:project ~dataset_id:dataset
                  ~table_id:id ()
              in
              let* raw = X.run { get with response = G.Json Jsont.json } in
              let back = path policy raw in
              pr
                "    read back: epsilonBudget %s, deltaBudget %s, \
                 epsilonBudgetRemaining %s"
                (show (Option.bind back (member "epsilonBudget")))
                (show (Option.bind back (member "deltaBudget")))
                (show (Option.bind back (member "epsilonBudgetRemaining")));
              let* (t : V2.Table.t) = X.run get in
              let dp =
                Option.bind t.view (fun (v : V2.View_definition.t) ->
                    Option.bind v.privacy_policy
                      (fun (p : V2.Privacy_policy.t) ->
                        p.differential_privacy_policy))
              in
              pr "    decoded: epsilon_budget %s, delta_budget %s"
                (match dp with
                | Some { epsilon_budget = Some f; _ } ->
                    Printf.sprintf "%.17g" f
                | _ -> "-")
                (match dp with
                | Some { delta_budget = Some f; _ } -> Printf.sprintf "%.17g" f
                | _ -> "-");
              Io.return ())
        [
          ("v_base", "finite", dp ());
          ("v_nan", "epsilonBudget NaN", dp ~epsilon_budget:Float.nan ());
          ("v_inf", "epsilonBudget +inf", dp ~epsilon_budget:Float.infinity ());
          ("v_ninf", "deltaBudget -inf", dp ~delta_budget:Float.neg_infinity ());
        ]
    in
    (* Is a non-finite double refused as a value, or as text? The finite
       baseline's epsilonBudget replaced in the JSON body: by the text
       "10" (proto3 JSON reads a number in a string too), by -1 (out of
       range, as a number), and by the text "abc" (what a parse error
       gives). *)
    let rec set path n v : Jsont.json -> Jsont.json = function
      | Object (ms, m) ->
          Object
            ( List.map
                (fun ((k, km), x) ->
                  match path with
                  | [] when k = n -> ((k, km), v)
                  | p :: rest when k = p -> ((k, km), set rest n v x)
                  | _ -> ((k, km), x))
                ms,
              m )
      | j -> j
    in
    iter
      (fun (id, what, v) ->
        let body =
          match Jsont.Json.encode V2.Table.jsont (view id (dp ())) with
          | Ok j -> set policy "epsilonBudget" v j
          | Error e -> failwith e
        in
        let op =
          V2.Tables.insert ~project_id:project ~dataset_id:dataset
            ~body:(view id (dp ()))
            ()
        in
        let* r =
          attempt (fun () ->
              X.run { op with body = Some (G.Json_body (Jsont.json, body)) })
        in
        (match r with
        | Ok _ -> pr "  view %s, epsilonBudget %s: created" id what
        | Error e ->
            pr "  view %s, epsilonBudget %s: %s" id what (Printexc.to_string e));
        Io.return ())
      [
        ("v_text", {|"10" (text)|}, Jsont.Json.string "10");
        ("v_neg", "-1", Jsont.Json.number (-1.));
        ("v_abc", {|"abc" (not a number)|}, Jsont.Json.string "abc");
      ]

  let cleanup () =
    let* r =
      attempt (fun () -> Bq.delete_dataset ~delete_contents:true bq dataset)
    in
    (match r with
    | Ok () -> pr "deleted dataset %s" dataset
    | Error e when B.is_not_found e -> ()
    | Error e ->
        incr failures;
        pr "NOT DELETED dataset %s: %s" dataset (Printexc.to_string e));
    let* () =
      iter
        (fun (j : B.job_ref) ->
          let* r =
            attempt (fun () ->
                X.run
                  (V2.Jobs.delete ~project_id:j.project ~job_id:j.job_id
                     ?location:j.location ()))
          in
          (match r with
          | Ok () -> ()
          | Error e ->
              pr "  job %s not deleted: %s" j.job_id (Printexc.to_string e));
          Io.return ())
        !jobs
    in
    pr "deleted %d jobs' metadata" (List.length !jobs);
    let* ds = Bq.list_datasets bq in
    let left =
      List.filter
        (fun (d : V2.Dataset_list_datasets_item.t) ->
          match d.dataset_reference with
          | Some { dataset_id = Some id; _ } ->
              String.starts_with ~prefix:"gcloud_ocaml_check_" id
          | _ -> false)
        ds
    in
    pr "datasets gcloud_ocaml_check_* left: %d" (List.length left);
    if left <> [] then incr failures;
    Io.return ()

  let main () =
    pr "BigQuery live check (%s), dataset %s" Io.name dataset;
    let* () = section "types" types in
    let* () = section "parameters" params in
    let* () = section "public data" public in
    let* () = section "jobs" jobs_ in
    let* () = section "tables" table_rows in
    let* () = section "doubles" doubles in
    let* () = cleanup () in
    pr "%d failures" !failures;
    Io.return (if !failures = 0 then 0 else 1)
end

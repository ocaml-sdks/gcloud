(* Live checks of the BigQuery Storage Read API's reader
   (Gcloud_bigquery_storage), the same for each runner, one after the other:

   - every type: a table of 300 rows of every type (NULLs, extremes,
     nested and repeated columns, RANGE, INTERVAL, JSON, GEOGRAPHY), made by
     a query, read with one stream, then with the streams the server gives
     (at least 3 asked), and compared row by row with tabledata.list;
   - selected: selected fields (a STRUCT's field among them) and a row
     restriction, compared with the same rows of tabledata.list;
   - public: a public table (samples.shakespeare, 164,656 rows, about
     6 MB read) in several blocks and the streams the server gives: every
     row, the blocks' progress and offsets;
   - split: its one stream split in two (SplitReadStream), both read: every
     row;
   - parallel: a larger public table (samples.natality, 137 million rows,
     one INT64 column) in 4 streams: a block of each, read in parallel,
     then the fold left (a few MB read);
   - leave: a fold left after its first block, at once;
   - missing: a session on a missing table: NOT_FOUND.

   The dataset is named gcloud_ocaml_check_bqs_*, in the project
   GCLOUD_CHECK_PROJECT, and deleted at the end, also on failure.
   GCLOUD_CHECK_SWEEP=1: instead, deletes the datasets of that prefix (a
   run that could not clean up). The output names the project PROJECT. *)

module G = Gcloud_runtime
module B = Gcloud_bigquery
module Q = Gcloud_bigquery_storage
module Code = Gcloud_grpc.Code
module Status = Gcloud_grpc.Status

module type RUNNER = sig
  type 'a io

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val name : string

  module Bq : B.S with type 'a io = 'a io
  module Bqs : Q.S with type 'a io = 'a io

  val rest : project:string -> Bq.t
  val channel : unit -> Bqs.channel io
  val shutdown : Bqs.channel -> unit io
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline
        "Set GCLOUD_CHECK_PROJECT to the project to create and delete \
         resources in.";
      exit 2

let check_prefix = "gcloud_ocaml_check_bqs_"

let every_type project dataset =
  Printf.sprintf
    {|CREATE TABLE `%s.%s.t` AS
SELECT x AS id,
  IF(MOD(x,7)=0, NULL, MOD(x,2)=0) AS b,
  CASE x WHEN 1 THEN -9223372036854775808 WHEN 2 THEN 9223372036854775807 WHEN 3 THEN NULL ELSE x * 1000003 - 500 END AS i,
  CASE x WHEN 1 THEN CAST('NaN' AS FLOAT64) WHEN 2 THEN CAST('inf' AS FLOAT64) WHEN 4 THEN CAST('-inf' AS FLOAT64) WHEN 5 THEN 1e300 WHEN 6 THEN -0.0 WHEN 3 THEN NULL ELSE x / 10 END AS f,
  CASE x WHEN 1 THEN NUMERIC '-123.456' WHEN 2 THEN NUMERIC '99999999999999999999999999999.999999999' WHEN 4 THEN NUMERIC '-0.000000001' WHEN 5 THEN NUMERIC '0' WHEN 6 THEN NUMERIC '1e10' WHEN 3 THEN NULL ELSE CAST(x AS NUMERIC) / 8 END AS n,
  CASE x WHEN 1 THEN BIGNUMERIC '1.23456789012345678901234567890123456789' WHEN 2 THEN BIGNUMERIC '-578960446186580977117854925043439539266.34992332820282019728792003956564819968' WHEN 4 THEN BIGNUMERIC '0.00000000000000000000000000000000000001' WHEN 3 THEN NULL ELSE CAST(x AS BIGNUMERIC) / 3 END AS bn,
  CASE x WHEN 1 THEN 'héllo "q" \n' WHEN 3 THEN NULL WHEN 4 THEN '' ELSE CONCAT('row ', CAST(x AS STRING)) END AS s,
  CASE x WHEN 1 THEN b'\x00\xff\x10' WHEN 3 THEN NULL WHEN 4 THEN b'' ELSE CAST(CAST(x AS STRING) AS BYTES) END AS byt,
  CASE x WHEN 1 THEN TIMESTAMP '9999-12-31 23:59:59.999999 UTC' WHEN 2 THEN TIMESTAMP '0001-01-01 00:00:00 UTC' WHEN 4 THEN TIMESTAMP '1969-12-31 23:59:59.999999 UTC' WHEN 3 THEN NULL ELSE TIMESTAMP_ADD(TIMESTAMP '2024-01-02 03:04:05.123456 UTC', INTERVAL x MINUTE) END AS ts,
  CASE x WHEN 1 THEN DATE '9999-12-31' WHEN 2 THEN DATE '0001-01-01' WHEN 3 THEN NULL ELSE DATE_ADD(DATE '2024-02-29', INTERVAL x DAY) END AS d,
  CASE x WHEN 1 THEN TIME '23:59:59.999999' WHEN 2 THEN TIME '00:00:00' WHEN 3 THEN NULL ELSE TIME_ADD(TIME '03:04:05.123456', INTERVAL x SECOND) END AS t,
  CASE x WHEN 1 THEN DATETIME '9999-12-31 23:59:59.999999' WHEN 2 THEN DATETIME '0001-01-01 00:00:00' WHEN 3 THEN NULL ELSE DATETIME_ADD(DATETIME '2024-01-02 03:04:05.123456', INTERVAL x HOUR) END AS dt,
  CASE x WHEN 3 THEN NULL WHEN 4 THEN ST_GEOGFROMTEXT('LINESTRING(0 0, 1 1)') ELSE ST_GEOGPOINT(x / 10, 2.5) END AS g,
  CASE x WHEN 1 THEN JSON '{"a":[1,2,{"b":null}],"big":12345678901234567890}' WHEN 3 THEN NULL WHEN 4 THEN JSON 'null' WHEN 5 THEN JSON '"stré"' ELSE TO_JSON(STRUCT(x AS k, 1.5 AS f)) END AS j,
  CASE x WHEN 1 THEN INTERVAL '1-2 3 4:5:6.789' YEAR TO SECOND WHEN 2 THEN INTERVAL '-1-6 0 -0:0:1.5' YEAR TO SECOND WHEN 4 THEN INTERVAL '10000-0 3660000 87840000:0:0' YEAR TO SECOND WHEN 5 THEN INTERVAL '0:0:0.123456' HOUR TO SECOND WHEN 3 THEN NULL ELSE MAKE_INTERVAL(day => x) END AS iv,
  CASE x WHEN 1 THEN RANGE(DATE '2024-01-01', NULL) WHEN 2 THEN RANGE(NULL, DATE '2024-01-01') WHEN 3 THEN NULL ELSE RANGE(DATE '2024-01-01', DATE_ADD(DATE '2024-01-01', INTERVAL x DAY)) END AS r_date,
  CASE x WHEN 3 THEN NULL ELSE RANGE(DATE '2023-01-01', NULL) END AS r_date2,
  CASE x WHEN 1 THEN RANGE<DATETIME> '[UNBOUNDED, 2024-02-01 00:00:00)' WHEN 3 THEN NULL ELSE RANGE(DATETIME '2024-01-01 00:00:00', DATETIME '2024-02-01 00:00:00.5') END AS r_dt,
  CASE x WHEN 1 THEN RANGE<TIMESTAMP> '[2024-01-01 00:00:00, 2024-02-01 00:00:00)' WHEN 3 THEN NULL ELSE RANGE(TIMESTAMP '2024-01-01 00:00:00 UTC', NULL) END AS r_ts,
  IF(MOD(x,5)=0, [], GENERATE_ARRAY(1, MOD(x,4)+1)) AS arr,
  IF(MOD(x,6)=0, NULL, STRUCT(x AS x, CONCAT('y', CAST(x AS STRING)) AS y, [1.5, x / 2] AS ys, STRUCT(STRUCT(x AS c) AS b) AS nested)) AS st,
  [STRUCT(x AS x, IF(MOD(x,2)=0, NULL, 'a') AS y), STRUCT(-x AS x, 'b' AS y)] AS arr_st
FROM UNNEST(GENERATE_ARRAY(1, 300)) AS x|}
    project dataset

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let project = project ()
  let () = Random.self_init ()

  let dataset =
    Printf.sprintf "%s%s_%06x" check_prefix R.name (Random.bits () land 0xffffff)

  let redact s =
    let p = project in
    let n = String.length p in
    let b = Buffer.create (String.length s) in
    let rec go i =
      if i >= String.length s then ()
      else if i + n <= String.length s && String.sub s i n = p then (
        Buffer.add_string b "PROJECT";
        go (i + n))
      else (
        Buffer.add_char b s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents b

  let start_time = Unix.gettimeofday ()

  let pr fmt =
    Printf.ksprintf
      (fun s ->
        Printf.printf "%6.1f %s\n%!"
          (Unix.gettimeofday () -. start_time)
          (redact s))
      fmt

  let failures = ref 0

  let fail what msg =
    incr failures;
    pr "FAILED %s: %s" what msg

  let expect what b msg = if not b then fail what msg

  let error_to_string = function
    | G.Error e -> Format.asprintf "%a" G.pp_error e
    | e -> Printexc.to_string e

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let bq = R.rest ~project
  let row_text r = Format.asprintf "%a" B.Row.pp r

  let id_of (r : B.Row.t) =
    match B.Row.get r "id" with Some (Int64 i) -> Int64.to_int i | _ -> -1

  let by_id rows = List.sort (fun a b -> compare (id_of a) (id_of b)) rows

  (* Rows compared one by one, as printed. *)
  let compare_rows what ~expected rows =
    let expected = List.map row_text (by_id expected)
    and rows = List.map row_text (by_id rows) in
    if List.length expected <> List.length rows then
      fail what
        (Printf.sprintf "%d rows, %d expected" (List.length rows)
           (List.length expected))
    else
      let diffs =
        List.filter (fun (a, b) -> a <> b) (List.combine expected rows)
      in
      match diffs with
      | [] ->
          pr "  %s: %d rows equal to tabledata.list's" what (List.length rows)
      | (a, b) :: _ ->
          fail what
            (Printf.sprintf "%d rows differ; first:\n  %s\n  %s"
               (List.length diffs) a b)

  let events = ref []
  let on_event e = events := e :: !events

  let read ?streams ch session =
    events := [];
    let* rows =
      R.Bqs.fold_rows ~on_event ?streams ch session
        (fun acc r -> R.return (r :: acc))
        []
    in
    List.iter
      (function
        | Q.Retry { stream; status; offset; delay } ->
            pr "  retry: stream %d at %d after %.2f s: %s" stream offset delay
              (Status.to_string status)
        | Stream_done _ -> ())
      (List.rev !events);
    R.return (List.rev rows)

  (* {1 Scenarios} *)

  let every_type ch =
    let* (_ : B.query_result) =
      R.Bq.query bq ~maximum_bytes_billed:100_000_000L
        (every_type project dataset)
    in
    let* page = R.Bq.list_rows bq ~dataset "t" in
    let* rest = R.Bq.all_rows bq page in
    let* s1 = R.Bqs.create_session ~max_streams:1 ch ~project ~dataset "t" in
    pr "  one stream: %d stream(s), expires in %.0f s" (List.length s1.streams)
      (match s1.expire_time with
      | Some t -> Ptime.to_float_s t -. Unix.gettimeofday ()
      | None -> nan);
    expect "schema"
      (match s1.schema with
      | Some s ->
          (* Modes aside: tables.get's columns made by a query are all
             NULLABLE. *)
          let types (s : B.Schema.t) =
            List.map (fun (f : B.Type.field) -> (f.name, f.type_)) s
          in
          types s = types page.schema
      | None -> false)
      "the session's schema is not tables.get's";
    let* rows = read ch s1 in
    compare_rows "one stream" ~expected:rest rows;
    let* sn =
      R.Bqs.create_session ~max_streams:4 ~min_streams:3 ch ~project ~dataset
        "t"
    in
    pr "  several streams asked: %d given" (List.length sn.streams);
    let* rows = read ch sn in
    compare_rows "streams" ~expected:rest rows;
    R.return ()

  let selected ch =
    let* s =
      R.Bqs.create_session
        ~selected_fields:[ "id"; "s"; "st.x"; "arr" ]
        ~row_restriction:"id <= 40 AND b IS NOT NULL" ch ~project ~dataset "t"
    in
    let* rows = read ch s in
    let* page =
      R.Bq.list_rows
        ~selected_fields:[ "id"; "b"; "s"; "arr"; "st" ]
        bq ~dataset "t"
    in
    let* rest = R.Bq.all_rows bq page in
    let expected =
      List.filter_map
        (fun r ->
          let id = id_of r in
          if id <= 40 && B.Row.get r "b" <> Some Null then
            Some
              (B.Row.of_list
                 [
                   ("id", Option.get (B.Row.get r "id"));
                   ("s", Option.get (B.Row.get r "s"));
                   ( "st",
                     match B.Row.get r "st" with
                     | Some (Struct fs) -> Struct [ ("x", List.assoc "x" fs) ]
                     | v -> Option.get v );
                   ("arr", Option.get (B.Row.get r "arr"));
                 ])
          else None)
        rest
    in
    (* The columns in the session's order. *)
    let order =
      match s.schema with
      | Some sch -> List.map (fun (f : B.Type.field) -> f.name) sch
      | None -> []
    in
    pr "  columns: %s" (String.concat ", " order);
    let reorder r =
      B.Row.of_list (List.map (fun n -> (n, Option.get (B.Row.get r n))) order)
    in
    compare_rows "selected" ~expected:(List.map reorder expected) rows;
    R.return ()

  let shakespeare_rows = 164_656

  let public_session ?max_streams ?min_streams ?selected_fields ch =
    R.Bqs.create_session ~billing_project:project ?max_streams ?min_streams
      ?selected_fields ch ~project:"bigquery-public-data" ~dataset:"samples"
      "shakespeare"

  let public ch =
    let* s =
      public_session ~min_streams:3 ~selected_fields:[ "word"; "word_count" ] ch
    in
    pr "  shakespeare: %d stream(s), %d rows and %d bytes estimated"
      (List.length s.streams) s.estimated_row_count s.estimated_bytes_scanned;
    let blocks = ref 0 and rows = ref 0 and words = ref 0 in
    let max_block = ref 0 in
    let offsets = Hashtbl.create 7 in
    let ordered = ref true in
    let avro = Result.get_ok (Q.Avro.of_schema (Option.get s.avro_schema)) in
    let* () =
      R.Bqs.fold_blocks ~on_event ch s
        (fun () (b : Q.block) ->
          incr blocks;
          let expected =
            Option.value (Hashtbl.find_opt offsets b.stream) ~default:0
          in
          if b.offset <> expected then ordered := false;
          Hashtbl.replace offsets b.stream (b.offset + b.row_count);
          rows := !rows + b.row_count;
          (match b.data with
          | `Avro d -> (
              max_block := max !max_block (String.length d);
              match
                Q.Avro.fold ~rows:b.row_count avro d
                  (fun n r ->
                    match B.Row.get r "word_count" with
                    | Some (Int64 c) -> n + Int64.to_int c
                    | _ -> n)
                  0
              with
              | Ok n -> words := !words + n
              | Error e -> fail "public: decode" e)
          | `Arrow _ -> ());
          R.return ())
        ()
    in
    pr "  %d blocks (the largest %d bytes), %d rows, %d words" !blocks
      !max_block !rows !words;
    expect "public: rows" (!rows = shakespeare_rows) "not every row";
    expect "public: blocks" (!blocks > 1) "one block";
    expect "public: offsets" !ordered "blocks out of order";
    R.return ()

  let split ch =
    let* s = public_session ~max_streams:1 ~selected_fields:[ "word" ] ch in
    match s.streams with
    | [ stream ] -> (
        let* r = R.Bqs.split_stream ~fraction:0.5 ch stream in
        match r with
        | None ->
            pr "  split: not split";
            R.return ()
        | Some (p, q) ->
            let s2 = { s with streams = [ p; q ] } in
            let counts = Array.make 2 0 in
            let* () =
              R.Bqs.fold_blocks ch s2
                (fun () (b : Q.block) ->
                  counts.(b.stream) <- counts.(b.stream) + b.row_count;
                  R.return ())
                ()
            in
            pr "  split: %d + %d rows" counts.(0) counts.(1);
            expect "split: rows"
              (counts.(0) + counts.(1) = shakespeare_rows)
              "not every row";
            R.return ())
    | l ->
        fail "split" (Printf.sprintf "%d streams" (List.length l));
        R.return ()

  (* A larger public table, for several streams (BigQuery gives one stream
     to the tables above, whatever is asked): a first block of each
     stream, then the fold left. *)
  let parallel ch =
    let* s =
      R.Bqs.create_session ~billing_project:project ~max_streams:4
        ~min_streams:4 ~selected_fields:[ "year" ] ch
        ~project:"bigquery-public-data" ~dataset:"samples" "natality"
    in
    let n = List.length s.streams in
    pr "  natality: %d stream(s), %d rows estimated" n s.estimated_row_count;
    let seen = Array.make n 0 in
    let* r =
      attempt (fun () ->
          R.Bqs.fold_blocks ch s
            (fun () (b : Q.block) ->
              seen.(b.stream) <- seen.(b.stream) + 1;
              if Array.for_all (fun k -> k > 0) seen then R.fail Exit
              else R.return ())
            ())
    in
    (match r with
    | Error Exit | Ok () ->
        pr "  blocks per stream before leaving: %s"
          (String.concat " " (Array.to_list (Array.map string_of_int seen)))
    | Error e -> fail "parallel" (error_to_string e));
    expect "parallel: several streams" (n > 1) "one stream";
    R.return ()

  let leave ch =
    let* s = public_session ~selected_fields:[ "word" ] ch in
    let t0 = Unix.gettimeofday () in
    let* r =
      attempt (fun () -> R.Bqs.fold_blocks ch s (fun () _ -> R.fail Exit) ())
    in
    let took = Unix.gettimeofday () -. t0 in
    (match r with
    | Error Exit -> pr "  left after the first block (%.2f s)" took
    | Error e -> fail "leave" (error_to_string e)
    | Ok () -> fail "leave" "not left");
    expect "leave: quick" (took < 30.) "slow";
    R.return ()

  let missing ch =
    let* r =
      attempt (fun () ->
          R.Bqs.create_session ch ~project ~dataset "no_such_table")
    in
    (match r with
    | Error (G.Error e as exn) ->
        pr "  missing: %s" (error_to_string exn);
        expect "missing"
          (Status.code_of_error e = Some Code.Not_found)
          "not NOT_FOUND"
    | Error e -> fail "missing" (error_to_string e)
    | Ok _ -> fail "missing" "a session");
    R.return ()

  let scenarios =
    [
      ("every type", every_type);
      ("selected", selected);
      ("public", public);
      ("split", split);
      ("parallel", parallel);
      ("leave", leave);
      ("missing", missing);
    ]

  (* {1 Datasets} *)

  let leftovers () =
    let* ds = R.Bq.list_datasets bq in
    R.return
      (List.filter_map
         (fun (d : B.V2.Dataset_list_datasets_item.t) ->
           match d.dataset_reference with
           | Some { dataset_id = Some id; _ }
             when String.starts_with ~prefix:check_prefix id ->
               Some id
           | _ -> None)
         ds)

  let delete id =
    let* r =
      attempt (fun () -> R.Bq.delete_dataset ~delete_contents:true bq id)
    in
    (match r with
    | Ok () -> pr "deleted %s" id
    | Error e -> fail ("delete " ^ id) (error_to_string e));
    R.return ()

  let rec iter f = function
    | [] -> R.return ()
    | x :: l -> R.bind (f x) (fun () -> iter f l)

  let main () =
    let sweeping = Sys.getenv_opt "GCLOUD_CHECK_SWEEP" = Some "1" in
    let* () =
      if sweeping then (
        pr "BigQuery Storage live check (%s): sweep" R.name;
        let* l = leftovers () in
        iter delete l)
      else (
        pr "BigQuery Storage live check (%s): dataset %s" R.name dataset;
        let* ch = R.channel () in
        let* r = attempt (fun () -> R.Bq.create_dataset bq dataset) in
        let* () =
          match r with
          | Error e ->
              fail "create dataset" (error_to_string e);
              R.return ()
          | Ok _ ->
              iter
                (fun (name, f) ->
                  let t = Unix.gettimeofday () in
                  let* r = attempt (fun () -> f ch) in
                  (match r with
                  | Ok () ->
                      pr "done %s (%.1f s)" name (Unix.gettimeofday () -. t)
                  | Error e -> fail name (error_to_string e));
                  R.return ())
                scenarios
        in
        (* Deleted whatever happened (a create that failed here may have
           succeeded at the server). *)
        let* () = delete dataset in
        R.shutdown ch)
    in
    let* left = leftovers () in
    pr "datasets %s* left: %d" check_prefix (List.length left);
    pr "%s"
      (if !failures = 0 then "all passed"
       else Printf.sprintf "%d FAILED" !failures);
    R.return (if !failures = 0 then 0 else 1)
end

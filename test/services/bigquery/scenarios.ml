(* Gcloud_bigquery's operations against a local fake of the API
   (Fake_api), for every runner: a query done at once, a slow job polled
   (jobComplete false, the location passed along), pages followed, a page
   token sent back (Page_cycle), a job failing while polled (Job_failed), a
   deadline, a dry run, insertAll with rows refused and its retries, a load
   job from a string through the media upload (multipart) and the 409 of a
   retried insertion, tabledata.list in pages, datasets and tables
   (404 as None), jobs waited for and cancelled. The requests are printed
   (method, path and query; the parts of bodies that matter). *)

module B = Gcloud_bigquery
module V2 = Gcloud_bigquery_v2
module G = Gcloud_runtime

module type RUNNER = sig
  type 'a io
  type client

  val name : string
  val client : base_url:string -> client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  module Bq : B.S with type 'a io = 'a io and type client = client

  val rows : Bq.t -> B.page -> B.Row.t list io
  (** Through the instance's stream. *)
end

let pr fmt = Printf.printf (fmt ^^ "\n%!")
let json_body j = Result.to_option (Jsont_bytesrw.decode_string Jsont.json j)

let mem name (j : Jsont.json) =
  match j with
  | Object (mems, _) -> Option.map snd (Jsont.Json.find_mem name mems)
  | _ -> None

let str j = Result.get_ok (Jsont_bytesrw.encode_string Jsont.json j)

(* The members of a JSON request body worth printing. *)
let body_summary keys body =
  match json_body body with
  | None -> ""
  | Some j ->
      String.concat " "
        (List.filter_map
           (fun k ->
             match mem k j with
             | Some (Jsont.String (s, _)) when k = "requestId" ->
                 Some (Printf.sprintf "requestId:%d chars" (String.length s))
             | Some v -> Some (k ^ "=" ^ str v)
             | None -> None)
           keys)

let show_requests ?(keys = []) server =
  List.iter
    (fun (r : Fake_api.request) ->
      let b = body_summary keys r.body in
      pr "  > %s %s%s" r.meth r.target (if b = "" then "" else "  " ^ b))
    (Fake_api.requests server);
  Fake_api.clear server

let cell v = Printf.sprintf {|{"v":%s}|} v

let row cells =
  Printf.sprintf {|{"f":[%s]}|} (String.concat "," (List.map cell cells))

let schema =
  {|{"fields":[{"name":"n","type":"INTEGER","mode":"NULLABLE"},{"name":"s","type":"STRING","mode":"NULLABLE"},{"name":"ts","type":"TIMESTAMP","mode":"NULLABLE"}]}|}

let rows_json from to_ =
  "["
  ^ String.concat ","
      (List.init (to_ - from) (fun i ->
           let i = from + i in
           row
             [
               Printf.sprintf "\"%d\"" i;
               (if i mod 2 = 0 then "null" else Printf.sprintf "\"r%d\"" i);
               Printf.sprintf "\"%d\"" (1_700_000_000_000_000 + i);
             ]))
  ^ "]"

let job_ref = {|"jobReference":{"projectId":"p","jobId":"j1","location":"EU"}|}

let path_of (r : Fake_api.request) =
  match String.index_opt r.target '?' with
  | Some i -> String.sub r.target 0 i
  | None -> r.target

let query_param (r : Fake_api.request) name =
  match String.index_opt r.target '?' with
  | None -> None
  | Some i ->
      let q = String.sub r.target (i + 1) (String.length r.target - i - 1) in
      List.find_map
        (fun kv ->
          match String.index_opt kv '=' with
          | Some j when String.sub kv 0 j = name ->
              Some (String.sub kv (j + 1) (String.length kv - j - 1))
          | _ -> None)
        (String.split_on_char '&' q)

let error status reason message =
  Fake_api.json ~status
    (Printf.sprintf
       {|{"error":{"code":%d,"message":"%s","errors":[{"reason":"%s","message":"%s"}],"status":"X"}}|}
       status message reason message)

let done_job ?(extra = "") () =
  Fake_api.json
    (Printf.sprintf
       {|{%s,"status":{"state":"DONE"%s},"statistics":{"query":{"totalBytesBilled":"10485760","statementType":"SELECT","cacheHit":false}}}|}
       job_ref extra)

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let show_error = function
    | B.Job_failed f -> Format.asprintf "Job_failed: %a" B.pp_job_failure f
    | G.Error e -> Format.asprintf "Gcloud_runtime.Error: %a" G.pp_error e
    | e -> Printexc.to_string e

  let show_rows rows =
    List.iter (fun r -> pr "    %s" (Format.asprintf "%a" B.Row.pp r)) rows

  let summary (r : B.query_result) =
    pr "  job %s, %d rows of %s, bytes billed %s, statement %s, more pages: %b"
      (match r.job with
      | Some j -> Format.asprintf "%a" B.pp_job_ref j
      | None -> "none")
      (List.length r.page.rows)
      (Option.fold ~none:"?" ~some:Int64.to_string r.page.total_rows)
      (Option.fold ~none:"?" ~some:Int64.to_string r.bytes_billed)
      (Option.value r.statement_type ~default:"?")
      (r.page.next <> None)

  let fast server bq =
    pr "== %s: a query done at once, with parameters" R.name;
    Fake_api.set_handler server (fun _ ->
        Fake_api.json
          (Printf.sprintf
             {|{"kind":"bigquery#queryResponse","schema":%s,%s,"totalRows":"3","rows":%s,"jobComplete":true,"totalBytesProcessed":"7","totalBytesBilled":"0","cacheHit":true,"statementType":"SELECT","errors":[{"reason":"warning","message":"a warning"}]}|}
             schema job_ref (rows_json 0 3)));
    let* r =
      R.Bq.query
        ~params:(`Named [ ("x", B.Param.int 1) ])
        ~default_dataset:"other.ds" ~maximum_bytes_billed:1000L
        ~labels:[ ("k", "v") ]
        ~page_size:5 bq "SELECT @x"
    in
    summary r;
    pr "  warnings: %d, cache hit %b" (List.length r.warnings) r.cache_hit;
    show_rows r.page.rows;
    show_requests server
      ~keys:
        [
          "query";
          "useLegacySql";
          "parameterMode";
          "queryParameters";
          "defaultDataset";
          "maximumBytesBilled";
          "labels";
          "maxResults";
          "timeoutMs";
          "formatOptions";
          "requestId";
          "location";
        ];
    R.return ()

  let slow server bq =
    pr "== %s: a slow job (jobComplete false twice), then pages" R.name;
    let polls = ref 0 in
    Fake_api.set_handler server (fun r ->
        match (r.meth, path_of r) with
        | "POST", "/bigquery/v2/projects/p/queries" ->
            Fake_api.json (Printf.sprintf {|{%s,"jobComplete":false}|} job_ref)
        | "GET", "/bigquery/v2/projects/p/queries/j1" -> (
            match query_param r "pageToken" with
            | None ->
                incr polls;
                if !polls <= 2 then
                  Fake_api.json
                    (Printf.sprintf {|{%s,"jobComplete":false}|} job_ref)
                else
                  Fake_api.json
                    (Printf.sprintf
                       {|{%s,"jobComplete":true,"schema":%s,"totalRows":"7","rows":%s,"pageToken":"A","totalBytesProcessed":"5"}|}
                       job_ref schema (rows_json 0 3))
            | Some "A" ->
                Fake_api.json
                  (Printf.sprintf
                     {|{%s,"jobComplete":true,"schema":%s,"totalRows":"7","rows":%s,"pageToken":"B"}|}
                     job_ref schema (rows_json 3 6))
            | Some _ ->
                Fake_api.json
                  (Printf.sprintf
                     {|{%s,"jobComplete":true,"schema":%s,"totalRows":"7","rows":%s}|}
                     job_ref schema (rows_json 6 7)))
        | "GET", "/bigquery/v2/projects/p/jobs/j1" -> done_job ()
        | _ -> error 404 "notFound" "no");
    let* r = R.Bq.query ~page_size:3 ~timeout:2. bq "SELECT slow" in
    summary r;
    let* all = R.rows bq r.page in
    pr "  through the stream: %d rows" (List.length all);
    show_rows all;
    show_requests server ~keys:[ "timeoutMs"; "maxResults" ];
    R.return ()

  let cycle server bq =
    pr "== %s: a page token sent back" R.name;
    Fake_api.set_handler server (fun r ->
        match (r.meth, query_param r "pageToken") with
        | "POST", _ ->
            Fake_api.json
              (Printf.sprintf
                 {|{%s,"jobComplete":true,"schema":%s,"totalRows":"9","rows":%s,"pageToken":"A"}|}
                 job_ref schema (rows_json 0 1))
        | _ ->
            Fake_api.json
              (Printf.sprintf
                 {|{%s,"jobComplete":true,"schema":%s,"rows":%s,"pageToken":"A"}|}
                 job_ref schema (rows_json 1 2)));
    let* r = R.Bq.query bq "SELECT 1" in
    let* res = attempt (fun () -> R.Bq.all_rows bq r.page) in
    (match res with
    | Ok l -> pr "  %d rows?" (List.length l)
    | Error e -> pr "  %s" (show_error e));
    show_requests server;
    R.return ()

  let failing server bq =
    pr "== %s: a job failing while polled" R.name;
    Fake_api.set_handler server (fun r ->
        match (r.meth, path_of r) with
        | "POST", _ ->
            Fake_api.json (Printf.sprintf {|{%s,"jobComplete":false}|} job_ref)
        | "GET", "/bigquery/v2/projects/p/queries/j1" ->
            error 400 "invalidQuery" "late failure"
        | "GET", "/bigquery/v2/projects/p/jobs/j1" ->
            done_job
              ~extra:
                {|,"errorResult":{"reason":"invalidQuery","location":"query","message":"late failure"},"errors":[{"reason":"invalidQuery","location":"query","message":"late failure"},{"reason":"other","message":"and this"}]|}
              ()
        | _ -> error 404 "notFound" "no");
    let* res = attempt (fun () -> R.Bq.query bq "SELECT fails") in
    (match res with
    | Ok _ -> pr "  succeeded?"
    | Error e -> pr "  %s" (show_error e));
    show_requests server;
    pr "== %s: refused at once (400 from jobs.query)" R.name;
    Fake_api.set_handler server (fun _ ->
        error 400 "invalidQuery" "Syntax error");
    let* res = attempt (fun () -> R.Bq.query bq "SELEC") in
    (match res with
    | Ok _ -> pr "  succeeded?"
    | Error e -> pr "  %s" (show_error e));
    show_requests server;
    pr "== %s: a deadline" R.name;
    Fake_api.set_handler server (fun r ->
        match r.meth with
        | "POST" ->
            Fake_api.json (Printf.sprintf {|{%s,"jobComplete":false}|} job_ref)
        | _ ->
            Fake_api.json (Printf.sprintf {|{%s,"jobComplete":false}|} job_ref));
    let* res =
      attempt (fun () -> R.Bq.query ~deadline:0.6 bq "SELECT forever")
    in
    (match res with
    | Ok _ -> pr "  succeeded?"
    | Error (G.Error (Operation_timeout { name; _ })) ->
        pr "  Operation_timeout %s" name
    | Error e -> pr "  %s" (show_error e));
    Fake_api.clear server;
    R.return ()

  let dry server bq =
    pr "== %s: a dry run" R.name;
    Fake_api.set_handler server (fun _ ->
        Fake_api.json
          {|{"schema":{"fields":[{"name":"x","type":"INTEGER","mode":"NULLABLE"}]},"jobReference":{"projectId":"p","location":"US"},"totalBytesProcessed":"1234","jobComplete":true,"statementType":"SELECT"}|});
    let* e = R.Bq.dry_run bq "SELECT x FROM t" in
    pr "  %Ld bytes, schema %s, %s" e.bytes_processed
      (Format.asprintf "%a" B.Schema.pp e.schema)
      (Option.value e.statement_type ~default:"?");
    show_requests server ~keys:[ "dryRun"; "useLegacySql" ];
    R.return ()

  let inserts server bq =
    pr "== %s: insertAll, rows refused" R.name;
    let calls = ref 0 in
    Fake_api.set_handler server (fun _ ->
        incr calls;
        if !calls = 1 then
          Fake_api.json ~status:503
            {|{"error":{"code":503,"message":"try again"}}|}
        else
          Fake_api.json
            {|{"kind":"bigquery#tableDataInsertAllResponse","insertErrors":[{"index":1,"errors":[{"reason":"invalid","location":"n","message":"Cannot convert"}]},{"index":0,"errors":[{"reason":"stopped","message":""}]}]}|});
    let rows =
      [
        B.insert_row ~insert_id:"a" [ ("n", B.Value.Int64 1L) ];
        B.insert_row ~insert_id:"b" [ ("n", B.Value.String "x") ];
      ]
    in
    let* errs = R.Bq.insert_all bq ~dataset:"d" "t" rows in
    List.iter
      (fun (e : B.insert_error) ->
        pr "  row %d: %s" e.index
          (String.concat ", "
             (List.map
                (fun (p : V2.Error_proto.t) ->
                  Option.value p.reason ~default:"")
                e.errors)))
      errs;
    show_requests server ~keys:[ "rows"; "skipInvalidRows" ];
    pr "== %s: insertAll without insert ids: not retried" R.name;
    calls := 0;
    let* res =
      attempt (fun () ->
          R.Bq.insert_all bq ~dataset:"d" "t"
            [ B.insert_row [ ("n", B.Value.Int64 1L) ] ])
    in
    (match res with
    | Ok _ -> pr "  succeeded?"
    | Error e -> pr "  %s" (show_error e));
    show_requests server;
    R.return ()

  let load server bq =
    pr "== %s: a load job from a string (multipart upload), waited for" R.name;
    let gets = ref 0 in
    Fake_api.set_handler server (fun r ->
        match (r.meth, path_of r) with
        | "POST", "/upload/bigquery/v2/projects/p/jobs" ->
            let ct =
              Option.value (List.assoc_opt "content-type" r.headers) ~default:""
            in
            pr "  upload: %s, %s"
              (if String.length ct > 25 then String.sub ct 0 25 ^ "..." else ct)
              (if String.length r.body > 0 then "body with the job and the data"
               else "no body");
            (* The parts: the job (JSON), then the data. *)
            let has s =
              let n = String.length s and m = String.length r.body in
              let rec go i =
                i + n <= m && (String.sub r.body i n = s || go (i + 1))
              in
              go 0
            in
            pr
              "  the data in it: %b; NEWLINE_DELIMITED_JSON: %b; \
               CREATE_IF_NEEDED: %b"
              (has {|{"n": 1}|})
              (has "NEWLINE_DELIMITED_JSON")
              (has "CREATE_IF_NEEDED");
            Fake_api.json
              {|{"jobReference":{"projectId":"p","jobId":"load1","location":"EU"},"status":{"state":"RUNNING"}}|}
        | "GET", "/bigquery/v2/projects/p/jobs/load1" ->
            incr gets;
            if !gets < 2 then
              Fake_api.json
                {|{"jobReference":{"projectId":"p","jobId":"load1","location":"EU"},"status":{"state":"RUNNING"}}|}
            else
              Fake_api.json
                {|{"jobReference":{"projectId":"p","jobId":"load1","location":"EU"},"status":{"state":"DONE"},"statistics":{"load":{"outputRows":"2"}}}|}
        | _ -> error 404 "notFound" "no");
    let* j =
      R.Bq.load ~format:Ndjson ~job_id:"load1" bq ~dataset:"d" "t"
        (R.Bq.String "{\"n\": 1}\n{\"n\": 2}\n")
    in
    pr "  job %s: %s, %s rows"
      (Format.asprintf "%a" B.pp_job_ref (R.Bq.job_ref j))
      (Option.value ~default:"?" (Option.bind j.status (fun s -> s.state)))
      (Option.fold ~none:"?" ~some:Int64.to_string
         (Option.bind j.statistics (fun (s : V2.Job_statistics.t) ->
              Option.bind s.load (fun (l : V2.Job_statistics3.t) ->
                  l.output_rows))));
    show_requests server;
    (* A 409 on insertion (review 2, finding 2): read back only when the
       job id is the call's own (none given) and the job loads this table. *)
    let job ?(table = "t") id =
      Printf.sprintf
        {|{"jobReference":{"projectId":"p","jobId":"%s","location":"EU"},"configuration":{"load":{"destinationTable":{"projectId":"p","datasetId":"d","tableId":"%s"}}},"status":{"state":"DONE"}}|}
        id table
    in
    (* The client's random job ids, masked. *)
    let mask s =
      let p = "gcloud_ocaml_" in
      let b = Buffer.create (String.length s) in
      let n = String.length s and m = String.length p in
      let rec go i =
        if i >= n then ()
        else if i + m + 24 <= n && String.sub s i m = p then (
          Buffer.add_string b "gcloud_ocaml_<random>";
          go (i + m + 24))
        else (
          Buffer.add_char b s.[i];
          go (i + 1))
      in
      go 0;
      Buffer.contents b
    in
    let try_load ?job_id what =
      pr "== %s: %s" R.name what;
      let* res =
        attempt (fun () ->
            R.Bq.load ?job_id ~location:"EU" bq ~dataset:"d" "t"
              (R.Bq.Uris [ "gs://b/x.csv" ]))
      in
      (match res with
      | Ok j ->
          pr "  returned job %s"
            (mask (Format.asprintf "%a" B.pp_job_ref (R.Bq.job_ref j)))
      | Error e -> pr "  %s" (mask (show_error e)));
      List.iter
        (fun (r : Fake_api.request) -> pr "  > %s %s" r.meth (mask r.target))
        (Fake_api.requests server);
      Fake_api.clear server;
      R.return ()
    in
    let conflict_then_get ?table () =
      Fake_api.set_handler server (fun r ->
          match r.meth with
          | "POST" -> error 409 "duplicate" "Already Exists: Job p:EU.daily"
          | _ -> Fake_api.json (job ?table "daily"))
    in
    conflict_then_get ~table:"yesterday" ();
    let* () =
      try_load ~job_id:"daily"
        "a job id given, taken by another load (yesterday's, another table): \
         the 409"
    in
    conflict_then_get ();
    let* () =
      try_load ~job_id:"daily"
        "a job id given, taken by a load into the same table: the 409"
    in
    (* The first attempt creates the job, its answer is lost (503); the
       retry gets the 409: the job is the call's own. *)
    let created = ref None in
    let own ?table () =
      created := None;
      Fake_api.set_handler server (fun r ->
          match (r.meth, !created) with
          | "POST", None ->
              (match Option.bind (json_body r.body) (mem "jobReference") with
              | Some j -> (
                  match mem "jobId" j with
                  | Some (Jsont.String (id, _)) -> created := Some id
                  | _ -> ())
              | None -> ());
              error 503 "backendError" "lost"
          | "POST", Some id ->
              error 409 "duplicate" ("Already Exists: Job p:EU." ^ id)
          | _, id -> Fake_api.json (job ?table (Option.value id ~default:"?")))
    in
    own ();
    let* () =
      try_load
        "no job id given, the first answer lost, the retry's 409: its job, \
         read back"
    in
    own ~table:"other" ();
    try_load "no job id given, a 409 whose job loads another table: the 409"

  let tables server bq =
    pr "== %s: datasets and tables, tabledata.list in pages" R.name;
    Fake_api.set_handler server (fun r ->
        match (r.meth, path_of r) with
        | "GET", "/bigquery/v2/projects/p/datasets/missing" ->
            error 404 "notFound" "Not found: Dataset p:missing"
        | "GET", "/bigquery/v2/projects/p/datasets/d" ->
            Fake_api.json
              {|{"datasetReference":{"projectId":"p","datasetId":"d"},"location":"EU"}|}
        | "POST", "/bigquery/v2/projects/p/datasets" -> Fake_api.json r.body
        | "POST", "/bigquery/v2/projects/p/datasets/d/tables" ->
            Fake_api.json r.body
        | "GET", "/bigquery/v2/projects/p/datasets" -> (
            match query_param r "pageToken" with
            | None ->
                Fake_api.json
                  {|{"datasets":[{"datasetReference":{"projectId":"p","datasetId":"d"}}],"nextPageToken":"N"}|}
            | Some _ ->
                Fake_api.json
                  {|{"datasets":[{"datasetReference":{"projectId":"p","datasetId":"e"}}]}|}
            )
        | "GET", "/bigquery/v2/projects/p/datasets/d/tables/t" ->
            Fake_api.json
              (Printf.sprintf {|{"schema":%s,"numRows":"5"}|} schema)
        | "GET", "/bigquery/v2/projects/p/datasets/d/tables/t/data" -> (
            match query_param r "pageToken" with
            | None ->
                Fake_api.json
                  (Printf.sprintf
                     {|{"totalRows":"5","rows":%s,"pageToken":"P2"}|}
                     (rows_json 0 2))
            | Some "P2" ->
                Fake_api.json
                  (Printf.sprintf
                     {|{"totalRows":"5","rows":%s,"pageToken":"P3"}|}
                     (rows_json 2 4))
            | Some _ ->
                Fake_api.json
                  (Printf.sprintf {|{"totalRows":"5","rows":%s}|}
                     (rows_json 4 5)))
        | "DELETE", _ -> Fake_api.json ~status:204 ""
        | _ -> error 404 "notFound" "no");
    let* d = R.Bq.get_dataset bq "missing" in
    pr "  missing dataset: %s" (if d = None then "None" else "Some");
    let* d = R.Bq.get_dataset bq "d" in
    pr "  dataset d: location %s"
      (Option.value ~default:"?"
         (Option.bind d (fun (d : V2.Dataset.t) -> d.location)));
    let* _ =
      R.Bq.create_dataset ~location:"EU"
        ~labels:[ ("a", "b") ]
        ~default_table_expiration:3600. bq "d"
    in
    let* l = R.Bq.list_datasets bq in
    pr "  %d datasets over 2 pages" (List.length l);
    let* _ =
      R.Bq.create_table bq ~dataset:"d"
        ~schema:B.Type.[ field "n" Int64; field ~required:true "s" String ]
        ~expiration:
          (Result.get_ok (G.date_time_of_string "2030-01-01T00:00:00Z"))
        "t"
    in
    let* page = R.Bq.list_rows ~page_size:2 bq ~dataset:"d" "t" in
    let* all = R.rows bq page in
    pr "  %d rows (total %s)" (List.length all)
      (Option.fold ~none:"?" ~some:Int64.to_string page.total_rows);
    let* () = R.Bq.delete_table bq ~dataset:"d" "t" in
    let* () = R.Bq.delete_dataset ~delete_contents:true bq "d" in
    show_requests server
      ~keys:
        [
          "datasetReference";
          "location";
          "labels";
          "defaultTableExpirationMs";
          "tableReference";
          "schema";
          "expirationTime";
        ];
    R.return ()

  let jobs server bq =
    pr "== %s: wait_job (two polls) and cancel_job" R.name;
    let gets = ref 0 in
    Fake_api.set_handler server (fun r ->
        match r.meth with
        | "POST" -> Fake_api.json {|{"kind":"bigquery#jobCancelResponse"}|}
        | _ ->
            incr gets;
            if !gets < 3 then Fake_api.json {|{"status":{"state":"RUNNING"}}|}
            else
              Fake_api.json
                {|{"status":{"state":"DONE","errorResult":{"reason":"stopped","message":"Job execution was cancelled"}}}|});
    let job : B.job_ref =
      { project = "p"; job_id = "x1"; location = Some "asia-northeast1" }
    in
    let* () = R.Bq.cancel_job bq job in
    let backoff =
      { G.Operation.initial = 0.01; multiplier = 1.; max_delay = 0.01 }
    in
    let* res = attempt (fun () -> R.Bq.wait_job ~backoff bq job) in
    (match res with
    | Ok _ -> pr "  done?"
    | Error e -> pr "  %s" (show_error e));
    show_requests server;
    pr "== %s: wait_job's deadline" R.name;
    Fake_api.set_handler server (fun _ ->
        Fake_api.json {|{"status":{"state":"PENDING"}}|});
    let* res =
      attempt (fun () -> R.Bq.wait_job ~backoff ~deadline:0.05 bq job)
    in
    (match res with
    | Error (G.Error (Operation_timeout { name; _ })) ->
        pr "  Operation_timeout %s" name
    | Ok _ -> pr "  done?"
    | Error e -> pr "  %s" (show_error e));
    Fake_api.clear server;
    R.return ()

  let main server =
    let bq =
      R.Bq.v ~project:"p" (R.client ~base_url:(Fake_api.base_url server))
    in
    let* () = fast server bq in
    let* () = slow server bq in
    let* () = cycle server bq in
    let* () = failing server bq in
    let* () = dry server bq in
    let* () = inserts server bq in
    let* () = load server bq in
    let* () = tables server bq in
    jobs server bq
end

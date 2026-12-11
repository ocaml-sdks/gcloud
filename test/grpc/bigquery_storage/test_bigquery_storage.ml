(* Gcloud_bigquery_storage's reader over a deterministic runner (Vrun: virtual
   clock, sockets in memory) and the gRPC client, against the BigQuery
   Storage Read API in memory (Fake_bigquery_storage) served by the fake
   gRPC server: the session's request and routing header, rows across
   blocks, resumption after each failure that may pass (the exact rows,
   none lost nor twice), failures that may not, backoff, several streams,
   back-pressure, leaving early, an expired session, SplitReadStream.
   Every wait is bounded in virtual time. *)

open Gcloud_grpc
module Fake = Gcloud_grpc_fake
module F = Fake_bigquery_storage
module Q = Gcloud_bigquery_storage
module B = Gcloud_bigquery
module G = Gcloud_runtime

module R = struct
  include Vrun

  type 'a scoped = 'a

  let scoped f = f ()
  let with_scope f = f ()
  let on_release () _ = ()
end

module C = Client.Make (Vrun)
module S = Q.Make (R) (C)

let checks = ref 0

let check name b =
  incr checks;
  if not b then failwith ("check failed: " ^ name)

(* {1 The table} *)

let avro_schema =
  {|{"type": "record", "name": "__root__", "fields": [
  {"name": "id", "type": "long"},
  {"name": "name", "type": ["null", "string"]}]}|}

let name_of id = if id mod 7 = 0 then None else Some (Printf.sprintf "r%d" id)

let encode_row id =
  Avro_enc.to_string (fun b ->
      Avro_enc.int b id;
      match name_of id with
      | None -> Avro_enc.null b
      | Some s -> Avro_enc.some b (fun b -> Avro_enc.string b s))

(* Stream [k]'s rows: ids k * 1000 + i. *)
let stream_rows k n = Array.init n (fun i -> encode_row ((k * 1000) + i))

let id_of (r : B.Row.t) =
  match B.Row.get r "id" with
  | Some (B.Value.Int64 i) -> Int64.to_int i
  | _ -> failwith "id"

let row_ok (r : B.Row.t) =
  let id = id_of r in
  B.Row.get r "name"
  = Some
      (match name_of id with
      | Some s -> B.Value.String s
      | None -> B.Value.Null)

(* {1 Setup} *)

let settings =
  {
    Q.default with
    backoff = { Q.default.backoff with jitter = 0. };
    max_receive = 4 * 1024 * 1024;
  }

let channel_config =
  {
    Client.default_config with
    keepalive = None;
    backoff = { Backoff.default_config with initial = 0.05; jitter = 0. };
  }

let servers : Fake.t list ref = ref []

let setup ?block_rows ?(streams = [ 95 ]) () =
  Vrun.reset ();
  servers := [];
  let clock =
    {
      F.now = Vrun.now;
      after = (fun d f -> ignore (Vrun.timer () d f : unit -> unit));
    }
  in
  let st =
    F.create ?block_rows clock ~avro_schema
      ~streams:(List.mapi stream_rows streams)
  in
  (Vrun.connector :=
     fun () ->
       let rec srv =
         lazy (Fake.create (fun s -> F.handle st (Lazy.force srv) s))
       in
       let s = Lazy.force srv in
       servers := !servers @ [ s ];
       s);
  st

let channel ?(config = channel_config) () =
  C.Channel.create ~config ~port:443 ~transport:Client.Plain ()
    "bigquerystorage.test"

let run ?(limit = 600.) p = Vrun.run ~limit p
let events = ref []
let on_event e = events := (Vrun.now (), e) :: !events

let session ?max_streams ch =
  run (S.create_session ?max_streams ch ~project:"p" ~dataset:"d" "t")

let all_rows ?(settings = settings) ?streams ch session =
  events := [];
  run
    (S.fold_rows ~settings ~on_event ?streams ch session
       (fun acc r -> Vrun.return (r :: acc))
       [])
  |> List.rev

let ids rows = List.map id_of rows
let range a n = List.init n (fun i -> a + i)
let code_of_exn = function G.Error e -> Status.code_of_error e | _ -> None

let fails_with code f =
  match f () with _ -> false | exception e -> code_of_exn e = Some code

let retries () =
  List.rev
    (List.filter_map
       (function
         | t, Q.Retry { status; offset; delay; _ } ->
             Some (t, status.code, offset, delay)
         | _ -> None)
       !events)

let approx a b = Float.abs (a -. b) < 0.011

(* {1 The session} *)

let test_session () =
  let st = setup ~streams:[ 10; 10; 10 ] () in
  let ch = channel () in
  let snapshot = Option.get (Ptime.of_float_s 1_700_000_000.5) in
  let s =
    run
      (S.create_session ~billing_project:"billing" ~selected_fields:[ "id" ]
         ~row_restriction:"id > 3" ~max_streams:2 ~min_streams:1
         ~snapshot_time:snapshot ch ~project:"p" ~dataset:"d" "t")
  in
  check "session name" (s.name = F.session_name);
  check "streams" (List.length s.streams = 2);
  check "format" (s.format = Q.Avro);
  check "schema"
    (match s.schema with
    | Some [ id; name ] ->
        id.name = "id" && id.type_ = Int64 && id.required && name.name = "name"
        && name.type_ = String && not name.required
    | _ -> false);
  check "expire time"
    (s.expire_time = Ptime.of_float_s (1_700_000_000. +. 21_600.));
  check "estimated rows" (s.estimated_row_count = 20);
  match F.sessions st with
  | [ (_, r, params) ] ->
      check "parent" (r.parent = "projects/billing");
      check "max streams" (r.max_stream_count = 2);
      check "min streams" (r.preferred_min_stream_count = 1);
      let rs = Option.get r.read_session in
      check "table" (rs.table = F.table);
      check "data format" (rs.data_format = AVRO);
      let o = Option.get rs.read_options in
      check "selected fields" (o.selected_fields = [ "id" ]);
      check "row restriction" (o.row_restriction = "id > 3");
      check "display names"
        (match o.output_format_serialization_options with
        | `Avro_serialization_options a -> a.enable_display_name_attribute
        | _ -> false);
      check "snapshot"
        (match rs.table_modifiers with
        | Some (Some ts) -> ts.seconds = 1_700_000_000 && ts.nanos = 500_000_000
        | _ -> false);
      check "routing header"
        (params = Some ("read_session.table=" ^ Percent.encode_param F.table))
  | _ -> check "one session" false

let test_session_errors () =
  let st = setup () in
  let ch = channel () in
  (* UNAVAILABLE twice: sent again twice. *)
  st.unary_failures <-
    [ (Code.Unavailable, "unavailable"); (Code.Unavailable, "unavailable") ];
  let t0 = Vrun.now () in
  let s = session ch in
  check "session after two failures" (s.name = F.session_name);
  check "three attempts" (List.length (F.sessions st) = 1);
  (* 0.1 s then 0.13 s, each ± 20 %. *)
  check "backoff" (Vrun.now () -. t0 >= 0.18 && Vrun.now () -. t0 < 0.3);
  (* A missing table: NOT_FOUND at once. *)
  check "missing table"
    (fails_with Code.Not_found (fun () ->
         run (S.create_session ch ~project:"p" ~dataset:"d" "missing")));
  check "not sent again" (List.length (F.sessions st) = 2);
  (* PERMISSION_DENIED is not sent again. *)
  st.unary_failures <- [ (Code.Permission_denied, "denied") ];
  check "denied" (fails_with Code.Permission_denied (fun () -> session ch))

(* {1 Rows} *)

let test_rows () =
  let st = setup ~streams:[ 95 ] () in
  let ch = channel () in
  let s = session ch in
  let rows = all_rows ch s in
  check "95 rows in order" (ids rows = range 0 95);
  check "values" (List.for_all row_ok rows);
  match F.reads st with
  | [ r ] ->
      check "offset 0" (r.offset = 0);
      check "10 blocks" (r.blocks = 10);
      check "routing header"
        (r.params = Some ("read_stream=" ^ Percent.encode_param r.stream))
  | _ -> check "one read" false

let test_blocks () =
  let _st = setup ~streams:[ 25 ] () in
  let ch = channel () in
  let s = session ch in
  let blocks =
    run (S.fold_blocks ~settings ch s (fun acc b -> Vrun.return (b :: acc)) [])
    |> List.rev
  in
  check "3 blocks"
    (List.map (fun (b : Q.block) -> (b.offset, b.row_count)) blocks
    = [ (0, 10); (10, 10); (20, 5) ]);
  check "progress"
    (match (List.hd blocks).progress with
    | Some (a, b) -> a = 0. && approx b 0.4
    | None -> false);
  (* The rows of each block, decoded alone. *)
  let avro = Result.get_ok (Q.Avro.of_schema avro_schema) in
  let rows =
    List.concat_map
      (fun (b : Q.block) ->
        match b.data with
        | `Avro d -> Result.get_ok (Q.Avro.decode ~rows:b.row_count avro d)
        | `Arrow _ -> [])
      blocks
  in
  check "rows" (ids rows = range 0 25)

(* {1 Resumption} *)

let retry_info d = [ G.Details.Retry_info d ]

let resumed name fault ~retried_code =
  let st = setup ~streams:[ 95 ] () in
  let ch = channel () in
  let s = session ch in
  st.faults <- [ (List.hd s.streams, 3, fault) ];
  let rows = all_rows ch s in
  check (name ^ ": every row once, in order") (ids rows = range 0 95);
  check (name ^ ": values") (List.for_all row_ok rows);
  let reads = F.reads st in
  check (name ^ ": two calls") (List.length reads = 2);
  let second = List.nth reads 1 in
  check
    (name ^ ": resumed at the rows received")
    (second.offset mod 10 = 0 && second.offset <= 30);
  match retries () with
  | [ (_, code, offset, _) ] ->
      check (name ^ ": retry event")
        (code = retried_code && offset = second.offset)
  | _ -> check (name ^ ": one retry") false

let test_resumption () =
  let status c m = F.Status (c, m, []) in
  resumed "UNAVAILABLE"
    (status Code.Unavailable "unavailable")
    ~retried_code:Code.Unavailable;
  resumed "UNKNOWN" (status Code.Unknown "transport") ~retried_code:Code.Unknown;
  resumed "INTERNAL RST_STREAM"
    (status Code.Internal "Received RST_STREAM with error code 2")
    ~retried_code:Code.Internal;
  resumed "INTERNAL EOS"
    (status Code.Internal "Received unexpected EOS on DATA frame from server")
    ~retried_code:Code.Internal;
  resumed "RESOURCE_EXHAUSTED with RetryInfo"
    (F.Status (Code.Resource_exhausted, "throttled", retry_info 1.5))
    ~retried_code:Code.Resource_exhausted;
  resumed "GOAWAY" F.Goaway ~retried_code:Code.Unavailable;
  resumed "connection lost" F.Close ~retried_code:Code.Unavailable;
  resumed "RST_STREAM INTERNAL_ERROR" (F.Reset 2) ~retried_code:Code.Internal;
  resumed "RST_STREAM NO_ERROR" (F.Reset 0) ~retried_code:Code.Internal

(* The exact offsets after a status: the rows of the blocks sent. *)
let test_offsets () =
  let st = setup ~streams:[ 95 ] () in
  let ch = channel () in
  let s = session ch in
  let name = List.hd s.streams in
  st.faults <-
    [
      (name, 3, F.Status (Code.Unavailable, "a", []));
      (name, 2, F.Status (Code.Unavailable, "b", []));
      (name, 0, F.Status (Code.Unavailable, "c", []));
    ];
  let rows = all_rows ch s in
  check "rows" (ids rows = range 0 95);
  check "offsets"
    (List.map (fun (r : F.read) -> r.offset) (F.reads st) = [ 0; 30; 50; 50 ])

let test_not_retried () =
  List.iter
    (fun (code, message, details) ->
      let name = Code.to_string code ^ " " ^ message in
      let st = setup ~streams:[ 95 ] () in
      let ch = channel () in
      let s = session ch in
      st.faults <- [ (List.hd s.streams, 2, F.Status (code, message, details)) ];
      check (name ^ ": fails") (fails_with code (fun () -> all_rows ch s));
      check (name ^ ": one call") (List.length (F.reads st) = 1))
    [
      (Code.Not_found, "not found", []);
      (Code.Permission_denied, "denied", []);
      (Code.Invalid_argument, "bad", []);
      (Code.Failed_precondition, "precondition", []);
      (Code.Resource_exhausted, "no RetryInfo", []);
      (Code.Internal, "something else", []);
      (Code.Deadline_exceeded, "deadline", []);
      (Code.Aborted, "aborted", []);
    ]

(* What a user sees once the session has expired (6 hours at least): the
   server's status, not retried. *)
let test_expired () =
  let st = setup ~streams:[ 95 ] () in
  let ch = channel () in
  let s = session ch in
  st.faults <-
    [
      ( List.hd s.streams,
        0,
        F.Status
          ( Code.Failed_precondition,
            "there was an error operating on \
             'projects/p/locations/us/sessions/s1/streams/st0': session \
             expired at 2023-11-15T04:13:20+00:00",
            [] ) );
    ];
  match all_rows ch s with
  | _ -> check "expired: fails" false
  | exception G.Error (Api e) ->
      check "expired: FAILED_PRECONDITION"
        (e.status = Some "FAILED_PRECONDITION");
      check "expired: message"
        (String.length e.message > 0
        && Option.is_some (String.index_opt e.message 'x'))
  | exception _ -> check "expired: an API error" false

(* {1 Backoff} *)

let test_backoff () =
  let st = setup ~streams:[ 95 ] () in
  let ch = channel () in
  let s = session ch in
  let name = List.hd s.streams in
  st.faults <-
    List.init 4 (fun _ -> (name, 0, F.Status (Code.Unavailable, "u", [])));
  let rows = all_rows ch s in
  check "rows" (ids rows = range 0 95);
  let delays = List.map (fun (_, _, _, d) -> d) (retries ()) in
  check "delays" (List.for_all2 approx delays [ 0.1; 0.13; 0.169; 0.2197 ]);
  let times = List.map (fun (r : F.read) -> r.time) (F.reads st) in
  let gaps =
    List.map2 ( -. ) (List.tl times)
      (List.filteri (fun i _ -> i < List.length times - 1) times)
  in
  check "calls after the delays"
    (List.for_all2 (fun g d -> g >= d -. 0.001 && g < d +. 0.05) gaps delays);
  (* RetryInfo's delay, as the server says. *)
  let st = setup ~streams:[ 95 ] () in
  let ch = channel () in
  let s = session ch in
  st.faults <-
    [
      ( List.hd s.streams,
        1,
        F.Status (Code.Resource_exhausted, "slow down", retry_info 2.5) );
    ];
  let _ = all_rows ch s in
  check "RetryInfo"
    (match retries () with [ (_, _, 10, d) ] -> approx d 2.5 | _ -> false);
  (* Failures with no row in between, for [retry_for]: then the failure. *)
  let st = setup ~streams:[ 95 ] () in
  let ch = channel () in
  let s = session ch in
  st.faults <-
    List.init 100 (fun _ ->
        (List.hd s.streams, 0, F.Status (Code.Unavailable, "u", [])));
  let t0 = Vrun.now () in
  check "retry_for: fails"
    (fails_with Code.Unavailable (fun () ->
         all_rows ~settings:{ settings with retry_for = 2. } ch s));
  let took = Vrun.now () -. t0 in
  check "retry_for: about 2 s" (took >= 2. && took < 3.);
  (* A row received starts the count again. *)
  let st = setup ~streams:[ 95 ] () in
  let ch = channel () in
  let s = session ch in
  let name = List.hd s.streams in
  st.faults <-
    List.concat
      (List.init 9 (fun _ ->
           [
             (name, 1, F.Status (Code.Unavailable, "u", []));
             (name, 0, F.Status (Code.Unavailable, "u", []));
           ]));
  let rows = all_rows ~settings:{ settings with retry_for = 0.5 } ch s in
  check "progress resets retry_for" (ids rows = range 0 95)

(* {1 Several streams} *)

let test_streams () =
  let st = setup ~streams:[ 45; 0; 33; 71 ] () in
  let ch = channel () in
  let s = session ch in
  check "4 streams" (List.length s.streams = 4);
  st.faults <-
    [
      (List.nth s.streams 2, 1, F.Status (Code.Unavailable, "u", []));
      (List.nth s.streams 3, 4, F.Close);
    ];
  let rows = all_rows ch s in
  let of_stream k =
    List.filter_map
      (fun r ->
        let id = id_of r in
        if id / 1000 = k then Some (id mod 1000) else None)
      rows
  in
  check "stream 0" (of_stream 0 = range 0 45);
  check "stream 1" (of_stream 1 = []);
  check "stream 2" (of_stream 2 = range 0 33);
  check "stream 3" (of_stream 3 = range 0 71);
  check "all" (List.length rows = 45 + 33 + 71);
  (* Blocks interleaved: the streams in turn, not one after the other. *)
  let streams = List.map (fun r -> id_of r / 1000) rows in
  let rec changes = function
    | a :: (b :: _ as l) -> (if a <> b then 1 else 0) + changes l
    | _ -> 0
  in
  check "interleaved" (changes streams > 3);
  (* Some streams only. *)
  let rows = all_rows ~streams:[ 2 ] ch s in
  check "stream 2 alone" (List.map (fun r -> id_of r mod 1000) rows = range 0 33)

(* {1 Back-pressure} *)

let test_back_pressure () =
  (* Blocks of about 10 KB, a window of 64 KiB: the server holds back what
     the reader has not taken. *)
  let st = setup ~block_rows:1000 ~streams:[ 20_000 ] () in
  let config =
    {
      channel_config with
      connection = { channel_config.connection with window = 65535 };
    }
  in
  let ch = channel ~config () in
  let s = session ch in
  let r = S.Reader.create ~settings ch s in
  let first = run (S.Reader.next r) in
  check "a block" (Option.is_some first);
  Vrun.settle ~until:(Vrun.now () +. 5.) ();
  let read = List.hd (F.reads st) in
  let written = Fake.Stream.written read.fs
  and unsent = Fake.Stream.unsent read.fs in
  let block = (11 * 1000) + 100 in
  check "held back" (unsent > 50_000);
  (* The block taken, one in the slot, one queued, one partial, and the
     window. *)
  check "bounded" (written <= (4 * block) + 65535);
  let rec drain n =
    match run (S.Reader.next r) with
    | Some b -> drain (n + b.row_count)
    | None -> n
  in
  check "every row" (drain (Option.get first).row_count = 20_000);
  check "offset" (S.Reader.offset r 0 = 20_000);
  let stats = S.Reader.stats r in
  check "stats" (stats.rows = 20_000 && stats.responses = 20 && stats.calls = 1)

(* {1 Leaving early} *)

let test_leave () =
  let st = setup ~streams:[ 950; 950 ] () in
  let ch = channel () in
  let s = session ch in
  (* The calls still open: the server sends 5 blocks, then waits. *)
  st.faults <- List.map (fun n -> (n, 5, F.Stall)) s.streams;
  let seen = ref 0 in
  (match
     run
       (S.fold_rows ~settings ch s
          (fun () _ ->
            incr seen;
            if !seen = 15 then Vrun.fail Exit else Vrun.return ())
          ())
   with
  | () -> check "left: raised" false
  | exception Exit -> ());
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  check "left: 15 rows" (!seen = 15);
  let reads = F.reads st in
  check "left: two calls" (List.length reads = 2);
  check "left: calls reset"
    (List.for_all
       (fun (r : F.read) ->
         List.mem (Fake.Stream.id r.fs, 8) (Fake.resets r.server))
       reads);
  (* Reader.close on a stalled stream: [next] then ends. *)
  let st = setup ~streams:[ 95 ] () in
  let ch = channel () in
  let s = session ch in
  st.faults <- [ (List.hd s.streams, 2, F.Stall) ];
  let r = S.Reader.create ~settings ch s in
  let b1 = run (S.Reader.next r) and b2 = run (S.Reader.next r) in
  check "stalled: two blocks" (Option.is_some b1 && Option.is_some b2);
  let pending = S.Reader.next r in
  Vrun.settle ~until:(Vrun.now () +. 10.) ();
  check "stalled: waiting" (not (Vrun.is_done pending));
  S.Reader.close r;
  check "closed: next ends" (run pending = None);
  check "closed: then None" (run (S.Reader.next r) = None);
  Vrun.settle ~until:(Vrun.now () +. 1.) ();
  let read = List.hd (F.reads st) in
  check "closed: reset"
    (List.mem (Fake.Stream.id read.fs, 8) (Fake.resets read.server))

(* {1 Resuming a reader at an offset; SplitReadStream} *)

let test_offsets_given () =
  let st = setup ~streams:[ 95 ] () in
  let ch = channel () in
  let s = session ch in
  let r = S.Reader.create ~settings ~offsets:[ (0, 42) ] ch s in
  let b = Option.get (run (S.Reader.next r)) in
  check "from 42" (b.offset = 42 && (List.hd (F.reads st)).offset = 42);
  S.Reader.close r

let test_split () =
  let st = setup ~streams:[ 40 ] () in
  let ch = channel () in
  let s = session ch in
  let name = List.hd s.streams in
  match run (S.split_stream ~fraction:0.25 ch name) with
  | Some (p, q) ->
      check "split names" (p = name ^ "-p" && q = name ^ "-r");
      (match st.splits with
      | [ (_, r, params) ] ->
          check "split request" (r.name = name && r.fraction = 0.25);
          check "split routing"
            (params = Some ("name=" ^ Percent.encode_param name))
      | _ -> check "one split" false);
      check "no split of a short stream"
        (run
           (S.split_stream ch "projects/p/locations/us/sessions/s1/streams/none")
        = None)
  | None -> check "split" false

(* {1 Malformed responses} *)

let test_malformed () =
  let st = setup ~streams:[ 30 ] () in
  let ch = channel () in
  let s = session ch in
  (* Rows that do not decode: an error of the fold, the call cancelled. *)
  st.streams <- [ (List.hd s.streams, [| "\xff\xff"; "\x02" |]) ];
  (match all_rows ch s with
  | _ -> check "malformed: fails" false
  | exception G.Error (Other _) -> ()
  | exception e -> check ("malformed: " ^ Printexc.to_string e) false);
  check "malformed: not retried" (List.length (F.reads st) = 1)

let () =
  test_session ();
  test_session_errors ();
  test_rows ();
  test_blocks ();
  test_resumption ();
  test_offsets ();
  test_not_retried ();
  test_expired ();
  test_backoff ();
  test_streams ();
  test_back_pressure ();
  test_leave ();
  test_offsets_given ();
  test_split ();
  test_malformed ();
  Printf.printf "bigquery storage: %d checks passed\n" !checks

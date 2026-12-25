(* Gcloud_firestore without I/O: values through the API's JSON and back,
   field paths printed and parsed back, ids checked against the rules,
   writes and queries as sent, decoders' errors. Random cases from a fixed
   LCG seed (bounded counts and depths). *)

module Fs = Gcloud_firestore
module V1 = Gcloud_firestore_v1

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
let db = Fs.database "p"
let fp = Fs.Field_path.of_string

(* Values *)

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

let random_bytes () = String.init (rand 6) (fun _ -> Char.chr (rand 256))

let random_float () =
  pick
    [|
      0.;
      -0.5;
      1e300;
      -1e-300;
      nan;
      infinity;
      neg_infinity;
      float (rand 1000) /. 7.;
      4503599627370497.;
    |]

let random_time () =
  Option.get
    (Ptime.of_float_s
       (float (rand 2_000_000_000) +. (float (rand 1_000_000) /. 1e6)))
  |> Ptime.truncate ~frac_s:6

let rec random_value depth : Fs.value =
  match rand (if depth = 0 then 10 else 12) with
  | 0 -> Null
  | 1 -> Bool (rand 2 = 0)
  | 2 ->
      Int
        (pick
           [|
             0L; -1L; Int64.max_int; Int64.min_int; Int64.of_int (rand 100000);
           |])
  | 3 -> Double (random_float ())
  | 4 -> Timestamp (random_time ())
  | 5 -> String (random_string ())
  | 6 -> Bytes (random_bytes ())
  | 7 ->
      Reference
        (Fs.doc_of_path db
           (pick [| "a/b"; "a/b/c/d"; "x y/pl+us"; "\xc3\xa9/x:commit" |]))
  | 8 ->
      Geo_point
        {
          latitude = float (rand 180) -. 90.;
          longitude = float (rand 360) -. 180.;
        }
  | 9 -> Vector (List.init (rand 4) (fun _ -> float (rand 100) /. 4.))
  | 10 ->
      (* Arrays do not hold arrays directly. *)
      Array
        (List.init (rand 4) (fun _ ->
             match random_value (depth - 1) with Array _ -> Fs.Null | v -> v))
  | _ ->
      let keys =
        List.sort_uniq compare (List.init (rand 4) (fun _ -> random_string ()))
      in
      Map (List.map (fun k -> (k, random_value (depth - 1))) keys)

let round_trip v =
  let json = encode V1.Value.jsont (Fs.value_to_raw v) in
  match decode V1.Value.jsont json with
  | Error e -> Error ("decode: " ^ e)
  | Ok raw -> (
      match Fs.value_of_raw raw with
      | Error e -> Error e
      | Ok w ->
          if Fs.equal_value v w then Ok json else Error ("differs: " ^ json))

let () =
  pr "== values as sent";
  List.iter
    (fun v ->
      pr "%s" (match round_trip v with Ok j -> j | Error e -> "FAILED " ^ e))
    [
      Fs.Double nan;
      Double infinity;
      Double neg_infinity;
      Double (-0.);
      Int Int64.min_int;
      Bytes "\x00\xff";
      String "\xc3\xa9";
      Timestamp (Option.get (Ptime.of_float_s 1.5));
      Vector [ 1.; 0.5 ];
      Reference (Fs.doc_of_path db "a/b");
      Geo_point { latitude = 1.; longitude = 2. };
      Map [ ("b", Null); ("a", Array []) ];
    ];
  let t =
    Option.get
      (Ptime.add_span
         (Option.get (Ptime.of_float_s 1.7e9))
         (Ptime.Span.v (0, 123_456_789_000L)))
  in
  pr "a timestamp's nanoseconds, truncated: %s"
    (encode V1.Value.jsont (Fs.value_to_raw (Timestamp t)));
  let ok = ref 0 and failed = ref 0 in
  for _ = 1 to 2000 do
    let v = random_value 3 in
    match round_trip v with
    | Ok _ -> incr ok
    | Error e ->
        incr failed;
        if !failed <= 5 then
          pr "FAILED %s: %s" (Format.asprintf "%a" Fs.pp_value v) e
  done;
  pr "random values: %d round trips, %d failures" !ok !failed;
  (match Fs.value_to_raw (Map [ ("a", Null); ("a", Null) ]) with
  | _ -> pr "duplicate key: accepted"
  | exception Invalid_argument m -> pr "duplicate key: %s" m);
  let of_json s =
    match decode V1.Value.jsont s with
    | Error e -> "decode: " ^ e
    | Ok raw -> (
        match Fs.value_of_raw raw with
        | Ok v -> Format.asprintf "%a" Fs.pp_value v
        | Error e -> "error: " ^ e)
  in
  pr "%s" (of_json {|{"referenceValue":"not/a/name"}|});
  pr "%s" (of_json {|{"fieldReferenceValue":"a"}|});
  pr "%s" (of_json {|{}|});
  pr "%s"
    (of_json
       {|{"mapValue":{"fields":{"__type__":{"stringValue":"__vector__"},"value":{"arrayValue":{"values":[{"doubleValue":1},{"integerValue":"2"}]}}}}}|});
  pr "%s" (of_json {|{"integerValue":"9223372036854775807"}|})

(* Field paths *)

let () =
  pr "== field paths";
  List.iter
    (fun names ->
      let p = Fs.Field_path.v names in
      let s = Fs.Field_path.to_string p in
      pr "%s -> %s" s
        (match Fs.Field_path.parse s with
        | Ok q when Fs.Field_path.equal p q -> "same"
        | Ok _ -> "DIFFERENT"
        | Error m -> m))
    [
      [ "a" ];
      [ "a"; "b_1" ];
      [ "1a" ];
      [ "a.b" ];
      [ "a`b" ];
      [ "a\\b" ];
      [ "sp ace"; "x" ];
      [ "\xc3\xa9" ];
      [ "__name__" ];
      [ "`" ];
    ];
  List.iter
    (fun s ->
      pr "%S: %s" s
        (match Fs.Field_path.parse s with
        | Ok p -> String.concat " / " (Fs.Field_path.names p)
        | Error m -> m))
    [
      "a.b.c";
      "`a.b`.c";
      "`a\\`b`";
      "a..b";
      "a.";
      ".a";
      "a b";
      "`a";
      "``";
      "`a`b";
      "";
      "a\\b";
      "_x9";
    ];
  let ok = ref 0 and failed = ref 0 in
  for _ = 1 to 2000 do
    let names =
      List.init
        (1 + rand 3)
        (fun _ ->
          let s = random_string () in
          if s = "" then "x" else s)
    in
    let p = Fs.Field_path.v names in
    match Fs.Field_path.parse (Fs.Field_path.to_string p) with
    | Ok q when Fs.Field_path.names q = names -> incr ok
    | _ ->
        incr failed;
        if !failed <= 5 then pr "FAILED %s" (Fs.Field_path.to_string p)
  done;
  pr "random paths: %d round trips, %d failures" !ok !failed;
  List.iter
    (fun names ->
      pr "v [%s]: %s"
        (String.concat "; "
           (List.map
              (fun n ->
                if String.length n > 10 then
                  Printf.sprintf "%S (%d bytes)" (String.sub n 0 10)
                    (String.length n)
                else Printf.sprintf "%S" n)
              names))
        (match Fs.Field_path.v names with
        | _ -> "ok"
        | exception Invalid_argument m -> m))
    [ []; [ "" ]; [ "\xff" ]; [ String.make 1501 'a' ] ]

(* Ids and names *)

let () =
  pr "== ids";
  List.iter
    (fun id ->
      pr "%S: %s"
        (if String.length id > 20 then String.sub id 0 20 ^ "..." else id)
        (match Fs.check_id id with
        | () -> "ok"
        | exception Invalid_argument m ->
            let m =
              if String.length m > 90 then String.sub m 0 90 ^ "..." else m
            in
            m))
    [
      "alice";
      "";
      "a/b";
      ".";
      "..";
      "...";
      "__x__";
      "__x";
      "_x_";
      "x__";
      "\xff";
      String.make 1500 'a';
      String.make 1501 'a';
      "pl+us";
      "x:commit";
    ];
  (* Random strings against the rules, written again here. *)
  let rule s =
    s <> ""
    && String.length s <= 1500
    && String.is_valid_utf_8 s
    && (not (String.contains s '/'))
    && s <> "." && s <> ".."
    && not
         (String.length s >= 4
         && String.starts_with ~prefix:"__" s
         && String.ends_with ~suffix:"__" s)
  in
  let agree = ref 0 and disagree = ref 0 in
  for _ = 1 to 5000 do
    let s =
      String.concat ""
        (List.init (rand 7) (fun _ ->
             pick [| "_"; "_"; "."; "/"; "a"; "\xc3\xa9"; "\xc3"; "\xff"; " " |]))
    in
    let ok =
      match Fs.check_id s with
      | () -> true
      | exception Invalid_argument _ -> false
    in
    if ok = rule s then incr agree
    else (
      incr disagree;
      if !disagree <= 5 then pr "DISAGREE %S" s)
  done;
  pr "random ids: %d agree with the rules, %d disagree" !agree !disagree;
  let users = Fs.collection db "users" in
  let d = Fs.doc (Fs.subcollection (Fs.doc users "a") "posts") "p" in
  pr "%s" (Fs.doc_name d);
  (match Fs.doc_of_name (Fs.doc_name d) with
  | Ok d' -> pr "doc_of_name: equal %b" (Fs.equal_doc d d')
  | Error m -> pr "doc_of_name: %s" m);
  List.iter
    (fun n ->
      pr "%s: %s" n
        (match Fs.doc_of_name n with
        | Ok d -> "ok " ^ Fs.doc_path d
        | Error m -> m))
    [
      "projects/p/databases/(default)/documents/a/__id7__";
      "projects/p/databases/(default)/documents/a";
      "projects/p/databases/(default)/documents";
      "projects/p/databases/x/documents/a/b";
      "projects/p/databases/db1/documents/a//b";
      "nope";
    ];
  List.iter
    (fun (what, f) ->
      pr "%s: %s" what
        (match f () with () -> "ok" | exception Invalid_argument m -> m))
    [
      ("collection a/b", fun () -> ignore (Fs.collection db "a/b"));
      ("doc_of_path a", fun () -> ignore (Fs.doc_of_path db "a"));
      ("database \"\"", fun () -> ignore (Fs.database ""));
      ( "database ~database:\"ab\"",
        fun () -> ignore (Fs.database ~database:"ab" "p") );
      ( "database ~database:\"orders-1\"",
        fun () -> ignore (Fs.database ~database:"orders-1" "p") );
      ( "database ~database:\"orders-\"",
        fun () -> ignore (Fs.database ~database:"orders-" "p") );
    ];
  pr "parent_doc of users: %s; of posts: %s"
    (match Fs.parent_doc users with None -> "none" | Some d -> Fs.doc_path d)
    (match Fs.parent_doc (Fs.parent d) with
    | None -> "none"
    | Some d -> Fs.doc_path d)

(* Writes and queries, as sent *)

let () =
  pr "== writes as sent";
  let d = Fs.doc (Fs.collection db "c") "d" in
  let show w = pr "%s" (encode V1.Write.jsont (Fs.Write.to_raw w)) in
  show
    (Fs.Write.create
       ~transforms:[ (fp "t", Server_timestamp) ]
       d
       [ ("a", Fs.int 1) ]);
  show
    (Fs.Write.set ~merge:All d
       [ ("a", Fs.int 1); ("m", Map [ ("x", Null); ("e", Map []) ]) ]);
  show
    (Fs.Write.set
       ~merge:(Fields [ fp "m.x"; fp "z" ])
       d
       [ ("a", Fs.int 1); ("m", Map [ ("x", Null); ("y", Null) ]) ]);
  show
    (Fs.Write.update d
       [
         (fp "m.x", Set (Bool true));
         (fp "`a.b`", Delete);
         (fp "n", Transform (Increment (Double 1.5)));
         (fp "l", Transform (Array_union [ Fs.int 1 ]));
       ]);
  show
    (Fs.Write.delete
       ~precondition:(Update_time (Option.get (Ptime.of_float_s 1.5)))
       d);
  List.iter
    (fun (what, f) ->
      pr "%s: %s" what
        (match f () with _ -> "ok" | exception Invalid_argument m -> m))
    [
      ("update []", fun () -> Fs.Write.update d []);
      ( "update a, a.b",
        fun () -> Fs.Write.update d [ (fp "a", Delete); (fp "a.b", Delete) ] );
      ( "update a, a",
        fun () -> Fs.Write.update d [ (fp "a", Delete); (fp "a", Delete) ] );
      ( "set, a duplicate key",
        fun () -> Fs.Write.set d [ ("a", Null); ("a", Null) ] );
      ( "merge a, a.b",
        fun () -> Fs.Write.set ~merge:(Fields [ fp "a"; fp "a.b" ]) d [] );
    ];
  pr "== queries as sent";
  let users = Fs.collection db "users" in
  let show q =
    pr "%s"
      (match Fs.Query.to_raw q with
      | sq -> encode V1.Structured_query.jsont sq
      | exception Invalid_argument m -> m)
  in
  let q = Fs.Query.collection users in
  show
    Fs.Query.(
      q
      |> where (Fs.Filter.eq (fp "a") Null)
      |> where (Fs.Filter.ne (fp "b") (Double nan))
      |> where (Fs.Filter.eq (fp "c") (Fs.int 1)));
  show
    Fs.Query.(
      q
      |> order_by (fp "age")
      |> order_by ~direction:Descending (fp "name")
      |> start_at [ Fs.int 1 ]
      |> end_before [ Fs.int 9; String "z" ]
      |> limit_to_last 2);
  show Fs.Query.(q |> limit_to_last 2);
  let doc : Fs.document =
    {
      doc = Fs.doc users "u1";
      fields = [ ("age", Fs.int 30); ("name", String "n") ];
      create_time = None;
      update_time = None;
    }
  in
  show
    Fs.Query.(
      q
      |> where (Fs.Filter.gt (fp "age") (Fs.int 3))
      |> start_after_document doc);
  show
    Fs.Query.(
      q |> order_by ~direction:Descending (fp "name") |> end_at_document doc);
  show Fs.Query.(q |> order_by (fp "missing") |> start_after_document doc);
  show
    (Fs.Query.collection_group ~parent:(Fs.doc users "u1") db "posts"
    |> Fs.Query.select [] |> Fs.Query.offset 3);
  pr "parent: %s"
    (Fs.Query.parent
       (Fs.Query.collection_group ~parent:(Fs.doc users "u1") db "posts"))

(* Decoders *)

let () =
  pr "== decoders";
  let dec =
    Fs.Decode.(
      let+ name = field "name" string
      and+ lines = field "address" (record (field "lines" (list string)))
      and+ n = field_opt "n" int in
      (name, lines, n))
  in
  let run fields =
    pr "%s"
      (match Fs.Decode.fields dec fields with
      | Ok (name, lines, n) ->
          Printf.sprintf "ok %s [%s] %s" name (String.concat "; " lines)
            (match n with Some n -> string_of_int n | None -> "-")
      | Error m -> m)
  in
  run
    [
      ("name", String "a");
      ("address", Map [ ("lines", Array [ String "x" ]) ]);
      ("n", Null);
    ];
  run
    [
      ("name", String "a");
      ("address", Map [ ("lines", Array [ String "x"; String "y"; Fs.int 42 ]) ]);
    ];
  run [ ("address", Map []) ];
  run
    [
      ("name", String "a");
      ("address", Map [ ("lines", Array []) ]);
      ("n", Int Int64.max_int);
    ];
  pr "%s"
    (match
       Fs.Decode.value
         Fs.Decode.(entries (option float))
         (Map [ ("a", Fs.int 1); ("b", Null); ("c", Double 0.5) ])
     with
    | Ok l ->
        String.concat ", "
          (List.map
             (fun (k, v) ->
               k ^ "="
               ^ match v with Some f -> string_of_float f | None -> "-")
             l)
    | Error m -> m);
  pr "%s"
    (match
       Fs.Decode.value
         (Fs.Decode.custom "an even integer" (function
           | Int i when Int64.rem i 2L = 0L -> Some i
           | _ -> None))
         (Fs.int 3)
     with
    | Ok _ -> "ok"
    | Error m -> m)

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
  let module L = Fs.Make (Virtual) in
  let c = { Virtual.now = 0.; log = [] } in
  (match
     L.run_transaction { s = c; timeout = None; retry = None } db (fun _ ->
         failwith "the body fails")
   with
  | _ -> ()
  | exception e -> pr "run_transaction: %s" (Printexc.to_string e));
  List.iter (pr "  %s") (List.rev c.log);
  pr "  the failure after %.0f s" c.now

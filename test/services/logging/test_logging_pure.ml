(* Gcloud_logging's pure part: the batching policy with an injected clock,
   the structured stdout format (exact output), entries to and from the
   API's form, log names. *)

module L = Gcloud_logging
module V2 = Gcloud_logging_v2

let pr fmt = Printf.printf (fmt ^^ "\n%!")

let json codec v =
  match Jsont_bytesrw.encode_string codec v with Ok s -> s | Error e -> e

let batch () =
  pr "== Batch: thresholds, with an injected clock";
  let config =
    {
      L.Batch.max_count = 3;
      max_bytes = 100;
      delay = 2.;
      max_buffered_bytes = 250;
    }
  in
  let b = L.Batch.create config in
  let show what r =
    pr "  %-34s %s" what
      (match r with
      | None -> "nothing due"
      | Some l -> "batch [" ^ String.concat ";" l ^ "]")
  in
  let add now size x =
    pr "  add %s (%d bytes) at %g: %b" x size now (L.Batch.add b ~now ~size x)
  in
  add 0. 10 "a";
  add 0.5 10 "b";
  show "take at 1 (2 entries, 20 bytes)" (L.Batch.take b ~now:1.);
  pr "  due: %s"
    (match L.Batch.due b with Some d -> string_of_float d | None -> "-");
  show "take at 2 (delay of a)" (L.Batch.take b ~now:2.);
  add 3. 10 "c";
  add 3. 10 "d";
  add 3. 10 "e";
  add 3. 10 "f";
  show "take at 3 (count 3 reached)" (L.Batch.take b ~now:3.);
  show "take at 3 (1 left)" (L.Batch.take b ~now:3.);
  show "take at 3, forced" (L.Batch.take ~force:true b ~now:3.);
  pr "  buffered (in flight) %d bytes" (L.Batch.buffered_bytes b);
  add 4. 60 "big1";
  add 4. 60 "big2";
  show "take at 4 (bytes 120 >= 100)" (L.Batch.take b ~now:4.);
  pr "  buffered %d bytes, waiting %d" (L.Batch.buffered_bytes b)
    (L.Batch.waiting b);
  add 4. 60 "big3";
  add 4. 60 "nope (250 bytes at most)";
  pr "  the batches done with";
  (* sent takes the very lists take gave: keep them. *)
  let b2 = L.Batch.create config in
  let l1 =
    Option.get
      (ignore (L.Batch.add b2 ~now:0. ~size:200 "x");
       L.Batch.take ~force:true b2 ~now:0.)
  in
  pr "  b2: %b while 200 in flight" (L.Batch.add b2 ~now:0. ~size:100 "y");
  L.Batch.sent b2 l1;
  pr "  b2: %b once sent" (L.Batch.add b2 ~now:0. ~size:100 "y");
  let b3 = L.Batch.create config in
  pr "  an entry larger than the buffer, alone: %b"
    (L.Batch.add b3 ~now:0. ~size:1000 "huge");
  pr "  then another: %b" (L.Batch.add b3 ~now:0. ~size:1 "small");
  show "take (the huge one alone)" (L.Batch.take b3 ~now:0.)

let ts =
  Result.get_ok (Gcloud_runtime.date_time_of_string "2026-12-03T10:11:12.345Z")

let structured () =
  pr "== Structured lines";
  let e1 = L.Entry.text ~severity:Warning "disk \"almost\" full\n" in
  pr "%s" (L.Structured.to_string e1);
  let e2 =
    L.Entry.make ~severity:Error
      ~labels:[ ("env", "prod"); ("team", "a") ]
      ~timestamp:ts ~trace:"0123456789abcdef0123456789abcdef"
      ~span_id:"0011223344556677" ~trace_sampled:true
      ~source_location:{ file = "main.ml"; line = 42; function_ = "Main.run" }
      ~insert_id:"id-1"
      ~http_request:
        (V2.Http_request.make ~request_method:"GET" ~request_url:"https://x/y"
           ~status:500
           ~latency:(Ptime.Span.of_float_s 0.25 |> Option.get)
           ())
      (Json
         [
           ("message", Jsont.Json.string "failed"); ("count", Jsont.Json.int 3);
         ])
  in
  pr "%s" (L.Structured.to_string ~project:"my-project" e2);
  pr "%s"
    (L.Structured.to_string ~project:"my-project"
       (L.Entry.make ~trace:"projects/other/traces/abc" No_payload));
  let out = Filename.temp_file "structured" ".txt" in
  let oc = open_out out in
  L.Structured.print ~out:oc (L.Entry.text ~severity:Debug "one");
  L.Structured.print ~out:oc (L.Entry.text "two");
  close_out oc;
  pr "%s" (In_channel.with_open_bin out In_channel.input_all);
  Sys.remove out

let entries () =
  pr "== Entries, as the API has them";
  let e =
    L.Entry.make ~log_name:"projects/p/logs/app" ~severity:Notice
      ~labels:[ ("k", "v") ]
      ~timestamp:ts ~insert_id:"i"
      ~resource:(L.Resource.global ~project:"p")
      (Json [ ("b", Jsont.Json.bool true); ("a", Jsont.Json.int 1) ])
  in
  let raw = L.Entry.to_raw e in
  let s = json V2.Log_entry.jsont raw in
  pr "  %s" s;
  let back = L.Entry.of_raw raw in
  pr "  read back: severity %s, payload members %s, message %s"
    (L.Severity.to_string back.severity)
    (match back.payload with
    | Json l -> String.concat "," (List.map fst l)
    | _ -> "?")
    (Option.value (L.Entry.message back) ~default:"none");
  let r =
    Result.get_ok
      (Jsont_bytesrw.decode_string V2.Log_entry.jsont
         {|{"logName":"projects/p/logs/x","textPayload":"hi","severity":"FANCY","receiveTimestamp":"2026-12-03T10:00:00Z","resource":{"type":"global"}}|})
  in
  let e = L.Entry.of_raw r in
  pr "  unknown severity read as %s, text %s, receiveTimestamp kept: %b"
    (L.Severity.to_string e.severity)
    (Option.value (L.Entry.message e) ~default:"")
    (match e.raw with Some r -> r.receive_timestamp <> None | None -> false);
  pr "  log_name: %s" (L.log_name ~project:"p" "a/b c");
  let op =
    V2.Projects.Logs.delete ~log_name:(L.log_name ~project:"p" "a/b") ()
  in
  pr "  logs.delete of a/b sends the path %s (the name's %%2F as %%252F)"
    op.path;
  let op =
    V2.Projects.Logs.delete
      ~log_name:(L.log_name ~project:"p" "gcloud-ocaml-check-x")
      ()
  in
  pr "  logs.delete of a plain id: %s" op.path;
  pr "  severities in order: %s"
    (String.concat " < "
       (List.map L.Severity.to_string
          (List.sort L.Severity.compare
             L.Severity.
               [
                 Emergency;
                 Debug;
                 Default;
                 Error;
                 Info;
                 Alert;
                 Notice;
                 Warning;
                 Critical;
               ])))

(* Invalid UTF-8 (review 2, finding 4): U+FFFD for each invalid sequence,
   in the stdout line and in the entries.write body, whatever the field. *)
let utf8 () =
  print_endline "== invalid UTF-8";
  let bad = "file \xff\xfe name \xc3" in
  let e =
    L.Entry.make ~severity:L.Severity.Info
      ~labels:[ ("k\xff", bad) ]
      ~trace:"t\xff" ~insert_id:"i\xff"
      ~http_request:(V2.Http_request.make ~user_agent:bad ())
      (Text bad)
  in
  let j =
    L.Entry.make (Json [ ("m\xff", Jsont.Json.list [ Jsont.Json.string bad ]) ])
  in
  let show what s =
    Printf.printf "  %s: valid %b, %S\n" what (String.is_valid_utf_8 s) s
  in
  show "stdout line" (L.Structured.to_string e);
  show "stdout line, JSON" (L.Structured.to_string j);
  let req =
    V2.Write_log_entries_request.make
      ~entries:
        [
          L.Entry.to_raw (L.Entry.text "fine");
          L.Entry.to_raw e;
          L.Entry.to_raw j;
        ]
      ()
  in
  match Jsont_bytesrw.encode_string V2.Write_log_entries_request.jsont req with
  | Ok s -> show "entries.write body" s
  | Error m -> Printf.printf "  entries.write body: Error %s\n" m

let () =
  batch ();
  structured ();
  entries ();
  utf8 ()

(* Gcloud_logging's operations against a local fake of the API (Fake_api),
   for every runner: entries.write's body, the writer (count and delay
   thresholds, flush, close, the Drop and Block policies with a small
   buffer, failures reported to the callback and never raised, retries
   with insert ids), entries.list in pages (the token in the body),
   logs.list and logs.delete, and resource detection from fake
   environments and metadata servers. The writer's thresholds run on a
   clock that the scenario moves; what is counted is waited for, 5 s at
   most. *)

module L = Gcloud_logging
module V2 = Gcloud_logging_v2
module G = Gcloud_runtime

module type RUNNER = sig
  type 'a io
  type client
  type switch

  val name : string
  val client : base_url:string -> client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val sleep : float -> unit io

  module Lg :
    L.S
      with type 'a io = 'a io
       and type client = client
       and type switch = switch

  (** [Gcloud_logging.Make] applied to [Lg]'s runner with a clock of the
      test's: its time moves only by {!advance}. *)
  module Lc :
    L.S
      with type 'a io = 'a io
       and type client = client
       and type switch = switch

  val advance : float -> unit io
  (** Moves [Lc]'s clock forward and wakes its sleeps due by then. *)

  val with_switch : (switch -> 'a io) -> 'a io
  (** Background work of the writers, ended before the result. *)

  val spawn : switch -> (unit -> unit io) -> unit
  (** In the background. *)

  val entries : Lg.t -> filter:string -> L.Entry.t list io
  (** Through the instance's stream. *)
end

let pr fmt = Printf.printf (fmt ^^ "\n%!")
let json_body s = Result.to_option (Jsont_bytesrw.decode_string Jsont.json s)

let mem name (j : Jsont.json) =
  match j with
  | Object (mems, _) -> Option.map snd (Jsont.Json.find_mem name mems)
  | _ -> None

let str j = Result.get_ok (Jsont_bytesrw.encode_string Jsont.json j)

(* The text payloads of an entries.write body. *)
let texts body =
  match Option.bind (json_body body) (mem "entries") with
  | Some (Jsont.Array (l, _)) ->
      List.map
        (fun e ->
          match mem "textPayload" e with
          | Some (Jsont.String (s, _)) -> s
          | _ -> "?")
        l
  | _ -> []

let ok = Fake_api.json "{}"

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind

  let writes server =
    List.filter_map
      (fun (r : Fake_api.request) ->
        if r.target = "/v2/entries:write" then Some (texts r.body) else None)
      (Fake_api.requests server)

  let show_writes server =
    List.iter
      (fun l -> pr "  > write [%s]" (String.concat " " l))
      (writes server);
    Fake_api.clear server

  let direct server lg =
    pr "== %s: entries.write" R.name;
    Fake_api.set_handler server (fun _ -> ok);
    let* () =
      R.Lg.write_entries ~log_name:"app"
        ~labels:[ ("l", "1") ]
        lg
        [
          L.Entry.text ~severity:Info "hello";
          L.Entry.make ~log_name:"other/log" ~trace:"t1"
            (Json [ ("k", Jsont.Json.string "v") ]);
        ]
    in
    List.iter
      (fun (r : Fake_api.request) -> pr "  > %s %s %s" r.meth r.target r.body)
      (Fake_api.requests server);
    Fake_api.clear server;
    R.return ()

  (* Until [f ()], checked every 10 ms, 5 s at most: whether it holds. *)
  let until f =
    let rec go n =
      if f () || n = 0 then R.return (f ())
      else
        let* () = R.sleep 0.01 in
        go (n - 1)
    in
    go 500

  let config = { L.Batch.default with max_count = 3; delay = 1. }

  (* The thresholds with Lc, whose clock moves only when the scenario moves
     it: what is sent is waited for, then counted. Then the timer with the
     runner's clock: never before the delay. *)
  let writer server =
    pr "== %s: the writer: count, delay, flush, close" R.name;
    Fake_api.set_handler server (fun _ -> ok);
    let failures = ref [] in
    let on_error f =
      failures := Format.asprintf "%a" L.pp_failure f :: !failures
    in
    let lc =
      R.Lc.v ~project:"p" (R.client ~base_url:(Fake_api.base_url server))
    in
    let count () = List.length (writes server) in
    let* () =
      R.with_switch (fun sw ->
          let w = R.Lc.writer ~log_name:"app" ~config ~on_error lc sw in
          List.iter
            (fun s -> R.Lc.add w (L.Entry.text s))
            [ "1"; "2"; "3"; "4" ];
          let* _ = until (fun () -> count () >= 1) in
          pr "  after 4 entries, the clock not moved: %d writes" (count ());
          (* Steps of 1/4 s: the clock's sums are exact. *)
          let* () = R.advance (config.delay -. 0.25) in
          (* A write that is not due would come meanwhile. *)
          let* () = R.sleep 0.05 in
          pr "  1/4 s before the delay: %d writes" (count ());
          let* () = R.advance 0.25 in
          let* _ = until (fun () -> count () >= 2) in
          pr "  after the delay: %d writes" (count ());
          let* () = R.Lc.write w (L.Entry.text "5") in
          let* () = R.Lc.flush w in
          pr "  after flush: %d writes" (count ());
          let* () = R.Lc.write w (L.Entry.text "6") in
          let* () = R.Lc.close w in
          R.Lc.add w (L.Entry.text "after close");
          (* The timer armed for 5, if any, ends before the switch. *)
          R.advance config.delay)
    in
    show_writes server;
    List.iter (pr "  on_error: %s") (List.rev !failures);
    (* Entries get an insert id and a timestamp: batches are retried. *)
    let arrived = ref infinity in
    Fake_api.set_handler server (fun _ ->
        arrived := Float.min !arrived (Unix.gettimeofday ());
        ok);
    let lg =
      R.Lg.v ~project:"p" (R.client ~base_url:(Fake_api.base_url server))
    in
    let delay = 0.2 in
    let* () =
      R.with_switch (fun sw ->
          let w = R.Lg.writer ~config:{ L.Batch.default with delay } lg sw in
          let t0 = Unix.gettimeofday () in
          R.Lg.add w (L.Entry.text "timed");
          let* sent = until (fun () -> count () >= 1) in
          pr
            "  the runner's clock: sent by the timer: %b, not before the \
             delay: %b"
            sent
            (!arrived -. t0 >= delay -. 0.001);
          R.Lg.close w)
    in
    Fake_api.clear server;
    R.return ()

  (* Flush returns once what was written before the call is sent, while
     another fibre keeps adding (every 5 ms; each request takes 20 ms):
     the flush waits for two writes at most, the other fibre stops after
     ten more, or after 1,000 entries. *)
  let flush_busy server lg =
    pr "== %s: flush while another fibre adds" R.name;
    Fake_api.set_handler server (fun _ ->
        Unix.sleepf 0.02;
        ok);
    let count () = List.length (writes server) in
    let* () =
      R.with_switch (fun sw ->
          let w =
            R.Lg.writer ~config:{ L.Batch.default with delay = 0.05 } lg sw
          in
          let stop = ref false and adding = ref true in
          let flushed_at = ref None and n = ref 0 in
          let rec loop () =
            if
              !stop || !n >= 1000
              ||
              match !flushed_at with
              | Some k -> count () >= k + 10
              | None -> false
            then (
              adding := false;
              R.return ())
            else (
              incr n;
              R.Lg.add w (L.Entry.text "x");
              let* () = R.sleep 0.005 in
              loop ())
          in
          R.spawn sw loop;
          let* _ = until (fun () -> count () >= 2) in
          R.Lg.add w (L.Entry.text "before");
          flushed_at := Some (count ());
          let* () = R.Lg.flush w in
          pr "  flush returned while the other fibre still added: %b" !adding;
          stop := true;
          R.Lg.close w)
    in
    Fake_api.clear server;
    R.return ()

  (* Failures never reach the code logging, even once the writer's switch has
     finished (Eio's fork raises then). With Lwt and Async there is no switch to
     finish: the writer still runs, and is closed here, so that its entry is
     sent now rather than by its timer a second later, during another
     scenario. *)
  let after_switch server lg =
    pr "== %s: add once the writer's switch has finished" R.name;
    Fake_api.set_handler server (fun _ -> ok);
    let failures = ref [] in
    let on_error f =
      failures := Format.asprintf "%a" L.pp_failure f :: !failures
    in
    let w = ref None in
    let* () =
      R.with_switch (fun sw ->
          w := Some (R.Lg.writer ~on_error lg sw);
          R.return ())
    in
    (match R.Lg.add (Option.get !w) (L.Entry.text "late") with
    | () -> pr "  add: returned"
    | exception e -> pr "  add: raised %s" (Printexc.to_string e));
    let* () = R.Lg.close (Option.get !w) in
    show_writes server;
    List.iter (pr "  on_error: %s") (List.rev !failures);
    R.return ()

  let failing server lg =
    pr "== %s: a failing API: reported, not raised; retried with insert ids"
      R.name;
    let calls = ref 0 in
    Fake_api.set_handler server (fun r ->
        incr calls;
        if List.mem "retried" (texts r.body) && !calls = 1 then
          Fake_api.json ~status:503 {|{"error":{"code":503,"message":"later"}}|}
        else if List.mem "refused" (texts r.body) then
          Fake_api.json ~status:403
            {|{"error":{"code":403,"message":"Permission denied","status":"PERMISSION_DENIED"}}|}
        else ok);
    let failures = ref [] in
    let on_error f =
      failures := Format.asprintf "%a" L.pp_failure f :: !failures
    in
    let* () =
      R.with_switch (fun sw ->
          let w = R.Lg.writer ~config ~on_error lg sw in
          let* () = R.Lg.write w (L.Entry.text "retried") in
          let* () = R.Lg.flush w in
          let* () = R.Lg.write w (L.Entry.text "refused") in
          R.Lg.close w)
    in
    show_writes server;
    List.iter (pr "  on_error: %s") (List.rev !failures);
    R.return ()

  let overflow server lg =
    pr "== %s: a full buffer: Drop and Block" R.name;
    (* Writes answered slowly, a buffer of about one entry. *)
    Fake_api.set_handler server (fun _ ->
        Unix.sleepf 0.2;
        ok);
    let size =
      String.length
        "{\"insertId\":\"aaaaaaaaaaaaaaaaaaaa\",\"severity\":\"DEFAULT\",\"textPayload\":\"x\",\"timestamp\":\"2026-12-03T10:11:12.345678Z\"}"
    in
    let small =
      { L.Batch.default with max_count = 1; max_buffered_bytes = size + 10 }
    in
    let failures = ref [] in
    let on_error f =
      failures := Format.asprintf "%a" L.pp_failure f :: !failures
    in
    let* () =
      R.with_switch (fun sw ->
          let w = R.Lg.writer ~config:small ~on_error lg sw in
          List.iter (fun s -> R.Lg.add w (L.Entry.text s)) [ "a"; "b"; "c" ];
          R.Lg.close w)
    in
    show_writes server;
    List.iter (pr "  Drop: %s") (List.rev !failures);
    failures := [];
    let* () =
      R.with_switch (fun sw ->
          let w = R.Lg.writer ~config:small ~overflow:Block ~on_error lg sw in
          let* () = R.Lg.write w (L.Entry.text "a") in
          let* () = R.Lg.write w (L.Entry.text "b") in
          let* () = R.Lg.write w (L.Entry.text "c") in
          R.Lg.close w)
    in
    show_writes server;
    pr "  Block: %d failures" (List.length !failures);
    R.return ()

  let reading server lg =
    (* A filter is one group whatever it holds, so that ~since and ~until bound
       it. *)
    pr "== %s: filters with ~since" R.name;
    let since = Ptime.v (20000, 0L) in
    List.iter
      (fun f ->
        pr "  %S: %s" f
          (match R.Lg.list_entries_op ~filter:f ~since "p" with
          | op -> (
              match op.body with
              | Some (Json_body (c, v)) -> (
                  match Jsont_bytesrw.encode_string c v with
                  | Ok b -> (
                      match Option.bind (json_body b) (mem "filter") with
                      | Some (Jsont.String (f, _)) -> f
                      | _ -> "?")
                  | Error e -> e)
              | _ -> "?")
          | exception Invalid_argument m -> "Invalid_argument: " ^ m))
      [
        {|severity>=ERROR|};
        {|textPayload:"a) OR (b"|};
        {|severity>=ERROR) OR (true|};
        {|(severity>=ERROR|};
        {|textPayload:"unterminated|};
      ];
    pr "== %s: entries.list in pages, logs.list, logs.delete" R.name;
    Fake_api.set_handler server (fun r ->
        match (r.meth, r.target) with
        | "POST", "/v2/entries:list" -> (
            let b = Option.get (json_body r.body) in
            match mem "pageToken" b with
            | None ->
                Fake_api.json
                  {|{"entries":[{"logName":"projects/p/logs/a","textPayload":"one","severity":"INFO","insertId":"1"}],"nextPageToken":"T"}|}
            | Some _ ->
                Fake_api.json
                  {|{"entries":[{"logName":"projects/p/logs/a","jsonPayload":{"message":"two"},"severity":"ERROR"}]}|}
            )
        | "GET", _ ->
            Fake_api.json
              {|{"logNames":["projects/p/logs/a","projects/p/logs/b%2Fc"]}|}
        | "DELETE", _ -> ok
        | _ ->
            Fake_api.json ~status:404 {|{"error":{"code":404,"message":"no"}}|});
    let since = Result.get_ok (G.date_time_of_string "2026-12-03T10:00:00Z") in
    let* l =
      R.Lg.list_entries ~filter:"logName:x" ~since ~order:`Desc ~page_size:1 lg
    in
    List.iter
      (fun (e : L.Entry.t) ->
        pr "  %s %s"
          (L.Severity.to_string e.severity)
          (Option.value (L.Entry.message e) ~default:"?"))
      l;
    let* l = R.Lg.list_entries ~max:1 lg in
    pr "  with ~max:1: %d entries" (List.length l);
    let* l = R.entries lg ~filter:"x" in
    pr "  through the stream: %d entries" (List.length l);
    let* logs = R.Lg.list_logs lg in
    pr "  logs: %s" (String.concat ", " logs);
    let* () = R.Lg.delete_log lg "b/c" in
    List.iter
      (fun (r : Fake_api.request) ->
        pr "  > %s %s %s" r.meth r.target
          (match json_body r.body with
          | Some j ->
              String.concat " "
                (List.filter_map
                   (fun k -> Option.map (fun v -> k ^ "=" ^ str v) (mem k j))
                   [
                     "resourceNames";
                     "filter";
                     "orderBy";
                     "pageSize";
                     "pageToken";
                   ])
          | None -> ""))
      (Fake_api.requests server);
    Fake_api.clear server;
    R.return ()

  let detection lg =
    pr "== %s: resource detection" R.name;
    let md values =
      {
        R.Lg.on_gce = (fun () -> R.return (values <> []));
        get = (fun path -> R.return (List.assoc_opt path values));
      }
    in
    let gcp =
      [
        ("project/project-id", "md-project");
        ("instance/region", "projects/123/regions/europe-west1");
        ("instance/zone", "projects/123/zones/europe-west1-b");
        ("instance/id", "4242");
        ("instance/attributes/cluster-name", "c1");
        ("instance/attributes/cluster-location", "europe-west1");
      ]
    in
    let cases =
      [
        ("nothing, no metadata server", [], []);
        ("nothing, a metadata server (GCE)", [], gcp);
        ( "Cloud Run",
          [
            ("K_SERVICE", "svc");
            ("K_REVISION", "svc-001");
            ("K_CONFIGURATION", "svc");
          ],
          gcp );
        ( "Cloud Run job",
          [ ("CLOUD_RUN_JOB", "job"); ("CLOUD_RUN_EXECUTION", "job-x") ],
          gcp );
        ( "Cloud Functions (2nd gen)",
          [ ("FUNCTION_TARGET", "f"); ("K_SERVICE", "fn") ],
          gcp );
        ("Cloud Functions (1st gen)", [ ("FUNCTION_NAME", "fn1") ], gcp);
        ( "App Engine",
          [ ("GAE_SERVICE", "default"); ("GAE_VERSION", "v1") ],
          gcp );
        ( "GKE",
          [
            ("KUBERNETES_SERVICE_HOST", "10.0.0.1");
            ("HOSTNAME", "pod-1");
            ("CONTAINER_NAME", "app");
          ],
          gcp );
        ( "Cloud Run, metadata unreadable",
          [ ("K_SERVICE", "svc"); ("K_REVISION", "r") ],
          [] );
      ]
    in
    let rec go = function
      | [] -> R.return ()
      | (what, env, values) :: rest ->
          let* r =
            R.Lg.detect_resource
              ~getenv:(fun n -> List.assoc_opt n env)
              ~read_file:(function
                | "/var/run/secrets/kubernetes.io/serviceaccount/namespace" ->
                    Some "ns1\n"
                | _ -> None)
              ~metadata:(md values) lg
          in
          pr "  %-32s %s {%s}" what r.type_
            (String.concat ", " (List.map (fun (k, v) -> k ^ "=" ^ v) r.labels));
          go rest
    in
    go cases

  let main server =
    let lg =
      R.Lg.v ~project:"p" (R.client ~base_url:(Fake_api.base_url server))
    in
    let* () = direct server lg in
    let* () = writer server in
    let* () = flush_busy server lg in
    let* () = after_switch server lg in
    let* () = failing server lg in
    let* () = overflow server lg in
    let* () = reading server lg in
    detection lg
end

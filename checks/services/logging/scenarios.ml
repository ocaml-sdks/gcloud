(* Live checks of Gcloud_logging, once for every runner, in the project
   GCLOUD_CHECK_PROJECT: entries written to a log
   gcloud-ocaml-check-RUNNER-RANDOM directly (text, JSON, labels, trace,
   source location, HTTP request) and through the batching writer, read
   back with a filter (polled: ingestion takes seconds), through the
   instance's stream too, the log listed, deleted (logs.delete), and
   polled until gone; the resource detected here. The log is deleted
   also on failure. *)

module L = Gcloud_logging
module V2 = Gcloud_logging_v2
module G = Gcloud_runtime

module type IO = sig
  type 'a t
  type switch

  val name : string
  val return : 'a -> 'a t
  val bind : 'a t -> ('a -> 'b t) -> 'b t
  val catch : (unit -> 'a t) -> (exn -> 'a t) -> 'a t
  val sleep : float -> unit t
  val now : unit -> float
  val with_switch : (switch -> 'a t) -> 'a t
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline "Set GCLOUD_CHECK_PROJECT.";
      exit 2

module Make
    (Io : IO)
    (Lg : L.S with type 'a io = 'a Io.t and type switch = Io.switch)
    (X : sig
      val client : Lg.client
      val metadata : Lg.metadata
      val entries : Lg.t -> filter:string -> L.Entry.t list Io.t
    end) =
struct
  let ( let* ) = Io.bind
  let project = project ()
  let () = Random.self_init ()
  let marker = Printf.sprintf "%08x" (Random.bits () land 0xffffffff)
  let log_id = Printf.sprintf "gcloud-ocaml-check-%s-%s" Io.name marker
  let lg = Lg.v ~project X.client
  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let failures = ref 0

  let check what ok =
    if ok then pr "  ok: %s" what
    else (
      incr failures;
      pr "  FAILED: %s" what)

  let attempt f =
    Io.catch
      (fun () -> Io.bind (f ()) (fun v -> Io.return (Ok v)))
      (fun e -> Io.return (Error e))

  let start = Ptime.of_float_s (Io.now () -. 60.) |> Option.get
  let filter = Printf.sprintf "logName=\"%s\"" (L.log_name ~project log_id)

  let write () =
    let* () =
      Lg.write_entries ~log_name:log_id
        ~labels:[ ("marker", marker) ]
        lg
        [
          L.Entry.make ~severity:Warning ~insert_id:(marker ^ "-1")
            ~timestamp:(Option.get (Ptime.of_float_s (Io.now ())))
            ~trace:(L.trace_name ~project "0123456789abcdef0123456789abcdef")
            ~span_id:"0011223344556677"
            ~source_location:
              { file = "check.ml"; line = 7; function_ = "write" }
            ~http_request:
              (V2.Http_request.make ~request_method:"GET" ~status:418 ())
            (Text "direct text");
          L.Entry.json ~severity:Info
            [
              ("message", Jsont.Json.string "direct json");
              ("n", Jsont.Json.int 3);
            ];
        ]
    in
    pr "  2 entries written directly";
    let errors = ref 0 in
    let* () =
      Io.with_switch (fun sw ->
          let w =
            Lg.writer ~log_name:log_id
              ~labels:[ ("marker", marker) ]
              ~on_error:(fun f ->
                incr errors;
                pr "  writer: %s" (Format.asprintf "%a" L.pp_failure f))
              lg sw
          in
          for i = 1 to 5 do
            Lg.add w
              (L.Entry.text ~severity:Debug (Printf.sprintf "batched %d" i))
          done;
          Lg.close w)
    in
    check "5 entries through the writer, no failure" (!errors = 0);
    Io.return ()

  let read () =
    let deadline = Io.now () +. 180. in
    let rec poll () =
      let* l = Lg.list_entries ~filter ~since:start ~order:`Asc lg in
      if List.length l >= 7 || Io.now () > deadline then Io.return l
      else (
        pr "  %d entries so far, again in 5 s" (List.length l);
        let* () = Io.sleep 5. in
        poll ())
    in
    let* l = poll () in
    List.iter
      (fun (e : L.Entry.t) ->
        pr "  %-7s %-14s labels %s%s"
          (L.Severity.to_string e.severity)
          (Option.value (L.Entry.message e) ~default:"?")
          (String.concat ","
             (List.map
                (fun (k, v) -> k ^ "=" ^ if k = "marker" then "M" else v)
                e.labels))
          (match e.trace with
          | Some t ->
              Printf.sprintf ", trace ...%s, span %s, line %s, http %s"
                (String.sub t (String.length t - 6) 6)
                (Option.value e.span_id ~default:"-")
                (match e.source_location with
                | Some s -> string_of_int s.line
                | None -> "-")
                (match e.http_request with
                | Some h -> string_of_int h.status
                | None -> "-")
          | None -> ""))
      l;
    check "7 entries read back" (List.length l = 7);
    let direct =
      List.find_opt
        (fun (e : L.Entry.t) -> L.Entry.message e = Some "direct text")
        l
    in
    check "the direct entry's members"
      (match direct with
      | Some e -> (
          e.insert_id = Some (marker ^ "-1")
          && e.span_id = Some "0011223344556677"
          && e.trace
             = Some (L.trace_name ~project "0123456789abcdef0123456789abcdef")
          && (match e.resource with
            | Some r -> r.type_ = "global"
            | None -> false)
          &&
          match e.raw with
          | Some r -> r.receive_timestamp <> None
          | None -> false)
      | None -> false);
    let* s = X.entries lg ~filter:(filter ^ " AND severity=DEBUG") in
    check "through the stream: the 5 batched entries" (List.length s = 5);
    let* logs = Lg.list_logs lg in
    check "the log listed" (List.mem (L.log_name ~project log_id) logs);
    Io.return ()

  let rec wait_gone n =
    let* logs = Lg.list_logs lg in
    let left =
      List.filter
        (fun n ->
          String.length n > 0
          &&
          let i = String.rindex n '/' in
          String.starts_with ~prefix:"gcloud-ocaml-check-"
            (String.sub n (i + 1) (String.length n - i - 1)))
        logs
    in
    if left = [] || n = 0 then Io.return left
    else
      let* () = Io.sleep 10. in
      wait_gone (n - 1)

  let main () =
    pr "Logging live check (%s), log %s" Io.name log_id;
    let* r =
      attempt (fun () ->
          let* () = write () in
          read ())
    in
    (match r with
    | Ok () -> ()
    | Error e ->
        incr failures;
        pr "  FAILED with %s" (Printexc.to_string e));
    let* r = attempt (fun () -> Lg.delete_log lg log_id) in
    (match r with
    | Ok () -> pr "deleted log %s" log_id
    | Error e ->
        incr failures;
        pr "NOT DELETED log %s: %s" log_id (Printexc.to_string e));
    let* left = wait_gone 12 in
    pr "logs gcloud-ocaml-check-* left: %s"
      (if left = [] then "none" else String.concat ", " left);
    if left <> [] then incr failures;
    let* r = attempt (fun () -> Lg.detect_resource ~metadata:X.metadata lg) in
    (match r with
    | Ok r ->
        pr "resource detected here: %s (%d labels)" r.type_
          (List.length r.labels)
    | Error e -> pr "detection failed: %s" (Printexc.to_string e));
    pr "%d failures" !failures;
    Io.return (if !failures = 0 then 0 else 1)
end

(* A long-running ("soak") live check of the gRPC transport against
   Google, the same for each runner: what only time shows (connections
   the server ends, streams it ends and their reopening, tokens expiring
   during a stream, keepalive, long leases, a read resumed).

   On one channel to Pub/Sub: a topic and two subscriptions (one
   ordinary, one with exactly-once delivery), a publisher at a low steady
   rate (a sequence number and the time in each message), a streaming
   subscriber on each subscription; a few messages held for minutes
   before their ack (leases extended), one held past the subscriber's
   max_extension (its lease let go, the message delivered again), a few
   nacked. Later, a third subscription (the probe), created and
   subscribed to shortly before the first access token's refresh, so
   that its stream opens with a token that expires while it is open.

   On one channel to BigQuery Storage: a slow read of a public table
   (selected columns) through two streams, a block taken every few
   seconds, so that the streams stay open for the whole run, flow
   control holding the server back; at the end, each stream read again
   from its start by another reader, the rows compared (a digest chained
   over the rows, at each block's end).

   Everything is logged as it happens, with the seconds since the start:
   the channels' connections (ready, GOAWAY with its code and debug data,
   closed and why, keepalive PINGs), the streams' ends (status, lifetime,
   whether their token had expired) and reopenings, the reader's
   retries, the access tokens fetched (times only), the process's memory
   and file descriptors, the calls open. A summary follows.

   The run fails on a defect: a message published not received on a
   subscription, a message acknowledged successfully twice with
   exactly-once delivery, a row lost, duplicated or different across the
   reader's resumptions, a read or subscriber that failed, an exception
   escaping, calls still open at the end, memory growing, resources left.
   The rest is reported.

   Environment: GCLOUD_CHECK_PROJECT (required); GCLOUD_SOAK_MINUTES
   (default 75); GCLOUD_SOAK_SMOKE=1 (3 minutes, the same schedule
   scaled); GCLOUD_SOAK_PUBLISH_INTERVAL (seconds, default 2);
   GCLOUD_SOAK_IDLE=A-B (no publishing from minute A to minute B);
   GCLOUD_SOAK_TABLE (PROJECT.DATASET.TABLE, default
   bigquery-public-data.samples.natality), GCLOUD_SOAK_FIELDS (columns,
   comma-separated), GCLOUD_SOAK_PACE (seconds between the blocks taken);
   GCLOUD_SOAK_HEAP=1 (each sample also prints the OCaml heap's live and
   total words, the resident set's anonymous and file parts, and the
   channels' connections and requests; =2: the same without the full
   major collection each sample otherwise runs, the live words then
   not judged); GCLOUD_SOAK_MALLOC=1 (each sample also prints glibc
   malloc's figures: the brk heap, in use and free there, and the mmapped
   chunks; =trim: the same, then a malloc_trim and the figures after it);
   GCLOUD_CHECK_SWEEP=1: instead, delete this runner's
   gcloud-ocaml-check-soak-RUNNER-* topics and subscriptions (those of a
   run killed; not while one of this runner runs).

   Resources: gcloud-ocaml-check-soak-RUNNER-XXXXXX-*, deleted at the end,
   also on failure and on SIGINT or SIGTERM. The output names the project
   PROJECT and shows no token, message id nor ack id. *)

module G = Gcloud_runtime
module P = Gcloud_pubsub_grpc
module B = Gcloud_bigquery_storage
module Code = Gcloud_grpc.Code
module Status = Gcloud_grpc.Status
module Client = Gcloud_grpc.Client
module V1 = Gcloud_proto_pubsub.V1
module Rpc = Gcloud_proto_pubsub.Rpc

module type RUNNER = sig
  include Gcloud_grpc.Client.S

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val name : string

  type auth
  (** Application default credentials (the runner's
      [Auth.credentials]). *)

  val auth : unit -> auth io
  val credentials_of : auth -> credentials

  val token_expiry : auth -> float option io
  (** The current token's expiry (the cached token). *)

  val channel :
    on_event:(Client.event -> unit) ->
    credentials:credentials ->
    string ->
    Channel.t
  (** In the current scope. *)

  val sleep : float -> unit io

  val all : (unit -> unit io) list -> unit io
  (** Runs them concurrently, until all have returned. *)

  val with_scope : (unit -> 'a io) -> 'a io
  (** Eio: a switch of its own, the current scope inside; elsewhere [f
      ()]. *)

  module Sub : P.S with type 'a io = 'a io and type channel = Channel.t

  val sub : 'a Sub.scoped -> 'a

  module Bqs : B.S with type 'a io = 'a io and type channel = Channel.t

  val bqs : 'a Bqs.scoped -> 'a
end

let check_prefix = "gcloud-ocaml-check-soak-"

let getenv_float name default =
  match Sys.getenv_opt name with
  | Some v when v <> "" -> (
      match float_of_string_opt v with
      | Some f -> f
      | None ->
          Printf.eprintf "%s: not a number\n" name;
          exit 2)
  | _ -> default

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline
        "Set GCLOUD_CHECK_PROJECT to the project to create and delete \
         resources in.";
      exit 2

let h2_code = function
  | 0 -> "NO_ERROR"
  | 1 -> "PROTOCOL_ERROR"
  | 2 -> "INTERNAL_ERROR"
  | 3 -> "FLOW_CONTROL_ERROR"
  | 4 -> "SETTINGS_TIMEOUT"
  | 5 -> "STREAM_CLOSED"
  | 6 -> "FRAME_SIZE_ERROR"
  | 7 -> "REFUSED_STREAM"
  | 8 -> "CANCEL"
  | 9 -> "COMPRESSION_ERROR"
  | 10 -> "CONNECT_ERROR"
  | 11 -> "ENHANCE_YOUR_CALM"
  | 12 -> "INADEQUATE_SECURITY"
  | 13 -> "HTTP_1_1_REQUIRED"
  | n -> Printf.sprintf "code %d" n

(* {1 Statistics} *)

let percentile sorted p =
  match sorted with
  | [||] -> nan
  | a ->
      let n = Array.length a in
      let i = int_of_float (Float.ceil (p *. float n)) - 1 in
      a.(max 0 (min (n - 1) i))

let distribution l =
  let a = Array.of_list l in
  Array.sort compare a;
  if a = [||] then "none"
  else
    Printf.sprintf "n=%d min %.3f median %.3f p99 %.3f max %.3f"
      (Array.length a) a.(0) (percentile a 0.5) (percentile a 0.99)
      a.(Array.length a - 1)

(* The resident set (bytes) and the open file descriptors of the process. *)
let rss () =
  try
    let ic = open_in "/proc/self/statm" in
    let line = input_line ic in
    close_in ic;
    match String.split_on_char ' ' line with
    | _ :: r :: _ -> int_of_string r * 4096
    | _ -> 0
  with _ -> 0

let fds () = try Array.length (Sys.readdir "/proc/self/fd") with _ -> 0

(* Fields of /proc/self/status in kB ("RssAnon", "RssFile"...), -1 if
   absent. *)
let proc_status keys =
  let found = Hashtbl.create 4 in
  (try
     let ic = open_in "/proc/self/status" in
     Fun.protect
       ~finally:(fun () -> close_in ic)
       (fun () ->
         try
           while true do
             let line = input_line ic in
             match String.index_opt line ':' with
             | Some i ->
                 let k = String.sub line 0 i in
                 if List.mem k keys then
                   let v =
                     String.trim
                       (String.sub line (i + 1) (String.length line - i - 1))
                   in
                   let v =
                     match String.index_opt v ' ' with
                     | Some j -> String.sub v 0 j
                     | None -> v
                   in
                   Option.iter (Hashtbl.replace found k) (int_of_string_opt v)
             | None -> ()
           done
         with End_of_file -> ())
   with Sys_error _ -> ());
  List.map (fun k -> Option.value (Hashtbl.find_opt found k) ~default:(-1)) keys

(* The anonymous part of the resident set (bytes): the process's own
   memory, without the pages of files (the executable's), which the
   kernel drops and reads again as it needs. *)
let rss_anon () =
  match proc_status [ "RssAnon" ] with [ k ] when k >= 0 -> k * 1024 | _ -> 0

(* The resident set of /proc/self/smaps in kB: the brk heap ([heap]: the
   memory malloc holds, in use or freed and kept), anonymous mappings
   (with their number: the OCaml heap's pools among them), the rest. *)
let smaps () =
  let brk = ref 0 and anon = ref 0 and n_anon = ref 0 and other = ref 0 in
  let cur = ref other in
  (try
     let ic = open_in "/proc/self/smaps" in
     Fun.protect
       ~finally:(fun () -> close_in ic)
       (fun () ->
         try
           while true do
             let line = input_line ic in
             match String.split_on_char ' ' line |> List.filter (( <> ) "") with
             | [ "Rss:"; v; _ ] ->
                 let v = Option.value (int_of_string_opt v) ~default:0 in
                 !cur := !(!cur) + v
             | range :: _ :: _ :: _ :: inode :: rest
               when String.contains range '-'
                    && not (String.ends_with ~suffix:":" range) -> (
                 cur :=
                   match rest with
                   | [ "[heap]" ] -> brk
                   | [] when inode = "0" ->
                       incr n_anon;
                       anon
                   | _ -> other)
             | _ -> ()
           done
         with End_of_file -> ())
   with Sys_error _ -> ());
  (!brk, !anon, !n_anon, !other)

(* Each sample (its rss read first) runs a full major collection, for
   the live words. With GCLOUD_SOAK_HEAP=1, it also prints the OCaml
   heap's figures, to tell retention from heap sizing and memory outside
   the heap; with GCLOUD_SOAK_HEAP=2, the same figures without a
   collection, as of the last one the program made (live words: at the
   end of the last major cycle). *)
let heap_samples =
  match Sys.getenv_opt "GCLOUD_SOAK_HEAP" with
  | Some "1" -> Some `Collect
  | Some "2" -> Some `Quick
  | _ -> None

let collect = heap_samples <> Some `Quick

(* glibc malloc's figures in bytes, -1 elsewhere: the brk heap's size,
   the bytes in use and free there, the bytes in mmapped chunks. *)
external mallinfo : unit -> int * int * int * int = "soak_mallinfo"
external malloc_trim : unit -> unit = "soak_malloc_trim"

(* With GCLOUD_SOAK_MALLOC=1, each sample also prints malloc's figures
   before its collection, after it, and after the walk of the check's
   records; with GCLOUD_SOAK_MALLOC=trim, the same, then a malloc_trim at
   the sample's end and the figures after it. *)
let malloc_samples =
  match Sys.getenv_opt "GCLOUD_SOAK_MALLOC" with
  | Some "1" -> Some `Show
  | Some "trim" -> Some `Trim
  | _ -> None

let malloc_figures () =
  let arena, used, free, mmapped = mallinfo () in
  let mib b = float b /. 1048576. in
  Printf.sprintf "brk %.1f (in use %.1f, free %.1f), mmapped %.1f" (mib arena)
    (mib used) (mib free) (mib mmapped)

(* The words reachable from [v] (Obj.reachable_words), counted in a child
   process, so that the count leaves this process's memory as it was. The
   count records the blocks it has seen in a table that malloc provides,
   16 bytes per entry, and that is 16 MiB once more than 87381 blocks are
   reachable. glibc keeps such a block, once freed, in its brk heap (its
   mmap threshold rises to the size of the last mmapped block freed): in
   this process, it would be in the anonymous resident set that the check
   judges. Counted in this process, with a warning, if the fork fails. *)
let reachable_words v =
  let here () = Obj.reachable_words v in
  let apart_failed e =
    Printf.eprintf
      "soak: the words counted in this process (malloc may keep the count's \
       table): %s\n\
       %!"
      (Printexc.to_string e);
    here ()
  in
  match Unix.pipe ~cloexec:true () with
  | exception (Unix.Unix_error _ as e) -> apart_failed e
  | r, w -> (
      match Unix.fork () with
      | exception ((Unix.Unix_error _ | Failure _ | Invalid_argument _) as e) ->
          Unix.close r;
          Unix.close w;
          apart_failed e
      | 0 ->
          (* Nothing of the parent's runs here: whatever happens, the
             child exits. *)
          (try
             let s = string_of_int (here ()) in
             ignore (Unix.write_substring w s 0 (String.length s))
           with _ -> ());
          Unix._exit 0
      | pid -> (
          Unix.close w;
          let b = Buffer.create 16 and c = Bytes.create 32 in
          let rec read () =
            match Unix.read r c 0 (Bytes.length c) with
            | 0 -> ()
            | n ->
                Buffer.add_subbytes b c 0 n;
                read ()
            | exception Unix.Unix_error (EINTR, _, _) -> read ()
          in
          (try read () with Unix.Unix_error _ -> ());
          Unix.close r;
          let rec wait () =
            match Unix.waitpid [] pid with
            | _ -> ()
            | exception Unix.Unix_error (EINTR, _, _) -> wait ()
            | exception Unix.Unix_error _ -> ()
          in
          wait ();
          match int_of_string_opt (Buffer.contents b) with
          | Some n -> n
          | None -> here ()))

(* The OCaml heap's counters, after a full major collection unless
   GCLOUD_SOAK_HEAP=2. *)
let heap_stat () =
  if collect then (
    Gc.full_major ();
    Gc.stat ())
  else Gc.quick_stat ()

let heap_line (st : Gc.stat) =
  let mib w = float (w * (Sys.word_size / 8)) /. 1048576. in
  let kib k = if k < 0 then Float.nan else float k /. 1024. in
  let brk, maps, n_maps, other = smaps () in
  match proc_status [ "RssAnon"; "RssFile"; "VmData"; "Threads" ] with
  | [ anon; file; data; threads ] ->
      Printf.sprintf
        "live %.2f MiB (%d blocks), heap %.2f MiB, top %.2f MiB, free %.2f \
         MiB, fragments %d; allocated %.0f MiB, minor %d, major %d, \
         compactions %d; rss anon %.1f MiB, file %.1f MiB, data %.1f MiB, \
         threads %d; smaps brk %.1f MiB, anonymous %.1f MiB in %d, other %.1f \
         MiB"
        (mib st.live_words) st.live_blocks (mib st.heap_words)
        (mib st.top_heap_words) (mib st.free_words) st.fragments
        ((st.minor_words +. st.major_words -. st.promoted_words)
        *. float (Sys.word_size / 8)
        /. 1048576.)
        st.minor_collections st.major_collections st.compactions (kib anon)
        (kib file) (kib data) threads (kib brk) (kib maps) n_maps (kib other)
  | _ -> assert false

let median l = percentile (Array.of_list (List.sort compare l)) 0.5
let mib_of_words w = float (w * (Sys.word_size / 8)) /. 1048576.

module Make (R : RUNNER) = struct
  module S = R.Sub.Subscriber

  let ( let* ) = R.bind
  let project = project ()
  let () = Random.self_init ()

  let prefix =
    Printf.sprintf "%s%s-%06x" check_prefix R.name (Random.bits () land 0xffffff)

  let smoke = Sys.getenv_opt "GCLOUD_SOAK_SMOKE" = Some "1"

  let duration =
    60. *. if smoke then 3. else getenv_float "GCLOUD_SOAK_MINUTES" 75.

  let interval = getenv_float "GCLOUD_SOAK_PUBLISH_INTERVAL" 2.

  let idle =
    match Sys.getenv_opt "GCLOUD_SOAK_IDLE" with
    | Some v when v <> "" -> (
        match String.split_on_char '-' v with
        | [ a; b ] -> (
            match (float_of_string_opt a, float_of_string_opt b) with
            | Some a, Some b when a < b -> Some (60. *. a, 60. *. b)
            | _ ->
                prerr_endline "GCLOUD_SOAK_IDLE: A-B, minutes";
                exit 2)
        | _ ->
            prerr_endline "GCLOUD_SOAK_IDLE: A-B, minutes";
            exit 2)
    | _ -> None

  let table_project, table_dataset, table =
    match
      String.split_on_char '.'
        (Option.value
           (Sys.getenv_opt "GCLOUD_SOAK_TABLE")
           ~default:"bigquery-public-data.samples.natality")
    with
    | [ p; d; t ] -> (p, d, t)
    | _ ->
        prerr_endline "GCLOUD_SOAK_TABLE: PROJECT.DATASET.TABLE";
        exit 2

  let fields =
    match Sys.getenv_opt "GCLOUD_SOAK_FIELDS" with
    | Some v when v <> "" -> String.split_on_char ',' v
    | _ -> [ "year"; "month"; "day"; "weight_pounds"; "mother_age" ]

  let pace = getenv_float "GCLOUD_SOAK_PACE" (if smoke then 3. else 20.)

  (* The schedule, scaled to the duration: what a 75-minute run does
     over minutes, a 3-minute one does over seconds. *)
  let clamp lo hi x = Float.max lo (Float.min hi x)
  let publish_until = duration -. clamp 20. 60. (0.05 *. duration)
  let hold = clamp 15. 360. (0.08 *. duration)
  let max_extension = Float.max 30. (0.13 *. duration)
  let over_hold = max_extension +. Float.max 15. (0.015 *. duration)
  let n_messages = int_of_float (publish_until /. interval)
  let hold_every = max 10 (n_messages / 20)
  let nack_every = max 10 (n_messages / 30)
  let over_seq = max 2 (int_of_float (0.1 *. duration /. interval))
  let bq_until = duration -. clamp 10. 30. (0.02 *. duration)
  let sample_every = clamp 10. 60. (duration /. 75.)
  let warmup = 0.2 *. duration
  let drain_timeout = clamp 60. 180. (0.04 *. duration)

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
  let now () = Unix.gettimeofday () -. start_time

  let pr fmt =
    Printf.ksprintf
      (fun s -> Printf.printf "%8.1f %s\n%!" (now ()) (redact s))
      fmt

  let failures = ref []

  let fail what msg =
    failures := (what ^ ": " ^ msg) :: !failures;
    pr "FAILED %s: %s" what msg

  let expect what b msg = if not b then fail what msg

  (* Exceptions that escaped (Lwt's async_exception_hook, Async's
     monitor). *)
  let uncaught e = fail "uncaught exception" (Printexc.to_string e)

  let error_to_string = function
    | G.Error e -> Format.asprintf "%a" G.pp_error e
    | e -> Printexc.to_string e

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let show_status (s : Status.t) =
    Printf.sprintf "%s (%s)" (Status.to_string s)
      (match s.origin with
      | Server -> "server"
      | Response -> "response"
      | Client -> "client")

  (* SIGINT, SIGTERM: the run ends early, and cleans up. *)
  let interrupted = ref false

  let () =
    let h = Sys.Signal_handle (fun _ -> interrupted := true) in
    Sys.set_signal Sys.sigint h;
    Sys.set_signal Sys.sigterm h

  let stopping () = !interrupted

  (* Sleeps until [t] (seconds since the start), or the run is
     interrupted. *)
  let rec sleep_until t =
    let left = t -. now () in
    if stopping () || left <= 0. then R.return ()
    else
      let* () = R.sleep (Float.min 1. left) in
      sleep_until t

  let sleep_for d = sleep_until (now () +. d)

  let guard name f =
    R.catch f (fun e ->
        fail name (error_to_string e);
        R.return ())

  (* {1 Tokens} *)

  type token = { no : int; fetched : float; expiry : float option }

  let tokens = ref [] (* newest first *)
  let current_token () = match !tokens with t :: _ -> t.no | [] -> 0

  let token_expiry no =
    match List.find_opt (fun t -> t.no = no) !tokens with
    | Some { expiry = Some e; _ } -> Some (e -. start_time)
    | _ -> None

  let rejections = ref 0

  (* The channels' credentials: the runner's, observed. Only the expiry
     of the cached token is looked at (a change: a new token), never its
     value nor the headers. *)
  let credentials auth : R.credentials =
    let f = R.credentials_of auth in
    fun ?rejected () ->
      if rejected <> None then (
        incr rejections;
        pr "credentials asked again: a call was refused UNAUTHENTICATED");
      let* h = f ?rejected () in
      let* e = R.token_expiry auth in
      let last = match !tokens with t :: _ -> t.expiry | [] -> None in
      if !tokens = [] || e <> last then (
        let no = current_token () + 1 in
        tokens := { no; fetched = now (); expiry = e } :: !tokens;
        match e with
        | Some e ->
            pr "token #%d: fetched, expires at t=%.0f (in %.0f s)" no
              (e -. start_time)
              (e -. Unix.gettimeofday ())
        | None -> pr "token #%d: fetched, expiry unknown" no);
      R.return h

  (* {1 Connections} *)

  let goaways = ref [] (* channel, connection, age, last stream, code, debug *)
  let closes = ref [] (* channel, connection, age, error *)
  let connect_failures = ref 0
  let pings = ref 0
  let rtts = ref []
  let ready_at : (string * int, float) Hashtbl.t = Hashtbl.create 7

  let age name id =
    match Hashtbl.find_opt ready_at (name, id) with
    | Some t -> now () -. t
    | None -> nan

  let show_debug d =
    let d = if String.length d > 200 then String.sub d 0 200 ^ "..." else d in
    String.escaped d

  let on_channel_event name (e : Client.event) =
    match e with
    | Connected { connection } ->
        Hashtbl.replace ready_at (name, connection) (now ());
        pr "%s: connection %d ready" name connection
    | Connect_failed { connection; error; retry_in } ->
        incr connect_failures;
        pr "%s: connection %d failed: %s (next in %.1f s)" name connection error
          retry_in
    | Goaway { connection; last_stream; code; debug } ->
        let a = age name connection in
        goaways := (name, connection, a, last_stream, code, debug) :: !goaways;
        pr
          "%s: connection %d: GOAWAY %s, last stream %d, debug \"%s\" (age \
           %.0f s)"
          name connection (h2_code code) last_stream (show_debug debug) a
    | Closed { connection; error } ->
        let a = age name connection in
        closes := (name, connection, a, error) :: !closes;
        pr "%s: connection %d closed: %s (age %.0f s)" name connection
          (match error with Some e -> e | None -> "orderly")
          a
    | Ping_sent { connection } ->
        incr pings;
        pr "%s: connection %d: PING" name connection
    | Ping_acked { connection; rtt } ->
        rtts := rtt :: !rtts;
        pr "%s: connection %d: PING acknowledged in %.3f s" name connection rtt

  (* {1 Streams} *)

  (* Each stream's opening (time, token), and their ends. *)
  let opened : (string, float * int) Hashtbl.t = Hashtbl.create 7
  let last_end : (string, float) Hashtbl.t = Hashtbl.create 7

  type ended = {
    key : string;
    at : float;
    lifetime : float;
    status : Status.t;
    next : float option;
    token : int;
    token_expired : bool;
  }

  let ends = ref []
  let reopen_delays = ref []

  let stream_opened key =
    let t = now () and tok = current_token () in
    Hashtbl.replace opened key (t, tok);
    match Hashtbl.find_opt last_end key with
    | Some e ->
        reopen_delays := (t -. e) :: !reopen_delays;
        pr "%s: opened again %.2f s after its end (token #%d)" key (t -. e) tok
    | None -> pr "%s: opened (token #%d)" key tok

  let rec stream_ended key status next =
    match Hashtbl.find_opt opened key with
    | None ->
        (* Ended by the check (stopping), or never opened. *)
        pr "%s: ended: %s" key (show_status status)
    | Some (since, tok) -> stream_ended' key status next since tok

  and stream_ended' key status next since tok =
    let t = now () in
    Hashtbl.remove opened key;
    Hashtbl.replace last_end key t;
    let token_expired =
      match token_expiry tok with Some e -> t >= e | None -> false
    in
    ends :=
      {
        key;
        at = t;
        lifetime = t -. since;
        status;
        next;
        token = tok;
        token_expired;
      }
      :: !ends;
    pr "%s: ended after %.0f s: %s; %s; token #%d %s" key (t -. since)
      (show_status status)
      (match next with
      | Some d -> Printf.sprintf "again in %.2f s" d
      | None -> "not again")
      tok
      (match token_expiry tok with
      | Some e when token_expired -> Printf.sprintf "expired at t=%.0f" e
      | Some e -> Printf.sprintf "expires at t=%.0f" e
      | None -> "")

  (* Streams ended by the check: those opened with [prefix]. *)
  let closed_here = ref [] (* key, opened, closed, token *)

  let close_streams prefix =
    let n = String.length prefix in
    Hashtbl.iter
      (fun key (t, tok) ->
        if String.length key >= n && String.sub key 0 n = prefix then (
          Hashtbl.remove opened key;
          let c = now () in
          closed_here := (key, t, c, tok) :: !closed_here;
          pr "%s: ended by the check after %.0f s; token #%d %s" key (c -. t)
            tok
            (match token_expiry tok with
            | Some e when c >= e -> Printf.sprintf "expired at t=%.0f" e
            | Some e -> Printf.sprintf "expires at t=%.0f" e
            | None -> "")))
      (Hashtbl.copy opened)

  (* {1 Pub/Sub} *)

  let topic = Printf.sprintf "projects/%s/topics/%s" project prefix

  let subscription_name label =
    Printf.sprintf "projects/%s/subscriptions/%s-%s" project prefix label

  let unary ch m ~params req =
    R.unary ~wait_for_ready:true ~timeout:30. ~request_params:params ch m req

  let topics = ref []
  let subscriptions = ref []

  let create_topic ch =
    topics := topic :: !topics;
    let* (_ : V1.Topic.t) =
      unary ch Rpc.Publisher.create_topic
        ~params:[ ("name", topic) ]
        (V1.Topic.make ~name:topic ())
    in
    R.return ()

  let create_subscription ch ?(exactly_once = false) ~deadline label =
    let name = subscription_name label in
    subscriptions := name :: !subscriptions;
    let* (_ : V1.Subscription.t) =
      unary ch Rpc.Subscriber.create_subscription
        ~params:[ ("name", name) ]
        (V1.Subscription.make ~name ~topic ~ack_deadline_seconds:deadline
           ~enable_exactly_once_delivery:exactly_once ())
    in
    R.return name

  (* What was published: the sequence number's time and message ids. *)
  let published : (int, float * string list) Hashtbl.t = Hashtbl.create 1024
  let publish_failures = ref 0
  let publish_retried = ref [] (* sequence numbers sent more than once *)
  let last_seq = ref 0

  let parse data =
    try Scanf.sscanf data "soak %d %f" (fun s t -> Some (s, t)) with _ -> None

  let publish ch seq =
    let rec go n =
      if n > 20 || stopping () then (
        if not (stopping ()) then
          fail "publish" (Printf.sprintf "message %d not published" seq);
        R.return ())
      else
        let sent = now () in
        let data = Printf.sprintf "soak %d %.6f" seq sent in
        let* r =
          attempt (fun () ->
              unary ch Rpc.Publisher.publish
                ~params:[ ("topic", topic) ]
                (V1.PublishRequest.make ~topic
                   ~messages:
                     [ V1.PubsubMessage.make ~data:(Bytes.of_string data) () ]
                   ()))
        in
        match r with
        | Ok (resp : V1.PublishResponse.t) ->
            let ids =
              match Hashtbl.find_opt published seq with
              | Some (_, l) -> l
              | None -> []
            in
            Hashtbl.replace published seq (sent, resp @ ids);
            last_seq := seq;
            if n > 1 then publish_retried := seq :: !publish_retried;
            R.return ()
        | Error e ->
            incr publish_failures;
            pr "publish %d failed (attempt %d): %s" seq n (error_to_string e);
            let* () = sleep_for 1. in
            go (n + 1)
    in
    go 1

  let in_idle t =
    match idle with Some (a, b) -> t >= a && t < b | None -> false

  let publisher ch () =
    let rec loop seq =
      let t = now () in
      if stopping () || t >= publish_until then (
        pr "publisher: %d messages published, %d failed attempts" (seq - 1)
          !publish_failures;
        R.return ())
      else if in_idle t then
        let* () = sleep_for 1. in
        loop seq
      else
        let* () = publish ch seq in
        let* () = sleep_until (t +. interval) in
        loop (seq + 1)
    in
    loop 1

  (* A subscription's deliveries. *)
  type sub = {
    label : string;
    name : string;
    exactly_once : bool;
    since : int; (* the first sequence number it is to receive *)
    deliveries : (int, (string * float) list) Hashtbl.t;
        (* seq: message id, time; newest first *)
    seen : (string, int) Hashtbl.t; (* message id: deliveries *)
    acked : (string, int) Hashtbl.t; (* message id: acks accepted *)
    nacked : (string, unit) Hashtbl.t;
    expired : (string, unit) Hashtbl.t;
    mutable ack_failed : int;
    mutable ack_expired : int;
    mutable times : float list; (* deliveries' times *)
    mutable handle : S.t option;
    mutable handler_failures : int;
  }

  exception Nack

  let is_hold seq = seq mod hold_every = 7 && seq <> over_seq
  let is_nack seq = seq mod nack_every = 3 && not (is_hold seq)

  (* From the time of sending in the message: a message often comes
     before its [Publish] has answered. *)
  let holdable sent = sent +. hold +. 30. < publish_until

  let record_ack r (m : Gcloud_pubsub.message) seq (res : P.ack_result) =
    match res with
    | Acked ->
        let n = 1 + Option.value (Hashtbl.find_opt r.acked m.id) ~default:0 in
        Hashtbl.replace r.acked m.id n;
        if n > 1 && r.exactly_once then
          fail r.label
            (Printf.sprintf "message %d acknowledged successfully %d times" seq
               n)
    | Failed f ->
        r.ack_failed <- r.ack_failed + 1;
        pr "%s: ack of %d failed: %s" r.label seq
          (match f with
          | Gcloud_pubsub.Invalid_ack_id -> "invalid ack id"
          | Transient s -> "transient " ^ s
          | Other_failure s -> "other " ^ s)
    | Expired ->
        r.ack_expired <- r.ack_expired + 1;
        pr "%s: ack of %d: lease expired before it" r.label seq

  let rec handle_of r =
    match r.handle with
    | Some h -> R.return h
    | None ->
        let* () = R.sleep 0.1 in
        handle_of r

  let handler r (m : Gcloud_pubsub.message) =
    let t = now () in
    match parse m.data with
    | None ->
        pr "%s: a message not of this run" r.label;
        R.return ()
    | Some (seq, sent) ->
        let n = 1 + Option.value (Hashtbl.find_opt r.seen m.id) ~default:0 in
        Hashtbl.replace r.seen m.id n;
        let l = Option.value (Hashtbl.find_opt r.deliveries seq) ~default:[] in
        Hashtbl.replace r.deliveries seq ((m.id, t) :: l);
        r.times <- t :: r.times;
        if n > 1 then
          pr "%s: message %d delivered again (delivery %d)" r.label seq n;
        let ack () =
          let* h = handle_of r in
          let* res = S.ack h m in
          record_ack r m seq res;
          R.return ()
        in
        let first = n = 1 && r.label <> "probe" in
        if first && seq = over_seq then (
          pr "%s: holding message %d for %.0f s (past max_extension %.0f s)"
            r.label seq over_hold max_extension;
          let* () = R.sleep over_hold in
          ack ())
        else if first && is_hold seq && holdable sent then (
          pr "%s: holding message %d for %.0f s" r.label seq hold;
          let* () = R.sleep hold in
          ack ())
        else if first && is_nack seq then (
          Hashtbl.replace r.nacked m.id ();
          R.fail Nack)
        else ack ()

  let on_sub_event r (e : P.event) =
    let key i = Printf.sprintf "pubsub %s stream %d" r.label i in
    match e with
    | Stream_opened i -> stream_opened (key i)
    | Stream_ended { stream; status; reopen_in } ->
        stream_ended (key stream) status reopen_in
    | Properties { exactly_once; ordering } ->
        pr "%s: properties: exactly-once %b, ordering %b" r.label exactly_once
          ordering
    | Handler_failed (_, Nack) -> r.handler_failures <- r.handler_failures + 1
    | Handler_failed (_, e) ->
        r.handler_failures <- r.handler_failures + 1;
        fail r.label ("handler failed: " ^ Printexc.to_string e)
    | Ack_failed _ -> () (* the ack's result, reported by the handler *)
    | Ack_request_failed e ->
        pr "%s: ack request failed: %s" r.label (error_to_string e)
    | Lease_expired m ->
        Hashtbl.replace r.expired m.id ();
        pr "%s: lease of %s let go" r.label m.data

  let new_sub ?(exactly_once = false) ~since label name =
    {
      label;
      name;
      exactly_once;
      since;
      deliveries = Hashtbl.create 1024;
      seen = Hashtbl.create 1024;
      acked = Hashtbl.create 1024;
      nacked = Hashtbl.create 16;
      expired = Hashtbl.create 16;
      ack_failed = 0;
      ack_expired = 0;
      times = [];
      handle = None;
      handler_failures = 0;
    }

  let settings = { P.default with max_extension }

  let start_sub ch r =
    let h =
      R.sub (S.start ~settings ~on_event:(on_sub_event r) ch r.name (handler r))
    in
    r.handle <- Some h;
    h

  let missing r =
    Hashtbl.fold
      (fun seq _ acc ->
        if seq >= r.since && not (Hashtbl.mem r.deliveries seq) then seq :: acc
        else acc)
      published []

  (* {1 BigQuery Storage} *)

  let bq_blocks = ref 0
  let bq_rows = ref 0
  let bq_bytes = ref 0
  let retries = ref [] (* stream, time, status, offset, delay *)

  (* Per stream: the next offset, the digest chained over its rows, and
     the chain at the end of each block (offset, chain). *)
  let next_offset = Hashtbl.create 2
  let chain = Hashtbl.create 2
  let boundaries : (int, (int * int) list) Hashtbl.t = Hashtbl.create 2

  let row_hash acc (row : Gcloud_bigquery.Row.t) =
    Hashtbl.hash (acc, Hashtbl.hash_param 64 256 row)

  let on_reader_event label (e : B.event) =
    let key i = Printf.sprintf "bigquery %s stream %d" label i in
    match e with
    | Retry { stream; status; offset; delay } ->
        if label = "read" then
          retries := (stream, now (), status, offset, delay) :: !retries;
        pr "%s: retry at offset %d" (key stream) offset;
        stream_ended (key stream) status (Some delay);
        (* The reader starts it again after the delay. *)
        Hashtbl.replace opened (key stream) (now () +. delay, current_token ());
        reopen_delays := delay :: !reopen_delays
    | Stream_done { stream; rows } ->
        pr "%s: read to its end, %d rows" (key stream) rows;
        Hashtbl.remove opened (key stream)

  (* The calls of a reader are reported as streams: opened when it
     starts. *)
  let reader_streams label (session : B.session) streams =
    List.iteri
      (fun i _ ->
        if List.mem i streams then
          stream_opened (Printf.sprintf "bigquery %s stream %d" label i))
      session.streams

  let bq_session = ref None
  let bq_reader = ref None

  let slow_read ch avro () =
    let* (session : B.session) =
      R.Bqs.create_session ~billing_project:project ~max_streams:2
        ~selected_fields:fields ch ~project:table_project ~dataset:table_dataset
        table
    in
    bq_session := Some session;
    pr
      "bigquery: session on %s.%s.%s (%s): %d stream(s), %d rows and %d bytes \
       estimated"
      table_project table_dataset table (String.concat "," fields)
      (List.length session.streams)
      session.estimated_row_count session.estimated_bytes_scanned;
    expect "bigquery" (List.length session.streams = 2) "not two streams";
    let avro =
      match avro session with Ok a -> a | Error e -> failwith ("avro: " ^ e)
    in
    let r =
      R.bqs (R.Bqs.Reader.create ~on_event:(on_reader_event "read") ch session)
    in
    bq_reader := Some r;
    reader_streams "read" session [ 0; 1 ];
    List.iteri
      (fun i _ ->
        Hashtbl.replace next_offset i 0;
        Hashtbl.replace chain i 0;
        Hashtbl.replace boundaries i [])
      session.streams;
    let rec loop () =
      let* b = R.Bqs.Reader.next r in
      match b with
      | _ when stopping () -> R.return ()
      | None -> R.return ()
      | Some (b : B.block) ->
          let expected = Hashtbl.find next_offset b.stream in
          if b.offset <> expected then
            fail "bigquery"
              (Printf.sprintf "stream %d: a block at %d, expected %d" b.stream
                 b.offset expected);
          let data = match b.data with `Avro d | `Arrow d -> d in
          (match
             B.Avro.fold ~rows:b.row_count avro data row_hash
               (Hashtbl.find chain b.stream)
           with
          | Ok c -> Hashtbl.replace chain b.stream c
          | Error e -> fail "bigquery" ("rows that do not decode: " ^ e));
          let off = b.offset + b.row_count in
          Hashtbl.replace next_offset b.stream off;
          Hashtbl.replace boundaries b.stream
            ((off, Hashtbl.find chain b.stream)
            :: Hashtbl.find boundaries b.stream);
          incr bq_blocks;
          bq_rows := !bq_rows + b.row_count;
          bq_bytes := !bq_bytes + String.length data;
          if !bq_blocks <= 4 || !bq_blocks mod 20 = 0 then
            pr "bigquery: block %d: stream %d, rows %d to %d, %d bytes"
              !bq_blocks b.stream b.offset off (String.length data);
          let* () = sleep_for pace in
          loop ()
    in
    loop ()

  (* Closes the slow read at its time (or on an interruption). *)
  let closer () =
    let* () = sleep_until bq_until in
    (match !bq_reader with
    | Some r ->
        pr "bigquery: closing the slow read";
        close_streams "bigquery read ";
        R.Bqs.Reader.close r
    | None -> ());
    R.return ()

  (* Each stream read again from its start, up to where the slow read
     stopped, the chained digest compared at each of its block ends. *)
  let verify ch avro () =
    match !bq_session with
    | None -> R.return ()
    | Some session ->
        let avro =
          match avro session with Ok a -> a | Error e -> failwith e
        in
        let verified = ref 0 in
        let rec each = function
          | [] -> R.return ()
          | i :: rest ->
              let n =
                Option.value (Hashtbl.find_opt next_offset i) ~default:0
              in
              let marks =
                List.rev
                  (Option.value (Hashtbl.find_opt boundaries i) ~default:[])
              in
              if n = 0 || stopping () then each rest
              else
                let r =
                  R.bqs
                    (R.Bqs.Reader.create ~on_event:(on_reader_event "verify")
                       ~streams:[ i ] ch session)
                in
                reader_streams "verify" session [ i ];
                let marks = ref marks and c = ref 0 and k = ref 0 in
                let mismatch = ref None in
                let rec loop () =
                  if !k >= n || stopping () then R.return ()
                  else
                    let* b = R.Bqs.Reader.next r in
                    match b with
                    | None -> R.return ()
                    | Some (b : B.block) ->
                        let data =
                          match b.data with `Avro d | `Arrow d -> d
                        in
                        verified := !verified + String.length data;
                        (match
                           B.Avro.fold ~rows:b.row_count avro data
                             (fun () row ->
                               if !k < n then (
                                 c := row_hash !c row;
                                 incr k;
                                 match !marks with
                                 | (off, h) :: rest when off = !k ->
                                     marks := rest;
                                     if h <> !c && !mismatch = None then
                                       mismatch := Some off
                                 | _ -> ()))
                             ()
                         with
                        | Ok () -> ()
                        | Error e -> fail "verify" e);
                        loop ()
                in
                let* () = loop () in
                close_streams "bigquery verify ";
                R.Bqs.Reader.close r;
                (match !mismatch with
                | Some off ->
                    fail "bigquery"
                      (Printf.sprintf
                         "stream %d: rows differ from the slow read's before \
                          offset %d"
                         i off)
                | None ->
                    if !k >= n then
                      pr
                        "bigquery: stream %d read again: its %d rows equal the \
                         slow read's (%d block ends compared)"
                        i n
                        (List.length
                           (Option.value
                              (Hashtbl.find_opt boundaries i)
                              ~default:[]))
                    else if not (stopping ()) then
                      fail "bigquery"
                        (Printf.sprintf "stream %d read again: %d rows of %d" i
                           !k n));
                each rest
        in
        let* () = each (List.init (List.length session.streams) Fun.id) in
        pr "bigquery: %d bytes read again" !verified;
        bq_bytes := !bq_bytes + !verified;
        R.return ()

  (* {1 Samples} *)

  (* A sample: the anonymous rss (bytes), the open file descriptors, the
     calls open per channel, and the OCaml heap's live words besides the
     check's own records, after a full major collection (none with
     GCLOUD_SOAK_HEAP=2). *)
  type sample = {
    at : float;
    anon : int;
    fds : int;
    ps_calls : int;
    bq_calls : int;
    sdk_words : int option;
  }

  let samples : sample list ref = ref []
  let finished = ref false

  let open_calls ch =
    List.fold_left
      (fun n (c : Client.connection_info) -> n + c.calls)
      0 (R.Channel.connections ch)

  (* A channel's counters and connections. *)
  let channel_stats name ch =
    let s = R.Channel.stats ch in
    pr
      "%s: opened %d, connect failures %d, failures %d, goaways %d, requests \
       %d, busy PINGs %d, idle PINGs %d, unanswered PINGs %d, PINGs after \
       cancels %d; connections [%s]"
      name s.opened s.connect_failures s.failures s.goaways s.requests
      s.busy_pings s.idle_pings s.unanswered_pings s.check_pings
      (String.concat "; "
         (List.map
            (fun (c : Client.connection_info) ->
              Printf.sprintf "#%d %d calls, %.0f s%s" c.number c.calls c.age
                (if c.leaving then ", leaving" else ""))
            (R.Channel.connections ch)))

  let subs = ref []

  (* The check's own records (deliveries, publications, samples...: they
     grow with the messages): plain data, which the SDK's values do not
     reach. *)
  let own () =
    [
      Obj.repr (published, !samples, rtts, ends, reopen_delays, closed_here);
      Obj.repr (goaways, closes, failures, ready_at, opened, last_end);
      Obj.repr (retries, next_offset, chain, boundaries);
      Obj.repr
        (List.map
           (fun r ->
             (r.deliveries, r.seen, r.acked, r.nacked, r.expired, r.times))
           !subs);
    ]

  (* With GCLOUD_SOAK_HEAP, what the check's own records take and, besides
     them, what is reachable from Pub/Sub's channel, then from the
     subscribers, then from BigQuery's channel and reader, in MiB. The
     callbacks the check gives a channel reach the check's other values:
     the first of those counts takes the rest. *)
  let owners ps bq =
    let mib w = float (w * (Sys.word_size / 8)) /. 1048576. in
    let words l = reachable_words (Obj.repr l) in
    let own = own () in
    let handles = List.filter_map (fun r -> r.handle) !subs in
    let a = words own in
    let b = words (Obj.repr ps :: own) in
    let c = words (Obj.repr handles :: Obj.repr ps :: own) in
    let d =
      words (Obj.repr (bq, !bq_reader) :: Obj.repr handles :: Obj.repr ps :: own)
    in
    Printf.sprintf
      "reachable: check %.2f MiB, pubsub channel %.2f MiB, subscribers %.2f \
       MiB, bigquery %.2f MiB"
      (mib a)
      (mib (b - a))
      (mib (c - b))
      (mib (d - c))

  let channel_counts name ch =
    let s = R.Channel.stats ch in
    Printf.sprintf "%s %d connections, opened %d, goaways %d, requests %d" name
      (List.length (R.Channel.connections ch))
      s.opened s.goaways s.requests

  let sampler ps bq () =
    let rec loop () =
      let all = rss () in
      let at = now () and anon = rss_anon () and fds = fds () in
      let brk, _, _, _ = smaps () in
      let figures () = Option.map (fun _ -> malloc_figures ()) malloc_samples in
      let m_before = figures () in
      let st = heap_stat () in
      let m_collected = figures () in
      let sdk_words =
        if collect then
          Some (st.live_words - reachable_words (Obj.repr (own ())))
        else None
      in
      let m_walked = figures () in
      let s =
        {
          at;
          anon;
          fds;
          ps_calls = open_calls ps;
          bq_calls = open_calls bq;
          sdk_words;
        }
      in
      samples := s :: !samples;
      pr
        "sample: rss %.1f MiB, anonymous %.1f MiB (malloc's brk heap %.1f \
         MiB), %d fds, calls open: pubsub %d, bigquery %d%s"
        (float all /. 1048576.)
        (float anon /. 1048576.)
        (float brk /. 1024.)
        fds s.ps_calls s.bq_calls
        (match sdk_words with
        | Some w ->
            Printf.sprintf "; live besides the check's records %.2f MiB"
              (mib_of_words w)
        | None -> "");
      let heap = Option.map (fun _ -> heap_line st) heap_samples in
      Option.iter
        (fun h ->
          pr "heap: %s; %s; %s; %s" h
            (channel_counts "pubsub" ps)
            (channel_counts "bigquery" bq)
            (owners ps bq))
        heap;
      (match (m_before, m_collected, m_walked) with
      | Some a, Some b, Some c ->
          let trimmed =
            if malloc_samples = Some `Trim then (
              malloc_trim ();
              "; after malloc_trim: " ^ malloc_figures ())
            else ""
          in
          pr
            "malloc (MiB): before the collection: %s; after it: %s; after the \
             walk of the check's records: %s%s"
            a b c trimmed
      | _ -> ());
      channel_stats "pubsub" ps;
      channel_stats "bigquery" bq;
      if !finished then R.return ()
      else
        let next = now () +. sample_every in
        let rec wait () =
          if !finished || now () >= next then R.return ()
          else
            let* () = R.sleep (Float.min 1. (next -. now ())) in
            wait ()
        in
        let* () = wait () in
        loop ()
    in
    loop ()

  (* {1 Cleanup} *)

  let delete what f =
    let* r = attempt f in
    (match r with
    | Ok () -> pr "deleted %s" what
    | Error (G.Error e) when Status.code_of_error e = Some Code.Not_found ->
        pr "%s: not found" what
    | Error e -> fail ("delete " ^ what) (error_to_string e));
    R.return ()

  let rec each f = function
    | [] -> R.return ()
    | x :: l ->
        let* () = f x in
        each f l

  let cleanup ch =
    let* () =
      each
        (fun subscription ->
          delete subscription (fun () ->
              unary ch Rpc.Subscriber.delete_subscription
                ~params:[ ("subscription", subscription) ]
                (V1.DeleteSubscriptionRequest.make ~subscription ())))
        (List.rev !subscriptions)
    in
    each
      (fun topic ->
        delete topic (fun () ->
            unary ch Rpc.Publisher.delete_topic
              ~params:[ ("topic", topic) ]
              (V1.DeleteTopicRequest.make ~topic ())))
      (List.rev !topics)

  (* The project's topics and subscriptions whose name starts with [p]. *)
  let list ch p =
    let ours name =
      match String.rindex_opt name '/' with
      | Some i ->
          let n = String.sub name (i + 1) (String.length name - i - 1) in
          String.length n >= String.length p
          && String.sub n 0 (String.length p) = p
      | None -> false
    in
    let project_name = "projects/" ^ project in
    let rec topics token acc =
      let* (r : V1.ListTopicsResponse.t) =
        unary ch Rpc.Publisher.list_topics
          ~params:[ ("project", project_name) ]
          (V1.ListTopicsRequest.make ~project:project_name ~page_size:1000
             ~page_token:token ())
      in
      let acc =
        acc
        @ List.filter ours (List.map (fun (t : V1.Topic.t) -> t.name) r.topics)
      in
      if r.next_page_token = "" then R.return acc
      else topics r.next_page_token acc
    in
    let rec subs token acc =
      let* (r : V1.ListSubscriptionsResponse.t) =
        unary ch Rpc.Subscriber.list_subscriptions
          ~params:[ ("project", project_name) ]
          (V1.ListSubscriptionsRequest.make ~project:project_name
             ~page_size:1000 ~page_token:token ())
      in
      let acc =
        acc
        @ List.filter ours
            (List.map (fun (t : V1.Subscription.t) -> t.name) r.subscriptions)
      in
      if r.next_page_token = "" then R.return acc
      else subs r.next_page_token acc
    in
    let* t = topics "" [] in
    let* s = subs "" [] in
    R.return (t, s)

  (* {1 The run} *)

  let stop_sub r =
    match r.handle with
    | None -> R.return ()
    | Some h ->
        close_streams (Printf.sprintf "pubsub %s " r.label);
        let* () = S.stop ~grace:10. h in
        let* w = attempt (fun () -> S.wait h) in
        (match w with
        | Ok () -> ()
        | Error e -> fail r.label ("the subscriber failed: " ^ error_to_string e));
        let held, _ = S.held h in
        pr "%s: stopped; %d running, %d held" r.label (S.running h) held;
        R.return ()

  (* Waits for every message published to reach every subscription (and
     their handlers to end), at most [drain_timeout] s. *)
  let drain () =
    let until = now () +. drain_timeout in
    let rec go () =
      let all =
        List.for_all
          (fun r ->
            missing r = []
            && match r.handle with Some h -> S.running h = 0 | None -> true)
          !subs
      in
      if all || stopping () || now () >= until then R.return ()
      else
        let* () = R.sleep 1. in
        go ()
    in
    let* () = go () in
    pr "drained";
    R.return ()

  let probe ch () =
    (* Shortly before the first token's refresh, so that the probe's
       stream opens with it, and lives past its expiry. *)
    let at =
      match !tokens with
      | [] -> 0.5 *. duration
      | l -> (
          let first = List.nth l (List.length l - 1) in
          match first.expiry with
          | Some e ->
              let t = e -. start_time -. Gcloud_auth.refresh_margin -. 90. in
              if t > 0.3 *. duration && e -. start_time +. 120. < publish_until
              then t
              else 0.5 *. duration
          | None -> 0.5 *. duration)
    in
    pr "probe: at t=%.0f" at;
    let* () = sleep_until at in
    if stopping () then R.return ()
    else
      let* name = create_subscription ch ~deadline:10 "probe" in
      (* Published once the subscription exists: the publisher sends one
         message at a time, the one after [last_seq] may have gone
         before. *)
      let since = !last_seq + 2 in
      let r = new_sub ~since "probe" name in
      subs := !subs @ [ r ];
      pr "probe: subscription created (token #%d), from message %d"
        (current_token ()) since;
      ignore (start_sub ch r : S.t);
      R.return ()

  (* Memory, after warm-up, in two parts.

     The OCaml heap's live words besides the check's own records, after a
     full major collection: the SDK's retention. The medians of the first
     and last thirds of the samples may differ by 1 MiB: the figure moves
     by less than 0.1 MiB over 40 minutes (Eio), and by 0.5 MiB at once
     when BigQuery's slow read ends; a retention of 1 KB per message
     published (one every 2 s) exceeds the margin in 75 minutes.

     The anonymous resident set: no sample over the median of the first
     third by more than 12 MiB (16 MiB for runs under 30 minutes). With a
     full major collection each minute, its highest sample after warm-up
     is 1.9 to 3.6 MiB over that median in runs of 40 and 75 minutes; a
     retention outside the OCaml heap (buffers) of 4 KB per message
     exceeds the margin in 150 minutes. Without the collections
     (GCLOUD_SOAK_HEAP=2), the resident set follows the heap the GC lets
     grow, several times the live data: it is reported, not judged. *)
  let rss_check () =
    let l = List.filter (fun s -> s.at >= warmup) (List.rev !samples) in
    let n = List.length l in
    if n < 6 then pr "memory: %d samples after warm-up, too few to judge" n
    else
      let third = n / 3 in
      let first = List.filteri (fun i _ -> i < third) l
      and last = List.filteri (fun i _ -> i >= n - third) l in
      let mib b = b /. 1048576. in
      let m f l = median (List.map f l) in
      (match
         ( List.filter_map (fun s -> s.sdk_words) first,
           List.filter_map (fun s -> s.sdk_words) last )
       with
      | (_ :: _ as a), (_ :: _ as b) ->
          let words l = median (List.map float l) in
          let a = mib_of_words (int_of_float (words a))
          and b = mib_of_words (int_of_float (words b)) in
          let margin = 1. in
          pr
            "memory: after warm-up, median live words besides the check's \
             records %.2f MiB (first third) then %.2f MiB (last third); margin \
             %.0f MiB"
            a b margin;
          expect "memory"
            (b -. a <= margin)
            "live words besides the check's records grew beyond the margin"
      | _ -> pr "memory: live words not measured (GCLOUD_SOAK_HEAP=2)");
      let base = m (fun s -> float s.anon) first in
      let top = List.fold_left (fun t s -> Int.max t s.anon) 0 l in
      let margin = (if duration >= 1800. then 12. else 16.) *. 1048576. in
      pr
        "memory: after warm-up, anonymous rss at most %.1f MiB, median of the \
         first third %.1f MiB, last third %.1f MiB; ceiling %.1f MiB%s"
        (mib (float top))
        (mib base)
        (mib (m (fun s -> float s.anon) last))
        (mib (base +. margin))
        (if collect then "" else " (not judged: GCLOUD_SOAK_HEAP=2)");
      if collect then
        expect "memory"
          (float top <= base +. margin)
          "anonymous rss over the ceiling";
      let f l = m (fun s -> float s.fds) l in
      expect "file descriptors"
        (f last -. f first <= 4.)
        (Printf.sprintf "%.0f then %.0f" (f first) (f last))

  let summary () =
    pr "--- summary (%s, %.0f s run)" R.name (now ());
    pr "tokens: %d fetched, %d calls refused UNAUTHENTICATED"
      (List.length !tokens) !rejections;
    List.iter
      (fun t ->
        pr "  token #%d at t=%.0f, expiry %s" t.no t.fetched
          (match t.expiry with
          | Some e -> Printf.sprintf "t=%.0f" (e -. start_time)
          | None -> "unknown"))
      (List.rev !tokens);
    pr
      "connections: %d GOAWAY, %d closed, %d failed attempts, %d PINGs (rtt %s)"
      (List.length !goaways) (List.length !closes) !connect_failures !pings
      (distribution !rtts);
    List.iter
      (fun (n, c, a, l, code, d) ->
        pr "  %s connection %d: GOAWAY %s last %d debug \"%s\" at age %.0f s" n
          c (h2_code code) l (show_debug d) a)
      (List.rev !goaways);
    List.iter
      (fun (n, c, a, e) ->
        pr "  %s connection %d: closed at age %.0f s: %s" n c a
          (Option.value e ~default:"orderly"))
      (List.rev !closes);
    pr "stream ends: %d; reopened after %s" (List.length !ends)
      (distribution !reopen_delays);
    List.iter
      (fun e ->
        pr "  %s: t=%.0f after %.0f s: %s; token #%d %s" e.key e.at e.lifetime
          (show_status e.status) e.token
          (if e.token_expired then "(expired)" else "(valid)"))
      (List.rev !ends);
    List.iter
      (fun (key, t, c, tok) ->
        pr "  %s: from t=%.0f to t=%.0f (%.0f s), token #%d %s" key t c (c -. t)
          tok
          (match token_expiry tok with
          | Some e when c >= e ->
              Printf.sprintf "past its token's expiry (t=%.0f) by %.0f s" e
                (c -. e)
          | Some e -> Printf.sprintf "(expiry t=%.0f)" e
          | None -> ""))
      (List.rev !closed_here);
    Hashtbl.iter
      (fun key (t, tok) ->
        let past =
          match token_expiry tok with
          | Some e when now () >= e ->
              Printf.sprintf "past its token's expiry (t=%.0f) by %.0f s" e
                (now () -. e)
          | Some e -> Printf.sprintf "token expires at t=%.0f" e
          | None -> ""
        in
        pr "  %s: open since t=%.0f (%.0f s), token #%d, %s" key t
          (now () -. t)
          tok past)
      opened;
    pr "published: %d messages, %d failed attempts, retried: [%s]"
      (Hashtbl.length published) !publish_failures
      (String.concat " " (List.map string_of_int !publish_retried));
    List.iter
      (fun r ->
        let deliveries = List.length r.times in
        let distinct = Hashtbl.length r.deliveries in
        let latencies =
          Hashtbl.fold
            (fun seq l acc ->
              match (Hashtbl.find_opt published seq, List.rev l) with
              | Some (sent, _), (_, t) :: _ -> (t -. sent) :: acc
              | _ -> acc)
            r.deliveries []
        in
        let gap =
          let ts =
            List.filter
              (fun t -> t <= publish_until && not (in_idle t))
              (List.sort compare r.times)
          in
          let rec go best = function
            | a :: (b :: _ as rest) ->
                go (if b -. a > fst best then (b -. a, a) else best) rest
            | _ -> best
          in
          go (0., 0.) ts
        in
        pr
          "%s: %d deliveries of %d messages; latency %s; longest gap %.1f s \
           (from t=%.0f)"
          r.label deliveries distinct (distribution latencies) (fst gap)
          (snd gap);
        (* Every delivery beyond a message's first, explained. *)
        let after_nack = ref 0
        and after_expiry = ref 0
        and duplicate_publish = ref 0
        and unexplained = ref [] in
        Hashtbl.iter
          (fun seq l ->
            let ids = List.sort_uniq compare (List.map fst l) in
            duplicate_publish := !duplicate_publish + List.length ids - 1;
            List.iter
              (fun id ->
                let n = List.length (List.filter (fun (i, _) -> i = id) l) in
                if n > 1 then
                  if Hashtbl.mem r.nacked id then
                    after_nack := !after_nack + n - 1
                  else if Hashtbl.mem r.expired id then
                    after_expiry := !after_expiry + n - 1
                  else unexplained := (seq, n - 1) :: !unexplained)
              ids)
          r.deliveries;
        pr
          "  again: %d after a nack (%d nacked), %d after a lease let go (%d), \
           %d messages published twice, unexplained: [%s]"
          !after_nack (Hashtbl.length r.nacked) !after_expiry
          (Hashtbl.length r.expired) !duplicate_publish
          (String.concat " "
             (List.map
                (fun (s, n) -> Printf.sprintf "%d (x%d)" s n)
                !unexplained));
        let acked_twice =
          Hashtbl.fold (fun _ n acc -> if n > 1 then acc + 1 else acc) r.acked 0
        in
        pr
          "  acks accepted: %d (%d messages more than once); failed %d; \
           expired %d"
          (Hashtbl.fold (fun _ n acc -> acc + n) r.acked 0)
          acked_twice r.ack_failed r.ack_expired;
        (match r.handle with
        | Some h ->
            let st = S.stats h in
            pr
              "  stats: received %d, acked %d, nacked %d, extensions %d, \
               expired %d, streams opened %d, stream requests %d, unary %d"
              st.received st.acked st.nacked st.extensions st.expired
              st.streams_opened st.stream_requests st.unary_requests
        | None -> ());
        let m = missing r in
        expect r.label (m = [])
          (Printf.sprintf "%d messages never received: [%s]" (List.length m)
             (String.concat " " (List.map string_of_int (List.sort compare m)))))
      !subs;
    pr
      "bigquery: %d blocks, %d rows, %d bytes of rows read (slow read and \
       again), %d retries"
      !bq_blocks !bq_rows !bq_bytes (List.length !retries);
    List.iter
      (fun (s, t, st, off, d) ->
        pr "  stream %d: t=%.0f %s at offset %d, again in %.2f s" s t
          (show_status st) off d)
      (List.rev !retries);
    (match !bq_reader with
    | Some r ->
        let st = R.Bqs.Reader.stats r in
        pr
          "  reader: %d calls, %d responses, %d rows, %d bytes received, %d \
           retries, throttle at most %d%%"
          st.calls st.responses st.rows st.bytes st.retries st.max_throttle;
        Hashtbl.iter
          (fun i off ->
            let o = R.Bqs.Reader.offset r i in
            pr "  stream %d: %d rows taken, the reader's offset %d" i off o;
            expect "bigquery" (o = off) "offset differs")
          next_offset
    | None -> ());
    rss_check ()

  let run () =
    pr "soak (%s): %.0f s, resources %s-*, %s" R.name duration prefix
      (if smoke then "smoke" else "soak");
    pr
      "schedule: publish every %.1f s until t=%.0f%s; hold %.0f s (1 in %d), \
       over max_extension %.0f s: message %d held %.0f s; nack 1 in %d; \
       bigquery until t=%.0f, a block every %.0f s"
      interval publish_until
      (match idle with
      | Some (a, b) -> Printf.sprintf " (idle from t=%.0f to t=%.0f)" a b
      | None -> "")
      hold hold_every max_extension over_seq over_hold nack_every bq_until pace;
    let* auth = R.auth () in
    let creds = credentials auth in
    let ps =
      R.channel
        ~on_event:(on_channel_event "pubsub")
        ~credentials:creds "pubsub.googleapis.com"
    in
    let bq =
      R.channel
        ~on_event:(on_channel_event "bigquery")
        ~credentials:creds "bigquerystorage.googleapis.com"
    in
    let avro (s : B.session) =
      match s.avro_schema with
      | Some a -> B.Avro.of_schema a
      | None -> Error "no Avro schema"
    in
    let* () =
      R.catch
        (fun () ->
          let* () = create_topic ps in
          let* ord = create_subscription ps ~deadline:10 "ordinary" in
          let* eo =
            create_subscription ps ~exactly_once:true ~deadline:60
              "exactly-once"
          in
          pr "created the topic and two subscriptions";
          let r1 = new_sub ~since:1 "ordinary" ord in
          let r2 = new_sub ~exactly_once:true ~since:1 "exactly-once" eo in
          subs := [ r1; r2 ];
          ignore (start_sub ps r1 : S.t);
          ignore (start_sub ps r2 : S.t);
          R.all
            [
              (fun () ->
                let* () =
                  R.all
                    [
                      (fun () ->
                        let* () = guard "publisher" (publisher ps) in
                        drain ());
                      (fun () ->
                        let* () = guard "bigquery" (slow_read bq avro) in
                        guard "verify" (verify bq avro));
                      (fun () -> guard "closer" closer);
                      (fun () -> guard "probe" (probe ps));
                    ]
                in
                finished := true;
                R.return ());
              (fun () -> guard "sampler" (sampler ps bq));
            ])
        (fun e ->
          fail "run" (error_to_string e);
          finished := true;
          R.return ())
    in
    let* () = each stop_sub !subs in
    (match !bq_reader with Some r -> R.Bqs.Reader.close r | None -> ());
    (* Every call ended: the counts come back to 0. *)
    let rec calls_closed n =
      let a = open_calls ps and b = open_calls bq in
      if a + b = 0 || n = 0 then R.return (a, b)
      else
        let* () = R.sleep 1. in
        calls_closed (n - 1)
    in
    let* a, b = calls_closed 15 in
    pr
      "calls open at the end: pubsub %d, bigquery %d; connections: pubsub %d, \
       bigquery %d"
      a b
      (List.length (R.Channel.connections ps))
      (List.length (R.Channel.connections bq));
    expect "calls" (a + b = 0) "calls still open";
    summary ();
    let* () = cleanup ps in
    let* () = R.Channel.shutdown ~grace:2. ps in
    R.Channel.shutdown ~grace:2. bq

  (* Deletes what a run could not (on a fresh channel), lists what is
     left. *)
  let final_cleanup () =
    let* auth = R.auth () in
    let ch =
      R.channel
        ~on_event:(fun _ -> ())
        ~credentials:(R.credentials_of auth) "pubsub.googleapis.com"
    in
    let* () = cleanup ch in
    let* r = attempt (fun () -> list ch check_prefix) in
    (match r with
    | Ok (t, s) ->
        let mine n =
          let p = "/" ^ prefix in
          let rec has i =
            i + String.length p <= String.length n
            && (String.sub n i (String.length p) = p || has (i + 1))
          in
          has 0
        in
        let own = List.filter mine (t @ s) in
        pr "left: %d topics, %d subscriptions named %s* (%d of this run)"
          (List.length t) (List.length s) check_prefix (List.length own);
        expect "cleanup" (own = []) (String.concat " " own)
    | Error e -> fail "listing" (error_to_string e));
    R.Channel.shutdown ~grace:2. ch

  let sweep () =
    let p = Printf.sprintf "%s%s-" check_prefix R.name in
    pr "soak (%s): sweep of %s*" R.name p;
    let* auth = R.auth () in
    let ch =
      R.channel
        ~on_event:(fun _ -> ())
        ~credentials:(R.credentials_of auth) "pubsub.googleapis.com"
    in
    let* t, s = list ch p in
    topics := t;
    subscriptions := s;
    pr "found %d topics, %d subscriptions" (List.length t) (List.length s);
    let* () = cleanup ch in
    R.Channel.shutdown ~grace:2. ch

  let main () =
    let* () =
      if Sys.getenv_opt "GCLOUD_CHECK_SWEEP" = Some "1" then
        guard "sweep" (fun () -> R.with_scope sweep)
      else
        let* () = guard "run" (fun () -> R.with_scope run) in
        guard "cleanup" (fun () -> R.with_scope final_cleanup)
    in
    pr "%s"
      (match !failures with
      | [] when !interrupted -> "INTERRUPTED (SIGINT or SIGTERM), no failure"
      | [] -> "all passed"
      | l ->
          Printf.sprintf "%d FAILED%s" (List.length l)
            (if !interrupted then " (INTERRUPTED)" else ""));
    R.return (if !failures = [] && not !interrupted then 0 else 1)
end

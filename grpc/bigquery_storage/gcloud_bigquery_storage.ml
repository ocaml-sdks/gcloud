module V1 = Gcloud_proto_bigquery_storage.V1
module Rpc = Gcloud_proto_bigquery_storage.Rpc.Big_query_read
module Code = Gcloud_grpc.Code
module Status = Gcloud_grpc.Status
module Backoff = Gcloud_grpc.Backoff
module G = Gcloud_runtime
module B = Gcloud_bigquery
module Avro = Avro_rows

type format = Avro | Arrow

type session = {
  name : string;
  table : string;
  format : format;
  schema : B.Schema.t option;
  avro_schema : string option;
  arrow_schema : string option;
  streams : string list;
  expire_time : Ptime.t option;
  estimated_row_count : int;
  estimated_bytes_scanned : int;
  raw : V1.ReadSession.t;
}

type block = {
  stream : int;
  offset : int;
  row_count : int;
  data : [ `Avro of string | `Arrow of string ];
  progress : (float * float) option;
  throttle_percent : int;
}

type settings = {
  max_receive : int;
  max_queued : int;
  backoff : Backoff.config;
  retry_for : float;
}

let default =
  {
    max_receive = 128 * 1024 * 1024;
    max_queued = 1;
    backoff = { initial = 0.1; multiplier = 1.3; jitter = 0.2; max = 60. };
    retry_for = 600.;
  }

type event =
  | Retry of { stream : int; status : Status.t; offset : int; delay : float }
  | Stream_done of { stream : int; rows : int }

type stats = {
  calls : int;
  responses : int;
  rows : int;
  bytes : int;
  retries : int;
  max_throttle : int;
}

(* {1 Statuses} *)

(* INTERNAL messages that Google's clients take for a stream broken off,
   not a failure of the read: Java's Errors.isRetryableInternalStatus,
   Python's _STREAM_RESUMPTION_INTERNAL_ERROR_MESSAGES. *)
let transport_causes =
  [
    "RST_STREAM";
    "Rst Stream";
    " Rst ";
    "Received unexpected EOS";
    "Connection closed with unknown cause";
    "HTTP/2 error code: INTERNAL_ERROR";
  ]

let contains s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  go 0

let retry_delay (st : Status.t) =
  List.find_map
    (function G.Details.Retry_info d -> Some d | _ -> None)
    st.details

let retryable (st : Status.t) =
  match st.code with
  | Unavailable | Unknown -> true
  | Internal ->
      st.origin = Response || List.exists (contains st.message) transport_causes
  | Resource_exhausted -> retry_delay st <> None
  | _ -> false

(* The status of a failure: a status's error (Status.to_error) back. *)
let status_of_exn = function
  | G.Error (Api e as err) -> (
      match Status.code_of_error err with
      | Some code ->
          Some
            {
              (Status.make ~origin:Server ~message:e.message code) with
              details = G.Details.of_error e;
            }
      | None -> None)
  | G.Error err -> (
      match Status.code_of_error err with
      | Some code ->
          Some
            (Status.make ~origin:Client
               ~message:(Format.asprintf "%a" G.pp_error err)
               code)
      | None -> None)
  | _ -> None

(* {1 Conversions} *)

let ptime_of_timestamp (ts : Google_types.Timestamp.Google.Protobuf.Timestamp.t)
    =
  Ptime.of_float_s (float ts.seconds +. (float ts.nanos *. 1e-9))

let timestamp_of_ptime t : Google_types.Timestamp.Google.Protobuf.Timestamp.t =
  let d, ps = Ptime.Span.to_d_ps (Ptime.to_span t) in
  {
    seconds = (d * 86400) + Int64.to_int (Int64.div ps 1_000_000_000_000L);
    nanos = Int64.to_int (Int64.div (Int64.rem ps 1_000_000_000_000L) 1000L);
  }

let bad_response reason =
  G.Error (Other (Unexpected { status = 200; reason; body = "" }))

let session_of_raw (r : V1.ReadSession.t) =
  let avro_schema, arrow_schema =
    match r.schema with
    | `Avro_schema s -> (Some s, None)
    | `Arrow_schema s -> (None, Some (Bytes.to_string s))
    | `not_set -> (None, None)
  in
  let format =
    match (r.data_format, arrow_schema) with
    | ARROW, _ | _, Some _ -> Arrow
    | _ -> Avro
  in
  let schema =
    match avro_schema with
    | Some s -> Result.map Option.some (B.Schema.of_avro s)
    | None -> Ok None
  in
  Result.map
    (fun schema ->
      {
        name = r.name;
        table = r.table;
        format;
        schema;
        avro_schema;
        arrow_schema;
        streams = r.streams;
        expire_time = Option.bind r.expire_time ptime_of_timestamp;
        estimated_row_count = r.estimated_row_count;
        estimated_bytes_scanned = r.estimated_total_bytes_scanned;
        raw = r;
      })
    schema

let table_path ~project ~dataset table =
  Printf.sprintf "projects/%s/datasets/%s/tables/%s" project dataset table

(* {1 Runners} *)

module type RUNNER = sig
  type 'a io

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val wait : (('a -> unit) -> unit -> unit) -> 'a io
  val now : unit -> float

  type scope

  val spawn : scope -> (unit -> unit io) -> unit
  val timer : scope -> float -> (unit -> unit) -> unit -> unit
  val on_release : scope -> (unit -> unit) -> unit

  type 'a scoped

  val scoped : (scope -> 'a) -> 'a scoped
  val with_scope : (scope -> 'a io) -> 'a io
end

module type S = sig
  type 'a io
  type 'a scoped
  type channel

  val create_session :
    ?billing_project:string ->
    ?selected_fields:string list ->
    ?row_restriction:string ->
    ?max_streams:int ->
    ?min_streams:int ->
    ?snapshot_time:Ptime.t ->
    ?format:format ->
    ?sample_percentage:float ->
    ?timeout:float ->
    channel ->
    project:string ->
    dataset:string ->
    string ->
    session io

  val split_stream :
    ?fraction:float ->
    ?timeout:float ->
    channel ->
    string ->
    (string * string) option io

  module Reader : sig
    type t

    val create :
      ?settings:settings ->
      ?on_event:(event -> unit) ->
      ?streams:int list ->
      ?offsets:(int * int) list ->
      channel ->
      session ->
      t scoped

    val next : t -> block option io
    val close : t -> unit
    val offset : t -> int -> int
    val stats : t -> stats
  end

  val fold_blocks :
    ?settings:settings ->
    ?on_event:(event -> unit) ->
    ?streams:int list ->
    channel ->
    session ->
    ('a -> block -> 'a io) ->
    'a ->
    'a io

  val fold_rows :
    ?settings:settings ->
    ?on_event:(event -> unit) ->
    ?streams:int list ->
    channel ->
    session ->
    ('a -> B.Row.t -> 'a io) ->
    'a ->
    'a io
end

module Make (R : RUNNER) (C : Gcloud_grpc.Client.S with type 'a io = 'a R.io) =
struct
  type 'a io = 'a R.io
  type 'a scoped = 'a R.scoped
  type channel = C.Channel.t

  let ( let* ) = R.bind
  let return = R.return
  let random = lazy (Random.State.make_self_init ())
  let jitter () = Random.State.float (Lazy.force random) 1.

  (* Waiting for a change: every waiter is woken. *)
  type cond = { mutable waiters : (unit -> unit) list }

  let broadcast c =
    let ws = c.waiters in
    c.waiters <- [];
    List.iter (fun k -> k ()) (List.rev ws)

  let remove_waiter c k = c.waiters <- List.filter (fun k' -> k' != k) c.waiters

  (* The next change, or [timeout] seconds. *)
  let wait_cond ?timeout scope c =
    R.wait (fun k ->
        let fired = ref false in
        let cancel_timer = ref ignore in
        let k' () =
          if not !fired then (
            fired := true;
            !cancel_timer ();
            k ())
        in
        c.waiters <- k' :: c.waiters;
        (match timeout with
        | Some d ->
            cancel_timer :=
              R.timer scope (Float.max 0. d) (fun () ->
                  remove_waiter c k';
                  k' ())
        | None -> ());
        fun () ->
          fired := true;
          remove_waiter c k';
          !cancel_timer ())

  let sleep d = R.with_scope (fun scope -> R.wait (fun k -> R.timer scope d k))

  (* Unary calls: again after UNAVAILABLE and DEADLINE_EXCEEDED (the
     service's configuration), at most [max_attempts] times. *)
  let max_attempts = 5

  let unary ?timeout ch m ~request_params req =
    let backoff = Backoff.create default.backoff in
    let rec go attempt =
      R.catch
        (fun () -> C.unary ?timeout ~request_params ch m req)
        (fun e ->
          match e with
          | G.Error err
            when attempt < max_attempts
                 &&
                 match Status.code_of_error err with
                 | Some (Unavailable | Deadline_exceeded) -> true
                 | _ -> false ->
              let* () = sleep (Backoff.failed backoff ~random:(jitter ())) in
              go (attempt + 1)
          | e -> R.fail e)
    in
    go 1

  let create_session ?billing_project ?(selected_fields = []) ?row_restriction
      ?(max_streams = 0) ?(min_streams = 0) ?snapshot_time ?(format = Avro)
      ?sample_percentage ?(timeout = 600.) ch ~project ~dataset table =
    let table = table_path ~project ~dataset table in
    let parent = "projects/" ^ Option.value billing_project ~default:project in
    let read_options =
      V1.ReadSession.TableReadOptions.make ~selected_fields ?row_restriction
        ?sample_percentage
        ~output_format_serialization_options:
          (match format with
          | Avro ->
              `Avro_serialization_options
                (V1.AvroSerializationOptions.make
                   ~enable_display_name_attribute:true ())
          | Arrow -> `not_set)
        ()
    in
    let read_session =
      V1.ReadSession.make ~table
        ~data_format:(match format with Avro -> AVRO | Arrow -> ARROW)
        ?table_modifiers:
          (Option.map
             (fun t ->
               V1.ReadSession.TableModifiers.make
                 ~snapshot_time:(timestamp_of_ptime t) ())
             snapshot_time)
        ~read_options ()
    in
    let* r =
      unary ~timeout ch Rpc.create_read_session
        ~request_params:[ ("read_session.table", table) ]
        (V1.CreateReadSessionRequest.make ~parent ~read_session
           ~max_stream_count:max_streams ~preferred_min_stream_count:min_streams
           ())
    in
    match session_of_raw r with
    | Ok s -> return s
    | Error e -> R.fail (bad_response ("BigQuery Storage session: " ^ e))

  let split_stream ?(fraction = 0.) ?(timeout = 600.) ch name =
    let* (r : V1.SplitReadStreamResponse.t) =
      unary ~timeout ch Rpc.split_read_stream
        ~request_params:[ ("name", name) ]
        (V1.SplitReadStreamRequest.make ~name ~fraction ())
    in
    match (r.primary_stream, r.remainder_stream) with
    | Some p, Some r when p <> "" && r <> "" -> return (Some (p, r))
    | _ -> return None

  module Reader = struct
    type stream = {
      index : int;
      name : string;
      mutable offset : int;  (** Rows received. *)
      mutable delivered : int;  (** Rows handed out by [next]. *)
      mutable slot : block option;
      mutable call :
        (V1.ReadRowsRequest.t, V1.ReadRowsResponse.t) C.stream option;
      mutable finished : bool;
      backoff : Backoff.t;
      mutable failing_since : float option;
    }

    type t = {
      channel : channel;
      session : session;
      s : settings;
      on_event : event -> unit;
      scope : R.scope;
      streams : stream array;
      changed : cond;
      mutable failure : exn option;
      mutable closed : bool;
      mutable next_index : int;
      mutable calls : int;
      mutable responses : int;
      mutable rows : int;
      mutable bytes : int;
      mutable retries : int;
      mutable max_throttle : int;
    }

    let report t e = try t.on_event e with _ -> ()

    let cancel_calls t =
      Array.iter
        (fun s ->
          Option.iter C.Stream.cancel s.call;
          s.call <- None)
        t.streams

    let close t =
      if not t.closed then (
        t.closed <- true;
        cancel_calls t;
        Array.iter (fun s -> s.slot <- None) t.streams;
        broadcast t.changed)

    let fail t e =
      if t.failure = None && not t.closed then (
        t.failure <- Some e;
        cancel_calls t;
        Array.iter (fun s -> s.slot <- None) t.streams;
        broadcast t.changed)

    let stopped t = t.closed || t.failure <> None

    let block_of t s (r : V1.ReadRowsResponse.t) =
      let data =
        match (r.rows, t.session.format) with
        | `Avro_rows a, Avro ->
            Ok (`Avro (Bytes.to_string a.serialized_binary_rows))
        | `Arrow_record_batch a, Arrow ->
            Ok (`Arrow (Bytes.to_string a.serialized_record_batch))
        | `not_set, Avro when r.row_count = 0 -> Ok (`Avro "")
        | `not_set, Arrow when r.row_count = 0 -> Ok (`Arrow "")
        | _ -> Error "rows not in the session's format"
      in
      match data with
      | Error e -> Error e
      | Ok _ when r.row_count < 0 -> Error "a negative row count"
      | Ok _ when r.uncompressed_byte_size <> None -> Error "compressed rows"
      | Ok data ->
          let progress =
            match r.stats with
            | Some (Some (p : V1.StreamStats.Progress.t)) ->
                Some (p.at_response_start, p.at_response_end)
            | _ -> None
          in
          Ok
            {
              stream = s.index;
              offset = s.offset;
              row_count = r.row_count;
              data;
              progress;
              throttle_percent = Option.value r.throttle_state ~default:0;
            }

    let bytes_of = function `Avro d | `Arrow d -> String.length d

    (* Reads a stream from its offset, again after a failure that may pass,
       until it ends, fails, or the reader stops. *)
    let rec run t s =
      if stopped t then return ()
      else (
        t.calls <- t.calls + 1;
        let* call =
          R.catch
            (fun () ->
              let* c =
                C.server_streaming ~max_receive:t.s.max_receive
                  ~max_queued:t.s.max_queued
                  ~request_params:[ ("read_stream", s.name) ]
                  t.channel Rpc.read_rows
                  (V1.ReadRowsRequest.make ~read_stream:s.name ~offset:s.offset
                     ())
              in
              return (Ok c))
            (fun e ->
              match status_of_exn e with
              | Some st -> return (Error (st, e))
              | None -> R.fail e)
        in
        match call with
        | Error (st, e) -> ended t s st e
        | Ok call ->
            if stopped t then (
              C.Stream.cancel call;
              return ())
            else (
              s.call <- Some call;
              read t s call))

    and read t s call =
      if stopped t then return ()
      else if s.slot <> None then
        (* The block before is not taken: the call's next message waits in
           its queue, then HTTP/2's flow control holds the server back. *)
        let* () = wait_cond t.scope t.changed in
        read t s call
      else
        let* n = C.Stream.next call in
        match n with
        | `Timeout -> read t s call
        | `Message r -> (
            match block_of t s r with
            | Error e ->
                C.Stream.cancel call;
                fail t (bad_response ("BigQuery Storage ReadRows: " ^ e));
                return ()
            | Ok b ->
                s.offset <- s.offset + b.row_count;
                s.failing_since <- None;
                Backoff.succeeded s.backoff;
                t.responses <- t.responses + 1;
                t.rows <- t.rows + b.row_count;
                t.bytes <- t.bytes + bytes_of b.data;
                t.max_throttle <- max t.max_throttle b.throttle_percent;
                if b.row_count > 0 then (
                  s.slot <- Some b;
                  broadcast t.changed);
                read t s call)
        | `End st ->
            s.call <- None;
            if Status.is_ok st then (
              s.finished <- true;
              report t (Stream_done { stream = s.index; rows = s.offset });
              broadcast t.changed;
              return ())
            else ended t s st (G.Error (Status.to_error st))

    and ended t s st error =
      if stopped t then return ()
      else
        let now = R.now () in
        let since = Option.value s.failing_since ~default:now in
        if retryable st && now -. since < t.s.retry_for then (
          s.failing_since <- Some since;
          let delay =
            let b = Backoff.failed s.backoff ~random:(jitter ()) in
            match retry_delay st with
            | Some d when st.code = Resource_exhausted ->
                Float.min t.s.backoff.max (Float.max 0. d)
            | _ -> b
          in
          t.retries <- t.retries + 1;
          report t
            (Retry { stream = s.index; status = st; offset = s.offset; delay });
          let until = now +. delay in
          let rec pause () =
            let left = until -. R.now () in
            if stopped t || left <= 0. then return ()
            else
              let* () = wait_cond ~timeout:left t.scope t.changed in
              pause ()
          in
          let* () = pause () in
          run t s)
        else (
          fail t error;
          return ())

    let make scope ?(settings = default) ?(on_event = ignore) ?streams
        ?(offsets = []) channel (session : session) =
      let names = Array.of_list session.streams in
      let indexes =
        match streams with
        | None -> List.init (Array.length names) Fun.id
        | Some l ->
            List.iter
              (fun i ->
                if i < 0 || i >= Array.length names then
                  invalid_arg
                    (Printf.sprintf
                       "Gcloud_bigquery_storage.Reader.create: no stream %d" i))
              l;
            List.sort_uniq compare l
      in
      let t =
        {
          channel;
          session;
          s = settings;
          on_event;
          scope;
          streams =
            Array.of_list
              (List.map
                 (fun i ->
                   let offset =
                     Option.value (List.assoc_opt i offsets) ~default:0
                   in
                   {
                     index = i;
                     name = names.(i);
                     offset;
                     delivered = offset;
                     slot = None;
                     call = None;
                     finished = false;
                     backoff = Backoff.create settings.backoff;
                     failing_since = None;
                   })
                 indexes);
          changed = { waiters = [] };
          failure = None;
          closed = false;
          next_index = 0;
          calls = 0;
          responses = 0;
          rows = 0;
          bytes = 0;
          retries = 0;
          max_throttle = 0;
        }
      in
      Array.iter
        (fun s ->
          R.spawn scope (fun () ->
              R.catch
                (fun () -> run t s)
                (fun e ->
                  fail t e;
                  return ())))
        t.streams;
      R.on_release scope (fun () -> close t);
      t

    let create ?settings ?on_event ?streams ?offsets channel session =
      R.scoped (fun scope ->
          make scope ?settings ?on_event ?streams ?offsets channel session)

    (* The streams' blocks, taken in turn. *)
    let take t =
      let n = Array.length t.streams in
      let rec go i =
        if i >= n then None
        else
          let s = t.streams.((t.next_index + i) mod n) in
          match s.slot with
          | Some b ->
              s.slot <- None;
              s.delivered <- s.delivered + b.row_count;
              t.next_index <- (t.next_index + i + 1) mod n;
              Some b
          | None -> go (i + 1)
      in
      go 0

    let rec next t =
      match t.failure with
      | Some e -> R.fail e
      | None -> (
          if t.closed then return None
          else
            match take t with
            | Some b ->
                broadcast t.changed;
                return (Some b)
            | None ->
                if Array.for_all (fun s -> s.finished) t.streams then
                  return None
                else
                  let* () = wait_cond t.scope t.changed in
                  next t)

    let offset t i =
      match Array.find_opt (fun s -> s.index = i) t.streams with
      | Some s -> s.delivered
      | None ->
          invalid_arg "Gcloud_bigquery_storage.Reader.offset: not a stream read"

    let stats (t : t) =
      {
        calls = t.calls;
        responses = t.responses;
        rows = t.rows;
        bytes = t.bytes;
        retries = t.retries;
        max_throttle = t.max_throttle;
      }
  end

  let fold_blocks ?settings ?on_event ?streams ch session f acc =
    R.with_scope (fun scope ->
        let t = Reader.make scope ?settings ?on_event ?streams ch session in
        let rec loop acc =
          let* b = Reader.next t in
          match b with
          | None -> return acc
          | Some b ->
              let* acc = f acc b in
              loop acc
        in
        R.catch
          (fun () ->
            let* acc = loop acc in
            Reader.close t;
            return acc)
          (fun e ->
            Reader.close t;
            R.fail e))

  let fold_rows ?settings ?on_event ?streams ch (session : session) f acc =
    match session.avro_schema with
    | None ->
        R.fail
          (Invalid_argument
             "Gcloud_bigquery_storage.fold_rows: not a session of Avro rows")
    | Some schema -> (
        match Avro.of_schema schema with
        | Error e -> R.fail (bad_response ("BigQuery Storage: " ^ e))
        | Ok avro ->
            let rec rows acc = function
              | [] -> return acc
              | r :: l ->
                  let* acc = f acc r in
                  rows acc l
            in
            fold_blocks ?settings ?on_event ?streams ch session
              (fun acc b ->
                match b.data with
                | `Avro d -> (
                    match Avro.decode ~rows:b.row_count avro d with
                    | Ok l -> rows acc l
                    | Error e ->
                        R.fail (bad_response ("BigQuery Storage: " ^ e)))
                | `Arrow _ ->
                    R.fail (bad_response "BigQuery Storage: Arrow rows"))
              acc)
end

module V2 = Gcloud_logging_v2
module G = Gcloud_runtime
module Smap = Gcloud_runtime.String_map

let map_of l = List.fold_left (fun m (k, v) -> Smap.add k v m) Smap.empty l

module Severity = struct
  type t =
    | Default
    | Debug
    | Info
    | Notice
    | Warning
    | Error
    | Critical
    | Alert
    | Emergency

  let rank = function
    | Default -> 0
    | Debug -> 1
    | Info -> 2
    | Notice -> 3
    | Warning -> 4
    | Error -> 5
    | Critical -> 6
    | Alert -> 7
    | Emergency -> 8

  let compare a b = Int.compare (rank a) (rank b)

  let to_string = function
    | Default -> "DEFAULT"
    | Debug -> "DEBUG"
    | Info -> "INFO"
    | Notice -> "NOTICE"
    | Warning -> "WARNING"
    | Error -> "ERROR"
    | Critical -> "CRITICAL"
    | Alert -> "ALERT"
    | Emergency -> "EMERGENCY"

  let of_string s =
    match String.uppercase_ascii s with
    | "DEFAULT" -> Some Default
    | "DEBUG" -> Some Debug
    | "INFO" -> Some Info
    | "NOTICE" -> Some Notice
    | "WARNING" -> Some Warning
    | "ERROR" -> Some Error
    | "CRITICAL" -> Some Critical
    | "ALERT" -> Some Alert
    | "EMERGENCY" -> Some Emergency
    | _ -> None

  let to_raw : t -> V2.Log_entry_severity.t = function
    | Default -> DEFAULT
    | Debug -> DEBUG
    | Info -> INFO
    | Notice -> NOTICE
    | Warning -> WARNING
    | Error -> ERROR
    | Critical -> CRITICAL
    | Alert -> ALERT
    | Emergency -> EMERGENCY

  let of_raw : V2.Log_entry_severity.t -> t = function
    | DEFAULT -> Default
    | DEBUG -> Debug
    | INFO -> Info
    | NOTICE -> Notice
    | WARNING -> Warning
    | ERROR -> Error
    | CRITICAL -> Critical
    | ALERT -> Alert
    | EMERGENCY -> Emergency
    | Other _ -> Default
end

module Resource = struct
  type t = { type_ : string; labels : (string * string) list }

  let global ~project =
    { type_ = "global"; labels = [ ("project_id", project) ] }

  let to_raw r =
    V2.Monitored_resource.make ~type_:r.type_ ~labels:(map_of r.labels) ()

  let of_raw (r : V2.Monitored_resource.t) =
    { type_ = r.type_; labels = Smap.bindings r.labels }
end

type source_location = { file : string; line : int; function_ : string }

type payload =
  | Text of string
  | Json of (string * Jsont.json) list
  | Proto of Jsont.json
  | No_payload

(* Logging takes UTF-8 only: an invalid sequence makes the stdout line
   unreadable and the request refused, with its batch. U+FFFD for each,
   as a decoder does. *)
let utf8 s =
  if String.is_valid_utf_8 s then s
  else
    let b = Buffer.create (String.length s + 8) in
    let rec go i =
      if i < String.length s then (
        let d = String.get_utf_8_uchar s i in
        let n = Uchar.utf_decode_length d in
        if Uchar.utf_decode_is_valid d then Buffer.add_substring b s i n
        else Buffer.add_string b "\xEF\xBF\xBD";
        go (i + n))
    in
    go 0;
    Buffer.contents b

let rec utf8_json : Jsont.json -> Jsont.json = function
  | String (s, m) -> String (utf8 s, m)
  | Array (l, m) -> Array (List.map utf8_json l, m)
  | Object (mems, m) ->
      Object (List.map (fun ((n, nm), v) -> ((utf8 n, nm), utf8_json v)) mems, m)
  | (Null _ | Bool _ | Number _) as j -> j

(* A generated value through its JSON, its strings made valid. *)
let utf8_value codec v =
  match Jsont.Json.encode codec v with
  | Error _ -> v
  | Ok j -> (
      match Jsont.Json.decode codec (utf8_json j) with
      | Ok v -> v
      | Error _ -> v)

module Entry = struct
  type t = {
    log_name : string option;
    severity : Severity.t;
    payload : payload;
    labels : (string * string) list;
    timestamp : Ptime.t option;
    trace : string option;
    span_id : string option;
    trace_sampled : bool;
    http_request : V2.Http_request.t option;
    source_location : source_location option;
    insert_id : string option;
    resource : Resource.t option;
    raw : V2.Log_entry.t option;
  }

  let make ?log_name ?(severity = Severity.Default) ?(labels = []) ?timestamp
      ?trace ?span_id ?(trace_sampled = false) ?http_request ?source_location
      ?insert_id ?resource payload =
    {
      log_name;
      severity;
      payload;
      labels;
      timestamp;
      trace;
      span_id;
      trace_sampled;
      http_request;
      source_location;
      insert_id;
      resource;
      raw = None;
    }

  let text ?severity ?labels ?timestamp s =
    make ?severity ?labels ?timestamp (Text s)

  let json ?severity ?labels ?timestamp l =
    make ?severity ?labels ?timestamp (Json l)

  let to_raw e =
    let o = Option.map utf8 in
    let e =
      {
        e with
        log_name = o e.log_name;
        labels = List.map (fun (k, v) -> (utf8 k, utf8 v)) e.labels;
        trace = o e.trace;
        span_id = o e.span_id;
        insert_id = o e.insert_id;
        http_request =
          Option.map (utf8_value V2.Http_request.jsont) e.http_request;
        source_location =
          Option.map
            (fun l ->
              { l with file = utf8 l.file; function_ = utf8 l.function_ })
            e.source_location;
        resource =
          Option.map
            (fun (r : Resource.t) ->
              {
                Resource.type_ = utf8 r.type_;
                labels = List.map (fun (k, v) -> (utf8 k, utf8 v)) r.labels;
              })
            e.resource;
        payload =
          (match e.payload with
          | Text s -> Text (utf8 s)
          | Json l -> Json (List.map (fun (n, v) -> (utf8 n, utf8_json v)) l)
          | Proto p -> Proto (utf8_json p)
          | No_payload -> No_payload);
      }
    in
    let payload : V2.Log_entry.payload option =
      match e.payload with
      | Text s -> Some (Text_payload s)
      | Json l -> Some (Json_payload (map_of l))
      | Proto (Jsont.Object (mems, _)) ->
          Some
            (Proto_payload (map_of (List.map (fun ((n, _), v) -> (n, v)) mems)))
      | Proto _ | No_payload -> None
    in
    V2.Log_entry.make ?log_name:e.log_name
      ~severity:(Severity.to_raw e.severity)
      ?payload ~labels:(map_of e.labels) ?timestamp:e.timestamp ?trace:e.trace
      ?span_id:e.span_id ~trace_sampled:e.trace_sampled
      ?http_request:e.http_request
      ?source_location:
        (Option.map
           (fun l ->
             V2.Log_entry_source_location.make ~file:l.file
               ~line:(Int64.of_int l.line) ~function_:l.function_ ())
           e.source_location)
      ?insert_id:e.insert_id
      ?resource:(Option.map Resource.to_raw e.resource)
      ()

  let opt s = if s = "" then None else Some s

  let of_raw (r : V2.Log_entry.t) =
    let obj m =
      Jsont.Json.object'
        (List.map
           (fun (n, v) -> Jsont.Json.mem (Jsont.Json.name n) v)
           (Smap.bindings m))
    in
    let payload =
      match r.payload with
      | Some (Text_payload s) -> Text s
      | Some (Json_payload m) -> Json (Smap.bindings m)
      | Some (Proto_payload m) -> Proto (obj m)
      | None -> No_payload
    in
    {
      log_name = opt r.log_name;
      severity = Severity.of_raw r.severity;
      payload;
      labels = Smap.bindings r.labels;
      timestamp = r.timestamp;
      trace = opt r.trace;
      span_id = opt r.span_id;
      trace_sampled = r.trace_sampled;
      http_request = r.http_request;
      source_location =
        Option.map
          (fun (l : V2.Log_entry_source_location.t) ->
            {
              file = l.file;
              line = Int64.to_int l.line;
              function_ = l.function_;
            })
          r.source_location;
      insert_id = opt r.insert_id;
      resource = Option.map Resource.of_raw r.resource;
      raw = Some r;
    }

  let message e =
    match e.payload with
    | Text s -> Some s
    | Json l -> (
        match List.assoc_opt "message" l with
        | Some (Jsont.String (s, _)) -> Some s
        | _ -> None)
    | Proto _ | No_payload -> None
end

(* LOG_ID percent-encoded: everything but unreserved characters. *)
let encode_id id =
  let b = Buffer.create (String.length id) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '_' | '.' | '~' ->
          Buffer.add_char b c
      | c -> Printf.bprintf b "%%%02X" (Char.code c))
    id;
  Buffer.contents b

(* No name climbing out of its place once a path is resolved (delete_log's
   path): fetch removes dot segments, and so may a server or a proxy. *)
let dot_segment s = s = "." || s = ".."

let log_name ~project id =
  if project = "" || dot_segment project || String.contains project '/' then
    invalid_arg (Printf.sprintf "Gcloud_logging.log_name: project %S" project);
  if id = "" || dot_segment id then
    invalid_arg (Printf.sprintf "Gcloud_logging.log_name: log id %S" id);
  "projects/" ^ project ^ "/logs/" ^ encode_id id

let trace_name ~project id = "projects/" ^ project ^ "/traces/" ^ id

let full_log_name ~project id =
  if String.contains id '/' && String.starts_with ~prefix:"projects/" id then
    if List.exists dot_segment (String.split_on_char '/' id) then
      invalid_arg
        (Printf.sprintf
           "Gcloud_logging: %S: a log name without . or .. segments" id)
    else id
  else log_name ~project id

module Structured = struct
  let mem n v = Jsont.Json.mem (Jsont.Json.name n) v
  let str = Jsont.Json.string
  let encode codec v = Result.get_ok (Jsont.Json.encode codec v)
  let k s = "logging.googleapis.com/" ^ s

  let rec to_json ?project (e : Entry.t) = utf8_json (to_json' ?project e)

  and to_json' ?project (e : Entry.t) =
    let opt f = function Some x -> [ f x ] | None -> [] in
    let payload =
      match e.payload with
      | Text s -> [ mem "message" (str s) ]
      | Json l -> List.map (fun (n, v) -> mem n v) l
      | Proto p -> [ mem "protoPayload" p ]
      | No_payload -> []
    in
    let trace =
      match (e.trace, project) with
      | Some t, Some p when not (String.starts_with ~prefix:"projects/" t) ->
          Some (trace_name ~project:p t)
      | t, _ -> t
    in
    Jsont.Json.object'
      ((mem "severity" (str (Severity.to_string e.severity)) :: payload)
      @ opt (fun t -> mem "time" (str (G.date_time_to_string t))) e.timestamp
      @ (if e.labels = [] then []
         else
           [
             mem (k "labels")
               (Jsont.Json.object'
                  (List.map (fun (n, v) -> mem n (str v)) e.labels));
           ])
      @ opt (fun i -> mem (k "insertId") (str i)) e.insert_id
      @ opt (fun t -> mem (k "trace") (str t)) trace
      @ opt (fun s -> mem (k "spanId") (str s)) e.span_id
      @ (if e.trace_sampled then
           [ mem (k "trace_sampled") (Jsont.Json.bool true) ]
         else [])
      @ opt
          (fun (l : source_location) ->
            mem (k "sourceLocation")
              (Jsont.Json.object'
                 [
                   mem "file" (str l.file);
                   mem "line" (str (string_of_int l.line));
                   mem "function" (str l.function_);
                 ]))
          e.source_location
      @ opt
          (fun h -> mem "httpRequest" (encode V2.Http_request.jsont h))
          e.http_request)

  let to_string ?project e =
    match Jsont_bytesrw.encode_string' Jsont.json (to_json ?project e) with
    | Ok s -> s
    | Error e -> invalid_arg (G.json_error e)

  let print ?project ?(out = stdout) e =
    output_string out (to_string ?project e);
    output_char out '\n';
    flush out
end

module Batch = struct
  type config = {
    max_count : int;
    max_bytes : int;
    delay : float;
    max_buffered_bytes : int;
  }

  let default =
    {
      max_count = 500;
      max_bytes = 4 * 1024 * 1024;
      delay = 1.;
      max_buffered_bytes = 32 * 1024 * 1024;
    }

  type 'a t = {
    config : config;
    queue : (float * int * 'a) Queue.t;  (** Added at, size, entry. *)
    mutable waiting_bytes : int;
    mutable in_flight : ('a list * int) list;  (** Batches taken, their bytes. *)
  }

  let create config =
    { config; queue = Queue.create (); waiting_bytes = 0; in_flight = [] }

  let in_flight_bytes t = List.fold_left (fun a (_, b) -> a + b) 0 t.in_flight
  let buffered_bytes t = t.waiting_bytes + in_flight_bytes t
  let waiting t = Queue.length t.queue

  let add t ~now ~size x =
    let room = buffered_bytes t + size <= t.config.max_buffered_bytes in
    if room || (Queue.is_empty t.queue && t.in_flight = []) then (
      Queue.push (now, size, x) t.queue;
      t.waiting_bytes <- t.waiting_bytes + size;
      true)
    else false

  let due t =
    match Queue.peek_opt t.queue with
    | Some (at, _, _) -> Some (at +. t.config.delay)
    | None -> None

  let take ?(force = false) t ~now =
    let ready =
      (not (Queue.is_empty t.queue))
      && (force
         || Queue.length t.queue >= t.config.max_count
         || t.waiting_bytes >= t.config.max_bytes
         || match due t with Some d -> now >= d | None -> false)
    in
    if not ready then None
    else
      let rec go acc n bytes =
        match Queue.peek_opt t.queue with
        | Some (_, size, x)
          when n = 0
               || (n < t.config.max_count && bytes + size <= t.config.max_bytes)
          ->
            ignore (Queue.pop t.queue);
            t.waiting_bytes <- t.waiting_bytes - size;
            go (x :: acc) (n + 1) (bytes + size)
        | _ -> (List.rev acc, bytes)
      in
      let batch, bytes = go [] 0 0 in
      t.in_flight <- (batch, bytes) :: t.in_flight;
      Some batch

  let sent t batch =
    t.in_flight <- List.filter (fun (b, _) -> b != batch) t.in_flight
end

type overflow = Drop | Block

type failure =
  | Write_failed of { error : exn; entries : int }
  | Dropped of { entries : int }

let pp_failure ppf = function
  | Write_failed { error; entries } ->
      let msg =
        match error with
        | G.Error e -> Format.asprintf "%a" G.pp_error e
        | e -> Printexc.to_string e
      in
      Format.fprintf ppf "%d log entries not written: %s" entries msg
  | Dropped { entries } -> Format.fprintf ppf "%d log entries dropped" entries

module type RUNNER = sig
  include Gcloud_runtime.RUNNER

  val project_id : client -> string option io

  type switch

  val spawn : switch -> (unit -> unit io) -> unit
  val signal : unit -> (unit -> unit io) * (unit -> unit)
  val own : (unit -> 'a io) -> 'a io
  val in_own : unit -> bool
end

module type S = sig
  type 'a io
  type client
  type switch
  type t

  val v : ?project:string -> client -> t
  val client : t -> client
  val project : t -> string io

  val write_entries :
    ?log_name:string ->
    ?resource:Resource.t ->
    ?labels:(string * string) list ->
    ?partial_success:bool ->
    t ->
    Entry.t list ->
    unit io

  type writer

  val writer :
    ?log_name:string ->
    ?resource:Resource.t ->
    ?labels:(string * string) list ->
    ?config:Batch.config ->
    ?overflow:overflow ->
    ?on_error:(failure -> unit) ->
    t ->
    switch ->
    writer

  val write : writer -> Entry.t -> unit io
  val add : writer -> Entry.t -> unit
  val flush : writer -> unit io
  val close : writer -> unit io

  val list_entries_op :
    ?resource_names:string list ->
    ?filter:string ->
    ?order:[ `Asc | `Desc ] ->
    ?since:Ptime.t ->
    ?until:Ptime.t ->
    ?page_size:int ->
    string ->
    (V2.List_log_entries_response.t, V2.Log_entry.t) Gcloud_runtime.Page.t
    Gcloud_runtime.op

  val list_entries :
    ?project:string ->
    ?resource_names:string list ->
    ?filter:string ->
    ?order:[ `Asc | `Desc ] ->
    ?since:Ptime.t ->
    ?until:Ptime.t ->
    ?page_size:int ->
    ?max:int ->
    t ->
    Entry.t list io

  val list_logs : ?project:string -> t -> string list io
  val delete_log : ?project:string -> t -> string -> unit io

  type metadata = { on_gce : unit -> bool io; get : string -> string option io }

  val detect_resource :
    ?getenv:(string -> string option) ->
    ?read_file:(string -> string option) ->
    metadata:metadata ->
    t ->
    Resource.t io
end

let random_id () =
  let st = G.rng () in
  String.init 20 (fun _ ->
      "0123456789abcdefghijklmnopqrstuvwxyz".[Random.State.int st 36])

(* Through Tagged.protect, as the runtime's encodes: a generated codec is
   built at first use, and another domain may be building it. *)
let entry_size e =
  match
    G.Tagged.protect (fun () ->
        Jsont_bytesrw.encode_string V2.Log_entry.jsont (Entry.to_raw e))
  with
  | Ok s -> String.length s
  | Error _ -> 1024

let read_file_default path =
  try Some (In_channel.with_open_bin path In_channel.input_all) with _ -> None

let last_segment s =
  match String.rindex_opt s '/' with
  | Some i -> String.sub s (i + 1) (String.length s - i - 1)
  | None -> s

module Make (R : RUNNER) = struct
  type 'a io = 'a R.io
  type client = R.client
  type switch = R.switch

  type t = {
    client : client;
    project : string option;
    mutable resolved : string option;
  }

  module H = Gcloud_runtime.Helpers (R)

  let ( let* ) = R.bind
  let return = R.return
  let v ?project client = { client; project; resolved = None }
  let client t = t.client

  let project t =
    match (t.project, t.resolved) with
    | Some p, _ | None, Some p -> return p
    | None, None -> (
        let* p = R.project_id t.client in
        match p with
        | Some p ->
            t.resolved <- Some p;
            return p
        | None ->
            R.fail
              (Invalid_argument
                 "Gcloud_logging: no project (give ~project, or set \
                  GOOGLE_CLOUD_PROJECT)"))

  let default_project = project

  let resolve ?project t =
    match project with Some p -> return p | None -> default_project t

  let write_request ~project ?log_name ?resource ?(labels = []) ?partial_success
      entries =
    V2.Write_log_entries_request.make
      ?log_name:(Option.map (full_log_name ~project) log_name)
      ~resource:
        (Resource.to_raw
           (match resource with
           | Some r -> r
           | None -> Resource.global ~project))
      ~labels:(map_of labels) ?partial_success
      ~entries:
        (List.map
           (fun (e : Entry.t) ->
             Entry.to_raw
               {
                 e with
                 log_name = Option.map (full_log_name ~project) e.log_name;
               })
           entries)
      ()

  (* Logging drops an entry whose insert id and timestamp it has seen. *)
  let retry_safe entries =
    List.for_all
      (fun (e : Entry.t) -> e.insert_id <> None && e.timestamp <> None)
      entries

  let write_entries ?log_name ?resource ?labels ?partial_success t entries =
    let* project = project t in
    let* body =
      match
        write_request ~project ?log_name ?resource ?labels ?partial_success
          entries
      with
      | body -> return body
      | exception e -> R.fail e
    in
    let* _ =
      R.run t.client
        (G.with_idempotent (retry_safe entries) (V2.Entries.write ~body ()))
    in
    return ()

  (* The writer *)

  type writer = {
    t : t;
    switch : switch;
    log_name : string;
    w_resource : Resource.t option;
    w_labels : (string * string) list;
    batch : Entry.t Batch.t;
    overflow : overflow;
    on_error : failure -> unit;
    mutable sending : bool;
    mutable reporting : bool;
        (** In [on_error], outside the runner's context. *)
    mutable accepted : int;  (** Entries buffered, ever. *)
    mutable finished : int;
        (** Of which sent or failed: in order, a batch at a time. *)
    mutable timer : bool;
    mutable closed : bool;
    mutable waiters : (unit -> unit) list;  (** Woken after each batch. *)
  }

  (* on_error runs marked as the writer's own work (R.own), so that what it
     writes is dropped, and only what it writes: an Eio on_error that
     yields does not hold other fibres' entries back. Outside the runner's
     context (an Eio program's other thread), a flag instead. *)
  let report w f =
    let call () = try w.on_error f with _ -> () in
    match
      R.own (fun () ->
          call ();
          return ())
    with
    | _ -> ()
    | exception _ ->
        if not w.reporting then (
          w.reporting <- true;
          call ();
          w.reporting <- false)

  (* Entries from the writer's own requests (their transport's or the
     client's log messages) or from on_error, both marked by R.own:
     dropped, unreported, or a reporter writing them here would feed
     itself. *)
  let own_entry w = w.reporting || R.in_own ()

  let writer ?(log_name = "gcloud-ocaml") ?resource ?(labels = [])
      ?(config = Batch.default) ?(overflow = Drop) ?(on_error = ignore) t switch
      =
    {
      t;
      switch;
      log_name;
      w_resource = resource;
      w_labels = labels;
      batch = Batch.create config;
      overflow;
      on_error;
      sending = false;
      reporting = false;
      accepted = 0;
      finished = 0;
      timer = false;
      closed = false;
      waiters = [];
    }

  let wake w =
    let l = w.waiters in
    w.waiters <- [];
    List.iter (fun f -> f ()) l

  (* A waiter, registered before what may wake it. *)
  let waiter w =
    let await, wake = R.signal () in
    w.waiters <- wake :: w.waiters;
    await

  (* The switch cannot run anything any more (Eio's, finished): the writer
     is closed, what it holds dropped and reported, not raised to the code
     writing. *)
  let dead w =
    w.closed <- true;
    let rec drain n =
      match Batch.take ~force:true w.batch ~now:(R.now w.t.client) with
      | Some batch ->
          Batch.sent w.batch batch;
          w.finished <- w.finished + List.length batch;
          drain (n + List.length batch)
      | None -> n
    in
    let n = drain 0 in
    if n > 0 then report w (Dropped { entries = n });
    wake w

  let spawn w f =
    match R.spawn w.switch f with () -> true | exception _ -> false

  let rec kick ?(force = false) w =
    if not w.sending then
      match Batch.take ~force w.batch ~now:(R.now w.t.client) with
      | None -> arm w
      | Some batch ->
          w.sending <- true;
          let settled = ref false in
          let settle () =
            settled := true;
            Batch.sent w.batch batch;
            w.finished <- w.finished + List.length batch;
            w.sending <- false
          in
          if
            not
            @@ spawn w (fun () ->
                R.own @@ fun () ->
                (* Cancelled (Eio: the switch failed or finished) before the
                   batch is settled: the batch dropped, the writer dead,
                   rather than [sending] left set and every flush waiting
                   for good. *)
                R.protect
                  ~finally:(fun () ->
                    if not !settled then (
                      settle ();
                      report w (Dropped { entries = List.length batch });
                      dead w))
                  (fun () ->
                    let* r =
                      R.catch
                        (fun () ->
                          R.bind
                            (write_entries ~log_name:w.log_name
                               ?resource:w.w_resource ~labels:w.w_labels w.t
                               batch) (fun () -> return None))
                        (fun e -> return (Some e))
                    in
                    (match r with
                    | Some error ->
                        report w
                          (Write_failed { error; entries = List.length batch })
                    | None -> ());
                    settle ();
                    wake w;
                    kick w;
                    return ()))
          then (
            Batch.sent w.batch batch;
            w.finished <- w.finished + List.length batch;
            w.sending <- false;
            report w (Dropped { entries = List.length batch });
            dead w)

  (* A timer for the oldest entry's delay, unless one runs. *)
  and arm w =
    match Batch.due w.batch with
    | Some due when not w.timer ->
        w.timer <- true;
        if
          not
          @@ spawn w (fun () ->
              let* () =
                R.sleep w.t.client (Float.max 0. (due -. R.now w.t.client))
              in
              w.timer <- false;
              kick w;
              return ())
        then (
          w.timer <- false;
          dead w)
    | _ -> ()

  let stamp w (e : Entry.t) =
    {
      e with
      timestamp =
        (match e.timestamp with
        | Some _ -> e.timestamp
        | None -> Ptime.of_float_s (R.now w.t.client));
      insert_id =
        (match e.insert_id with
        | Some _ -> e.insert_id
        | None -> Some (random_id ()));
    }

  let offer w e =
    Batch.add w.batch ~now:(R.now w.t.client) ~size:(entry_size e) e
    &&
    (w.accepted <- w.accepted + 1;
     true)

  let add w e =
    if own_entry w then ()
    else if w.closed then report w (Dropped { entries = 1 })
    else if offer w (stamp w e) then kick w
    else report w (Dropped { entries = 1 })

  let write w e =
    if own_entry w then return ()
    else if w.closed || w.overflow = Drop then (
      add w e;
      return ())
    else
      let e = stamp w e in
      let rec loop () =
        if w.closed then (
          report w (Dropped { entries = 1 });
          return ())
        else if offer w e then (
          kick w;
          return ())
        else
          let await = waiter w in
          kick ~force:true w;
          let* () = await () in
          loop ()
      in
      loop ()

  (* What was buffered before the call, not what others add meanwhile:
     under constant writes, waiting for an empty buffer would not end. *)
  let flush w =
    let target = w.accepted in
    let rec loop () =
      if w.finished >= target then return ()
      else
        let await = waiter w in
        kick ~force:true w;
        let* () = await () in
        loop ()
    in
    loop ()

  let close w =
    w.closed <- true;
    flush w

  (* Reading *)

  let time_filter op t =
    Printf.sprintf "timestamp %s \"%s\"" op (G.date_time_to_string t)

  (* A filter is wrapped in parentheses, ANDed with the time bounds: its
     own must balance (outside strings), or it would close the group early
     and escape them. *)
  let check_filter f =
    let fail why =
      invalid_arg (Printf.sprintf "Gcloud_logging: filter %S: %s" f why)
    in
    let n = String.length f in
    let rec go i depth quoted =
      if i >= n then (
        if quoted then fail "an unterminated string";
        if depth > 0 then fail "an unclosed (")
      else
        match (f.[i], quoted) with
        | '\\', true -> go (i + 2) depth true
        | '"', q -> go (i + 1) depth (not q)
        | '(', false -> go (i + 1) (depth + 1) false
        | ')', false ->
            if depth = 0 then fail "a ) without its (";
            go (i + 1) (depth - 1) false
        | _ -> go (i + 1) depth quoted
    in
    go 0 0 false

  let list_entries_op ?resource_names ?filter ?order ?since ?until ?page_size
      project =
    Option.iter check_filter filter;
    let filter =
      String.concat " AND "
        (List.filter_map Fun.id
           [
             Option.map (fun f -> "(" ^ f ^ ")") filter;
             Option.map (time_filter ">=") since;
             Option.map (time_filter "<") until;
           ])
    in
    let body =
      V2.List_log_entries_request.make
        ~resource_names:
          (Option.value resource_names ~default:[ "projects/" ^ project ])
        ~filter
        ?order_by:
          (Option.map
             (function `Asc -> "timestamp asc" | `Desc -> "timestamp desc")
             order)
        ?page_size ()
    in
    V2.Entries.list ~body ()

  let list_entries ?project ?resource_names ?filter ?order ?since ?until
      ?page_size ?max t =
    let* project = resolve ?project t in
    let* op =
      match
        list_entries_op ?resource_names ?filter ?order ?since ?until ?page_size
          project
      with
      | op -> return op
      | exception e -> R.fail e
    in
    let rec loop acc n op sent =
      let* (p : _ G.Page.t) = R.run t.client (G.with_idempotent true op) in
      let acc = List.rev_append p.items acc and n = n + List.length p.items in
      match max with
      | Some m when n >= m ->
          return (List.filteri (fun i _ -> i < m) (List.rev acc))
      | _ -> (
          match G.Page.follow sent op p with
          | Some (op, sent) -> loop acc n op sent
          | None -> return (List.rev acc)
          | exception e -> R.fail e)
    in
    let* l = loop [] 0 op G.Page.none_sent in
    return (List.map Entry.of_raw l)

  let list_logs ?project t =
    let* project = resolve ?project t in
    if project = "" || dot_segment project || String.contains project '/' then
      R.fail
        (Invalid_argument
           (Printf.sprintf "Gcloud_logging.list_logs: project %S" project))
    else
      H.all t.client (V2.Projects.Logs.list ~parent:("projects/" ^ project) ())

  let delete_log ?project t id =
    let* project = resolve ?project t in
    let* name =
      match full_log_name ~project id with
      | n -> return n
      | exception e -> R.fail e
    in
    (* The name's %2F goes as %252F (path_reserved encodes %), which the
       server decodes back to the name (live: checks/live_api, "log
       names"). *)
    R.run t.client (V2.Projects.Logs.delete ~log_name:name ())

  (* Resource detection *)

  type metadata = { on_gce : unit -> bool io; get : string -> string option io }

  let detect_resource ?(getenv = Sys.getenv_opt)
      ?(read_file = read_file_default) ~metadata t =
    let env n = match getenv n with Some "" -> None | v -> v in
    let md path = metadata.get path in
    let* on_gcp =
      match
        ( env "K_SERVICE",
          env "CLOUD_RUN_JOB",
          env "FUNCTION_TARGET",
          env "FUNCTION_NAME",
          env "GAE_SERVICE",
          env "KUBERNETES_SERVICE_HOST" )
      with
      | None, None, None, None, None, None -> metadata.on_gce ()
      | _ -> return true
    in
    let* project =
      let* p = if on_gcp then md "project/project-id" else return None in
      match p with
      | Some p -> return p
      | None -> R.catch (fun () -> project t) (fun _ -> return "")
    in
    let get path =
      let* v = if on_gcp then md path else return None in
      return (Option.value v ~default:"")
    in
    let region () =
      R.bind (get "instance/region") (fun r -> return (last_segment r))
    in
    let mk type_ labels =
      return { Resource.type_; labels = ("project_id", project) :: labels }
    in
    let v n = Option.value (env n) ~default:"" in
    match () with
    | () when env "CLOUD_RUN_JOB" <> None ->
        let* location = region () in
        mk "cloud_run_job"
          [ ("job_name", v "CLOUD_RUN_JOB"); ("location", location) ]
    | () when env "FUNCTION_TARGET" <> None || env "FUNCTION_NAME" <> None ->
        let* region = region () in
        let name =
          match env "K_SERVICE" with Some s -> s | None -> v "FUNCTION_NAME"
        in
        mk "cloud_function" [ ("function_name", name); ("region", region) ]
    | () when env "K_SERVICE" <> None ->
        let* location = region () in
        mk "cloud_run_revision"
          [
            ("service_name", v "K_SERVICE");
            ("revision_name", v "K_REVISION");
            ("configuration_name", v "K_CONFIGURATION");
            ("location", location);
          ]
    | () when env "GAE_SERVICE" <> None ->
        let* zone = get "instance/zone" in
        mk "gae_app"
          [
            ("module_id", v "GAE_SERVICE");
            ("version_id", v "GAE_VERSION");
            ("zone", last_segment zone);
          ]
    | () when env "KUBERNETES_SERVICE_HOST" <> None ->
        let* cluster = get "instance/attributes/cluster-name" in
        let* location = get "instance/attributes/cluster-location" in
        let namespace =
          match env "NAMESPACE" with
          | Some n -> n
          | None -> (
              match
                read_file
                  "/var/run/secrets/kubernetes.io/serviceaccount/namespace"
              with
              | Some n -> String.trim n
              | None -> "")
        in
        mk "k8s_container"
          [
            ("cluster_name", cluster);
            ("location", location);
            ("namespace_name", namespace);
            ("pod_name", v "HOSTNAME");
            ("container_name", v "CONTAINER_NAME");
          ]
    | () when on_gcp ->
        let* id = get "instance/id" in
        let* zone = get "instance/zone" in
        mk "gce_instance" [ ("instance_id", id); ("zone", last_segment zone) ]
    | () -> return (Resource.global ~project)
end

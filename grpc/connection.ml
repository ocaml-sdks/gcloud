(* One HTTP/2 connection and its calls, without I/O: TLS (Tls.Engine) under
   h2's client connection (H2.Client_connection), driven by a runner's two
   loops (Client.Make), and the gRPC calls on it. *)

type config = {
  window : int;
  connection_window : int;
  max_receive : int;
  max_send : int;
  max_queued : int;
  user_agent : string;
}

let default_config =
  {
    window = 4 * 1024 * 1024;
    connection_window = 0x7FFF_FFFF;
    max_receive = 4 * 1024 * 1024;
    max_send = max_int;
    max_queued = 4 * 1024 * 1024;
    user_agent = Google.user_agent;
  }

(* {1 Frames h2 does not report}

   The frame headers of the server's bytes, read after h2 has: a RST_STREAM
   NO_ERROR before a stream's trailers (h2 closes the stream without telling
   it), the server's SETTINGS_MAX_CONCURRENT_STREAMS (h2 does not limit its
   streams by it), a GOAWAY. Only these frames' payloads are kept. *)
module Tap = struct
  type event =
    | Rst_stream of { stream : int; code : int }
    | Goaway of { last : int; code : int; debug : string }
    | Max_concurrent_streams of int
    | Settings (* a SETTINGS frame, not an acknowledgement *)

  type t = {
    head : Bytes.t; (* the frame header being read *)
    mutable hfill : int;
    mutable skip : int; (* payload bytes still to skip *)
    mutable keep : Buffer.t option; (* the payload being kept *)
    mutable typ : int;
    mutable flags : int;
    mutable stream : int;
  }

  let create () =
    {
      head = Bytes.create 9;
      hfill = 0;
      skip = 0;
      keep = None;
      typ = 0;
      flags = 0;
      stream = 0;
    }

  let u32 s off = Int32.to_int (String.get_int32_be s off) land 0x7FFF_FFFF

  let event t payload =
    match t.typ with
    | 3 when String.length payload >= 4 ->
        [ Rst_stream { stream = t.stream; code = u32 payload 0 } ]
    | 7 when String.length payload >= 8 ->
        [
          Goaway
            {
              last = u32 payload 0;
              code = u32 payload 4;
              debug = String.sub payload 8 (String.length payload - 8);
            };
        ]
    | 4 when t.flags land 1 = 0 ->
        let rec settings off acc =
          if off + 6 > String.length payload then List.rev acc
          else
            let id = String.get_uint16_be payload off in
            let v =
              Int32.to_int (String.get_int32_be payload (off + 2))
              land 0xFFFF_FFFF
            in
            settings (off + 6)
              (if id = 3 then Max_concurrent_streams v :: acc else acc)
        in
        Settings :: settings 0 []
    | _ -> []

  let feed t s =
    let n = String.length s in
    let events = ref [] in
    let pos = ref 0 in
    while !pos < n do
      if t.skip > 0 then (
        let k = min t.skip (n - !pos) in
        (match t.keep with
        | Some b -> Buffer.add_substring b s !pos k
        | None -> ());
        t.skip <- t.skip - k;
        pos := !pos + k;
        if t.skip = 0 then
          match t.keep with
          | Some b ->
              t.keep <- None;
              events := List.rev_append (event t (Buffer.contents b)) !events
          | None -> ())
      else
        let k = min (9 - t.hfill) (n - !pos) in
        Bytes.blit_string s !pos t.head t.hfill k;
        t.hfill <- t.hfill + k;
        pos := !pos + k;
        if t.hfill = 9 then (
          t.hfill <- 0;
          let len =
            (Bytes.get_uint8 t.head 0 lsl 16) lor Bytes.get_uint16_be t.head 1
          in
          t.typ <- Bytes.get_uint8 t.head 3;
          t.flags <- Bytes.get_uint8 t.head 4;
          t.stream <-
            Int32.to_int (Bytes.get_int32_be t.head 5) land 0x7FFF_FFFF;
          t.skip <- len;
          if (t.typ = 3 || t.typ = 7 || t.typ = 4) && len > 0 then
            t.keep <- Some (Buffer.create len);
          if len = 0 then events := List.rev_append (event t "") !events)
    done;
    List.rev !events
end

(* {1 The connection} *)

type tls =
  | Plain
  | Handshaking of Tls.Engine.state
  | Established of Tls.Engine.state
  | Closed_tls (* close_notify sent, or failed *)

type call = {
  conn : t;
  id : int; (* the stream; 0 for a call refused before it was opened *)
  path : string;
  writer : H2.Body.Writer.t option; (* [None]: refused before it was opened *)
  decoder : Frame.decoder;
  queue : string Queue.t; (* messages received, not taken yet *)
  mutable queued_bytes : int;
  max_queued : int;
  max_send : int;
  mutable body : H2.Body.Reader.t option;
  mutable reading : bool; (* a read is scheduled on [body] *)
  mutable body_done : bool;
      (* nothing more comes from the response body: its end was read, or the
         call ended without one, or was ended here *)
  mutable final : Status.t option; (* the status, once known *)
  mutable headers : (int * (string * string) list) option;
  mutable trailers : (string * string) list option;
  mutable send_closed : bool;
  mutable sent : int;
  mutable received : int;
  readers : Waiters.t; (* wait for a message or the end *)
  headers_waiters : Waiters.t;
}

and t = {
  h2 : H2.Client_connection.t;
  config : config;
  authority : string;
  mutable tls : tls;
  out : string Queue.t; (* bytes to write, in the order they were made *)
  mutable writing : int option; (* h2's bytes of the write in flight *)
  raw : Bigstringaf.t; (* where the runner reads *)
  mutable plain : Bigstringaf.t; (* bytes read (decrypted) not consumed by h2 *)
  mutable plain_off : int;
  mutable plain_len : int;
  tap : Tap.t;
  calls : (int, call) Hashtbl.t; (* the calls without a final status *)
  mutable next_stream : int;
  mutable writer_waiter : (unit -> unit) option;
  mutable h2_waiting : bool; (* a yield_writer callback is registered *)
  mutable failure : string option; (* why the connection failed *)
  mutable eof : bool; (* the server's side ended *)
  mutable reading_ended : bool;
  mutable max_concurrent : int option;
  mutable settings_received : bool;
  mutable goaway : (int * int) option; (* last stream id, code *)
  mutable goaway_debug : string; (* the debug data of the last GOAWAY *)
  mutable goaways : int; (* GOAWAY frames received *)
  mutable draining : bool;
  mutable on_change : unit -> unit;
  mutable h2_closed_writer : bool;
}

let failure t = t.failure

let is_going_away t =
  t.draining || t.goaway <> None
  || H2.Client_connection.is_going_away t.h2
  || t.failure <> None || t.reading_ended

let is_closed t = t.reading_ended
let active t = Hashtbl.length t.calls
let max_concurrent t = t.max_concurrent
let is_ready t = t.settings_received && t.failure = None && not t.reading_ended
let goaway t = t.goaway

let goaway_debug t =
  match t.goaway with Some _ -> Some t.goaway_debug | None -> None

let goaways t = t.goaways
let set_on_change t f = t.on_change <- f
let config t = t.config
let authority t = t.authority

let wake_writer t =
  match t.writer_waiter with
  | Some k ->
      t.writer_waiter <- None;
      k ()
  | None -> ()

let error_to_string (e : H2.Client_connection.error) =
  match e with
  | `Malformed_response m -> "malformed response: " ^ m
  | `Invalid_response_body_length _ -> "invalid response body length"
  | `Protocol_error (code, "") -> H2.Error_code.to_string code
  | `Protocol_error (code, m) ->
      Printf.sprintf "%s: %s" (H2.Error_code.to_string code) m
  | `Exn e -> Printexc.to_string e

let create ?(config = default_config) ?tls ~authority () =
  if config.window < 65535 || config.window > 0x7FFF_FFFF then
    invalid_arg "Gcloud_grpc.Connection.create: window out of 65535 .. 2^31-1";
  if config.connection_window < 65535 || config.connection_window > 0x7FFF_FFFF
  then
    invalid_arg
      "Gcloud_grpc.Connection.create: connection_window out of 65535 .. 2^31-1";
  let h2_config =
    {
      H2.Config.default with
      initial_window_size = Int32.of_int config.window;
      initial_connection_window_size =
        Some (Int32.of_int config.connection_window);
    }
  in
  let rec t =
    lazy
      {
        h2 =
          H2.Client_connection.create ~config:h2_config
            ~error_handler:(fun e ->
              let t = Lazy.force t in
              if t.failure = None then t.failure <- Some (error_to_string e);
              t.on_change ())
            ();
        config;
        authority;
        tls = Plain;
        out = Queue.create ();
        writing = None;
        raw = Bigstringaf.create 16384;
        plain = Bigstringaf.create 32768;
        plain_off = 0;
        plain_len = 0;
        tap = Tap.create ();
        calls = Hashtbl.create 7;
        next_stream = 1;
        writer_waiter = None;
        h2_waiting = false;
        failure = None;
        eof = false;
        reading_ended = false;
        max_concurrent = None;
        settings_received = false;
        goaway = None;
        goaway_debug = "";
        goaways = 0;
        draining = false;
        on_change = ignore;
        h2_closed_writer = false;
      }
  in
  let t = Lazy.force t in
  (match tls with
  | None -> ()
  | Some c ->
      let st, hello = Tls.Engine.client c in
      t.tls <- Handshaking st;
      Queue.push hello t.out);
  t

(* {1 Calls: what h2 reports} *)

(* The end of a call: its status, once. Messages already queued are still
   taken before the end, unless [drop]. *)
let finish c ?(drop = false) status =
  if c.final = None then (
    c.final <- Some status;
    Hashtbl.remove c.conn.calls c.id;
    if drop then (
      Queue.clear c.queue;
      c.queued_bytes <- 0;
      c.body_done <- true);
    Waiters.wake c.readers;
    Waiters.wake c.headers_waiters;
    c.conn.on_change ())

let local ?refused code message =
  Status.make ~origin:Client ?refused ~message code

let status_of_stream_error c (e : H2.Client_connection.error) =
  if c.conn.eof || c.conn.reading_ended then
    local Code.Unavailable ("connection closed: " ^ error_to_string e)
  else
    match e with
    | `Protocol_error (H2.Error_code.RefusedStream, _) ->
        local ~refused:true Code.Unavailable
          "stream refused by the server (not processed)"
    | `Protocol_error (code, m) ->
        let c : Code.t =
          match code with
          | H2.Error_code.Cancel -> Cancelled
          | EnhanceYourCalm -> Resource_exhausted
          | InadequateSecurity -> Permission_denied
          | _ -> Internal
        in
        Status.make ~origin:Response
          ~message:
            ("stream reset: "
            ^ H2.Error_code.to_string code
            ^ if m = "" then "" else " " ^ m)
          c
    | e ->
        Status.make ~origin:Response ~message:(error_to_string e) Code.Internal

let rec schedule_read c =
  match c.body with
  | Some body
    when (not c.reading) && (not c.body_done) && c.queued_bytes < c.max_queued
    ->
      c.reading <- true;
      H2.Body.Reader.schedule_read body
        ~on_eof:(fun () ->
          c.reading <- false;
          c.body_done <- true;
          if Frame.pending c.decoder > 0 then
            finish c
              (Status.make ~origin:Response ~message:"truncated message"
                 Code.Internal)
          else if c.conn.eof || c.conn.reading_ended then
            finish c (local Code.Unavailable "connection closed")
          else
            finish c
              (Status.make ~origin:Response
                 ~message:"stream ended without a status" Code.Internal);
          Waiters.wake c.readers)
        ~on_read:(fun bs ~off ~len ->
          c.reading <- false;
          match Frame.feed c.decoder bs ~off ~len with
          | Ok msgs ->
              if not c.body_done then
                List.iter
                  (fun m ->
                    c.received <- c.received + 1;
                    Queue.push m c.queue;
                    c.queued_bytes <- c.queued_bytes + String.length m)
                  msgs;
              if msgs <> [] then Waiters.wake c.readers;
              schedule_read c
          | Error e ->
              let code : Code.t =
                match e with
                | Too_large _ -> Resource_exhausted
                | Compressed -> Internal
              in
              cancel_stream c (local code (Frame.error_to_string e)))
  | _ -> ()

(* Ends a call here: its status, its queue dropped, RST_STREAM CANCEL. *)
and cancel_stream c status =
  if not (c.final <> None && c.body_done) then (
    finish c ~drop:true status;
    c.body_done <- true;
    Queue.clear c.queue;
    c.queued_bytes <- 0;
    Option.iter (H2.Client_connection.cancel_request c.conn.h2) c.writer;
    Waiters.wake c.readers)

let on_response c (response : H2.Response.t) body =
  let headers = H2.Headers.to_list response.headers in
  let http = H2.Status.to_code response.status in
  c.headers <- Some (http, headers);
  Waiters.wake c.headers_waiters;
  match Status.of_response ~http_status:http ~end_stream:false headers with
  | Some s ->
      (* A response that ends at once (its status in its headers), or that is
         not gRPC's. *)
      c.body_done <- true;
      finish c s;
      H2.Body.Reader.close body
  | None ->
      c.body <- Some body;
      schedule_read c

let on_trailers c trailers =
  let trailers = H2.Headers.to_list trailers in
  c.trailers <- Some trailers;
  match Status.of_headers trailers with
  | Some s -> finish c s
  | None ->
      finish c
        (Status.make ~origin:Response ~message:"trailers without grpc-status"
           Code.Internal)

(* {1 Starting calls} *)

let request_headers t ~path:_ ~timeout ~metadata ~extra =
  [ (":authority", t.authority) ]
  @ (match timeout with
    | Some s -> [ ("grpc-timeout", Timeout.to_header s) ]
    | None -> [])
  @ [
      ("content-type", "application/grpc");
      ("te", "trailers");
      ("user-agent", t.config.user_agent);
    ]
  @ Metadata.to_headers metadata
  @ extra

let start t ?timeout ?(metadata = Metadata.empty) ?(extra = [])
    ?(sensitive = []) ?max_receive ?max_queued path =
  let headers =
    H2.Headers.of_list (request_headers t ~path ~timeout ~metadata ~extra)
  in
  let headers =
    List.fold_left
      (fun h (n, v) ->
        let n = String.lowercase_ascii n in
        (* Credentials are never indexed by HPACK; the quota project is not
           secret. *)
        H2.Headers.add h ~sensitive:(n = "authorization") n v)
      headers sensitive
  in
  let refused = is_going_away t in
  let id = if refused then 0 else t.next_stream in
  if not refused then t.next_stream <- id + 2;
  let cell = ref None in
  let early = ref None in
  let with_call f = match !cell with Some c -> f c | None -> () in
  let writer =
    if refused then None
    else
      Some
        (H2.Client_connection.request t.h2 ~flush_headers_immediately:true
           ~trailers_handler:(fun tr -> with_call (fun c -> on_trailers c tr))
           (H2.Request.create ~scheme:"https" ~headers `POST path)
           ~error_handler:(fun e ->
             match !cell with
             | Some c ->
                 c.body_done <- true;
                 finish c (status_of_stream_error c e)
             | None -> early := Some e)
           ~response_handler:(fun r body ->
             with_call (fun c -> on_response c r body)))
  in
  let max_receive = Option.value max_receive ~default:t.config.max_receive in
  let max_queued =
    max 1 (Option.value max_queued ~default:t.config.max_queued)
  in
  let c =
    {
      conn = t;
      id;
      path;
      writer;
      decoder = Frame.decoder ~max_size:max_receive;
      queue = Queue.create ();
      queued_bytes = 0;
      max_queued;
      max_send = t.config.max_send;
      body = None;
      reading = false;
      body_done = false;
      final = None;
      headers = None;
      trailers = None;
      send_closed = false;
      sent = 0;
      received = 0;
      readers = Waiters.create ();
      headers_waiters = Waiters.create ();
    }
  in
  let refuse status =
    c.body_done <- true;
    c.send_closed <- true;
    c.final <- Some status
  in
  (match (writer, !early) with
  | None, _ ->
      refuse
        (local ~refused:true Code.Unavailable
           (match t.failure with
           | Some f -> "connection failed (call not sent): " ^ f
           | None -> "connection closing (call not sent)"))
  | Some _, Some (`Protocol_error (H2.Error_code.RefusedStream, _)) ->
      refuse
        (local ~refused:true Code.Unavailable
           "connection closing (call not sent)")
  | Some _, Some e -> refuse (local Code.Unavailable (error_to_string e))
  | Some _, None ->
      cell := Some c;
      Hashtbl.replace t.calls id c);
  t.on_change ();
  c

(* {1 Calls: what the runner does} *)

type send_result = [ `Queued | `Closed | `Too_large ]

let send c msg k : send_result =
  if c.send_closed || c.final <> None then `Closed
  else if String.length msg > c.max_send then (
    cancel_stream c
      (local Code.Resource_exhausted
         (Printf.sprintf "a message of %d bytes to send, over the limit of %d"
            (String.length msg) c.max_send));
    `Too_large)
  else
    match c.writer with
    | None -> `Closed
    | Some w ->
        H2.Body.Writer.write_string w (Frame.encode msg);
        c.sent <- c.sent + 1;
        H2.Body.Writer.flush w (function
          | `Written -> k true
          | `Closed -> k false);
        `Queued

let close_send c =
  if not c.send_closed then (
    c.send_closed <- true;
    Option.iter H2.Body.Writer.close c.writer)

let next c =
  if not (Queue.is_empty c.queue) then (
    let m = Queue.pop c.queue in
    c.queued_bytes <- c.queued_bytes - String.length m;
    schedule_read c;
    `Message m)
  else
    match c.final with
    | Some s when c.body_done -> `End s
    | _ ->
        schedule_read c;
        `Wait

let on_readable c k = Waiters.add c.readers k
let remove_readable c id = Waiters.remove c.readers id
let on_headers c k = Waiters.add c.headers_waiters k
let remove_headers c id = Waiters.remove c.headers_waiters id
let response_headers c = c.headers
let trailers c = c.trailers

let status c =
  match c.final with Some s when c.body_done -> Some s | _ -> None

let final c = c.final

let cancel ?(status = local Code.Cancelled "cancelled by the client") c =
  cancel_stream c status

let queued_bytes c = c.queued_bytes
let queued c = Queue.length c.queue
let is_reading c = c.reading
let sent c = c.sent
let received c = c.received
let stream_id c = c.id
let path c = c.path
let connection c = c.conn

(* {1 The loops' steps} *)

let fail t msg =
  if t.failure = None then t.failure <- Some msg;
  t.on_change ()

(* All the calls still open end: the reading stopped. *)
let end_reading t =
  if not t.reading_ended then (
    t.reading_ended <- true;
    let msg =
      match t.failure with
      | Some f -> "connection failed: " ^ f
      | None -> "connection closed"
    in
    Hashtbl.iter
      (fun _ c ->
        c.body_done <- true;
        finish c (local Code.Unavailable msg))
      (Hashtbl.copy t.calls);
    t.on_change ();
    wake_writer t)

let compact t =
  if t.plain_off > 0 then (
    Bigstringaf.blit t.plain ~src_off:t.plain_off t.plain ~dst_off:0
      ~len:t.plain_len;
    t.plain_off <- 0)

let feed_h2 t data =
  let n = String.length data in
  if n > 0 then (
    compact t;
    if t.plain_len + n > Bigstringaf.length t.plain then (
      let bigger =
        Bigstringaf.create
          (max (2 * Bigstringaf.length t.plain) (t.plain_len + n))
      in
      Bigstringaf.blit t.plain ~src_off:0 bigger ~dst_off:0 ~len:t.plain_len;
      t.plain <- bigger);
    Bigstringaf.blit_from_string data ~src_off:0 t.plain ~dst_off:t.plain_len
      ~len:n;
    t.plain_len <- t.plain_len + n;
    let rec go () =
      if t.plain_len > 0 then
        match H2.Client_connection.next_read_operation t.h2 with
        | `Read ->
            let used =
              H2.Client_connection.read t.h2 t.plain ~off:t.plain_off
                ~len:t.plain_len
            in
            t.plain_off <- t.plain_off + used;
            t.plain_len <- t.plain_len - used;
            if used > 0 then go ()
        | `Close -> ()
    in
    go ();
    (* After h2: trailers are delivered before a reset that follows them is
       looked at. *)
    List.iter
      (function
        | Tap.Rst_stream { stream; code = 0 } -> (
            match Hashtbl.find_opt t.calls stream with
            | Some c when c.trailers = None ->
                c.body_done <- true;
                finish c
                  (Status.make ~origin:Response
                     ~message:
                       "stream reset by the server (NO_ERROR) without a status"
                     Code.Internal)
            | _ -> ())
        | Tap.Rst_stream _ -> ()
        | Tap.Goaway { last; code; debug } ->
            t.goaway <- Some (last, code);
            t.goaway_debug <- debug;
            t.goaways <- t.goaways + 1;
            t.on_change ()
        | Tap.Max_concurrent_streams n ->
            t.max_concurrent <- Some n;
            t.on_change ()
        | Tap.Settings ->
            if not t.settings_received then (
              t.settings_received <- true;
              t.on_change ()))
      (Tap.feed t.tap data))

let read_eof t =
  if not t.eof then (
    t.eof <- true;
    compact t;
    ignore
      (H2.Client_connection.read_eof t.h2 t.plain ~off:t.plain_off
         ~len:t.plain_len
        : int);
    t.plain_len <- 0;
    end_reading t)

let next_read t =
  if t.reading_ended || t.eof then `Close
  else
    match H2.Client_connection.next_read_operation t.h2 with
    | `Close ->
        end_reading t;
        `Close
    | `Read -> `Read (t.raw, 0, Bigstringaf.length t.raw)

let tls_failure t (failure : Tls.Engine.failure) alert =
  Queue.push alert t.out;
  t.tls <- Closed_tls;
  fail t ("TLS: " ^ Tls.Engine.string_of_failure failure);
  H2.Client_connection.report_exn t.h2 (Failure "TLS failed");
  wake_writer t

let read_done t n =
  if n <= 0 then read_eof t
  else
    let bytes = Bigstringaf.substring t.raw ~off:0 ~len:n in
    match t.tls with
    | Plain -> feed_h2 t bytes
    | Closed_tls -> ()
    | Handshaking st | Established st -> (
        let was_handshaking =
          match t.tls with Handshaking _ -> true | _ -> false
        in
        match Tls.Engine.handle_tls st bytes with
        | Error (failure, `Response alert) -> tls_failure t failure alert
        | Ok (st, eof, `Response resp, `Data data) ->
            Option.iter (fun r -> Queue.push r t.out) resp;
            (if was_handshaking && not (Tls.Engine.handshake_in_progress st)
             then (
               match Tls.Engine.epoch st with
               | Ok { alpn_protocol = Some "h2"; _ } -> t.tls <- Established st
               | Ok _ ->
                   let _, alert = Tls.Engine.send_close_notify st in
                   Queue.push alert t.out;
                   t.tls <- Closed_tls;
                   fail t "TLS: the server did not choose HTTP/2 (ALPN h2)";
                   H2.Client_connection.report_exn t.h2 (Failure "no ALPN h2")
               | Error () ->
                   t.tls <- Closed_tls;
                   fail t "TLS: no session after the handshake")
             else
               match t.tls with
               | Handshaking _ -> t.tls <- Handshaking st
               | Established _ -> t.tls <- Established st
               | _ -> ());
            wake_writer t;
            (match t.tls with
            | Established _ -> Option.iter (feed_h2 t) data
            | _ -> ());
            if eof <> None then read_eof t)

let read_failed t msg =
  fail t ("read: " ^ msg);
  read_eof t

let register_h2 t =
  if not t.h2_waiting then (
    t.h2_waiting <- true;
    H2.Client_connection.yield_writer t.h2 (fun () ->
        t.h2_waiting <- false;
        wake_writer t))

let take_out t h2_bytes =
  let strings = List.of_seq (Queue.to_seq t.out) in
  Queue.clear t.out;
  t.writing <- Some h2_bytes;
  `Write strings

let next_write t =
  if not (Queue.is_empty t.out) then take_out t 0
  else
    match t.tls with
    | Handshaking _ -> `Yield
    | Closed_tls -> `Close
    | Plain | Established _ -> (
        match H2.Client_connection.next_write_operation t.h2 with
        | `Write iovecs ->
            let strings =
              List.map
                (fun { H2.IOVec.buffer; off; len } ->
                  Bigstringaf.substring buffer ~off ~len)
                iovecs
            in
            let total =
              List.fold_left (fun n s -> n + String.length s) 0 strings
            in
            (match t.tls with
            | Established st -> (
                match Tls.Engine.send_application_data st strings with
                | Some (st, out) ->
                    t.tls <- Established st;
                    Queue.push out t.out
                | None -> List.iter (fun s -> Queue.push s t.out) strings)
            | _ -> List.iter (fun s -> Queue.push s t.out) strings);
            take_out t total
        | `Yield -> `Yield
        | `Close _ -> (
            t.h2_closed_writer <- true;
            match t.tls with
            | Established st ->
                let st, notify = Tls.Engine.send_close_notify st in
                ignore st;
                t.tls <- Closed_tls;
                Queue.push notify t.out;
                take_out t 0
            | _ -> `Close))

let on_writable t k =
  if not (Queue.is_empty t.out) then k ()
  else (
    t.writer_waiter <- Some k;
    match t.tls with
    | Plain | Established _ -> register_h2 t
    | Handshaking _ | Closed_tls -> ())

let write_done t =
  match t.writing with
  | Some h2_bytes ->
      t.writing <- None;
      if h2_bytes > 0 then
        H2.Client_connection.report_write_result t.h2 (`Ok h2_bytes)
  | None -> ()

let write_failed t msg =
  t.writing <- None;
  fail t ("write: " ^ msg);
  Queue.clear t.out;
  t.tls <- (match t.tls with Plain -> Plain | _ -> Closed_tls);
  H2.Client_connection.report_write_result t.h2 `Closed

let writer_closed t = t.h2_closed_writer || t.tls = Closed_tls

let ping t k =
  H2.Client_connection.ping t.h2 (function
    | Ok () -> k true
    | Error `EOF -> k false)

let drain t =
  if not t.draining then (
    t.draining <- true;
    t.on_change ())

let shutdown t =
  t.draining <- true;
  H2.Client_connection.shutdown t.h2;
  wake_writer t

let abort t msg =
  fail t msg;
  end_reading t;
  H2.Client_connection.report_exn t.h2 (Failure msg);
  wake_writer t

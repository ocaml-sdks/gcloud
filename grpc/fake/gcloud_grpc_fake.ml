module Code = Gcloud_grpc.Code
module Frame = Gcloud_grpc.Frame

type frame = {
  typ : int;
  flags : int;
  stream : int;
  length : int;
  code : int option;
}

let goaway_frame ~last_stream ~code =
  let b = Bytes.create 17 in
  Bytes.set_uint16_be b 0 0;
  Bytes.set_uint8 b 2 8;
  Bytes.set_uint8 b 3 7;
  Bytes.set_uint8 b 4 0;
  Bytes.set_int32_be b 5 0l;
  Bytes.set_int32_be b 9 (Int32.of_int last_stream);
  Bytes.set_int32_be b 13 (Int32.of_int code);
  Bytes.to_string b

module Stream = struct
  type t = {
    reqd : H2.Reqd.t;
    server : server;
    id : int;
    path : string;
    headers : (string * string) list;
    decoder : Frame.decoder;
    mutable messages : string list; (* newest first *)
    mutable message_handlers : (string -> unit) list;
    mutable end_handlers : (unit -> unit) list;
    mutable half_closed : bool;
    mutable reading : bool;
    mutable writer : H2.Body.Writer.t option;
    mutable unsent : int;
    mutable written : int;
    mutable finished : bool;
  }

  and server = { mutable inject : string -> unit }

  let id s = s.id
  let path s = s.path
  let request_headers s = s.headers
  let header s name = List.assoc_opt name s.headers
  let messages s = List.rev s.messages
  let half_closed s = s.half_closed
  let unsent s = s.unsent
  let written s = s.written

  let on_message s f =
    List.iter f (messages s);
    s.message_handlers <- s.message_handlers @ [ f ]

  let on_end s f =
    if s.half_closed then f () else s.end_handlers <- s.end_handlers @ [ f ]

  let rec schedule s =
    if (not s.reading) && not s.half_closed then (
      s.reading <- true;
      H2.Body.Reader.schedule_read
        (H2.Reqd.request_body s.reqd)
        ~on_eof:(fun () ->
          s.reading <- false;
          s.half_closed <- true;
          List.iter (fun f -> f ()) s.end_handlers)
        ~on_read:(fun bs ~off ~len ->
          s.reading <- false;
          (match Frame.feed s.decoder bs ~off ~len with
          | Ok msgs ->
              List.iter
                (fun m ->
                  s.messages <- m :: s.messages;
                  List.iter (fun f -> f m) s.message_handlers)
                msgs
          | Error e -> failwith ("fake server: " ^ Frame.error_to_string e));
          schedule s))

  let writer ?(headers = []) s =
    match s.writer with
    | Some w -> w
    | None ->
        let r =
          H2.Response.create
            ~headers:
              (H2.Headers.of_list
                 (("content-type", "application/grpc") :: headers))
            `OK
        in
        let w =
          H2.Reqd.respond_with_streaming ~flush_headers_immediately:true s.reqd
            r
        in
        s.writer <- Some w;
        w

  let send ?headers s msg =
    let w = writer ?headers s in
    let framed = Frame.encode msg in
    let n = String.length framed in
    H2.Body.Writer.write_string w framed;
    s.unsent <- s.unsent + n;
    H2.Body.Writer.flush w (fun _ ->
        s.unsent <- s.unsent - n;
        s.written <- s.written + n)

  let status_headers ?(message = "") ?(details = []) ?(trailers = []) code =
    [ ("grpc-status", string_of_int (Code.to_int code)) ]
    @ (if message = "" then []
       else [ ("grpc-message", Gcloud_grpc.Percent.encode_message message) ])
    @ (if details = [] then []
       else
         [
           ( "grpc-status-details-bin",
             Base64.encode_string ~pad:false
               (Gcloud_grpc.Status.encode ~code ~message details) );
         ])
    @ trailers

  let finish ?message ?details ?trailers s code =
    if not s.finished then (
      s.finished <- true;
      let h = status_headers ?message ?details ?trailers code in
      match s.writer with
      | Some w ->
          H2.Reqd.schedule_trailers s.reqd (H2.Headers.of_list h);
          H2.Body.Writer.close w
      | None ->
          let r =
            H2.Response.create
              ~headers:
                (H2.Headers.of_list (("content-type", "application/grpc") :: h))
              `OK
          in
          H2.Reqd.respond_with_string s.reqd r "")

  let reset s code =
    s.finished <- true;
    let b = Bytes.create 13 in
    Bytes.set_uint16_be b 0 0;
    Bytes.set_uint8 b 2 4;
    Bytes.set_uint8 b 3 3;
    Bytes.set_uint8 b 4 0;
    Bytes.set_int32_be b 5 (Int32.of_int s.id);
    Bytes.set_int32_be b 9 (Int32.of_int code);
    s.server.inject (Bytes.to_string b)

  let goaway s ~last_stream ~code =
    s.server.inject (goaway_frame ~last_stream ~code)

  let respond_http s status =
    s.finished <- true;
    H2.Reqd.respond_with_string s.reqd (H2.Response.create (`Code status)) ""
end

let echo s =
  Stream.on_message s (fun m -> Stream.send s m);
  Stream.on_end s (fun () -> Stream.finish s Code.Ok)

type tls =
  | No_tls
  | Handshaking of Tls.Engine.state
  | Established of Tls.Engine.state
  | Tls_closed

type t = {
  mutable h2 : H2.Server_connection.t option;
  mutable tls : tls;
  plain_in : Buffer.t; (* client bytes h2 has not consumed *)
  plain_out : Buffer.t; (* h2's output, before TLS *)
  raw_out : Buffer.t; (* TLS records (or plain bytes) to send *)
  mutable yielded : bool;
  mutable closed : bool;
  mutable streams : Stream.t list; (* newest first *)
  mutable frames : frame list; (* newest first *)
  tap : Buffer.t;
  mutable preface : bool;
  mutable last_id : int;
  mutable holding : bool;
  held : Buffer.t; (* client bytes (after TLS) kept from h2 while holding *)
}

let h2 t = Option.get t.h2

(* h2's output so far, into plain_out. *)
let rec pump t =
  if not t.closed then
    match H2.Server_connection.next_write_operation (h2 t) with
    | `Write iovecs ->
        let n =
          List.fold_left
            (fun n (iov : Bigstringaf.t H2.IOVec.t) ->
              Buffer.add_string t.plain_out
                (Bigstringaf.substring iov.buffer ~off:iov.off ~len:iov.len);
              n + iov.len)
            0 iovecs
        in
        H2.Server_connection.report_write_result (h2 t) (`Ok n);
        pump t
    | `Yield ->
        if not t.yielded then (
          t.yielded <- true;
          H2.Server_connection.yield_writer (h2 t) (fun () ->
              t.yielded <- false))
    | `Close _ -> t.closed <- true

let encrypt t =
  match t.tls with
  | No_tls ->
      Buffer.add_buffer t.raw_out t.plain_out;
      Buffer.clear t.plain_out
  | Established st when Buffer.length t.plain_out > 0 -> (
      match
        Tls.Engine.send_application_data st [ Buffer.contents t.plain_out ]
      with
      | Some (st, out) ->
          t.tls <- Established st;
          Buffer.add_string t.raw_out out;
          Buffer.clear t.plain_out
      | None -> ())
  | Established _ | Handshaking _ | Tls_closed -> ()

let flush t =
  pump t;
  encrypt t

let record_frames t =
  let s = Buffer.contents t.tap in
  let n = String.length s in
  let pos = ref 0 in
  if not t.preface then
    if n >= 24 then (
      t.preface <- true;
      pos := 24);
  (if t.preface then
     let continue = ref true in
     while !continue do
       if n - !pos < 9 then continue := false
       else
         let length =
           (Char.code s.[!pos] lsl 16) lor String.get_uint16_be s (!pos + 1)
         in
         if n - !pos < 9 + length then continue := false
         else
           let typ = Char.code s.[!pos + 3] in
           let flags = Char.code s.[!pos + 4] in
           let stream =
             Int32.to_int (String.get_int32_be s (!pos + 5)) land 0x7fffffff
           in
           let p = !pos + 9 in
           let code =
             match typ with
             | 3 when length >= 4 ->
                 Some (Int32.to_int (String.get_int32_be s p))
             | 7 when length >= 8 ->
                 Some (Int32.to_int (String.get_int32_be s (p + 4)))
             | 8 when length >= 4 ->
                 Some (Int32.to_int (String.get_int32_be s p) land 0x7fffffff)
             | _ -> None
           in
           t.frames <- { typ; flags; stream; length; code } :: t.frames;
           pos := p + length
     done);
  Buffer.clear t.tap;
  Buffer.add_string t.tap (String.sub s !pos (n - !pos))

let rec feed_h2 t s =
  if t.holding then Buffer.add_string t.held s else feed_h2_now t s

and feed_h2_now t s =
  Buffer.add_string t.tap s;
  record_frames t;
  Buffer.add_string t.plain_in s;
  let data = Buffer.contents t.plain_in in
  let bs = Bigstringaf.of_string data ~off:0 ~len:(String.length data) in
  let rec go off =
    let len = String.length data - off in
    match H2.Server_connection.next_read_operation (h2 t) with
    | `Read when len > 0 ->
        let n = H2.Server_connection.read (h2 t) bs ~off ~len in
        if n = 0 then off else go (off + n)
    | `Read | `Close -> off
  in
  let off = go 0 in
  Buffer.clear t.plain_in;
  Buffer.add_string t.plain_in (String.sub data off (String.length data - off))

let input t s =
  if s <> "" then (
    (match t.tls with
    | No_tls -> feed_h2 t s
    | Tls_closed -> ()
    | Handshaking st | Established st -> (
        match Tls.Engine.handle_tls st s with
        | Error (_, `Response alert) ->
            Buffer.add_string t.raw_out alert;
            t.tls <- Tls_closed
        | Ok (st, eof, `Response resp, `Data data) ->
            Option.iter (Buffer.add_string t.raw_out) resp;
            t.tls <-
              (if Tls.Engine.handshake_in_progress st then Handshaking st
               else Established st);
            Option.iter (feed_h2 t) data;
            if eof <> None then t.tls <- Tls_closed));
    flush t)

let hold_input t = t.holding <- true

let release_input t =
  if t.holding then (
    t.holding <- false;
    let s = Buffer.contents t.held in
    Buffer.clear t.held;
    if s <> "" then feed_h2 t s;
    flush t)

let held_bytes t = Buffer.length t.held

let input_eof t =
  ignore (H2.Server_connection.read_eof (h2 t) Bigstringaf.empty ~off:0 ~len:0);
  flush t

let close t =
  H2.Server_connection.shutdown (h2 t);
  flush t

let output t =
  flush t;
  let s = Buffer.contents t.raw_out in
  Buffer.clear t.raw_out;
  s

let is_closed t = t.closed

let inject t frame =
  (* Whatever h2 wrote before goes first. *)
  pump t;
  Buffer.add_string t.plain_out frame;
  encrypt t

let goaway t ~last_stream ~code = inject t (goaway_frame ~last_stream ~code)

let ping t =
  let b = Bytes.make 17 '\000' in
  Bytes.set_uint8 b 2 8;
  Bytes.set_uint8 b 3 6;
  Bytes.blit_string "fakeping" 0 b 9 8;
  inject t (Bytes.to_string b)

let streams t = List.rev t.streams
let frames t = List.rev t.frames

let resets t =
  List.filter_map
    (fun f ->
      if f.typ = 3 then Some (f.stream, Option.value f.code ~default:0)
      else None)
    (frames t)

let create ?tls ?(window = 65535) ?max_concurrent handler =
  let server = { Stream.inject = ignore } in
  let t =
    {
      h2 = None;
      tls =
        (match tls with
        | None -> No_tls
        | Some c -> Handshaking (Tls.Engine.server c));
      plain_in = Buffer.create 1024;
      plain_out = Buffer.create 1024;
      raw_out = Buffer.create 1024;
      yielded = false;
      closed = false;
      streams = [];
      frames = [];
      tap = Buffer.create 1024;
      preface = false;
      last_id = 0;
      holding = false;
      held = Buffer.create 1024;
    }
  in
  server.inject <- inject t;
  let request_handler reqd =
    let req = H2.Reqd.request reqd in
    let s =
      {
        Stream.reqd;
        server;
        id = 0;
        path = req.target;
        headers = H2.Headers.to_list req.headers;
        decoder = Frame.decoder ~max_size:(64 * 1024 * 1024);
        messages = [];
        message_handlers = [];
        end_handlers = [];
        half_closed = false;
        reading = false;
        writer = None;
        unsent = 0;
        written = 0;
        finished = false;
      }
    in
    (* h2 does not give the stream's id: it is that of the first HEADERS
       frame of a new stream, among those received. *)
    let id =
      match
        List.find_opt
          (fun f -> f.typ = 1 && f.stream > t.last_id)
          (List.rev t.frames)
      with
      | Some f -> f.stream
      | None -> t.last_id + 2
    in
    t.last_id <- id;
    let s = { s with id } in
    t.streams <- s :: t.streams;
    handler s;
    Stream.schedule s
  in
  let config =
    {
      H2.Config.default with
      initial_window_size = Int32.of_int window;
      max_concurrent_streams =
        (match max_concurrent with
        | Some n -> Int32.of_int n
        | None -> Int32.max_int);
    }
  in
  t.h2 <- Some (H2.Server_connection.create ~config request_handler);
  flush t;
  t

module Test_ca = struct
  type t = {
    ca : X509.Certificate.t;
    cert : X509.Certificate.t;
    key : X509.Private_key.t;
  }

  let dn cn =
    [
      X509.Distinguished_name.Relative_distinguished_name.singleton
        (CN (X509.Distinguished_name.Common_name.v cn));
    ]

  let get = function Ok x -> x | Error (`Msg m) -> failwith ("Test_ca: " ^ m)

  let create ?(hosts = [ "localhost"; "test.example.com" ]) () =
    Gcloud_grpc.Tls_config.ensure_rng ();
    let now = Unix.gettimeofday () in
    let time f = Option.get (Ptime.of_float_s f) in
    let valid_from = time (now -. 60.) and valid_until = time (now +. 86400.) in
    let ca_key = X509.Private_key.generate `P256 in
    let ca_dn = dn "gcloud-grpc test CA" in
    let ca_ext =
      X509.Extension.(
        add Basic_constraints
          (true, (true, None))
          (singleton Key_usage
             (true, [ `Key_cert_sign; `CRL_sign; `Digital_signature ])))
    in
    let csr = get (X509.Signing_request.create ca_dn ca_key) in
    let ca =
      match
        X509.Signing_request.sign csr ~valid_from ~valid_until
          ~extensions:ca_ext ca_key ca_dn
      with
      | Ok c -> c
      | Error _ -> failwith "Test_ca: signing the CA"
    in
    let key = X509.Private_key.generate `P256 in
    let csr = get (X509.Signing_request.create (dn (List.hd hosts)) key) in
    let ext =
      X509.Extension.(
        add Subject_alt_name
          (false, X509.General_name.(singleton DNS hosts))
          (add Ext_key_usage (false, [ `Server_auth ])
             (singleton Basic_constraints (true, (false, None)))))
    in
    let cert =
      match
        X509.Signing_request.sign csr ~valid_from ~valid_until ~extensions:ext
          ca_key ca_dn
      with
      | Ok c -> c
      | Error _ -> failwith "Test_ca: signing the certificate"
    in
    { ca; cert; key }

  let authenticator t =
    X509.Authenticator.chain_of_trust
      ~time:(fun () -> Ptime.of_float_s (Unix.gettimeofday ()))
      [ t.ca ]

  let server ?(alpn = [ "h2" ]) t =
    get
      (Tls.Config.server
         ~certificates:(`Single ([ t.cert; t.ca ], t.key))
         ~alpn_protocols:alpn ())
end

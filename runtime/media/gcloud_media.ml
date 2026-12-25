(* Media uploads and downloads, written once over the runners. The
   protocol details and their sources are in dev/notes/media.md. *)

module G = Gcloud_runtime
module C = Openapi_runner

module Crc32c = struct
  (* Unsigned, in an int32. Computed with native ints where they have 32
     bits or more (bit patterns are what matters: js_of_ocaml's ints have
     32 bits), else with Int32 (wasm_of_ocaml's have 31). *)
  type t = int32

  let empty = 0l
  let poly = 0x82F63B78l

  let table32 =
    lazy
      (Array.init 256 (fun n ->
           let c = ref (Int32.of_int n) in
           for _ = 1 to 8 do
             c :=
               if Int32.logand !c 1l <> 0l then
                 Int32.logxor (Int32.shift_right_logical !c 1) poly
               else Int32.shift_right_logical !c 1
           done;
           !c))

  let wide = Sys.int_size >= 32
  let mask = if Sys.int_size > 32 then (1 lsl 32) - 1 else -1

  let table =
    lazy (Array.map (fun c -> Int32.to_int c land mask) (Lazy.force table32))

  let update crc s off len =
    if off < 0 || len < 0 || off > String.length s - len then
      invalid_arg "Gcloud_media.Crc32c.update";
    if wide then (
      let t = Lazy.force table in
      let c = ref (lnot (Int32.to_int crc) land mask) in
      for i = off to off + len - 1 do
        c :=
          Array.unsafe_get t
            (!c lxor Char.code (String.unsafe_get s i) land 0xff)
          lxor (!c lsr 8)
      done;
      Int32.of_int (lnot !c land mask))
    else
      let t = Lazy.force table32 in
      let c = ref (Int32.lognot crc) in
      for i = off to off + len - 1 do
        let k =
          Int32.to_int (Int32.logand !c 0xffl) lxor Char.code s.[i] land 0xff
        in
        c := Int32.logxor t.(k) (Int32.shift_right_logical !c 8)
      done;
      Int32.lognot !c

  let string s = update empty s 0 (String.length s)
  let equal = Int32.equal
  let to_int32 c = c

  let to_base64 c =
    let b = Bytes.create 4 in
    Bytes.set_int32_be b 0 c;
    G.base64_encode (Bytes.to_string b)

  let of_base64 s =
    match Jsont.Json.decode G.base64 (Jsont.Json.string s) with
    | Ok b when String.length b = 4 -> Some (String.get_int32_be b 0)
    | Ok _ | Error _ -> None
end

(* Descriptions *)

type 'a upload = {
  op : 'a G.op;
  simple_path : string;
  resumable_path : string option;
  accept : string list;
  max_size : int64 option;
  crc32c_header : bool;
}

let upload ~simple_path ?resumable_path ?(accept = []) ?max_size
    ?(crc32c_header = false) op =
  { op; simple_path; resumable_path; accept; max_size; crc32c_header }

let upload_op u = u.op
let resumable u = u.resumable_path <> None
let accept u = u.accept
let max_size u = u.max_size

type pin = { header : string; param : string }

let pin ~header ~param = { header = String.lowercase_ascii header; param }
let storage_generation = pin ~header:"x-goog-generation" ~param:"generation"

type download = { dop : G.raw G.op; pin : pin option }

let download ?pin (op : _ G.op) =
  {
    dop =
      {
        op with
        query = G.set_query "alt" "media" op.query;
        response = G.Raw;
        body = None;
      };
    pin;
  }

let download_op d = d.dop

type protocol = [ `Simple | `Multipart | `Resumable ]

(* Lines end with CRLF (RFC 2046); the metadata part's type is the one
   Google's documentation and Python client give. *)
let multipart_body ~boundary ~metadata ~content_type data =
  Openapi_runtime.check_header_value ~what:"Gcloud_media.multipart_body" content_type;
  String.concat ""
    [
      "--"; boundary; "\r\n";
      "Content-Type: application/json; charset=UTF-8\r\n\r\n";
      metadata; "\r\n";
      "--"; boundary; "\r\n";
      "Content-Type: "; content_type; "\r\n\r\n";
      data; "\r\n";
      "--"; boundary; "--\r\n";
    ]
[@@ocamlformat "disable"]

(* Responses *)

let header headers name =
  List.find_map
    (fun (k, v) -> if String.lowercase_ascii k = name then Some v else None)
    headers

(* x-goog-hash: crc32c=...,md5=... (one header, or several). *)
let goog_hashes headers =
  List.concat_map
    (fun (k, v) ->
      if String.lowercase_ascii k <> "x-goog-hash" then []
      else
        List.filter_map
          (fun item ->
            let item = String.trim item in
            match String.index_opt item '=' with
            | Some i ->
                Some
                  ( String.lowercase_ascii (String.sub item 0 i),
                    String.sub item (i + 1) (String.length item - i - 1) )
            | None -> None)
          (String.split_on_char ',' v))
    headers

(* Content-Range: bytes FIRST-LAST/TOTAL (TOTAL may be "*"). *)
let content_range headers =
  match header headers "content-range" with
  | None -> None
  | Some v -> (
      try
        Scanf.sscanf (String.trim v) "bytes %Ld-%Ld/%s" (fun a b t ->
            Some (a, b, Int64.of_string_opt t))
      with _ -> None)

let int64_header headers name =
  Option.bind (header headers name) (fun v ->
      Int64.of_string_opt (String.trim v))

type media = {
  status : int;
  headers : (string * string) list;
  content_type : string option;
  content_encoding : string option;
  size : int64 option;
  crc32c : Crc32c.t option;
  md5 : string option;
  generation : string option;
  transcoded : bool;
}

let encoded = function
  | None -> false
  | Some e -> String.lowercase_ascii (String.trim e) <> "identity"

let media_of_response ~status headers =
  let headers =
    List.map (fun (k, v) -> (String.lowercase_ascii k, v)) headers
  in
  let content_encoding = header headers "content-encoding" in
  let stored = header headers "x-goog-stored-content-encoding" in
  let transcoded = encoded stored && not (encoded content_encoding) in
  let hashes = goog_hashes headers in
  (* Content-Length is the encoded size: a backend decoding the body
     (fetch) gives more bytes. *)
  let size =
    match content_range headers with
    | Some (_, _, total) -> total
    | None
      when status = 200 && (not transcoded) && not (encoded content_encoding) ->
        int64_header headers "content-length"
    | None -> None
  in
  {
    status;
    headers;
    content_type = header headers "content-type";
    content_encoding;
    size;
    crc32c = Option.bind (List.assoc_opt "crc32c" hashes) Crc32c.of_base64;
    md5 = List.assoc_opt "md5" hashes;
    generation = header headers "x-goog-generation";
    transcoded;
  }

let mismatch = "crc32c mismatch"

let checksum_mismatch = function
  | G.Other (C.Unexpected { reason; _ }) ->
      String.starts_with ~prefix:mismatch reason
  | _ -> false

let unexpected ?(status = 0) ?(body = "") reason =
  G.Error (G.Other (C.Unexpected { status; reason; body }))

(* Without a clock: a rate limit's delay given as a date is left out of
   the error (Openapi_runner.Retry.failure). *)
let http_error (r : G.raw) =
  G.Error
    (G.of_runner_error
       (fst
          (C.Retry.failure ~rules:G.retry_rules ~headers:r.headers
             ~status:r.status r.body)))

(* Sessions *)

type 'a session = {
  upload : 'a upload;
  uri : string;
  content_type : string;
  length : int64 option;
  credentials : bool;
}

let session_uri s = s.uri

(* scheme://host[:port], and the rest of an absolute URL. *)
let split_url u =
  match String.index_opt u ':' with
  | Some i when i + 2 < String.length u && String.sub u i 3 = "://" -> (
      let rest = String.sub u (i + 3) (String.length u - i - 3) in
      let cut =
        List.fold_left
          (fun acc c ->
            match String.index_opt rest c with
            | Some j -> min acc j
            | None -> acc)
          (String.length rest) [ '/'; '?'; '#' ]
      in
      let origin = String.sub u 0 (i + 3 + cut) in
      let path = String.sub rest cut (String.length rest - cut) in
      match path with
      | "" -> Some (origin, "/")
      | p when p.[0] = '?' -> Some (origin, "/" ^ p)
      | p -> Some (origin, p))
  | _ -> None

let origin u = Option.map (fun (o, _) -> String.lowercase_ascii o) (split_url u)

(* Credentials go to a session URI on the API's own host only: the URI
   authorises the upload by itself, and a Location naming another host (an
   emulator, a proxy) must not receive the token. *)
let make_session ~content_type ~length upload uri =
  (* Not the URI itself: it authorises the upload. *)
  if split_url uri = None then
    invalid_arg "Gcloud_media: a session URI that is not an absolute URL";
  let credentials =
    match (upload.op.base_url, origin uri) with
    | Some b, Some o -> origin b = Some o
    | _ -> false
  in
  { upload; uri; content_type; length; credentials }

let default_content_type = "application/octet-stream"

let session_of_uri ?(content_type = default_content_type) ?length upload uri =
  make_session ~content_type ~length upload uri

type 'a progress = Committed of int64 | Done of 'a

module type RUNNER = sig
  include G.RUNNER

  val retry_policy : client -> C.Retry.t
  val exchange : client -> 'a G.op -> G.raw io
end

module type S = sig
  type 'a io
  type client

  type data =
    | String of string
    | Stream of { read : unit -> string option io; length : int64 option }

  val upload :
    ?protocol:protocol ->
    ?content_type:string ->
    ?chunk_size:int ->
    ?idempotent:bool ->
    ?progress:(int64 -> unit) ->
    client ->
    'a upload ->
    data ->
    'a io

  val start :
    ?content_type:string ->
    ?length:int64 ->
    client ->
    'a upload ->
    'a session io

  val send :
    ?chunk_size:int ->
    ?offset:int64 ->
    ?progress:(int64 -> unit) ->
    client ->
    'a session ->
    data ->
    'a io

  val status : client -> 'a session -> 'a progress io

  val resume :
    ?chunk_size:int ->
    ?progress:(int64 -> unit) ->
    client ->
    'a session ->
    (int64 -> data io) ->
    'a io

  val cancel : client -> _ session -> unit io

  val download_to :
    ?range:int64 * int64 option ->
    ?on_head:(media -> unit io) ->
    client ->
    download ->
    (string -> unit io) ->
    media io
end

let quantum = 262144
let default_chunk_size = 8 * 1024 * 1024

let check_chunk_size n =
  if n <= 0 || n mod quantum <> 0 then
    invalid_arg
      (Printf.sprintf
         "Gcloud_media: chunk size %d is not a positive multiple of 256 KiB" n)

(* The effective status of an upload response: Google answers 200 with
   X-Http-Status-Code-Override: 308 to requests sent with
   X-GUploader-No-308 (which fetch needs: its "manual" redirect mode hides
   a 308's headers). *)
let upload_status (r : G.raw) =
  match header r.headers "x-http-status-code-override" with
  | Some s -> (
      match int_of_string_opt (String.trim s) with
      | Some n -> n
      | None -> r.status)
  | None -> r.status

(* Range: bytes=0-LAST (absent: nothing committed). *)
let committed (r : G.raw) =
  match header r.headers "range" with
  | None -> Some 0L
  | Some v -> (
      try
        Scanf.sscanf (String.trim v) "bytes=%Ld-%Ld%!" (fun a b ->
            if a = 0L && b >= -1L then Some (Int64.succ b) else None)
      with _ -> None)

let no_308 = ("X-GUploader-No-308", "yes")

module Make (R : RUNNER) = struct
  type 'a io = 'a R.io
  type client = R.client

  type data =
    | String of string
    | Stream of { read : unit -> string option io; length : int64 option }

  let ( let* ) = R.bind
  let return = R.return

  module Loop = Openapi_runner.Retry_loop (struct
    type 'a t = 'a R.io

    let return = R.return
    let bind = R.bind
    let map f x = R.bind x (fun v -> R.return (f v))
    let fail = R.fail
    let catch = R.catch
    let protect f ~finally = R.protect ~finally f
  end)

  (* A failure worth retrying (the protocols' requests are idempotent): no
     response, or what the API's rules retry (G.failure_verdict: 408, 429,
     5xx, a rate limit's 403). *)
  let retryable e = G.failure_verdict ~now:0. e <> C.Retry.Fail

  (* The delay a failed response asks for (its Retry-After, its RetryInfo). *)
  let retry_after client ~headers e =
    match G.failure_verdict ~now:(R.now client) ~headers e with
    | Retry { delay; _ } | Rate_limit { delay; _ } -> delay
    | Fail -> None

  let error_status = function
    | G.Error (G.Api { code; _ }) -> Some code
    | G.Error
        (G.Other
           ( C.Status { status; _ }
           | C.Unexpected { status; _ }
           | C.Api { status; _ } )) ->
        Some status
    | _ -> None

  let try_ f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> return (Ok v)))
      (fun e -> return (Error e))

  let wrap f = match f () with v -> v | exception e -> R.fail e

  let length = function
    | String s -> Some (Int64.of_int (String.length s))
    | Stream { length; _ } -> length

  let read_all ?max_size = function
    | String s -> return s
    | Stream { read; _ } ->
        let b = Buffer.create 65536 in
        let rec loop () =
          let* c = read () in
          match c with
          | None -> return (Buffer.contents b)
          | Some c -> (
              Buffer.add_string b c;
              match max_size with
              | Some m when Int64.of_int (Buffer.length b) > m ->
                  R.fail
                    (Invalid_argument
                       (Printf.sprintf
                          "Gcloud_media: the data exceeds the method's maximum \
                           size (%Ld bytes)"
                          m))
              | _ -> loop ())
        in
        loop ()

  let check_max_size (u : _ upload) n =
    match (u.max_size, n) with
    | Some m, Some n when n > m ->
        invalid_arg
          (Printf.sprintf
             "Gcloud_media: %Ld bytes exceed the method's maximum size (%Ld)" n
             m)
    | _ -> ()

  let metadata (u : _ upload) =
    match u.op.body with
    | None -> None
    | Some (G.Json_body (c, v)) -> (
        match G.Tagged.protect (fun () -> Jsont_bytesrw.encode_string' c v) with
        | Ok s -> Some s
        | Error e ->
            invalid_arg ("Gcloud_media: the metadata: " ^ G.json_error e))
    | Some _ -> invalid_arg "Gcloud_media: the metadata is not JSON"

  let media_op (u : 'a upload) ~path ~upload_type ~headers body response =
    {
      u.op with
      path;
      query = G.set_query "uploadType" upload_type u.op.query;
      headers = (G.with_headers headers u.op).headers;
      body;
      response;
    }

  (* The method's response, from a raw one. *)
  let decode (u : 'a upload) (r : G.raw) =
    match C.of_http ~headers:r.headers u.op ~status:200 r.body with
    | Ok v -> v
    | Error e -> raise (G.Error (G.of_runner_error e))

  (* The crc32c member of a JSON response, if any. *)
  let response_crc32c body =
    match Jsont_bytesrw.decode_string Jsont.json body with
    | Ok (Jsont.Object (ms, _)) ->
        List.find_map
          (fun ((n, _), v) ->
            match v with
            | Jsont.String (s, _) when n = "crc32c" -> Crc32c.of_base64 s
            | _ -> None)
          ms
    | _ -> None

  let verify what ~computed body =
    match (computed, response_crc32c body) with
    | Some c, Some s when not (Crc32c.equal c s) ->
        raise
          (unexpected ~status:200
             (Printf.sprintf
                "%s of the %s: the server has %s, the data sent %s (the data \
                 is stored nevertheless)"
                mismatch what (Crc32c.to_base64 s) (Crc32c.to_base64 c)))
    | _ -> ()

  let finish u ~computed (r : G.raw) =
    wrap (fun () ->
        verify "upload" ~computed r.body;
        return (decode u r))

  (* Simple and multipart *)

  (* The operation said to be idempotent or not, if the caller says. *)
  let idempotent_op ?idempotent op =
    match idempotent with Some b -> G.with_idempotent b op | None -> op

  let one_shot ?idempotent client (u : 'a upload) ~upload_type ~content_type
      data =
    let op =
      media_op u ~path:u.simple_path ~upload_type ~headers:[]
        (Some (G.Raw_body { content_type; data }))
        G.Raw
    in
    let* r = R.run client (idempotent_op ?idempotent op) in
    finish u ~computed:(Some (Crc32c.string data)) r

  let random_boundary data =
    let st = G.rng () in
    let rec go () =
      let b =
        "gcloud_ocaml_"
        ^ String.init 24 (fun _ -> "0123456789abcdef".[Random.State.int st 16])
      in
      if
        List.exists
          (fun d ->
            let n = String.length b and m = String.length d in
            let rec at i = i + n <= m && (String.sub d i n = b || at (i + 1)) in
            at 0)
          data
      then go ()
      else b
    in
    go ()

  let multipart ?idempotent client u ~metadata ~content_type data =
    let boundary = random_boundary [ metadata; data ] in
    let body = multipart_body ~boundary ~metadata ~content_type data in
    let op =
      media_op u ~path:u.simple_path ~upload_type:"multipart" ~headers:[]
        (Some
           (G.Raw_body
              {
                content_type = "multipart/related; boundary=" ^ boundary;
                data = body;
              }))
        G.Raw
    in
    let* r = R.run client (idempotent_op ?idempotent op) in
    finish u ~computed:(Some (Crc32c.string data)) r

  (* Resumable *)

  let start ?(content_type = default_content_type) ?length client
      (u : 'a upload) =
    wrap @@ fun () ->
    check_max_size u length;
    let path =
      match u.resumable_path with
      | Some p -> p
      | None ->
          invalid_arg "Gcloud_media.start: the method has no resumable uploads"
    in
    let headers =
      ("X-Upload-Content-Type", content_type)
      ::
      (match length with
      | Some n -> [ ("X-Upload-Content-Length", Int64.to_string n) ]
      | None -> [])
    in
    let body =
      match metadata u with
      | Some m ->
          G.Raw_body
            { content_type = "application/json; charset=UTF-8"; data = m }
      | None -> G.Raw_body { content_type = "application/json"; data = "" }
    in
    let op =
      media_op u ~path ~upload_type:"resumable" ~headers (Some body) G.Raw
    in
    (* Starting a session creates nothing: safe to repeat. *)
    let* r = R.run client (G.with_idempotent true op) in
    match header r.headers "location" with
    | Some uri ->
        return (make_session ~content_type ~length u (String.trim uri))
    | None ->
        R.fail
          (unexpected ~status:r.status
             "the response starting a resumable upload has no Location")

  (* A request to the session URI, sent as is. *)
  let session_op s ~meth ~headers body =
    let base, path = Option.get (split_url s.uri) in
    G.make ~meth ~base_url:base ~path ~headers ?body ~response:G.Raw ()

  let status_op ?total s =
    session_op s ~meth:`PUT
      ~headers:
        [
          no_308;
          ( "Content-Range",
            "bytes */"
            ^ match total with Some t -> Int64.to_string t | None -> "*" );
        ]
      (Some (G.Raw_body { content_type = s.content_type; data = "" }))

  let progress_of (r : G.raw) =
    match upload_status r with
    | 200 | 201 -> Ok (Done r)
    | 308 -> (
        match committed r with
        | Some n -> Ok (Committed n)
        | None ->
            Error
              (unexpected ~status:308
                 ("an unreadable Range in a 308: "
                 ^ Option.value ~default:"" (header r.headers "range"))))
    | _ -> Error (http_error r)

  (* The client for the session URI: without credentials when the URI is
     on another host than the API's. *)
  let session_client client s =
    if s.credentials then client else R.Client.with_ ~credentials:false client

  let raw_status client s =
    let* r = R.exchange (session_client client s) (status_op s) in
    match progress_of r with Ok p -> return p | Error e -> R.fail e

  let status client s =
    let* p = raw_status client s in
    match p with
    | Committed n -> return (Committed n)
    | Done r -> wrap (fun () -> return (Done (decode s.upload r)))

  let cancel client s =
    let* r =
      R.exchange (session_client client s)
        (session_op s ~meth:`DELETE ~headers:[] None)
    in
    if r.status = 499 || (r.status >= 200 && r.status < 300) then return ()
    else R.fail (http_error r)

  let send ?(chunk_size = default_chunk_size) ?(offset = 0L) ?progress client
      (s : 'a session) data =
    wrap @@ fun () ->
    check_chunk_size chunk_size;
    check_max_size s.upload (Option.map (Int64.add offset) (length data));
    let policy = R.retry_policy client in
    (* A string by slices: as one piece, each chunk would copy the rest. *)
    let next =
      match data with
      | String str ->
          let off = ref 0 in
          fun () ->
            let n = min chunk_size (String.length str - !off) in
            if n <= 0 then return None
            else
              let piece = String.sub str !off n in
              off := !off + n;
              return (Some piece)
      | Stream { read; _ } -> read
    in
    let declared =
      match length data with
      | Some n -> Some (Int64.add offset n)
      | None -> s.length
    in
    (* The bytes from [base] the server does not have yet, then those read
       ahead: [pending] from [start], compacted once half of it is behind
       (a large piece read at once is not copied at every chunk). *)
    let pending = Buffer.create (chunk_size + 65536) and start = ref 0 in
    let held () = Buffer.length pending - !start in
    let base = ref offset and eof = ref false in
    let crc = ref (if offset = 0L then Some Crc32c.empty else None) in
    let rec fill want =
      if !eof || held () >= want then return ()
      else
        let* c = next () in
        match c with
        | None ->
            eof := true;
            return ()
        | Some "" -> fill want
        | Some c ->
            crc :=
              Option.map (fun x -> Crc32c.update x c 0 (String.length c)) !crc;
            Buffer.add_string pending c;
            fill want
    in
    let advance n =
      let have = Int64.add !base (Int64.of_int (held ())) in
      if n < !base || n > have then
        R.fail
          (unexpected ~status:308
             (Printf.sprintf
                "the server has %Ld bytes, after %Ld were committed and %Ld \
                 sent"
                n !base have))
      else
        let k = Int64.to_int (Int64.sub n !base) in
        start := !start + k;
        if !start > 0 && !start >= Buffer.length pending / 2 then (
          let rest = Buffer.sub pending !start (held ()) in
          Buffer.clear pending;
          Buffer.add_string pending rest;
          start := 0);
        base := n;
        Option.iter (fun f -> f n) progress;
        return ()
    in
    (* The failure an attempt asks to retry, with the server's delay if
       any; every other failure is final. *)
    let retried = ref None in
    let again e delay =
      retried := Some (e, delay);
      R.fail e
    in
    let classify e : C.Retry.verdict =
      match !retried with
      | Some (e', delay) when e' == e -> Retry { delay; safe = true }
      | _ -> Fail
    in
    (* The chunk from [base]: [Some] the method's response, [None] once
       the server has made progress. *)
    let send_chunk () =
      (* One byte ahead: a chunk is the last one when nothing follows. *)
      let* () = fill (chunk_size + 1) in
      let len = held () in
      let final = !eof && len <= chunk_size in
      let n = if final then len else chunk_size in
      let total =
        if !eof then Some (Int64.add !base (Int64.of_int len)) else declared
      in
      let total_s =
        match total with Some t -> Int64.to_string t | None -> "*"
      in
      let range =
        if n = 0 then "bytes */" ^ total_s
        else
          Printf.sprintf "bytes %Ld-%Ld/%s" !base
            (Int64.add !base (Int64.of_int (n - 1)))
            total_s
      in
      let hash =
        match !crc with
        | Some c when final && s.upload.crc32c_header ->
            [ ("X-Goog-Hash", "crc32c=" ^ Crc32c.to_base64 c) ]
        | _ -> []
      in
      let op =
        session_op s ~meth:`PUT
          ~headers:(no_308 :: ("Content-Range", range) :: hash)
          (Some
             (G.Raw_body
                {
                  content_type = s.content_type;
                  data = Buffer.sub pending !start n;
                }))
      in
      let before = !base in
      let* r = try_ (fun () -> R.exchange (session_client client s) op) in
      match r with
      | Ok r -> (
          match upload_status r with
          | 200 | 201 ->
              Option.iter
                (fun f -> f (Int64.add !base (Int64.of_int n)))
                progress;
              R.bind
                (finish s.upload ~computed:(if final then !crc else None) r)
                (fun v -> return (Some v))
          | 308 -> (
              match committed r with
              | None ->
                  R.fail
                    (unexpected ~status:308
                       ("an unreadable Range in a 308: "
                       ^ Option.value ~default:"" (header r.headers "range")))
              | Some c ->
                  let* () = advance c in
                  if !base > before then return None
                  else
                    (* Nothing committed: as a failed attempt. *)
                    again (unexpected ~status:308 "no progress") None)
          | st -> (
              (* The server's delay: Retry-After, else RetryInfo. *)
              match
                G.classify ~now:(R.now client) ~status:st ~headers:r.headers
                  r.body
              with
              | Retry { delay; _ } | Rate_limit { delay; _ } ->
                  again (http_error r) delay
              | Fail -> R.fail (http_error r)))
      | Error e when retryable e -> again e None
      | Error e -> R.fail e
    in
    (* The attempts at the chunk from [base], with the client's policy,
       until the server makes progress: then its count of attempts and its
       max_elapsed start again. After a failure, the server is asked what
       it has before the chunk is sent again; a final response lost on
       the way is found there. *)
    let rec chunks () =
      let* r =
        Loop.run ~classify ~retry:policy ~sleep:(R.sleep client)
          ~now:(fun () -> R.now client)
          (fun ~attempt ~time_left:_ ->
            retried := None;
            if attempt = 1 then send_chunk ()
            else
              let before = !base in
              let* p = try_ (fun () -> raw_status client s) in
              match p with
              | Ok (Committed c) ->
                  let* () = advance c in
                  if !base > before then return None else send_chunk ()
              | Ok (Done r) ->
                  R.bind
                    (finish s.upload ~computed:(if !eof then !crc else None) r)
                    (fun v -> return (Some v))
              | Error e when retryable e -> again e None
              | Error e -> R.fail e)
      in
      match r with Some v -> return v | None -> chunks ()
    in
    chunks ()

  let resume ?chunk_size ?progress client s from =
    let* p = raw_status client s in
    match p with
    | Done r -> wrap (fun () -> return (decode s.upload r))
    | Committed n ->
        Option.iter (fun f -> f n) progress;
        let* data = from n in
        send ?chunk_size ~offset:n ?progress client s data

  let upload ?protocol ?(content_type = default_content_type)
      ?(chunk_size = default_chunk_size) ?idempotent ?progress client
      (u : 'a upload) data =
    wrap @@ fun () ->
    check_chunk_size chunk_size;
    let n = length data in
    check_max_size u n;
    let meta = metadata u in
    let protocol =
      match protocol with
      | Some p -> p
      | None -> (
          let small = if meta = None then `Simple else `Multipart in
          match (u.resumable_path, n) with
          | None, _ -> small
          | Some _, Some n when n <= Int64.of_int chunk_size -> small
          | Some _, _ -> `Resumable)
    in
    match (protocol, meta) with
    | `Resumable, _ ->
        let* s = start ~content_type ?length:n client u in
        send ~chunk_size ?progress client s data
    | `Simple, Some _ ->
        invalid_arg "Gcloud_media.upload: simple uploads carry no metadata"
    | `Simple, None ->
        let* d = read_all ?max_size:u.max_size data in
        one_shot ?idempotent client u ~upload_type:"media" ~content_type d
    | `Multipart, m ->
        let* d = read_all ?max_size:u.max_size data in
        multipart ?idempotent client u
          ~metadata:(Option.value m ~default:"{}")
          ~content_type d

  (* Downloads *)

  let download_to ?range ?(on_head = fun _ -> R.return ()) client (d : download)
      write =
    let policy = R.retry_policy client in
    let first, last =
      match range with Some (a, b) -> (a, b) | None -> (0L, None)
    in
    let whole = range = None in
    (* The next byte wanted, the response's first one, and the end. *)
    let pos = ref first and meta = ref None and pinned = ref [] in
    let crc = ref Crc32c.empty in
    let range_header () =
      if !pos = 0L && last = None then []
      else
        [
          ( "Range",
            Printf.sprintf "bytes=%Ld-%s" !pos
              (match last with Some l -> Int64.to_string l | None -> "") );
        ]
    in
    let request () =
      let op = d.dop in
      let query =
        List.fold_left
          (fun q (k, v) -> if List.mem_assoc k q then q else q @ [ (k, v) ])
          op.query !pinned
      in
      G.with_headers (range_header ()) { op with query }
    in
    (* The end asked for, or the data's (a range may go past it). *)
    let done_ () =
      match (last, !meta) with
      | Some l, Some { size = Some s; _ } -> !pos > l || !pos >= s
      | Some l, _ -> !pos > l
      | None, Some { size = Some s; _ } -> !pos >= s
      | None, _ -> false
    in
    let body status headers read =
      let m = media_of_response ~status headers in
      (* Where this response starts, and where it should end. *)
      match (status, content_range m.headers) with
      | 206, None ->
          R.fail (unexpected ~status "a 206 response without Content-Range")
      | 206, Some (a, _, _) when a > !pos ->
          R.fail
            (unexpected ~status
               (Printf.sprintf "the response starts at byte %Ld, not %Ld" a !pos))
      | _, cr ->
          let start, stop =
            match cr with
            | Some (a, b, _) when status = 206 -> (a, Some (Int64.succ b))
            | _ ->
                ( 0L,
                  (* Encoded, fewer bytes than Content-Length are a broken
                     transfer where backends hand the body over as sent
                     (native ones); fetch (js_of_ocaml, wasm) decodes it,
                     possibly to fewer bytes, and reports a cut itself. *)
                  if
                    m.transcoded
                    || encoded m.content_encoding && Sys.backend_type <> Native
                       && Sys.backend_type <> Bytecode
                  then None
                  else int64_header m.headers "content-length" )
          in
          let* () =
            match !meta with
            | None ->
                meta := Some m;
                (match d.pin with
                | Some p -> (
                    match header m.headers p.header with
                    | Some v -> pinned := [ (p.param, String.trim v) ]
                    | None -> ())
                | None -> ());
                on_head m
            | Some _ -> return ()
          in
          let at = ref start in
          let rec loop () =
            if done_ () then return ()
            else
              let* c = read () in
              match c with
              | None -> (
                  match stop with
                  | Some e when !at < e ->
                      R.fail
                        (G.Error
                           (G.Other
                              (C.Transport
                                 (Printf.sprintf
                                    "the body ended at byte %Ld of %Ld" !at e))))
                  | _ -> return ())
              | Some c ->
                  let n = String.length c in
                  let c_start = !at in
                  at := Int64.add !at (Int64.of_int n);
                  (* The part of [c] from [pos], up to [last]. *)
                  let off =
                    Int64.to_int (Int64.max 0L (Int64.sub !pos c_start))
                  in
                  let upto =
                    match last with
                    | Some l ->
                        Int64.to_int
                          (Int64.max 0L
                             (Int64.min (Int64.of_int n)
                                (Int64.sub (Int64.succ l) c_start)))
                    | None -> n
                  in
                  if upto > off then (
                    let piece = String.sub c off (upto - off) in
                    crc := Crc32c.update !crc piece 0 (String.length piece);
                    pos := Int64.add !pos (Int64.of_int (String.length piece));
                    let* () = write piece in
                    loop ())
                  else loop ()
          in
          loop ()
    in
    (* Where the data ends, if known: a response may stop short of it (a
       206 shorter than the range asked). *)
    let known_end () =
      match (last, !meta) with
      | Some _, _ | None, Some { size = Some _; _ } -> true
      | None, _ -> false
    in
    (* The failure an attempt asks to retry, with the server's delay if
       any; every other failure is final. *)
    let retried = ref None and before = ref !pos in
    let classify e : C.Retry.verdict =
      match !retried with
      | Some (e', delay) when e' == e -> Retry { delay; safe = true }
      | _ -> Fail
    in
    (* The requests from [pos], with the policy: a failure after bytes
       arrived counts as a first attempt, and the policy's max_elapsed
       starts again ([~progress]); a response ending short of the end
       after bytes arrived starts another run, for the rest. *)
    let rec requests () =
      let* more =
        Loop.run ~classify
          ~progress:(fun _ -> !pos > !before)
          ~retry:policy ~sleep:(R.sleep client)
          ~now:(fun () -> R.now client)
          (fun ~attempt:_ ~time_left:_ ->
            retried := None;
            before := !pos;
            let headers = ref [] in
            let* r =
              try_ (fun () ->
                  R.with_response_body
                    (R.Client.with_
                       ~on_response:(fun ~status:_ ~headers:h -> headers := h)
                       client)
                    (request ()) body)
            in
            match r with
            | Ok () when done_ () || not (known_end ()) -> return false
            | Ok () when !pos > !before -> return true
            | Ok () ->
                R.fail
                  (unexpected
                     (Printf.sprintf
                        "the response ended at byte %Ld, short of the end" !pos))
            | Error e when error_status e = Some 416 && done_ () -> return false
            | Error e when error_status e = Some 416 && !meta <> None -> (
                (* At the end of data whose size was not announced. *)
                match last with
                | None -> return false
                | Some _ -> R.fail e)
            | Error e when retryable e ->
                retried := Some (e, retry_after client ~headers:!headers e);
                R.fail e
            | Error e -> R.fail e)
      in
      if more then requests () else return ()
    in
    let* () = requests () in
    match !meta with
    | None -> R.fail (unexpected "no response")
    | Some m -> (
        (* Encoded (gzip served as stored), the hash is the stored bytes':
           the body is those if it has their length (a backend that decodes
           it, as fetch does, gives others). *)
        let as_stored () =
          (not (encoded m.content_encoding))
          || int64_header m.headers "x-goog-stored-content-length"
             = Some (Int64.sub !pos first)
        in
        match m.crc32c with
        | Some expected
          when whole && (not m.transcoded) && as_stored ()
               && not (Crc32c.equal expected !crc) ->
            R.fail
              (unexpected ~status:m.status
                 (Printf.sprintf
                    "%s of the download: the server has %s, the data received \
                     %s"
                    mismatch
                    (Crc32c.to_base64 expected)
                    (Crc32c.to_base64 !crc)))
        | _ -> return m)
end

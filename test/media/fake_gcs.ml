type request = {
  meth : string;
  target : string;
  headers : (string * string) list;
  body : string;
}

type fault =
  | Drop of int
  | Fail of int
  | Short of int
  | Lose_final
  | Wrong_crc
  | Truncate of int
  | Truncate_and_replace of int
  | Corrupt
  | Gzip_stored
  | Gzip_as_stored of { good_hash : bool }
  | Short_206 of int

type obj = {
  data : string;
  generation : int;
  content_type : string;
  metadata : (string * string) list;
}

type session_state = Open | Complete of string | Gone of int

type session = {
  bucket : string;
  name : string;
  s_content_type : string;
  s_metadata : (string * string) list;
  received : Buffer.t;
  mutable state : session_state;
}

(* What to send back. *)
type action =
  | Respond of int * (string * string) list * string
  | Close  (** No answer. *)
  | Partial of int * (string * string) list * string * int
      (** The head (with the whole body's length, or chunked) and [n]
          bytes; chunked, without the terminating chunk. *)

type t = {
  socket : Unix.file_descr;
  port : int;
  lock : Mutex.t;
  objects : (string * string, obj) Hashtbl.t;
  sessions : (string, session) Hashtbl.t;
  mutable faults : fault list;
  mutable no_308 : bool;
  mutable log : request list;
  mutable next_id : int;
  mutable next_generation : int;
  stopping : bool Atomic.t;
  mutable domain : unit Domain.t option;
}

let locked t f = Mutex.protect t.lock f

let take_fault t p =
  let rec go acc = function
    | [] -> None
    | f :: rest when p f ->
        t.faults <- List.rev_append acc rest;
        Some f
    | f :: rest -> go (f :: acc) rest
  in
  go [] t.faults

(* HTTP *)

let rec write_all fd s off len =
  if len > 0 then
    let n = Unix.write_substring fd s off len in
    write_all fd s (off + n) (len - n)

let find_head s =
  let rec go i =
    if i + 3 >= String.length s then None
    else if String.sub s i 4 = "\r\n\r\n" then Some i
    else go (i + 1)
  in
  go 0

let read_request fd =
  let buf = Buffer.create 65536 and chunk = Bytes.create 65536 in
  let rec fill pred =
    pred ()
    ||
    let n = Unix.read fd chunk 0 (Bytes.length chunk) in
    n > 0
    &&
    (Buffer.add_subbytes buf chunk 0 n;
     fill pred)
  in
  if not (fill (fun () -> find_head (Buffer.contents buf) <> None)) then None
  else
    let s = Buffer.contents buf in
    let e = Option.get (find_head s) in
    match
      List.map String.trim (String.split_on_char '\n' (String.sub s 0 e))
    with
    | [] -> None
    | first :: rest ->
        let meth, target =
          match String.split_on_char ' ' first with
          | m :: t :: _ -> (m, t)
          | _ -> ("?", "?")
        in
        let headers =
          List.filter_map
            (fun l ->
              match String.index_opt l ':' with
              | Some i ->
                  Some
                    ( String.lowercase_ascii (String.sub l 0 i),
                      String.trim
                        (String.sub l (i + 1) (String.length l - i - 1)) )
              | None -> None)
            rest
        in
        let length =
          Option.value ~default:0
            (Option.bind
               (List.assoc_opt "content-length" headers)
               int_of_string_opt)
        in
        if List.assoc_opt "expect" headers = Some "100-continue" then
          write_all fd "HTTP/1.1 100 Continue\r\n\r\n" 0 25;
        let start = e + 4 in
        ignore (fill (fun () -> Buffer.length buf - start >= length));
        Some
          {
            meth;
            target;
            headers;
            body = Buffer.sub buf start (min length (Buffer.length buf - start));
          }

let reason = function
  | 200 -> "OK"
  | 206 -> "Partial Content"
  | 308 -> "Resume Incomplete"
  | 404 -> "Not Found"
  | 410 -> "Gone"
  | 416 -> "Range Not Satisfiable"
  | 499 -> "Client Closed Request"
  | _ -> "Status"

let head status headers length =
  let b = Buffer.create 256 in
  Printf.bprintf b "HTTP/1.1 %d %s\r\n" status (reason status);
  List.iter (fun (k, v) -> Printf.bprintf b "%s: %s\r\n" k v) headers;
  (match length with
  | Some n -> Printf.bprintf b "Content-Length: %d\r\n" n
  | None -> ());
  Buffer.add_string b "Connection: close\r\n\r\n";
  Buffer.contents b

let send fd = function
  | Close -> ()
  | Respond (status, headers, body) ->
      let chunked = List.mem_assoc "Transfer-Encoding" headers in
      let s =
        head status headers
          (if chunked then None else Some (String.length body))
        ^
        if chunked then
          Printf.sprintf "%x\r\n%s\r\n0\r\n\r\n" (String.length body) body
        else body
      in
      write_all fd s 0 (String.length s)
  | Partial (status, headers, body, n) ->
      let s =
        if List.mem_assoc "Transfer-Encoding" headers then
          head status headers None
          ^ Printf.sprintf "%x\r\n%s" (String.length body) (String.sub body 0 n)
        else
          head status headers (Some (String.length body)) ^ String.sub body 0 n
      in
      write_all fd s 0 (String.length s)

(* Targets *)

let pct_decode s =
  let b = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if s.[i] = '%' && i + 2 < n then (
        Buffer.add_char b
          (Char.chr (int_of_string ("0x" ^ String.sub s (i + 1) 2)));
        go (i + 3))
      else (
        Buffer.add_char b (if s.[i] = '+' then ' ' else s.[i]);
        go (i + 1))
  in
  go 0;
  Buffer.contents b

let split_target target =
  match String.index_opt target '?' with
  | None -> (target, [])
  | Some i ->
      let q = String.sub target (i + 1) (String.length target - i - 1) in
      ( String.sub target 0 i,
        List.filter_map
          (fun kv ->
            match String.index_opt kv '=' with
            | Some j ->
                Some
                  ( pct_decode (String.sub kv 0 j),
                    pct_decode
                      (String.sub kv (j + 1) (String.length kv - j - 1)) )
            | None -> None)
          (String.split_on_char '&' q) )

let segments path = List.filter (( <> ) "") (String.split_on_char '/' path)

(* Objects *)

let crc s = Gcloud_media.Crc32c.(to_base64 (string s))
let md5 s = Gcloud_runtime.base64_encode (Digest.string s)
let json_string s = Jsont_bytesrw.encode_string Jsont.string s |> Result.get_ok

let object_json ?(wrong_crc = false) ~bucket ~name o =
  Printf.sprintf
    {|{"kind":"storage#object","bucket":%s,"name":%s,"size":"%d","generation":"%d","contentType":%s,"crc32c":%s,"md5Hash":%s%s}|}
    (json_string bucket) (json_string name) (String.length o.data) o.generation
    (json_string o.content_type)
    (json_string (if wrong_crc then "AAAAAA==" else crc o.data))
    (json_string (md5 o.data))
    (match o.metadata with
    | [] -> ""
    | m ->
        ",\"metadata\":{"
        ^ String.concat ","
            (List.map (fun (k, v) -> json_string k ^ ":" ^ json_string v) m)
        ^ "}")

let json_response ?(status = 200) body =
  Respond (status, [ ("Content-Type", "application/json; charset=UTF-8") ], body)

let error status message =
  json_response ~status
    (Printf.sprintf
       {|{"error":{"code":%d,"message":%s,"errors":[{"reason":"x","message":%s}]}}|}
       status (json_string message) (json_string message))

(* Metadata: name, contentType and metadata members. *)
let parse_metadata s =
  let mem k = function
    | Jsont.Object (ms, _) ->
        List.find_map (fun ((n, _), v) -> if n = k then Some v else None) ms
    | _ -> None
  in
  match Jsont_bytesrw.decode_string Jsont.json s with
  | Error _ -> (None, None, [])
  | Ok j ->
      let str k =
        match mem k j with Some (Jsont.String (s, _)) -> Some s | _ -> None
      in
      let md =
        match mem "metadata" j with
        | Some (Jsont.Object (ms, _)) ->
            List.filter_map
              (fun ((n, _), v) ->
                match v with Jsont.String (s, _) -> Some (n, s) | _ -> None)
              ms
        | _ -> []
      in
      (str "name", str "contentType", md)

let store t ~bucket ~name ~content_type ~metadata data =
  t.next_generation <- t.next_generation + 1;
  let o = { data; generation = t.next_generation; content_type; metadata } in
  Hashtbl.replace t.objects (bucket, name) o;
  o

(* multipart/related: the metadata part, then the media part. *)
let parse_multipart ~content_type body =
  let boundary =
    match String.index_opt content_type '=' with
    | Some i ->
        String.sub content_type (i + 1) (String.length content_type - i - 1)
    | None -> ""
  in
  let sep = "--" ^ boundary in
  let parts =
    let rec split from acc =
      let n = String.length sep in
      let rec find i =
        if i + n > String.length body then None
        else if String.sub body i n = sep then Some i
        else find (i + 1)
      in
      match find from with
      | None -> List.rev acc
      | Some i -> split (i + n) (i :: acc)
    in
    split 0 []
  in
  let part a b =
    (* From after the separator's CRLF to before the next one's CRLF. *)
    let s =
      String.sub body (a + String.length sep + 2) (b - a - String.length sep - 4)
    in
    match find_head s with
    | Some e ->
        let hs = String.sub s 0 e
        and data = String.sub s (e + 4) (String.length s - e - 4) in
        let ct =
          List.find_map
            (fun l ->
              match String.index_opt l ':' with
              | Some i
                when String.lowercase_ascii (String.sub l 0 i) = "content-type"
                ->
                  Some
                    (String.trim
                       (String.sub l (i + 1) (String.length l - i - 1)))
              | _ -> None)
            (String.split_on_char '\n' hs)
        in
        (Option.map String.trim ct, data)
    | None -> (None, s)
  in
  match parts with [ a; b; c ] -> Some (part a b, part b c) | _ -> None

let range_of req =
  match List.assoc_opt "content-range" req.headers with
  | None -> None
  | Some v -> (
      let v = String.trim v in
      let total t = if t = "*" then None else int_of_string_opt t in
      try Scanf.sscanf v "bytes */%s" (fun t -> Some (`Query (total t)))
      with _ -> (
        try
          Scanf.sscanf v "bytes %d-%d/%s" (fun a b t ->
              Some (`Chunk (a, b, total t)))
        with _ -> None))

let incomplete t req (s : session) =
  let n = Buffer.length s.received in
  let range =
    if n = 0 then [] else [ ("Range", Printf.sprintf "bytes=0-%d" (n - 1)) ]
  in
  if t.no_308 && List.assoc_opt "x-guploader-no-308" req.headers = Some "yes"
  then Respond (200, ("X-HTTP-Status-Code-Override", "308") :: range, "")
  else Respond (308, range, "")

let complete t (s : session) =
  let o =
    store t ~bucket:s.bucket ~name:s.name ~content_type:s.s_content_type
      ~metadata:s.s_metadata
      (Buffer.contents s.received)
  in
  let wrong_crc = take_fault t (( = ) Wrong_crc) <> None in
  let body = object_json ~wrong_crc ~bucket:s.bucket ~name:s.name o in
  s.state <- Complete body;
  json_response body

let chunk t req (s : session) =
  match (s.state, range_of req) with
  | Gone st, _ ->
      if st = 499 then error 499 "clientClosedRequest"
      else Respond (st, [], "Not Found")
  | Complete body, _ -> json_response body
  | Open, None -> error 400 "no Content-Range"
  | Open, Some (`Query total) ->
      if req.body = "" && total = Some (Buffer.length s.received) then
        complete t s
      else incomplete t req s
  | Open, Some (`Chunk (a, b, total)) -> (
      let have = Buffer.length s.received in
      let len = b - a + 1 in
      let final = total = Some (b + 1) in
      if a > have then error 503 "a gap"
      else if String.length req.body <> len then
        error 400
          (Printf.sprintf
             "Content-Range and body differ (%d, %d, content-length %s)" len
             (String.length req.body)
             (String.concat "; "
                (List.map (fun (k, v) -> k ^ "=" ^ v) req.headers)))
      else if (not final) && len mod 262144 <> 0 then
        error 400
          "Invalid request. The number of bytes uploaded is required to be \
           equal or greater than 262144"
      else
        let fault =
          take_fault t (function
            | Drop _ | Fail _ | Short _ -> true
            | Lose_final -> final
            | _ -> false)
        in
        let keep n =
          (* Bytes from [have] on, of the first [n] of the chunk. *)
          let from = have - a in
          if n > from then
            Buffer.add_string s.received (String.sub req.body from (n - from))
        in
        match fault with
        | Some (Fail st) -> error st "injected"
        | Some (Drop n) ->
            keep n;
            Close
        | Some (Short n) ->
            keep n;
            incomplete t req s
        | Some Lose_final ->
            keep len;
            ignore (complete t s);
            Close
        | _ ->
            keep len;
            if final && Buffer.length s.received = b + 1 then complete t s
            else incomplete t req s)

let download t req ~bucket ~name ~query =
  match Hashtbl.find_opt t.objects (bucket, name) with
  | None -> error 404 "No such object"
  | Some o -> (
      match List.assoc_opt "generation" query with
      | Some g when g <> string_of_int o.generation ->
          error 404 "No such object (generation)"
      | _ -> (
          (* How the object is served, then what happens to the body:
             one fault of each kind per request. *)
          let encoding =
            take_fault t (function
              | Gzip_stored | Gzip_as_stored _ -> true
              | _ -> false)
          in
          let fault =
            take_fault t (function
              | Truncate _ | Truncate_and_replace _ | Corrupt | Short_206 _ ->
                  true
              | _ -> false)
          in
          let size = String.length o.data in
          let base =
            [
              ("Content-Type", o.content_type);
              ("X-Goog-Generation", string_of_int o.generation);
              ("X-Goog-Stored-Content-Length", string_of_int size);
            ]
          in
          let cut status headers body =
            match fault with
            | Some (Truncate n) ->
                Partial (status, headers, body, min n (String.length body))
            | Some (Truncate_and_replace n) ->
                ignore
                  (store t ~bucket ~name ~content_type:o.content_type
                     ~metadata:o.metadata
                     (String.map (fun _ -> 'z') o.data));
                Partial (status, headers, body, min n (String.length body))
            | _ -> Respond (status, headers, body)
          in
          match encoding with
          | Some Gzip_stored ->
              cut 200
                (base
                @ [
                    ("X-Goog-Stored-Content-Encoding", "gzip");
                    ("X-Goog-Hash", "crc32c=AAAAAA==,md5=" ^ md5 "x");
                    ("Transfer-Encoding", "chunked");
                  ])
                o.data
          | Some (Gzip_as_stored { good_hash }) ->
              (* The object's data stands for the gzip bytes stored. *)
              let h = if good_hash then o.data else "other" in
              cut 200
                (base
                @ [
                    ("X-Goog-Stored-Content-Encoding", "gzip");
                    ("Content-Encoding", "gzip");
                    ( "X-Goog-Hash",
                      Printf.sprintf "crc32c=%s,md5=%s" (crc h) (md5 h) );
                  ])
                o.data
          | _ ->
              let range =
                match List.assoc_opt "range" req.headers with
                | Some r -> (
                    try
                      Scanf.sscanf r "bytes=%d-%s" (fun a b ->
                          Some
                            ( a,
                              if b = "" then size - 1
                              else min (size - 1) (int_of_string b) ))
                    with _ -> None)
                | None -> None
              in
              let corrupt s =
                if fault = Some Corrupt && s <> "" then
                  String.mapi
                    (fun i c ->
                      if i = 0 then Char.chr (Char.code c lxor 1) else c)
                    s
                else s
              in
              let base =
                base @ [ ("X-Goog-Stored-Content-Encoding", "identity") ]
              in
              let status, headers, body =
                match range with
                | Some (a, _) when a >= size ->
                    ( 416,
                      [ ("Content-Range", Printf.sprintf "bytes */%d" size) ],
                      "" )
                | Some (a, b) ->
                    let b =
                      match fault with
                      | Some (Short_206 n) -> min b (a + n - 1)
                      | _ -> b
                    in
                    ( 206,
                      base
                      @ [
                          ( "Content-Range",
                            Printf.sprintf "bytes %d-%d/%d" a b size );
                        ],
                      corrupt (String.sub o.data a (b - a + 1)) )
                | None ->
                    ( 200,
                      base
                      @ [
                          ( "X-Goog-Hash",
                            Printf.sprintf "crc32c=%s,md5=%s" (crc o.data)
                              (md5 o.data) );
                        ],
                      corrupt o.data )
              in
              cut status headers body))

let handle t base req =
  let path, query = split_target req.target in
  let ct =
    Option.value ~default:"application/octet-stream"
      (List.assoc_opt "content-type" req.headers)
  in
  match (req.meth, segments path, List.assoc_opt "upload_id" query) with
  | _, _, Some id -> (
      match Hashtbl.find_opt t.sessions id with
      | None -> Respond (404, [], "Not Found")
      | Some s -> (
          match req.meth with
          | "DELETE" ->
              s.state <- Gone 499;
              error 499 "clientClosedRequest"
          | "PUT" -> chunk t req s
          | _ -> error 405 "method"))
  | ( "POST",
      ( "upload" :: "storage" :: "v1" :: "b" :: bucket :: [ "o" ]
      | "resumable" :: "upload" :: "storage" :: "v1" :: "b" :: bucket :: [ "o" ]
        ),
      None ) -> (
      match List.assoc_opt "uploadType" query with
      | Some "media" -> (
          match List.assoc_opt "name" query with
          | None -> error 400 "Required: name"
          | Some name ->
              let o =
                store t ~bucket ~name ~content_type:ct ~metadata:[] req.body
              in
              let wrong_crc = take_fault t (( = ) Wrong_crc) <> None in
              json_response (object_json ~wrong_crc ~bucket ~name o))
      | Some "multipart" -> (
          match parse_multipart ~content_type:ct req.body with
          | None -> error 400 "bad multipart body"
          | Some ((_, meta), (mct, data)) -> (
              let mname, mtype, md = parse_metadata meta in
              match (List.assoc_opt "name" query, mname) with
              | None, None -> error 400 "Required: name"
              | Some name, _ | None, Some name ->
                  let content_type =
                    match (mtype, mct) with
                    | Some c, _ | None, Some c -> c
                    | None, None -> "application/octet-stream"
                  in
                  let o =
                    store t ~bucket ~name ~content_type ~metadata:md data
                  in
                  let wrong_crc = take_fault t (( = ) Wrong_crc) <> None in
                  json_response (object_json ~wrong_crc ~bucket ~name o)))
      | Some "resumable" -> (
          let mname, mtype, md = parse_metadata req.body in
          match (List.assoc_opt "name" query, mname) with
          | None, None -> error 400 "Required: name"
          | Some name, _ | None, Some name ->
              t.next_id <- t.next_id + 1;
              let id = Printf.sprintf "session%d" t.next_id in
              let content_type =
                match
                  (mtype, List.assoc_opt "x-upload-content-type" req.headers)
                with
                | Some c, _ | None, Some c -> c
                | None, None -> "application/octet-stream"
              in
              Hashtbl.replace t.sessions id
                {
                  bucket;
                  name;
                  s_content_type = content_type;
                  s_metadata = md;
                  received = Buffer.create 65536;
                  state = Open;
                };
              Respond
                ( 200,
                  [
                    ( "Location",
                      Printf.sprintf "%s%s?uploadType=resumable&upload_id=%s"
                        base path id );
                  ],
                  "" ))
      | _ -> error 400 "uploadType")
  | "GET", [ "storage"; "v1"; "b"; bucket; "o"; name ], None
    when List.assoc_opt "alt" query = Some "media" ->
      download t req ~bucket ~name:(pct_decode name) ~query
  | _ -> error 404 ("no route: " ^ req.meth ^ " " ^ path)

let base_url t = Printf.sprintf "http://127.0.0.1:%d" t.port

let serve t fd =
  match read_request fd with
  | None -> ()
  | Some r ->
      let action =
        locked t (fun () ->
            t.log <- r :: t.log;
            try handle t (base_url t) r
            with e -> error 500 (Printexc.to_string e))
      in
      send fd action

let start () =
  let socket = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt socket Unix.SO_REUSEADDR true;
  Unix.bind socket (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen socket 128;
  let port =
    match Unix.getsockname socket with Unix.ADDR_INET (_, p) -> p | _ -> 0
  in
  let t =
    {
      socket;
      port;
      lock = Mutex.create ();
      objects = Hashtbl.create 16;
      sessions = Hashtbl.create 16;
      faults = [];
      no_308 = true;
      log = [];
      next_id = 0;
      next_generation = 1000;
      stopping = Atomic.make false;
      domain = None;
    }
  in
  let loop () =
    while not (Atomic.get t.stopping) do
      match Unix.accept socket with
      | fd, _ -> (
          Unix.setsockopt_float fd Unix.SO_RCVTIMEO 10.;
          (try serve t fd with Unix.Unix_error _ -> ());
          try Unix.close fd with Unix.Unix_error _ -> ())
      | exception Unix.Unix_error _ -> ()
    done
  in
  t.domain <- Some (Domain.spawn loop);
  t

let stop t =
  Atomic.set t.stopping true;
  (try
     let s = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
     Unix.connect s (Unix.ADDR_INET (Unix.inet_addr_loopback, t.port));
     Unix.close s
   with Unix.Unix_error _ -> ());
  Option.iter Domain.join t.domain;
  Unix.close t.socket

let inject t f = locked t (fun () -> t.faults <- t.faults @ [ f ])
let faults t = locked t (fun () -> t.faults)
let honour_no_308 t b = locked t (fun () -> t.no_308 <- b)

let expire t status =
  locked t (fun () ->
      Hashtbl.iter
        (fun _ s -> if s.state = Open then s.state <- Gone status)
        t.sessions)

let requests t = locked t (fun () -> List.rev t.log)
let clear t = locked t (fun () -> t.log <- [])

let put_object t ~bucket ~name ?(content_type = "application/octet-stream") data
    =
  locked t (fun () ->
      ignore (store t ~bucket ~name ~content_type ~metadata:[] data))

let object_data t ~bucket ~name =
  locked t (fun () ->
      Option.map (fun o -> o.data) (Hashtbl.find_opt t.objects (bucket, name)))

let object_count t = locked t (fun () -> Hashtbl.length t.objects)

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
  | Api_fail of int

type obj = {
  data : string;
  generation : int;
  content_type : string;
  metadata : (string * string) list;
  metageneration : int;
  fields : (string * string) list;
      (* Other members, by their JSON name: cacheControl, storageClass... *)
  components : int option;
  deleted : bool; (* Noncurrent. *)
}

type bucket_state = {
  b_name : string;
  project : string;
  location : string;
  b_storage_class : string;
  uniform : bool;
  mutable labels : (string * string) list;
  mutable versioning : bool;
  mutable soft_delete : string option;
  mutable b_metageneration : int;
}

type session_state = Open | Complete of string | Gone of int

type session = {
  bucket : string;
  name : string;
  s_content_type : string;
  s_metadata : (string * string) list;
  s_fields : (string * string) list;
  s_crc : string option;
  s_query : (string * string) list;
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
  | Stalled of int * (string * string) list * string * int
      (** As [Respond] (not chunked), pausing after [n] bytes of the body
          until the client drops the connection. *)

type t = {
  socket : Unix.file_descr;
  port : int;
  lock : Mutex.t;
  objects : (string * string, obj) Hashtbl.t;
  noncurrent : (string * string, obj list) Hashtbl.t;
  buckets : (string, bucket_state) Hashtbl.t;
  sessions : (string, session) Hashtbl.t;
  mutable faults : fault list;
  mutable no_308 : bool;
  mutable stall : int option;
  mutable log : request list;
  mutable dropped : int;
  mutable next_id : int;
  mutable next_generation : int;
  stopping : bool Atomic.t;
  mutable thread : Thread.t option;
}

let locked t f =
  Mutex.lock t.lock;
  Fun.protect ~finally:(fun () -> Mutex.unlock t.lock) f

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

exception Dropped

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
  | Stalled (status, headers, body, n) ->
      let s =
        head status headers (Some (String.length body)) ^ String.sub body 0 n
      in
      write_all fd s 0 (String.length s);
      (* The client sends nothing more on the connection: it becomes
         readable when the client closes it (end of file, or a reset). *)
      if Unix.select [ fd ] [] [] 30. = ([], [], []) then
        write_all fd body n (String.length body - n)
      else raise Dropped

(* Targets *)

(* [plus]: '+' is a space (in a query, not in a path). *)
let pct_decode ?(plus = true) s =
  let b = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if s.[i] = '%' && i + 2 < n then (
        Buffer.add_char b
          (Char.chr (int_of_string ("0x" ^ String.sub s (i + 1) 2)));
        go (i + 3))
      else (
        Buffer.add_char b (if plus && s.[i] = '+' then ' ' else s.[i]);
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

(* Fixed times, so that outputs are stable. *)
let created = "2026-12-03T10:00:00.000Z"
let updated m = Printf.sprintf "2026-12-03T10:%02d:00.000Z" (m mod 60)

let json_map m =
  "{"
  ^ String.concat ","
      (List.map (fun (k, v) -> json_string k ^ ":" ^ json_string v) m)
  ^ "}"

let object_json ?(wrong_crc = false) ~bucket ~name o =
  Printf.sprintf
    {|{"kind":"storage#object","bucket":%s,"name":%s,"size":"%d","generation":"%d"%s,"crc32c":%s%s%s,"metageneration":"%d","timeCreated":%s,"updated":%s%s%s%s%s}|}
    (json_string bucket) (json_string name) (String.length o.data) o.generation
    (if o.content_type = "" then ""
     else ",\"contentType\":" ^ json_string o.content_type)
    (json_string (if wrong_crc then "AAAAAA==" else crc o.data))
    (match o.components with
    | None -> ",\"md5Hash\":" ^ json_string (md5 o.data)
    | Some _ -> "")
    (match o.metadata with [] -> "" | m -> ",\"metadata\":" ^ json_map m)
    o.metageneration (json_string created)
    (json_string (updated o.metageneration))
    (if List.mem_assoc "storageClass" o.fields then ""
     else ",\"storageClass\":\"STANDARD\"")
    (String.concat ""
       (List.map
          (fun (k, v) -> "," ^ json_string k ^ ":" ^ json_string v)
          o.fields))
    (match o.components with
    | Some n -> Printf.sprintf ",\"componentCount\":%d" n
    | None -> "")
    (if o.deleted then ",\"timeDeleted\":" ^ json_string created else "")

let json_response ?(status = 200) body =
  Respond (status, [ ("Content-Type", "application/json; charset=UTF-8") ], body)

let error status message =
  json_response ~status
    (Printf.sprintf
       {|{"error":{"code":%d,"message":%s,"errors":[{"reason":"x","message":%s}]}}|}
       status (json_string message) (json_string message))

(* A JSON object's members. *)
let json_members s =
  match Jsont_bytesrw.decode_string Jsont.json s with
  | Ok (Jsont.Object (ms, _)) -> List.map (fun ((n, _), v) -> (n, v)) ms
  | _ -> []

let string_members = function
  | Jsont.Object (ms, _) ->
      List.filter_map
        (fun ((n, _), v) ->
          match v with Jsont.String (s, _) -> Some (n, s) | _ -> None)
        ms
  | _ -> []

(* The members kept in [fields]. *)
let field_names =
  [
    "cacheControl";
    "contentEncoding";
    "contentDisposition";
    "contentLanguage";
    "storageClass";
  ]

type meta = {
  m_name : string option;
  m_type : string option;
  m_metadata : (string * string) list;
  m_fields : (string * string) list;
  m_crc : string option;
}

let parse_meta s =
  let ms = json_members s in
  let str k =
    match List.assoc_opt k ms with
    | Some (Jsont.String (s, _)) -> Some s
    | _ -> None
  in
  {
    m_name = str "name";
    m_type = str "contentType";
    m_metadata =
      (match List.assoc_opt "metadata" ms with
      | Some j -> string_members j
      | None -> []);
    m_fields =
      List.filter_map
        (fun k -> Option.map (fun v -> (k, v)) (str k))
        field_names;
    m_crc = str "crc32c";
  }

let versioned t bucket =
  match Hashtbl.find_opt t.buckets bucket with
  | Some b -> b.versioning
  | None -> false

let noncurrent t key =
  Option.value ~default:[] (Hashtbl.find_opt t.noncurrent key)

let retire t ((bucket, _) as key) o =
  if versioned t bucket then
    Hashtbl.replace t.noncurrent key
      (noncurrent t key @ [ { o with deleted = true } ])

let store t ~bucket ~name ~content_type ~metadata ?(fields = []) ?components
    data =
  t.next_generation <- t.next_generation + 1;
  let o =
    {
      data;
      generation = t.next_generation;
      content_type;
      metadata;
      metageneration = 1;
      fields;
      components;
      deleted = false;
    }
  in
  Option.iter
    (retire t (bucket, name))
    (Hashtbl.find_opt t.objects (bucket, name));
  Hashtbl.replace t.objects (bucket, name) o;
  o

(* The version [generation] (live or not), else the live one. *)
let find t ~bucket ~name generation =
  let live = Hashtbl.find_opt t.objects (bucket, name) in
  match generation with
  | None -> live
  | Some g -> (
      match live with
      | Some o when string_of_int o.generation = g -> Some o
      | _ ->
          List.find_opt
            (fun o -> string_of_int o.generation = g)
            (noncurrent t (bucket, name)))

(* Preconditions ([prefix]: "" or "Source") on the live version. *)
let precondition_fails ?(prefix = "") (live : obj option) query =
  let p k =
    Option.bind (List.assoc_opt ("if" ^ prefix ^ k) query) int_of_string_opt
  in
  let gen = Option.map (fun o -> o.generation) live
  and meta = Option.map (fun o -> o.metageneration) live in
  (match p "GenerationMatch" with
    | Some 0 -> live <> None
    | Some g -> gen <> Some g
    | None -> false)
  || (match p "GenerationNotMatch" with
    | Some 0 -> live = None
    | Some g -> gen = None || gen = Some g
    | None -> false)
  || (match p "MetagenerationMatch" with
    | Some m -> meta <> Some m
    | None -> false)
  ||
  match p "MetagenerationNotMatch" with
  | Some m -> meta = None || meta = Some m
  | None -> false

let precondition_error =
  error 412 "At least one of the pre-conditions you specified did not hold."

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
  let data = Buffer.contents s.received in
  match s.s_crc with
  | Some c when c <> crc data ->
      s.state <- Gone 400;
      error 400
        (Printf.sprintf
           "Provided CRC32C \"%s\" doesn't match calculated CRC32C \"%s\"." c
           (crc data))
  | _
    when precondition_fails
           (Hashtbl.find_opt t.objects (s.bucket, s.name))
           s.s_query ->
      s.state <- Gone 412;
      precondition_error
  | _ ->
      let o =
        store t ~bucket:s.bucket ~name:s.name ~content_type:s.s_content_type
          ~metadata:s.s_metadata ~fields:s.s_fields data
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
  let live = Hashtbl.find_opt t.objects (bucket, name) in
  let generation = List.assoc_opt "generation" query in
  match find t ~bucket ~name generation with
  | None ->
      error 404
        (match (generation, live) with
        | Some _, Some _ -> "No such object (generation)"
        | _ -> "No such object")
  | Some o -> (
      match () with
      | () when precondition_fails live query -> precondition_error
      | () -> (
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
            | _ -> (
                match t.stall with
                | Some n when not (List.mem_assoc "range" req.headers) ->
                    Stalled (status, headers, body, min n (String.length body))
                | _ -> Respond (status, headers, body))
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

(* The JSON API (metadata): buckets, objects, copies, rewrites,
   compositions, listings with prefixes and versions, preconditions; and
   IAM Credentials' signBlob. *)

let rec json_get j = function
  | [] -> Some j
  | k :: rest -> (
      match j with
      | Jsont.Object (ms, _) ->
          Option.bind
            (List.find_map
               (fun ((n, _), v) -> if n = k then Some v else None)
               ms)
            (fun v -> json_get v rest)
      | _ -> None)

let json_str j path =
  match json_get j path with Some (Jsont.String (s, _)) -> Some s | _ -> None

let json_bool j path =
  match json_get j path with Some (Jsont.Bool (b, _)) -> Some b | _ -> None

let json_parse s =
  match Jsont_bytesrw.decode_string Jsont.json s with
  | Ok j -> j
  | Error _ -> Jsont.Null ((), Jsont.Meta.none)

(* A map patched: [null] removes a key. *)
let patch_map current = function
  | Some (Jsont.Object (ms, _)) ->
      List.fold_left
        (fun acc ((k, _), v) ->
          match v with
          | Jsont.Null _ -> List.remove_assoc k acc
          | Jsont.String (s, _) -> (k, s) :: List.remove_assoc k acc
          | _ -> acc)
        current ms
      |> List.sort compare
  | _ -> current

let bucket_json b =
  Printf.sprintf
    {|{"kind":"storage#bucket","name":%s,"location":%s,"locationType":"multi-region","storageClass":%s,"timeCreated":%s,"updated":%s,"metageneration":"%d","labels":%s,"versioning":{"enabled":%b},"iamConfiguration":{"uniformBucketLevelAccess":{"enabled":%b}}%s}|}
    (json_string b.b_name) (json_string b.location)
    (json_string b.b_storage_class)
    (json_string created)
    (json_string (updated b.b_metageneration))
    b.b_metageneration (json_map b.labels) b.versioning b.uniform
    (match b.soft_delete with
    | Some s ->
        Printf.sprintf {|,"softDeletePolicy":{"retentionDurationSeconds":%s}|}
          (json_string s)
    | None -> "")

let page_of query items =
  let offset =
    Option.value ~default:0
      (Option.bind (List.assoc_opt "pageToken" query) int_of_string_opt)
  and max =
    Option.value ~default:1000
      (Option.bind (List.assoc_opt "maxResults" query) int_of_string_opt)
  in
  let n = List.length items in
  let page = List.filteri (fun i _ -> i >= offset && i < offset + max) items in
  let next =
    if offset + max < n then Some (string_of_int (offset + max)) else None
  in
  (page, next)

let next_member = function
  | Some n -> Printf.sprintf {|,"nextPageToken":%s|} (json_string n)
  | None -> ""

let list_buckets t query =
  let project = Option.value ~default:"" (List.assoc_opt "project" query)
  and prefix = Option.value ~default:"" (List.assoc_opt "prefix" query) in
  let all =
    Hashtbl.fold
      (fun _ b acc ->
        if b.project = project && String.starts_with ~prefix b.b_name then
          b :: acc
        else acc)
      t.buckets []
    |> List.sort (fun a b -> compare a.b_name b.b_name)
  in
  let page, next = page_of query all in
  json_response
    (Printf.sprintf {|{"kind":"storage#buckets","items":[%s]%s}|}
       (String.concat "," (List.map bucket_json page))
       (next_member next))

let list_objects t ~bucket query =
  let q k = List.assoc_opt k query in
  let prefix = Option.value ~default:"" (q "prefix") in
  let versions = q "versions" = Some "true" in
  let trailing = q "includeTrailingDelimiter" = Some "true" in
  let in_range n =
    String.starts_with ~prefix n
    && (match q "startOffset" with Some s -> n >= s | None -> true)
    && match q "endOffset" with Some e -> n < e | None -> true
  in
  let objects =
    Hashtbl.fold
      (fun (b, n) o acc ->
        if b = bucket && in_range n then (n, o) :: acc else acc)
      t.objects []
    @
    if versions then
      Hashtbl.fold
        (fun (b, n) l acc ->
          if b = bucket && in_range n then List.map (fun o -> (n, o)) l @ acc
          else acc)
        t.noncurrent []
    else []
  in
  let objects =
    List.sort
      (fun (n, (o : obj)) (n', (o' : obj)) ->
        compare (n, o.generation) (n', o'.generation))
      objects
  in
  (* Entries: an object, or a prefix (once). *)
  let entries =
    List.concat_map
      (fun (n, o) ->
        match q "delimiter" with
        | Some d when d <> "" -> (
            let rest =
              String.sub n (String.length prefix)
                (String.length n - String.length prefix)
            in
            let rec find i =
              if i + String.length d > String.length rest then None
              else if String.sub rest i (String.length d) = d then Some i
              else find (i + 1)
            in
            match find 0 with
            | None -> [ `O (n, o) ]
            | Some i ->
                let p = prefix ^ String.sub rest 0 (i + String.length d) in
                if trailing && p = n then [ `P p; `O (n, o) ] else [ `P p ])
        | _ -> [ `O (n, o) ])
      objects
  in
  let name = function `O (n, _) -> n | `P p -> p in
  let entries =
    List.sort_uniq
      (fun a b ->
        match (a, b) with
        | `P p, `P p' -> compare p p'
        | `O (n, (o : obj)), `O (n', (o' : obj)) ->
            compare (n, o.generation) (n', o'.generation)
        | _ -> (
            match compare (name a) (name b) with
            | 0 -> ( match a with `O _ -> -1 | `P _ -> 1)
            | c -> c))
      entries
  in
  if q "matchGlob" <> None then error 400 "matchGlob: not in the fake"
  else
    let page, next = page_of query entries in
    let items =
      List.filter_map
        (function
          | `O (n, o) -> Some (object_json ~bucket ~name:n o) | `P _ -> None)
        page
    and prefixes =
      List.filter_map
        (function `P p -> Some (json_string p) | `O _ -> None)
        page
    in
    json_response
      (Printf.sprintf {|{"kind":"storage#objects"%s%s%s}|}
         (if items = [] then ""
          else ",\"items\":[" ^ String.concat "," items ^ "]")
         (if prefixes = [] then ""
          else ",\"prefixes\":[" ^ String.concat "," prefixes ^ "]")
         (next_member next))

let insert_bucket t req query =
  let j = json_parse req.body in
  match (json_str j [ "name" ], List.assoc_opt "project" query) with
  | None, _ -> error 400 "Required: name"
  | _, None -> error 400 "Required: project"
  | Some name, Some project ->
      if Hashtbl.mem t.buckets name then
        error 409
          "Your previous request to create the named bucket succeeded and you \
           already own it."
      else
        let b =
          {
            b_name = name;
            project;
            location = Option.value ~default:"US" (json_str j [ "location" ]);
            b_storage_class =
              Option.value ~default:"STANDARD" (json_str j [ "storageClass" ]);
            uniform =
              Option.value ~default:true
                (json_bool j
                   [ "iamConfiguration"; "uniformBucketLevelAccess"; "enabled" ]);
            labels = patch_map [] (json_get j [ "labels" ]);
            versioning =
              Option.value ~default:false
                (json_bool j [ "versioning"; "enabled" ]);
            soft_delete =
              Some
                (Option.value ~default:"604800"
                   (json_str j
                      [ "softDeletePolicy"; "retentionDurationSeconds" ]));
            b_metageneration = 1;
          }
        in
        Hashtbl.replace t.buckets name b;
        json_response (bucket_json b)

let bucket_route t req query bucket =
  match (req.meth, Hashtbl.find_opt t.buckets bucket) with
  | _, None -> error 404 "The specified bucket does not exist."
  | "GET", Some b -> json_response (bucket_json b)
  | "PATCH", Some b -> (
      match
        Option.bind
          (List.assoc_opt "ifMetagenerationMatch" query)
          int_of_string_opt
      with
      | Some m when m <> b.b_metageneration -> precondition_error
      | _ ->
          let j = json_parse req.body in
          b.labels <- patch_map b.labels (json_get j [ "labels" ]);
          Option.iter
            (fun v -> b.versioning <- v)
            (json_bool j [ "versioning"; "enabled" ]);
          Option.iter
            (fun s -> b.soft_delete <- Some s)
            (json_str j [ "softDeletePolicy"; "retentionDurationSeconds" ]);
          b.b_metageneration <- b.b_metageneration + 1;
          json_response (bucket_json b))
  | "DELETE", Some _ ->
      let used =
        Hashtbl.fold (fun (b, _) _ acc -> acc || b = bucket) t.objects false
        || Hashtbl.fold
             (fun (b, _) l acc -> acc || (b = bucket && l <> []))
             t.noncurrent false
      in
      if used then error 409 "The bucket you tried to delete is not empty."
      else (
        Hashtbl.remove t.buckets bucket;
        Respond (204, [], ""))
  | _ -> error 405 "method"

(* The metadata of a request body applied to [o] (members absent: kept;
   null: removed). *)
let patch_object (o : obj) j =
  let fields =
    List.fold_left
      (fun acc k ->
        match json_get j [ k ] with
        | Some (Jsont.Null _) -> List.remove_assoc k acc
        | Some (Jsont.String (s, _)) -> (k, s) :: List.remove_assoc k acc
        | _ -> acc)
      o.fields field_names
    |> List.sort compare
  in
  {
    o with
    content_type =
      (match json_get j [ "contentType" ] with
      | Some (Jsont.String (s, _)) -> s
      | Some (Jsont.Null _) -> ""
      | _ -> o.content_type);
    metadata = patch_map o.metadata (json_get j [ "metadata" ]);
    fields;
  }

let object_route t req query ~bucket ~name =
  let live = Hashtbl.find_opt t.objects (bucket, name) in
  let generation = List.assoc_opt "generation" query in
  match (req.meth, find t ~bucket ~name generation) with
  | _, None -> error 404 ("No such object: " ^ bucket ^ "/" ^ name)
  | _, Some _ when precondition_fails live query -> precondition_error
  | "GET", Some o -> json_response (object_json ~bucket ~name o)
  | "PATCH", Some o ->
      let o' =
        patch_object
          { o with metageneration = o.metageneration + 1 }
          (json_parse req.body)
      in
      if match live with Some l -> l == o | None -> false then
        Hashtbl.replace t.objects (bucket, name) o'
      else
        Hashtbl.replace t.noncurrent (bucket, name)
          (List.map
             (fun x -> if x == o then o' else x)
             (noncurrent t (bucket, name)));
      json_response (object_json ~bucket ~name o')
  | "DELETE", Some o ->
      if match live with Some l -> l == o | None -> false then (
        Hashtbl.remove t.objects (bucket, name);
        if generation = None then retire t (bucket, name) o)
      else
        Hashtbl.replace t.noncurrent (bucket, name)
          (List.filter (fun x -> x != o) (noncurrent t (bucket, name)));
      Respond (204, [], "")
  | _ -> error 405 "method"

(* copyTo and rewriteTo: the source's data and metadata, those of the
   body over them. A rewrite with maxBytesRewrittenPerCall goes by steps
   of that many bytes, the token holding the offset reached. *)
let copy t req query ~rewrite ~src_bucket ~src_name ~bucket ~name =
  let src =
    find t ~bucket:src_bucket ~name:src_name
      (List.assoc_opt "sourceGeneration" query)
  in
  match src with
  | None -> error 404 ("No such object: " ^ src_bucket ^ "/" ^ src_name)
  | Some _
    when precondition_fails ~prefix:"Source"
           (Hashtbl.find_opt t.objects (src_bucket, src_name))
           query ->
      precondition_error
  | Some _
    when precondition_fails (Hashtbl.find_opt t.objects (bucket, name)) query ->
      precondition_error
  | Some o -> (
      let size = String.length o.data in
      let reached =
        match
          ( Option.bind
              (List.assoc_opt "maxBytesRewrittenPerCall" query)
              int_of_string_opt,
            List.assoc_opt "rewriteToken" query )
        with
        | Some step, token when rewrite ->
            let from =
              match token with
              | Some tok -> (
                  try Scanf.sscanf tok "rw:%d" Fun.id with _ -> -1)
              | None -> 0
            in
            if from < 0 then Error (error 400 "Invalid rewrite token.")
            else Ok (min size (from + step))
        | _ -> Ok size
      in
      match reached with
      | Error e -> e
      | Ok n when n < size ->
          json_response
            (Printf.sprintf
               {|{"kind":"storage#rewriteResponse","totalBytesRewritten":"%d","objectSize":"%d","done":false,"rewriteToken":"rw:%d"}|}
               n size n)
      | Ok _ ->
          (* Metadata in the body replaces all of the source's. *)
          let o' =
            if json_members req.body = [] then o
            else
              patch_object
                { o with content_type = ""; metadata = []; fields = [] }
                (json_parse req.body)
          in
          let stored =
            store t ~bucket ~name ~content_type:o'.content_type
              ~metadata:o'.metadata ~fields:o'.fields ?components:o.components
              o.data
          in
          let body = object_json ~bucket ~name stored in
          if rewrite then
            json_response
              (Printf.sprintf
                 {|{"kind":"storage#rewriteResponse","totalBytesRewritten":"%d","objectSize":"%d","done":true,"resource":%s}|}
                 size size body)
          else json_response body)

let compose t req query ~bucket ~name =
  let j = json_parse req.body in
  let sources =
    match json_get j [ "sourceObjects" ] with
    | Some (Jsont.Array (l, _)) ->
        List.map
          (fun s -> (json_str s [ "name" ], json_str s [ "generation" ]))
          l
    | _ -> []
  in
  let found =
    List.map
      (function Some n, g -> find t ~bucket ~name:n g | None, _ -> None)
      sources
  in
  if sources = [] || List.length sources > 32 then
    error 400 "1 to 32 source objects"
  else if List.mem None found then error 404 "No such object (compose source)"
  else if precondition_fails (Hashtbl.find_opt t.objects (bucket, name)) query
  then precondition_error
  else
    let found = List.filter_map Fun.id found in
    let d =
      Option.value
        ~default:(Jsont.Null ((), Jsont.Meta.none))
        (json_get j [ "destination" ])
    in
    let m =
      parse_meta (Jsont_bytesrw.encode_string Jsont.json d |> Result.get_ok)
    in
    let o =
      store t ~bucket ~name
        ~content_type:
          (Option.value ~default:"application/octet-stream" m.m_type)
        ~metadata:m.m_metadata ~fields:m.m_fields
        ~components:
          (List.fold_left
             (fun n (o : obj) -> n + Option.value ~default:1 o.components)
             0 found)
        (String.concat "" (List.map (fun (o : obj) -> o.data) found))
    in
    json_response (object_json ~bucket ~name o)

(* signBlob: the "signature" is the MD5 of the payload as sent (base64). *)
let sign_blob req =
  match json_str (json_parse req.body) [ "payload" ] with
  | None -> error 400 "Required: payload"
  | Some p ->
      json_response
        (Printf.sprintf {|{"keyId":"fake-key","signedBlob":%s}|}
           (json_string (Gcloud_runtime.base64_encode (Digest.string p))))

let api t req ~path ~query =
  match take_fault t (function Api_fail _ -> true | _ -> false) with
  | Some (Api_fail st) -> error st "injected"
  | _ -> (
      match (req.meth, segments path) with
      | "POST", [ "storage"; "v1"; "b" ] -> insert_bucket t req query
      | "GET", [ "storage"; "v1"; "b" ] -> list_buckets t query
      | _, [ "storage"; "v1"; "b"; bucket ] -> bucket_route t req query bucket
      | "GET", [ "storage"; "v1"; "b"; bucket; "o" ] ->
          list_objects t ~bucket query
      | "POST", [ "storage"; "v1"; "b"; bucket; "o"; name; "compose" ] ->
          compose t req query ~bucket ~name:(pct_decode ~plus:false name)
      | ( "POST",
          [
            "storage";
            "v1";
            "b";
            sb;
            "o";
            so;
            (("copyTo" | "rewriteTo") as op);
            "b";
            db;
            "o";
            dn;
          ] ) ->
          copy t req query ~rewrite:(op = "rewriteTo") ~src_bucket:sb
            ~src_name:(pct_decode ~plus:false so)
            ~bucket:db
            ~name:(pct_decode ~plus:false dn)
      | _, [ "storage"; "v1"; "b"; bucket; "o"; name ] ->
          object_route t req query ~bucket ~name:(pct_decode ~plus:false name)
      | "POST", [ "v1"; "projects"; "-"; "serviceAccounts"; a ]
        when String.ends_with ~suffix:":signBlob" a ->
          sign_blob req
      | _ -> error 404 ("no route: " ^ req.meth ^ " " ^ path))

let handle t base req =
  let path, query = split_target req.target in
  let ct =
    Option.value ~default:"application/octet-stream"
      (List.assoc_opt "content-type" req.headers)
  in
  let stored ~bucket ~name ~content_type ~(m : meta) data =
    match m.m_crc with
    | Some c when c <> crc data ->
        error 400
          (Printf.sprintf
             "Provided CRC32C \"%s\" doesn't match calculated CRC32C \"%s\"." c
             (crc data))
    | _
      when precondition_fails (Hashtbl.find_opt t.objects (bucket, name)) query
      ->
        precondition_error
    | _ ->
        let o =
          store t ~bucket ~name ~content_type ~metadata:m.m_metadata
            ~fields:m.m_fields data
        in
        let wrong_crc = take_fault t (( = ) Wrong_crc) <> None in
        json_response (object_json ~wrong_crc ~bucket ~name o)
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
              stored ~bucket ~name ~content_type:ct ~m:(parse_meta "") req.body)
      | Some "multipart" -> (
          match parse_multipart ~content_type:ct req.body with
          | None -> error 400 "bad multipart body"
          | Some ((_, meta), (mct, data)) -> (
              let m = parse_meta meta in
              match (List.assoc_opt "name" query, m.m_name) with
              | None, None -> error 400 "Required: name"
              | Some name, _ | None, Some name ->
                  let content_type =
                    match (m.m_type, mct) with
                    | Some c, _ | None, Some c -> c
                    | None, None -> "application/octet-stream"
                  in
                  stored ~bucket ~name ~content_type ~m data))
      | Some "resumable" -> (
          let m = parse_meta req.body in
          match (List.assoc_opt "name" query, m.m_name) with
          | None, None -> error 400 "Required: name"
          | Some name, _ | None, Some name ->
              if
                precondition_fails
                  (Hashtbl.find_opt t.objects (bucket, name))
                  query
              then precondition_error
              else (
                t.next_id <- t.next_id + 1;
                let id = Printf.sprintf "session%d" t.next_id in
                let content_type =
                  match
                    ( m.m_type,
                      List.assoc_opt "x-upload-content-type" req.headers )
                  with
                  | Some c, _ | None, Some c -> c
                  | None, None -> "application/octet-stream"
                in
                Hashtbl.replace t.sessions id
                  {
                    bucket;
                    name;
                    s_content_type = content_type;
                    s_metadata = m.m_metadata;
                    s_fields = m.m_fields;
                    s_crc = m.m_crc;
                    s_query = query;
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
                    "" )))
      | _ -> error 400 "uploadType")
  | "GET", [ "storage"; "v1"; "b"; bucket; "o"; name ], None
    when List.assoc_opt "alt" query = Some "media" ->
      download t req ~bucket ~name:(pct_decode ~plus:false name) ~query
  | _ -> api t req ~path ~query

let base_url t = Printf.sprintf "http://127.0.0.1:%d" t.port

let serve t fd =
  match read_request fd with
  | None -> ()
  | Some r -> (
      let action =
        locked t (fun () ->
            t.log <- r :: t.log;
            try handle t (base_url t) r
            with e -> error 500 (Printexc.to_string e))
      in
      try send fd action
      with Unix.Unix_error _ | Dropped ->
        locked t (fun () -> t.dropped <- t.dropped + 1))

let start () =
  (* A client may close its connection before the answer is written (a
     cancelled download: httpc drops the connection at once): EPIPE, not a
     SIGPIPE ending the test. *)
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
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
      noncurrent = Hashtbl.create 16;
      buckets = Hashtbl.create 16;
      sessions = Hashtbl.create 16;
      faults = [];
      no_308 = true;
      stall = None;
      log = [];
      dropped = 0;
      next_id = 0;
      next_generation = 1000;
      stopping = Atomic.make false;
      thread = None;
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
  t.thread <- Some (Thread.create loop ());
  t

let stop t =
  Atomic.set t.stopping true;
  (try
     let s = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
     Unix.connect s (Unix.ADDR_INET (Unix.inet_addr_loopback, t.port));
     Unix.close s
   with Unix.Unix_error _ -> ());
  Option.iter Thread.join t.thread;
  Unix.close t.socket

let inject t f = locked t (fun () -> t.faults <- t.faults @ [ f ])
let faults t = locked t (fun () -> t.faults)
let stall t n = locked t (fun () -> t.stall <- n)
let honour_no_308 t b = locked t (fun () -> t.no_308 <- b)

let expire t status =
  locked t (fun () ->
      Hashtbl.iter
        (fun _ s -> if s.state = Open then s.state <- Gone status)
        t.sessions)

let requests t = locked t (fun () -> List.rev t.log)
let dropped t = locked t (fun () -> t.dropped)

let clear t =
  locked t (fun () ->
      t.log <- [];
      t.dropped <- 0)

let put_object t ~bucket ~name ?(content_type = "application/octet-stream") data
    =
  locked t (fun () ->
      ignore (store t ~bucket ~name ~content_type ~metadata:[] data))

let object_data t ~bucket ~name =
  locked t (fun () ->
      Option.map (fun o -> o.data) (Hashtbl.find_opt t.objects (bucket, name)))

let object_count t = locked t (fun () -> Hashtbl.length t.objects)

let noncurrent_count t =
  locked t (fun () ->
      Hashtbl.fold (fun _ l n -> n + List.length l) t.noncurrent 0)

let bucket_count t = locked t (fun () -> Hashtbl.length t.buckets)

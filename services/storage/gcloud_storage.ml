module G = Gcloud_runtime
module Gm = Gcloud_media
module V1 = Gcloud_storage_v1

(* Names and URIs *)

let is_digit c = c >= '0' && c <= '9'
let is_lower c = c >= 'a' && c <= 'z'

let contains s sub =
  let n = String.length s and m = String.length sub in
  let rec at i = i + m <= n && (String.sub s i m = sub || at (i + 1)) in
  at 0

let check_bucket_name s =
  let n = String.length s in
  let parts = String.split_on_char '.' s in
  let alnum c = is_digit c || is_lower c in
  if n < 3 then Error "a bucket name has at least 3 characters"
  else if n > 222 then Error "a bucket name has at most 222 characters"
  else if (not (String.contains s '.')) && n > 63 then
    Error "a bucket name without dots has at most 63 characters"
  else if
    not (String.for_all (fun c -> alnum c || c = '-' || c = '_' || c = '.') s)
  then
    Error
      "a bucket name has only lowercase letters, digits, dashes, underscores \
       and dots"
  else if not (alnum s.[0] && alnum s.[n - 1]) then
    Error "a bucket name starts and ends with a letter or a digit"
  else if List.exists (fun p -> p = "" || String.length p > 63) parts then
    Error "each dot-separated part of a bucket name has 1 to 63 characters"
  else if
    List.length parts = 4
    && List.for_all (fun p -> String.for_all is_digit p) parts
  then Error "a bucket name is not an IP address"
  else if String.starts_with ~prefix:"goog" s then
    Error "a bucket name does not start with \"goog\""
  else if contains s "google" then
    Error "a bucket name does not contain \"google\""
  else Ok ()

let check_object_name s =
  let n = String.length s in
  if n = 0 then Error "an object name is not empty"
  else if n > 1024 then Error "an object name has at most 1024 bytes"
  else if not (String.is_valid_utf_8 s) then Error "an object name is UTF-8"
  else if String.contains s '\r' || String.contains s '\n' then
    Error "an object name has no CR nor LF"
  else if s = "." || s = ".." then Error "an object name is not . nor .."
  else if String.starts_with ~prefix:".well-known/acme-challenge/" s then
    Error "an object name does not start with .well-known/acme-challenge/"
  else Ok ()

(* Before a name goes into a request: "." and ".." would be resolved as
   dot segments by curl and fetch, %2E%2E included, and name the bucket or
   another resource (review 2, finding 3). *)
let valid_object ~what name =
  match check_object_name name with
  | Ok () -> ()
  | Error m ->
      invalid_arg (Printf.sprintf "Gcloud_storage.%s: %s (%S)" what m name)

let valid_bucket ~what name =
  match check_bucket_name name with
  | Ok () -> ()
  | Error m ->
      invalid_arg (Printf.sprintf "Gcloud_storage.%s: %s (%S)" what m name)

let parse_uri s =
  let p = "gs://" in
  if not (String.starts_with ~prefix:p s) then Error "not a gs:// URI"
  else
    let rest = String.sub s 5 (String.length s - 5) in
    let bucket, name =
      match String.index_opt rest '/' with
      | None -> (rest, "")
      | Some i ->
          ( String.sub rest 0 i,
            String.sub rest (i + 1) (String.length rest - i - 1) )
    in
    Result.map (fun () -> (bucket, name)) (check_bucket_name bucket)

let uri ~bucket name = "gs://" ^ bucket ^ "/" ^ name

(* RFC 3986's unreserved characters, and [keep]. *)
let percent_encode ~keep s =
  let b = Buffer.create (String.length s * 3) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '.' | '_' | '~' ->
          Buffer.add_char b c
      | c when String.contains keep c -> Buffer.add_char b c
      | c -> Printf.bprintf b "%%%02X" (Char.code c))
    s;
  Buffer.contents b

let encode_path = percent_encode ~keep:"/"

let public_url ?(host = "storage.googleapis.com") ~bucket name =
  valid_bucket ~what:"public_url" bucket;
  valid_object ~what:"public_url" name;
  "https://" ^ host ^ "/" ^ bucket ^ "/" ^ encode_path name

(* Errors *)

let rec runner_status : Openapi_runner.error -> int option = function
  | Api { status; _ } | Status { status; _ } -> Some status
  | Unexpected { status; _ } when status >= 300 -> Some status
  | Rate_limited { error; _ } -> runner_status error
  | Unexpected _ | Transport _ | Runtime _ -> None

let status = function
  | G.Error (G.Api a) -> Some a.code
  | G.Error (G.Other e) -> runner_status e
  | _ -> None

let is_not_found e = status e = Some 404
let is_precondition_failed e = status e = Some 412
let is_conflict e = status e = Some 409

(* Resources *)

type bucket = {
  name : string;
  location : string;
  location_type : string option;
  storage_class : string;
  created : Ptime.t;
  updated : Ptime.t;
  metageneration : int64;
  labels : (string * string) list;
  versioning : bool;
  uniform_access : bool;
  soft_delete_retention : Ptime.Span.t option;
  requester_pays : bool;
  raw : V1.Bucket.t;
}

let str = Option.value ~default:""
let time = Option.value ~default:Ptime.epoch
let int64 = Option.value ~default:0L
let bindings = function None -> [] | Some m -> G.String_map.bindings m

let string_map l =
  List.fold_left (fun m (k, v) -> G.String_map.add k v m) G.String_map.empty l

let bucket_of_raw (b : V1.Bucket.t) =
  let flag = function Some true -> true | _ -> false in
  {
    name = str b.name;
    location = str b.location;
    location_type = b.location_type;
    storage_class = str b.storage_class;
    created = time b.time_created;
    updated = time b.updated;
    metageneration = int64 b.metageneration;
    labels = bindings b.labels;
    versioning =
      flag
        (Option.bind b.versioning (fun (v : V1.Bucket_versioning.t) ->
             v.enabled));
    uniform_access =
      flag
        (Option.bind b.iam_configuration
           (fun (c : V1.Bucket_iam_configuration.t) ->
             Option.bind c.uniform_bucket_level_access
               (fun
                 (u : V1.Bucket_iam_configuration_uniform_bucket_level_access.t)
               -> u.enabled)));
    soft_delete_retention =
      Option.bind b.soft_delete_policy
        (fun (p : V1.Bucket_soft_delete_policy.t) ->
          Option.map
            (fun s -> Ptime.Span.of_float_s (Int64.to_float s) |> Option.get)
            p.retention_duration_seconds);
    requester_pays =
      flag
        (Option.bind b.billing (fun (b : V1.Bucket_billing.t) ->
             b.requester_pays));
    raw = b;
  }

type obj = {
  bucket : string;
  name : string;
  generation : int64;
  metageneration : int64;
  size : int64;
  content_type : string option;
  content_encoding : string option;
  content_disposition : string option;
  content_language : string option;
  cache_control : string option;
  crc32c : Gm.Crc32c.t option;
  md5 : string option;
  etag : string option;
  storage_class : string option;
  created : Ptime.t;
  updated : Ptime.t;
  deleted : Ptime.t option;
  metadata : (string * string) list;
  raw : V1.Object.t;
}

let obj_of_raw (o : V1.Object.t) =
  {
    bucket = str o.bucket;
    name = str o.name;
    generation = int64 o.generation;
    metageneration = int64 o.metageneration;
    size = int64 o.size;
    content_type = o.content_type;
    content_encoding = o.content_encoding;
    content_disposition = o.content_disposition;
    content_language = o.content_language;
    cache_control = o.cache_control;
    crc32c = Option.bind o.crc32c Gm.Crc32c.of_base64;
    md5 = o.md5_hash;
    etag = o.etag;
    storage_class = o.storage_class;
    created = time o.time_created;
    updated = time o.updated;
    deleted = o.time_deleted;
    metadata = bindings o.metadata;
    raw = o;
  }

type entry = Object of obj | Prefix of string

(* V4 signed URLs *)

module Signed_url = struct
  type style = Path | Virtual_hosted | Bucket_bound of string

  type prepared = {
    url : string;
    canonical_request : string;
    string_to_sign : string;
  }

  let max_expires = 604800

  (* FIPS 180-4, on Int32: native ints have 31 bits under wasm_of_ocaml.
     Only short strings are hashed here. *)
  let k =
    [|
      0x428a2f98l;
      0x71374491l;
      0xb5c0fbcfl;
      0xe9b5dba5l;
      0x3956c25bl;
      0x59f111f1l;
      0x923f82a4l;
      0xab1c5ed5l;
      0xd807aa98l;
      0x12835b01l;
      0x243185bel;
      0x550c7dc3l;
      0x72be5d74l;
      0x80deb1fel;
      0x9bdc06a7l;
      0xc19bf174l;
      0xe49b69c1l;
      0xefbe4786l;
      0x0fc19dc6l;
      0x240ca1ccl;
      0x2de92c6fl;
      0x4a7484aal;
      0x5cb0a9dcl;
      0x76f988dal;
      0x983e5152l;
      0xa831c66dl;
      0xb00327c8l;
      0xbf597fc7l;
      0xc6e00bf3l;
      0xd5a79147l;
      0x06ca6351l;
      0x14292967l;
      0x27b70a85l;
      0x2e1b2138l;
      0x4d2c6dfcl;
      0x53380d13l;
      0x650a7354l;
      0x766a0abbl;
      0x81c2c92el;
      0x92722c85l;
      0xa2bfe8a1l;
      0xa81a664bl;
      0xc24b8b70l;
      0xc76c51a3l;
      0xd192e819l;
      0xd6990624l;
      0xf40e3585l;
      0x106aa070l;
      0x19a4c116l;
      0x1e376c08l;
      0x2748774cl;
      0x34b0bcb5l;
      0x391c0cb3l;
      0x4ed8aa4al;
      0x5b9cca4fl;
      0x682e6ff3l;
      0x748f82eel;
      0x78a5636fl;
      0x84c87814l;
      0x8cc70208l;
      0x90befffal;
      0xa4506cebl;
      0xbef9a3f7l;
      0xc67178f2l;
    |]

  let sha256 s =
    let ( +: ) = Int32.add
    and ( ^: ) = Int32.logxor
    and ( &: ) = Int32.logand in
    let shr = Int32.shift_right_logical in
    let rotr x n = Int32.logor (shr x n) (Int32.shift_left x (32 - n)) in
    let h =
      [|
        0x6a09e667l;
        0xbb67ae85l;
        0x3c6ef372l;
        0xa54ff53al;
        0x510e527fl;
        0x9b05688cl;
        0x1f83d9abl;
        0x5be0cd19l;
      |]
    in
    let len = String.length s in
    let padded = (len + 9 + 63) / 64 * 64 in
    let m = Bytes.make padded '\000' in
    Bytes.blit_string s 0 m 0 len;
    Bytes.set m len '\x80';
    Bytes.set_int64_be m (padded - 8) (Int64.mul (Int64.of_int len) 8L);
    let w = Array.make 64 0l in
    for block = 0 to (padded / 64) - 1 do
      for t = 0 to 15 do
        w.(t) <- Bytes.get_int32_be m ((block * 64) + (t * 4))
      done;
      for t = 16 to 63 do
        let x = w.(t - 15) and y = w.(t - 2) in
        let s0 = rotr x 7 ^: rotr x 18 ^: shr x 3
        and s1 = rotr y 17 ^: rotr y 19 ^: shr y 10 in
        w.(t) <- w.(t - 16) +: s0 +: w.(t - 7) +: s1
      done;
      let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) and d = ref h.(3) in
      let e = ref h.(4)
      and f = ref h.(5)
      and g = ref h.(6)
      and hh = ref h.(7) in
      for t = 0 to 63 do
        let s1 = rotr !e 6 ^: rotr !e 11 ^: rotr !e 25 in
        let ch = (!e &: !f) ^: (Int32.lognot !e &: !g) in
        let t1 = !hh +: s1 +: ch +: k.(t) +: w.(t) in
        let s0 = rotr !a 2 ^: rotr !a 13 ^: rotr !a 22 in
        let maj = (!a &: !b) ^: (!a &: !c) ^: (!b &: !c) in
        let t2 = s0 +: maj in
        hh := !g;
        g := !f;
        f := !e;
        e := !d +: t1;
        d := !c;
        c := !b;
        b := !a;
        a := t1 +: t2
      done;
      let add i x = h.(i) <- h.(i) +: x in
      add 0 !a;
      add 1 !b;
      add 2 !c;
      add 3 !d;
      add 4 !e;
      add 5 !f;
      add 6 !g;
      add 7 !hh
    done;
    let out = Bytes.create 32 in
    Array.iteri (fun i x -> Bytes.set_int32_be out (i * 4) x) h;
    Bytes.to_string out

  let hex s =
    String.concat ""
      (List.init (String.length s) (fun i ->
           Printf.sprintf "%02x" (Char.code s.[i])))

  let meth_string = function
    | `GET -> "GET"
    | `HEAD -> "HEAD"
    | `PUT -> "PUT"
    | `POST -> "POST"
    | `DELETE -> "DELETE"

  (* A header value: trimmed, runs of blanks as one space. *)
  let canonical_value v =
    let b = Buffer.create (String.length v) in
    let blank = ref false in
    String.iter
      (fun c ->
        if c = ' ' || c = '\t' then blank := true
        else (
          if !blank && Buffer.length b > 0 then Buffer.add_char b ' ';
          blank := false;
          Buffer.add_char b c))
      v;
    Buffer.contents b

  let without_port host =
    match String.rindex_opt host ':' with
    | Some i when i > 0 && host.[0] <> '[' -> String.sub host 0 i
    | Some i when i > 0 && String.contains host ']' && host.[i - 1] = ']' ->
        String.sub host 0 i
    | _ -> host

  let two n = Printf.sprintf "%02d" n

  let prepare ?(meth = `GET) ?(scheme = "https") ?host
      ?(universe_domain = "googleapis.com") ?(style = Path) ?(headers = [])
      ?(query = []) ~email ~now ~expires ~bucket ?name () =
    if expires < 1 || expires > max_expires then
      invalid_arg "Gcloud_storage.Signed_url.prepare: expires out of 1..604800";
    valid_bucket ~what:"Signed_url.prepare" bucket;
    Option.iter (valid_object ~what:"Signed_url.prepare") name;
    let (y, mo, d), ((hh, mi, ss), _) = Ptime.to_date_time ~tz_offset_s:0 now in
    let date = Printf.sprintf "%04d%s%s" y (two mo) (two d) in
    let datetime =
      Printf.sprintf "%sT%s%s%sZ" date (two hh) (two mi) (two ss)
    in
    let scope = date ^ "/auto/storage/goog4_request" in
    let base =
      match host with Some h -> h | None -> "storage." ^ universe_domain
    in
    let object_path =
      match name with Some n -> "/" ^ encode_path n | None -> ""
    in
    let url_host, path =
      match style with
      | Path -> (base, "/" ^ bucket ^ object_path)
      | Virtual_hosted ->
          (bucket ^ "." ^ base, if object_path = "" then "/" else object_path)
      | Bucket_bound h -> (h, if object_path = "" then "/" else object_path)
    in
    let headers =
      List.map
        (fun (k, v) -> (String.lowercase_ascii k, canonical_value v))
        headers
      |> List.filter (fun (k, _) -> k <> "host")
    in
    let headers =
      List.sort_uniq compare (("host", without_port url_host) :: headers)
    in
    (* Values of a repeated header, joined. *)
    let headers =
      List.fold_right
        (fun (k, v) acc ->
          match acc with
          | (k', v') :: rest when k = k' -> (k, v ^ "," ^ v') :: rest
          | _ -> (k, v) :: acc)
        headers []
    in
    let signed_headers = String.concat ";" (List.map fst headers) in
    let enc = percent_encode ~keep:"" in
    let params =
      [
        ("X-Goog-Algorithm", "GOOG4-RSA-SHA256");
        ("X-Goog-Credential", email ^ "/" ^ scope);
        ("X-Goog-Date", datetime);
        ("X-Goog-Expires", string_of_int expires);
        ("X-Goog-SignedHeaders", signed_headers);
      ]
      @ query
    in
    let query_string =
      List.map (fun (k, v) -> (enc k, enc v)) params
      |> List.sort compare
      |> List.map (fun (k, v) -> k ^ "=" ^ v)
      |> String.concat "&"
    in
    let payload =
      Option.value ~default:"UNSIGNED-PAYLOAD"
        (List.assoc_opt "x-goog-content-sha256" headers)
    in
    let canonical_request =
      String.concat "\n"
        [
          meth_string meth;
          path;
          query_string;
          String.concat "" (List.map (fun (k, v) -> k ^ ":" ^ v ^ "\n") headers);
          signed_headers;
          payload;
        ]
    in
    let string_to_sign =
      String.concat "\n"
        [ "GOOG4-RSA-SHA256"; datetime; scope; hex (sha256 canonical_request) ]
    in
    {
      url = scheme ^ "://" ^ url_host ^ path ^ "?" ^ query_string;
      canonical_request;
      string_to_sign;
    }

  let finish p ~signature = p.url ^ "&X-Goog-Signature=" ^ hex signature
end

(* The operations *)

module type RUNNER = sig
  type 'a io
  type client

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  val run :
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?idempotent:bool ->
    client ->
    'a G.op ->
    'a io

  val sleep : client -> float -> unit io
  val now : client -> float

  module Media : Gcloud_media.S with type 'a io = 'a io and type client = client

  val default_project : client -> string option io
end

module type S = sig
  type 'a io
  type client
  type 'a stream = unit -> 'a option io

  val fold : ('acc -> 'a -> 'acc io) -> 'acc -> 'a stream -> 'acc io
  val iter : ('a -> unit io) -> 'a stream -> unit io
  val to_list : 'a stream -> 'a list io

  type data =
    | String of string
    | Stream of { read : unit -> string option io; length : int64 option }

  module Buckets : sig
    val create :
      ?project:string ->
      ?location:string ->
      ?storage_class:string ->
      ?uniform_access:bool ->
      ?soft_delete_retention:Ptime.Span.t ->
      ?versioning:bool ->
      ?labels:(string * string) list ->
      ?user_project:string ->
      client ->
      string ->
      bucket io

    val get : ?user_project:string -> client -> string -> bucket option io
    val exists : ?user_project:string -> client -> string -> bool io

    val list :
      ?project:string ->
      ?prefix:string ->
      ?page_size:int ->
      ?user_project:string ->
      client ->
      bucket stream

    val update :
      ?labels:(string * string option) list ->
      ?versioning:bool ->
      ?soft_delete_retention:Ptime.Span.t ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      string ->
      bucket io

    val delete :
      ?contents:bool ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      string ->
      unit io
  end

  module Objects : sig
    val put :
      ?content_type:string ->
      ?content_encoding:string ->
      ?content_disposition:string ->
      ?content_language:string ->
      ?cache_control:string ->
      ?metadata:(string * string) list ->
      ?storage_class:string ->
      ?kms_key_name:string ->
      ?crc32c:Gm.Crc32c.t ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?resumable_threshold:int ->
      ?chunk_size:int ->
      ?progress:(int64 -> unit) ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      data ->
      obj io

    val put_string :
      ?content_type:string ->
      ?content_encoding:string ->
      ?content_disposition:string ->
      ?content_language:string ->
      ?cache_control:string ->
      ?metadata:(string * string) list ->
      ?storage_class:string ->
      ?kms_key_name:string ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      string ->
      obj io

    val get_string :
      ?range:int64 * int64 option ->
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      string option io

    val get_to :
      ?range:int64 * int64 option ->
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      (string -> unit io) ->
      Gm.media option io

    val download :
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?user_project:string ->
      bucket:string ->
      name:string ->
      unit ->
      Gm.download

    val stat :
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      obj option io

    val exists :
      ?generation:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      bool io

    val update :
      ?content_type:string ->
      ?content_encoding:string ->
      ?content_disposition:string ->
      ?content_language:string ->
      ?cache_control:string ->
      ?metadata:(string * string option) list ->
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      unit ->
      obj io

    val delete :
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      unit io

    val copy :
      ?src_generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_source_generation_match:int64 ->
      ?if_source_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      src_bucket:string ->
      src_name:string ->
      bucket:string ->
      name:string ->
      unit ->
      obj io

    type rewrite_progress = {
      bytes_rewritten : int64;
      object_size : int64;
      token : string;
    }

    val rewrite :
      ?storage_class:string ->
      ?kms_key_name:string ->
      ?content_type:string ->
      ?metadata:(string * string) list ->
      ?src_generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_source_generation_match:int64 ->
      ?if_source_metageneration_match:int64 ->
      ?max_bytes_per_call:int64 ->
      ?token:string ->
      ?progress:(rewrite_progress -> unit) ->
      ?user_project:string ->
      client ->
      src_bucket:string ->
      src_name:string ->
      bucket:string ->
      name:string ->
      unit ->
      obj io

    val compose :
      ?content_type:string ->
      ?metadata:(string * string) list ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      (string * int64 option) list ->
      obj io

    val list :
      ?prefix:string ->
      ?delimiter:string ->
      ?versions:bool ->
      ?start_offset:string ->
      ?end_offset:string ->
      ?match_glob:string ->
      ?include_trailing_delimiter:bool ->
      ?page_size:int ->
      ?user_project:string ->
      client ->
      bucket:string ->
      entry stream
  end

  module Uploads : sig
    type session

    val start :
      ?content_type:string ->
      ?content_encoding:string ->
      ?content_disposition:string ->
      ?content_language:string ->
      ?cache_control:string ->
      ?metadata:(string * string) list ->
      ?storage_class:string ->
      ?kms_key_name:string ->
      ?crc32c:Gm.Crc32c.t ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?length:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      unit ->
      session io

    val to_string : session -> string
    val of_string : string -> (session, string) result

    val send :
      ?chunk_size:int ->
      ?offset:int64 ->
      ?progress:(int64 -> unit) ->
      client ->
      session ->
      data ->
      obj io

    type status = Committed of int64 | Done of obj

    val status : client -> session -> status io

    val resume :
      ?chunk_size:int ->
      ?progress:(int64 -> unit) ->
      client ->
      session ->
      (int64 -> data io) ->
      obj io

    val cancel : client -> session -> unit io
  end

  type signer = { email : string; sign : string -> string io }

  val key_signer :
    signer_of_pem:(string -> (Gcloud_auth.Jwt.signer, string) result) ->
    string ->
    (signer, string) result

  val iam_signer : ?delegates:string list -> client -> email:string -> signer

  val signed_url :
    ?meth:[ `GET | `HEAD | `PUT | `POST | `DELETE ] ->
    ?expires:int ->
    ?headers:(string * string) list ->
    ?query:(string * string) list ->
    ?style:Signed_url.style ->
    ?scheme:string ->
    ?host:string ->
    ?now:Ptime.t ->
    client ->
    signer ->
    bucket:string ->
    ?name:string ->
    unit ->
    string io
end

let unexpected ?(status = 200) reason =
  G.Error (G.Other (Openapi_runner.Unexpected { status; reason; body = "" }))

let default_threshold = 8 * 1024 * 1024

module Make (R : RUNNER) = struct
  type 'a io = 'a R.io
  type client = R.client

  type data = R.Media.data =
    | String of string
    | Stream of { read : unit -> string option io; length : int64 option }

  let ( let* ) = R.bind
  let return = R.return
  let map f x = R.bind x (fun v -> R.return (f v))

  (* Exceptions raised before any I/O (argument checks) as failures. *)
  let guard f = match f () with v -> v | exception e -> R.fail e

  let none_if_not_found f =
    R.catch
      (fun () -> map Option.some (f ()))
      (fun e -> if is_not_found e then return None else R.fail e)

  (* Streams *)

  type 'a stream = unit -> 'a option io

  let rec fold f acc s =
    let* x = s () in
    match x with
    | None -> return acc
    | Some v ->
        let* acc = f acc v in
        fold f acc s

  let iter f s = fold (fun () x -> f x) () s
  let to_list s = map List.rev (fold (fun l x -> return (x :: l)) [] s)

  type ('r, 'i) pages =
    | Next of ('r, 'i) G.Page.t G.op * G.Page.sent
    | Finished

  (* The items of a paginated list, a page at a time, the next page
     fetched when the previous one is used up. *)
  let paged client op items : _ stream =
    let state = ref (Next (op, G.Page.none_sent)) and buffer = ref [] in
    let rec next () =
      match !buffer with
      | x :: rest ->
          buffer := rest;
          return (Some x)
      | [] -> (
          match !state with
          | Finished -> return None
          | Next (op, sent) ->
              let* p = R.run ~idempotent:true client op in
              guard @@ fun () ->
              (state :=
                 match G.Page.follow sent op p with
                 | Some (op, sent) -> Next (op, sent)
                 | None -> Finished);
              buffer := items p;
              next ())
    in
    next

  let page_size n = n

  let project client = function
    | Some p -> return p
    | None -> (
        let* p = R.default_project client in
        match p with
        | Some p -> return p
        | None ->
            R.fail
              (Invalid_argument
                 "Gcloud_storage: no project (none in the credentials): give \
                  ~project"))

  let span_seconds s = Int64.of_float (Float.round (Ptime.Span.to_float_s s))

  (* Buckets *)

  module Buckets = struct
    module B = V1.Buckets

    let create ?project:p ?location ?storage_class ?uniform_access
        ?soft_delete_retention ?versioning ?labels ?user_project client name =
      let* project = project client p in
      let body =
        V1.Bucket.make ~name ?location ?storage_class
          ?iam_configuration:
            (Option.map
               (fun enabled ->
                 V1.Bucket_iam_configuration.make
                   ~uniform_bucket_level_access:
                     (V1.Bucket_iam_configuration_uniform_bucket_level_access
                      .make ~enabled ())
                   ())
               uniform_access)
          ?soft_delete_policy:
            (Option.map
               (fun s ->
                 V1.Bucket_soft_delete_policy.make
                   ~retention_duration_seconds:(span_seconds s) ())
               soft_delete_retention)
          ?versioning:
            (Option.map
               (fun enabled -> V1.Bucket_versioning.make ~enabled ())
               versioning)
          ?labels:(Option.map string_map labels)
          ()
      in
      (* Google's rules count buckets.insert idempotent. *)
      map bucket_of_raw
        (R.run ~idempotent:true client
           (B.insert ~project ?user_project ~body ()))

    let get ?user_project client name =
      none_if_not_found (fun () ->
          map bucket_of_raw
            (R.run ~idempotent:true client
               (B.get ~bucket:name ?user_project ())))

    let exists ?user_project client name =
      map Option.is_some (get ?user_project client name)

    let list ?project:p ?prefix ?page_size:n ?user_project client =
      let pending = ref None in
      (* The project is looked up when the first item is asked for. *)
      fun () ->
        let* s =
          match !pending with
          | Some s -> return s
          | None ->
              let* project = project client p in
              let s =
                paged client
                  (B.list ~project ?prefix ?max_results:(page_size n)
                     ?user_project ())
                  (fun pg -> List.map bucket_of_raw pg.G.Page.items)
              in
              pending := Some s;
              return s
        in
        s ()

    let update ?labels ?versioning ?soft_delete_retention
        ?if_metageneration_match ?user_project client name =
      (* A merge patch: labels set or removed (None: null), the rest
         unchanged. *)
      let body =
        V1.Bucket.patch
          ?labels:(Option.map (fun l -> Some (string_map l)) labels)
          ?versioning:
            (Option.map
               (fun enabled ->
                 Some (V1.Bucket_versioning.patch ~enabled:(Some enabled) ()))
               versioning)
          ?soft_delete_policy:
            (Option.map
               (fun s ->
                 Some
                   (V1.Bucket_soft_delete_policy.patch
                      ~retention_duration_seconds:(Some (span_seconds s))
                      ()))
               soft_delete_retention)
          ()
      in
      map bucket_of_raw
        (R.run
           ~idempotent:(if_metageneration_match <> None)
           client
           (B.patch ~bucket:name ?if_metageneration_match ?user_project ~body ()))

    let delete_objects ?user_project client name =
      let objects =
        paged client
          (V1.Objects.list ~bucket:name ~versions:true ?user_project ())
          (fun p -> p.G.Page.items)
      in
      iter
        (fun (o : V1.Object.t) ->
          match (o.name, o.generation) with
          | Some object_, Some generation ->
              R.catch
                (fun () ->
                  R.run ~idempotent:true client
                    (V1.Objects.delete ~bucket:name ~object_ ~generation
                       ?user_project ()))
                (fun e -> if is_not_found e then return () else R.fail e)
          | _ -> return ())
        objects

    let delete ?(contents = false) ?if_metageneration_match ?user_project client
        name =
      let* () =
        if contents then delete_objects ?user_project client name else return ()
      in
      R.run ~idempotent:true client
        (B.delete ~bucket:name ?if_metageneration_match ?user_project ())
  end

  (* Objects *)

  let object_body ?content_type ?content_encoding ?content_disposition
      ?content_language ?cache_control ?metadata ?storage_class ?crc32c ~name ()
      =
    V1.Object.make ~name ?content_type ?content_encoding ?content_disposition
      ?content_language ?cache_control
      ?metadata:(Option.map string_map metadata)
      ?storage_class
      ?crc32c:(Option.map Gm.Crc32c.to_base64 crc32c)
      ()

  module Objects = struct
    module O = V1.Objects

    let rec read_all read b =
      let* x = read () in
      match x with
      | None -> return (Buffer.contents b)
      | Some s ->
          Buffer.add_string b s;
          read_all read b

    let rec put ?content_type ?content_encoding ?content_disposition
        ?content_language ?cache_control ?metadata ?storage_class ?kms_key_name
        ?crc32c ?if_generation_match ?if_generation_not_match
        ?if_metageneration_match ?if_metageneration_not_match
        ?(resumable_threshold = default_threshold) ?chunk_size ?progress
        ?user_project client ~bucket ~name data =
      guard @@ fun () ->
      valid_object ~what:"Objects.put" name;
      match data with
      | Stream { read; length = Some n }
        when n <= Int64.of_int resumable_threshold ->
          (* Read first, so that its CRC32C goes with it and the server
             refuses a mismatch, as for a string. *)
          let* s = read_all read (Buffer.create (Int64.to_int n)) in
          put ?content_type ?content_encoding ?content_disposition
            ?content_language ?cache_control ?metadata ?storage_class
            ?kms_key_name ?crc32c ?if_generation_match ?if_generation_not_match
            ?if_metageneration_match ?if_metageneration_not_match
            ~resumable_threshold ?chunk_size ?progress ?user_project client
            ~bucket ~name (String s)
      | String _ | Stream _ ->
          guard @@ fun () ->
          let crc32c =
            match (crc32c, data) with
            | Some c, _ -> Some c
            | None, String s -> Some (Gm.Crc32c.string s)
            | None, Stream _ -> None
          in
          let body =
            object_body ?content_type ?content_encoding ?content_disposition
              ?content_language ?cache_control ?metadata ?storage_class ?crc32c
              ~name ()
          in
          let upload =
            O.insert_media ~bucket ?if_generation_match ?if_generation_not_match
              ?if_metageneration_match ?if_metageneration_not_match
              ?kms_key_name ?user_project ~body ()
          in
          let threshold = Int64.of_int resumable_threshold in
          let protocol =
            match data with
            | String s when Int64.of_int (String.length s) <= threshold ->
                `Multipart
            | String _ | Stream _ -> `Resumable
          in
          map obj_of_raw
            (R.Media.upload ~protocol ?content_type ?chunk_size
               ~idempotent:(if_generation_match <> None)
               ?progress client upload data)

    let put_string ?content_type ?content_encoding ?content_disposition
        ?content_language ?cache_control ?metadata ?storage_class ?kms_key_name
        ?if_generation_match ?if_generation_not_match ?if_metageneration_match
        ?if_metageneration_not_match ?user_project client ~bucket ~name s =
      put ?content_type ?content_encoding ?content_disposition ?content_language
        ?cache_control ?metadata ?storage_class ?kms_key_name
        ?if_generation_match ?if_generation_not_match ?if_metageneration_match
        ?if_metageneration_not_match ?user_project client ~bucket ~name
        (String s)

    let download ?generation ?if_generation_match ?if_generation_not_match
        ?if_metageneration_match ?if_metageneration_not_match ?user_project
        ~bucket ~name () =
      valid_object ~what:"Objects.download" name;
      O.get_media ~bucket ~object_:name ?generation ?if_generation_match
        ?if_generation_not_match ?if_metageneration_match
        ?if_metageneration_not_match ?user_project ()

    let get_to ?range ?generation ?if_generation_match ?if_generation_not_match
        ?if_metageneration_match ?if_metageneration_not_match ?user_project
        client ~bucket ~name write =
      guard @@ fun () ->
      let d =
        download ?generation ?if_generation_match ?if_generation_not_match
          ?if_metageneration_match ?if_metageneration_not_match ?user_project
          ~bucket ~name ()
      in
      (* A 404 once the data flows (the generation gone, on a resumption)
         is a failure, not an absent object. *)
      let started = ref false in
      R.catch
        (fun () ->
          map Option.some
            (R.Media.download_to ?range
               ~on_head:(fun _ ->
                 started := true;
                 return ())
               client d write))
        (fun e ->
          if is_not_found e && not !started then return None else R.fail e)

    let get_string ?range ?generation ?if_generation_match
        ?if_generation_not_match ?if_metageneration_match
        ?if_metageneration_not_match ?user_project client ~bucket ~name =
      let b = Buffer.create 65536 in
      map
        (Option.map (fun _ -> Buffer.contents b))
        (get_to ?range ?generation ?if_generation_match ?if_generation_not_match
           ?if_metageneration_match ?if_metageneration_not_match ?user_project
           client ~bucket ~name (fun s ->
             Buffer.add_string b s;
             return ()))

    let stat ?generation ?if_generation_match ?if_metageneration_match
        ?user_project client ~bucket ~name =
      guard @@ fun () ->
      valid_object ~what:"Objects.stat" name;
      none_if_not_found (fun () ->
          map obj_of_raw
            (R.run ~idempotent:true client
               (O.get ~bucket ~object_:name ?generation ?if_generation_match
                  ?if_metageneration_match ?user_project ())))

    let exists ?generation ?user_project client ~bucket ~name =
      map Option.is_some (stat ?generation ?user_project client ~bucket ~name)

    let update ?content_type ?content_encoding ?content_disposition
        ?content_language ?cache_control ?metadata ?generation
        ?if_generation_match ?if_metageneration_match ?user_project client
        ~bucket ~name () =
      guard @@ fun () ->
      valid_object ~what:"Objects.update" name;
      (* A merge patch: "" removes a member (sent as null), a metadata key
         is set or removed, the rest is unchanged. *)
      let member = Option.map (function "" -> None | v -> Some v) in
      let body =
        V1.Object.patch ?content_type:(member content_type)
          ?content_encoding:(member content_encoding)
          ?content_disposition:(member content_disposition)
          ?content_language:(member content_language)
          ?cache_control:(member cache_control)
          ?metadata:(Option.map (fun l -> Some (string_map l)) metadata)
          ()
      in
      map obj_of_raw
        (R.run
           ~idempotent:(if_metageneration_match <> None)
           client
           (O.patch ~bucket ~object_:name ?generation ?if_generation_match
              ?if_metageneration_match ?user_project ~body ()))

    let delete ?generation ?if_generation_match ?if_metageneration_match
        ?user_project client ~bucket ~name =
      guard @@ fun () ->
      valid_object ~what:"Objects.delete" name;
      R.run
        ~idempotent:(generation <> None || if_generation_match <> None)
        client
        (O.delete ~bucket ~object_:name ?generation ?if_generation_match
           ?if_metageneration_match ?user_project ())

    let copy ?src_generation ?if_generation_match ?if_metageneration_match
        ?if_source_generation_match ?if_source_metageneration_match
        ?user_project client ~src_bucket ~src_name ~bucket ~name () =
      guard @@ fun () ->
      valid_object ~what:"Objects.copy" src_name;
      valid_object ~what:"Objects.copy" name;
      map obj_of_raw
        (R.run
           ~idempotent:(if_generation_match <> None)
           client
           (O.copy ~source_bucket:src_bucket ~source_object:src_name
              ~destination_bucket:bucket ~destination_object:name
              ?source_generation:src_generation ?if_generation_match
              ?if_metageneration_match ?if_source_generation_match
              ?if_source_metageneration_match ?user_project
              ~body:(V1.Object.make ()) ()))

    type rewrite_progress = {
      bytes_rewritten : int64;
      object_size : int64;
      token : string;
    }

    let rewrite ?storage_class ?kms_key_name ?content_type ?metadata
        ?src_generation ?if_generation_match ?if_metageneration_match
        ?if_source_generation_match ?if_source_metageneration_match
        ?max_bytes_per_call ?token ?progress ?user_project client ~src_bucket
        ~src_name ~bucket ~name () =
      let* () =
        guard @@ fun () ->
        valid_object ~what:"Objects.rewrite" src_name;
        valid_object ~what:"Objects.rewrite" name;
        return ()
      in
      let* body, src_generation =
        if storage_class = None && content_type = None && metadata = None then
          return (V1.Object.make (), src_generation)
        else
          (* A body replaces all of the source's metadata (checked live):
             send the source's, changed. *)
          let* (s : V1.Object.t) =
            R.run ~idempotent:true client
              (O.get ~bucket:src_bucket ~object_:src_name
                 ?generation:src_generation
                 ?if_generation_match:if_source_generation_match
                 ?if_metageneration_match:if_source_metageneration_match
                 ?user_project ())
          in
          let or_source v s = match v with Some _ -> v | None -> s in
          return
            ( V1.Object.make ?storage_class ?cache_control:s.cache_control
                ?content_disposition:s.content_disposition
                ?content_encoding:s.content_encoding
                ?content_language:s.content_language
                ?content_type:(or_source content_type s.content_type)
                ?custom_time:s.custom_time
                ?metadata:
                  (match metadata with
                  | Some m -> Some (string_map m)
                  | None -> s.metadata)
                (),
              or_source src_generation s.generation )
      in
      let rec loop token =
        let* (r : V1.Rewrite_response.t) =
          R.run
            ~idempotent:(if_generation_match <> None)
            client
            (O.rewrite ~source_bucket:src_bucket ~source_object:src_name
               ~destination_bucket:bucket ~destination_object:name
               ?destination_kms_key_name:kms_key_name ?if_generation_match
               ?if_metageneration_match ?if_source_generation_match
               ?if_source_metageneration_match
               ?max_bytes_rewritten_per_call:max_bytes_per_call
               ?rewrite_token:token ?source_generation:src_generation
               ?user_project ~body ())
        in
        match (r.done_, r.resource, r.rewrite_token) with
        | Some true, Some o, _ -> return (obj_of_raw o)
        | Some true, None, _ ->
            R.fail (unexpected "a finished rewrite without the object")
        | _, _, Some t when t <> "" ->
            Option.iter
              (fun f ->
                f
                  {
                    bytes_rewritten = int64 r.total_bytes_rewritten;
                    object_size = int64 r.object_size;
                    token = t;
                  })
              progress;
            loop (Some t)
        | _ -> R.fail (unexpected "an unfinished rewrite without a token")
      in
      loop token

    let compose ?content_type ?metadata ?if_generation_match
        ?if_metageneration_match ?user_project client ~bucket ~name sources =
      guard @@ fun () ->
      valid_object ~what:"Objects.compose" name;
      List.iter (fun (s, _) -> valid_object ~what:"Objects.compose" s) sources;
      let n = List.length sources in
      if n < 1 || n > 32 then
        invalid_arg "Gcloud_storage.Objects.compose: 1 to 32 sources";
      let body =
        V1.Compose_request.make
          ~destination:
            (V1.Object.make ?content_type
               ?metadata:(Option.map string_map metadata)
               ())
          ~source_objects:
            (List.map
               (fun (name, generation) ->
                 V1.Compose_request_source_objects_item.make ~name ?generation
                   ())
               sources)
          ()
      in
      map obj_of_raw
        (R.run
           ~idempotent:(if_generation_match <> None)
           client
           (O.compose ~destination_bucket:bucket ~destination_object:name
              ?if_generation_match ?if_metageneration_match ?user_project ~body
              ()))

    (* A page's objects and prefixes, in name order (pages follow each
       other in that order, both counted by maxResults). *)
    let entries (p : (V1.Objects_schema.t, V1.Object.t) G.Page.t) =
      let rec merge os ps =
        match (os, ps) with
        | [], ps -> List.map (fun p -> Prefix p) ps
        | os, [] -> List.map (fun o -> Object o) os
        | o :: os', p :: ps' ->
            if String.compare o.name p <= 0 then Object o :: merge os' ps
            else Prefix p :: merge os ps'
      in
      merge
        (List.map obj_of_raw p.items)
        (Option.value ~default:[] p.response.prefixes)

    let list ?prefix ?delimiter ?versions ?start_offset ?end_offset ?match_glob
        ?include_trailing_delimiter ?page_size:n ?user_project client ~bucket =
      paged client
        (O.list ~bucket ?delimiter ?end_offset ?include_trailing_delimiter
           ?match_glob ?max_results:(page_size n) ?prefix ?start_offset
           ?user_project ?versions ())
        entries
  end

  (* Resumable sessions *)

  module Uploads = struct
    type session = {
      media : V1.Object.t Gm.session;
      bucket : string;
      name : string;
      content_type : string;
      length : int64 option;
      crc32c : Gm.Crc32c.t option;
      user_project : string option;
    }

    let default_content_type = "application/octet-stream"

    let start ?(content_type = default_content_type) ?content_encoding
        ?content_disposition ?content_language ?cache_control ?metadata
        ?storage_class ?kms_key_name ?crc32c ?if_generation_match
        ?if_generation_not_match ?if_metageneration_match
        ?if_metageneration_not_match ?length ?user_project client ~bucket ~name
        () =
      guard @@ fun () ->
      valid_object ~what:"Resumable.start" name;
      let body =
        object_body ~content_type ?content_encoding ?content_disposition
          ?content_language ?cache_control ?metadata ?storage_class ?crc32c
          ~name ()
      in
      let upload =
        V1.Objects.insert_media ~bucket ?if_generation_match
          ?if_generation_not_match ?if_metageneration_match
          ?if_metageneration_not_match ?kms_key_name ?user_project ~body ()
      in
      map
        (fun media ->
          { media; bucket; name; content_type; length; crc32c; user_project })
        (R.Media.start ~content_type ?length client upload)

    (* The description: what rebuilds the session elsewhere. *)
    let v = 1

    let jsont =
      let open Jsont in
      Object.map ~kind:"Gcloud_storage.Uploads.session"
        (fun version uri bucket name content_type length crc32c user_project ->
          ( version,
            uri,
            bucket,
            name,
            content_type,
            length,
            crc32c,
            user_project ))
      |> Object.mem "v" int ~enc:(fun (v, _, _, _, _, _, _, _) -> v)
      |> Object.mem "uri" string ~enc:(fun (_, u, _, _, _, _, _, _) -> u)
      |> Object.mem "bucket" string ~enc:(fun (_, _, b, _, _, _, _, _) -> b)
      |> Object.mem "name" string ~enc:(fun (_, _, _, n, _, _, _, _) -> n)
      |> Object.mem "contentType" string ~enc:(fun (_, _, _, _, c, _, _, _) ->
          c)
      |> Object.opt_mem "length" G.int64_string
           ~enc:(fun (_, _, _, _, _, l, _, _) -> l)
      |> Object.opt_mem "crc32c" string ~enc:(fun (_, _, _, _, _, _, c, _) -> c)
      |> Object.opt_mem "userProject" string
           ~enc:(fun (_, _, _, _, _, _, _, u) -> u)
      |> Object.finish

    let to_string s =
      match
        Jsont_bytesrw.encode_string jsont
          ( v,
            Gm.session_uri s.media,
            s.bucket,
            s.name,
            s.content_type,
            s.length,
            Option.map Gm.Crc32c.to_base64 s.crc32c,
            s.user_project )
      with
      | Ok s -> s
      | Error e -> failwith e

    let of_string str =
      match Jsont_bytesrw.decode_string jsont str with
      | Error _ -> Error "not a Gcloud_storage upload session"
      | Ok (version, _, _, _, _, _, _, _) when version <> v ->
          Error (Printf.sprintf "an upload session of version %d" version)
      | Ok (_, uri, bucket, name, content_type, length, crc32c, user_project)
        -> (
          let crc32c' = Option.map Gm.Crc32c.of_base64 crc32c in
          match crc32c' with
          | Some None -> Error "an upload session with a malformed crc32c"
          | _ -> (
              let upload = V1.Objects.insert_media ~bucket ?user_project () in
              match Gm.session_of_uri ~content_type ?length upload uri with
              | media ->
                  Ok
                    {
                      media;
                      bucket;
                      name;
                      content_type;
                      length;
                      crc32c = Option.join crc32c';
                      user_project;
                    }
              | exception Invalid_argument m -> Error m))

    let check_crc s ~offset (o : obj) =
      match (s.crc32c, o.crc32c) with
      | Some want, Some got when offset <> 0L && not (Gm.Crc32c.equal want got)
        ->
          R.fail
            (unexpected
               (Printf.sprintf
                  "crc32c mismatch (upload): the object has %s, the session \
                   expected %s"
                  (Gm.Crc32c.to_base64 got) (Gm.Crc32c.to_base64 want)))
      | _ -> return o

    let send ?chunk_size ?(offset = 0L) ?progress client s data =
      let* o =
        map obj_of_raw
          (R.Media.send ?chunk_size ~offset ?progress client s.media data)
      in
      check_crc s ~offset o

    type status = Committed of int64 | Done of obj

    let status client s =
      map
        (function
          | Gm.Committed n -> Committed n | Gm.Done o -> Done (obj_of_raw o))
        (R.Media.status client s.media)

    let resume ?chunk_size ?progress client s from =
      let* st = status client s in
      match st with
      | Done o -> return o
      | Committed n ->
          Option.iter (fun f -> f n) progress;
          let* data = from n in
          send ?chunk_size ~offset:n ?progress client s data

    let cancel client s = R.Media.cancel client s.media
  end

  (* Signed URLs *)

  type signer = { email : string; sign : string -> string io }

  let key_signer ~signer_of_pem json =
    match Gcloud_auth.File.of_string json with
    | Error e -> Error e
    | Ok (Gcloud_auth.File.Service_account k) ->
        Result.map
          (fun f ->
            {
              email = k.client_email;
              sign =
                (fun s ->
                  match f s with
                  | Ok v -> return v
                  | Error e ->
                      R.fail (Failure ("Gcloud_storage.key_signer: " ^ e)));
            })
          (signer_of_pem k.private_key)
    | Ok f -> Error ("not a service-account key: " ^ Gcloud_auth.File.kind f)

  let iam_signer ?(delegates = []) client ~email =
    let module I = Gcloud_iamcredentials_v1 in
    {
      email;
      sign =
        (fun payload ->
          let* (r : I.Sign_blob_response.t) =
            R.run ~idempotent:true client
              (I.Projects.Service_accounts.sign_blob
                 ~name:("projects/-/serviceAccounts/" ^ email)
                 ~body:(I.Sign_blob_request.make ~delegates ~payload ())
                 ())
          in
          (* The codec takes a malformed or absent signedBlob as "". *)
          if r.signed_blob = "" then
            R.fail (unexpected "signBlob answered no signature")
          else return r.signed_blob);
    }

  let signed_url ?meth ?(expires = 900) ?headers ?query ?style ?scheme ?host
      ?now client signer ~bucket ?name () =
    let* p =
      guard @@ fun () ->
      let now =
        match now with
        | Some t -> t
        | None -> (
            match Ptime.of_float_s (R.now client) with
            | Some t -> t
            | None -> invalid_arg "Gcloud_storage.signed_url: the clock")
      in
      return
        (Signed_url.prepare ?meth ?scheme ?host ?style ?headers ?query
           ~email:signer.email ~now ~expires ~bucket ?name ())
    in
    let* signature = signer.sign p.string_to_sign in
    return (Signed_url.finish p ~signature)
end

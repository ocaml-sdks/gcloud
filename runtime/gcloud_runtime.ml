(* Google's APIs on top of Openapi_runtime: credentials, errors, and the
   API the runners are instantiated with ([Api]). The runners' errors keep
   the body, which is decoded here. *)

include Openapi_runtime

type auth = Anonymous | Api_key of string | Bearer of string

(* "%%VERSION_NUM%%" is replaced by dune subst in releases. *)
let version =
  let v = "%%VERSION_NUM%%" in
  if String.length v >= 2 && String.sub v 0 2 = "%%" then "dev" else v

let user_agent =
  Printf.sprintf "gcloud-ocaml/%s (OCaml %s)" version Sys.ocaml_version

let authorize auth (op : _ op) =
  match auth with
  | Api_key k -> { op with query = op.query @ [ ("key", k) ] }
  | Anonymous | Bearer _ -> op

let runner_auth ?quota_project auth =
  let quota =
    match quota_project with
    | Some p -> [ ("x-goog-user-project", p) ]
    | None -> []
  in
  match (auth, quota) with
  | Bearer t, [] -> Openapi_runner.Token t
  | Bearer t, q -> Openapi_runner.Headers (("Authorization", "Bearer " ^ t) :: q)
  | (Anonymous | Api_key _), q -> Openapi_runner.Headers q

(* Credentials and the quota project: sent to session URIs and with
   ~credentials:false if they were client headers, unchecked for plain http,
   and replaced by a provider's but not by static credentials. *)
let client_headers ~what headers =
  List.iter
    (fun (k, _) ->
      match String.lowercase_ascii k with
      | ("authorization" | "x-goog-api-key" | "x-goog-user-project") as k ->
          invalid_arg
            (Printf.sprintf
               "%s: %s is not a client header (credentials and quota project \
                are the client's own)"
               what k)
      | _ -> ())
    headers

let with_headers headers (op : _ op) =
  let names = List.map (fun (k, _) -> String.lowercase_ascii k) headers in
  {
    op with
    headers =
      List.filter
        (fun (k, _) -> not (List.mem (String.lowercase_ascii k) names))
        op.headers
      @ headers;
  }

let with_fields mask (op : _ op) =
  { op with query = List.remove_assoc "fields" op.query @ [ ("fields", mask) ] }

(* The members a field mask names at its top level (outside parentheses). *)
let mask_top_level mask =
  let items = ref [] and b = Buffer.create 16 and depth = ref 0 in
  let flush () =
    items := String.trim (Buffer.contents b) :: !items;
    Buffer.clear b
  in
  String.iter
    (fun c ->
      match c with
      | ',' when !depth = 0 -> flush ()
      | '(' ->
          incr depth;
          Buffer.add_char b c
      | ')' ->
          decr depth;
          Buffer.add_char b c
      | c -> Buffer.add_char b c)
    mask;
  flush ();
  List.rev !items

(* Members sent as null: merge-patch APIs (Storage, Compute, BigQuery)
   remove a member, or a map's entry, sent null, which the generated
   records cannot say. *)
let with_nulls paths (op : _ op) =
  let fail fmt =
    Printf.ksprintf invalid_arg ("Gcloud_runtime.with_nulls: " ^^ fmt)
  in
  let json =
    match op.body with
    | Some (Json_body (c, v)) -> (
        match Tagged.protect (fun () -> Jsont.Json.encode' c v) with
        | Ok j -> j
        | Error e -> fail "%s" (json_error e))
    | None -> fail "the request has no body"
    | Some _ -> fail "the request body is not JSON"
  in
  let rec set full path j =
    let name = String.concat "." full in
    match (path, j) with
    | [], _ -> fail "an empty path"
    | k :: rest, Jsont.Object (ms, meta) ->
        let here =
          List.find_map (fun ((n, _), v) -> if n = k then Some v else None) ms
        in
        let others = List.filter (fun ((n, _), _) -> n <> k) ms in
        let v =
          match (rest, here) with
          | [], (None | Some (Jsont.Null _)) -> Jsont.Json.null ()
          | [], Some _ -> fail "%s is set in the body, and sent as null" name
          | _, (None | Some (Jsont.Null _)) ->
              set full rest (Jsont.Json.object' [])
          | _, Some (Jsont.Object _ as o) -> set full rest o
          | _, Some _ -> fail "%s: %s is not an object in the body" name k
        in
        Jsont.Object (others @ [ (Jsont.Json.name k, v) ], meta)
    | _ :: _, _ -> fail "%s: the request body is not an object" name
  in
  let json = List.fold_left (fun j p -> set p p j) json paths in
  { op with body = Some (Json_body (Jsont.json, json)) }

(* URLs *)

type url = {
  scheme : string;
  host : string;
  port : int option;
  target : string;
}

let parse_url u =
  match String.index_opt u ':' with
  | Some i when i + 2 < String.length u && String.sub u i 3 = "://" -> (
      let scheme = String.lowercase_ascii (String.sub u 0 i) in
      let rest = String.sub u (i + 3) (String.length u - i - 3) in
      let cut =
        List.fold_left
          (fun acc c ->
            match String.index_opt rest c with
            | Some j -> min acc j
            | None -> acc)
          (String.length rest) [ '/'; '?'; '#' ]
      in
      let authority = String.sub rest 0 cut in
      let target = String.sub rest cut (String.length rest - cut) in
      (* Fragments are not sent. *)
      let target =
        match String.index_opt target '#' with
        | Some j -> String.sub target 0 j
        | None -> target
      in
      let target =
        if target = "" || target.[0] = '?' then "/" ^ target else target
      in
      (* The port follows the last colon, unless an IPv6 address's. *)
      let host, port =
        match String.rindex_opt authority ':' with
        | Some j when not (String.contains_from authority j ']') -> (
            let p =
              String.sub authority (j + 1) (String.length authority - j - 1)
            in
            ( String.sub authority 0 j,
              match int_of_string_opt p with
              | Some n
                when p <> ""
                     && String.for_all (fun c -> c >= '0' && c <= '9') p
                     && n < 65536 ->
                  `Port n
              | _ -> `Bad ))
        | _ -> (authority, `Default)
      in
      let host = String.lowercase_ascii host in
      let valid c =
        match c with
        | 'a' .. 'z' | '0' .. '9' | '-' | '.' | '_' | '[' | ']' | ':' -> true
        | _ -> false
      in
      match port with
      | (`Port _ | `Default)
        when (scheme = "http" || scheme = "https")
             && host <> "" && String.for_all valid host ->
          Some
            {
              scheme;
              host;
              port = (match port with `Port n -> Some n | _ -> None);
              target;
            }
      | _ -> None)
  | _ -> None

let url_origin u =
  Printf.sprintf "%s://%s%s" u.scheme u.host
    (match u.port with Some p -> ":" ^ string_of_int p | None -> "")

let is_loopback host =
  host = "localhost" || host = "[::1]"
  || String.ends_with ~suffix:".localhost" host
  ||
  match String.split_on_char '.' host with
  | [ "127"; _; _; _ ] as l ->
      List.for_all
        (fun s ->
          s <> ""
          && String.for_all (fun c -> c >= '0' && c <= '9') s
          && int_of_string s < 256)
        l
  | _ -> false

let plain_http_host ?base_url (op : _ op) =
  match request_base_url ?override:base_url ~default:None op with
  | Some b -> (
      match parse_url b with
      | Some u when u.scheme = "http" && not (is_loopback u.host) -> Some u.host
      | _ -> None)
  | None -> None

let check_plain_http ~what ~allow ?base_url op =
  if not allow then
    match plain_http_host ?base_url op with
    | Some h ->
        invalid_arg
          (Printf.sprintf
             "%s: credentials would go to %s over plain http (use an anonymous \
              client, or ~allow_http:true)"
             what h)
    | None -> ()

(* Endpoints: an API's root URL and the regional and locational endpoints
   its Discovery document lists, registered by the generated library when
   its operations' modules are initialised, so that runners find them from
   an operation's base URL (its root URL). *)
module Endpoint = struct
  type kind = Regional | Locational
  type t = { location : string; url : string; kind : kind }

  type api = {
    root_url : string;
    mtls_root_url : string option;
    by_name : bool;
    endpoints : t list;
  }

  let registry : (string, api) Hashtbl.t = Hashtbl.create 16

  (* A mutex on OCaml 5, none on OCaml 4.14 (where the registry is written
     when the generated libraries are initialised, before any thread). *)
  let lock = Openapi_runtime.lock ()
  let locked f = Openapi_runtime.locked lock f

  (* Versions of one API share a root URL: their endpoints are merged. *)
  let register a =
    locked (fun () ->
        match Hashtbl.find_opt registry a.root_url with
        | None -> Hashtbl.replace registry a.root_url a
        | Some old ->
            Hashtbl.replace registry a.root_url
              {
                old with
                by_name = old.by_name || a.by_name;
                endpoints =
                  old.endpoints
                  @ List.filter
                      (fun e -> not (List.mem e old.endpoints))
                      a.endpoints;
              })

  let api ~root_url ?mtls_root_url ?(by_name = false) endpoints =
    let a = { root_url; mtls_root_url; by_name; endpoints } in
    register a;
    a

  let root_url a = a.root_url
  let mtls_root_url a = a.mtls_root_url
  let by_name a = a.by_name
  let endpoints a = a.endpoints
  let find root = locked (fun () -> Hashtbl.find_opt registry root)

  let locations ?kind a =
    List.sort_uniq compare
      (List.filter_map
         (fun e ->
           match kind with
           | Some k when k <> e.kind -> None
           | _ -> Some e.location)
         a.endpoints)

  (* The service's own label (secretmanager), from the root URL's host. *)
  let service a =
    match parse_url a.root_url with
    | Some u -> List.hd (String.split_on_char '.' u.host)
    | None -> ""

  (* Of several endpoints for one location and kind (Datastore's batch-,
     Vertex AI's -preprod), the service's own: S.L.rep.* or L-S.*. *)
  let url ?(kind = Regional) a location =
    let candidates =
      List.filter (fun e -> e.location = location && e.kind = kind) a.endpoints
    in
    let own e =
      let s = service a in
      match parse_url e.url with
      | Some u ->
          String.starts_with ~prefix:(s ^ "." ^ location ^ ".") u.host
          || String.starts_with ~prefix:(location ^ "-" ^ s ^ ".") u.host
      | None -> false
    in
    match List.find_opt own candidates with
    | Some e -> Some e.url
    | None -> Option.map (fun e -> e.url) (List.nth_opt candidates 0)

  let kind_name = function Regional -> "regional" | Locational -> "locational"

  let no_endpoint ~what ~kind a location =
    invalid_arg
      (Printf.sprintf "%s: %s lists no %s endpoint for %s%s" what a.root_url
         (kind_name kind) location
         (match locations ~kind a with
         | [] -> ""
         | l -> " (it has: " ^ String.concat ", " l ^ ")"))

  let at ?(kind = Regional) location (op : _ op) =
    let what = "Gcloud_runtime.Endpoint.at" in
    match Option.bind op.base_url find with
    | None ->
        invalid_arg
          (Printf.sprintf "%s: %s is not an API's root URL" what
             (Option.value ~default:"no base URL" op.base_url))
    | Some a -> (
        match url ~kind a location with
        | Some u -> { op with base_url = Some u }
        | None -> no_endpoint ~what ~kind a location)

  (* The location of a resource name in a path: the segment after the
     first "locations" (not global, not "-"). *)
  let location_of_path path =
    let rec go = function
      | "locations" :: l :: _ when l <> "" && l <> "global" && l <> "-" ->
          Some l
      | _ :: rest -> go rest
      | [] -> None
    in
    go (String.split_on_char '/' path)

  (* A region's name (europe-west1, us-central1, northamerica-northeast2):
     letters, a hyphen, letters, a number. Not a zone (us-central1-a), a
     multi-region (eu) or anything else. *)
  let region_name l =
    let n = String.length l in
    let is_letter c = c >= 'a' && c <= 'z'
    and is_digit c = c >= '0' && c <= '9' in
    let rec span p j = if j < n && p l.[j] then span p (j + 1) else j in
    let a = span is_letter 0 in
    a > 0 && a < n
    && l.[a] = '-'
    &&
    let b = span is_letter (a + 1) in
    b > a + 1 && b < n && l.[b] <> '0' && span is_digit b = n

  (* L-S.googleapis.com for a region the API does not list, if every
     locational endpoint it lists has that form (Vertex AI: Google opens
     regions more often than the snapshot is updated). *)
  let locational_pattern a l =
    match parse_url a.root_url with
    | None -> None
    | Some root ->
        let follows e =
          e.kind <> Locational
          ||
          match parse_url e.url with
          | Some u -> u.host = e.location ^ "-" ^ root.host
          | None -> false
        in
        if
          region_name l
          && List.exists (fun e -> e.kind = Locational) a.endpoints
          && List.for_all follows a.endpoints
        then Some (url_origin { root with host = l ^ "-" ^ root.host } ^ "/")
        else None

  let resolve ?location (op : _ op) =
    match Option.bind op.base_url find with
    | None -> op (* not an API's root: another endpoint, a session URI *)
    | Some a -> (
        if a.by_name then
          (* Its global resources are on the global endpoint only (Secret
             Manager: live), whatever the client's location. *)
          match location_of_path op.path with
          | None -> op
          | Some l -> (
              (* Its regional resources are on their regional endpoint
                 only: the global one would answer an error. Else on its
                 locational one: Vertex AI lists regional endpoints for
                 its multi-regions only (eu, us) and
                 L-aiplatform.googleapis.com for its regions (its
                 eu-aiplatform.googleapis.com answers 404: the regional
                 one first; dev/notes/services-vertexai.md). *)
              match url ~kind:Regional a l with
              | Some u -> { op with base_url = Some u }
              | None -> (
                  match url ~kind:Locational a l with
                  | Some u -> { op with base_url = Some u }
                  | None when locations ~kind:Locational a = [] ->
                      no_endpoint ~what:"the resource name's location"
                        ~kind:Regional a l
                  | None when locational_pattern a l <> None ->
                      { op with base_url = locational_pattern a l }
                  | None ->
                      invalid_arg
                        (Printf.sprintf
                           "the resource name's location: %s lists no regional \
                            or locational endpoint for %s"
                           a.root_url l)))
        else
          match location with
          | None -> op
          | Some _ when locations ~kind:Regional a = [] ->
              (* No regional endpoint at all (IAM Credentials, STS's
                 global... ): nothing to choose; a Storage client in a
                 location signs URLs through IAM Credentials, whose
                 endpoint is global. *)
              op
          | Some l -> (
              match url ~kind:Regional a l with
              | Some u -> { op with base_url = Some u }
              | None ->
                  no_endpoint ~what:"the client's ~location" ~kind:Regional a l)
        )

  let default_universe = "googleapis.com"

  (* Spliced into host names: a DNS name, nothing that could end the host. *)
  let check_universe u =
    let label l =
      let n = String.length l in
      n >= 1 && n <= 63
      && String.for_all
           (function
             | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '-' -> true | _ -> false)
           l
      && l.[0] <> '-'
      && l.[n - 1] <> '-'
    in
    let labels = String.split_on_char '.' u in
    if
      String.length u > 253
      || List.length labels < 2
      || not (List.for_all label labels)
    then
      invalid_arg
        (Printf.sprintf
           "a universe domain is a host name (labels of letters, digits and \
            -): %S"
           u);
    u

  let in_universe universe u =
    if universe = default_universe then u
    else
      let universe = check_universe universe in
      match parse_url u with
      | Some p when String.ends_with ~suffix:("." ^ default_universe) p.host ->
          let host =
            String.sub p.host 0
              (String.length p.host - String.length default_universe)
            ^ universe
          in
          url_origin { p with host } ^ p.target
      | _ -> u

  let universe universe (op : _ op) =
    if universe = default_universe then op
    else { op with base_url = Option.map (in_universe universe) op.base_url }
end

(* Formats (PLAN 6.7): date-time and date are Openapi_runtime's;
   google-duration and google-fieldmask, protobuf's JSON mapping of
   Duration and FieldMask, are here. *)

(* uint32 parameters as ints: checked when the request is made. *)
let uint32_int_to_string i =
  match Uint32.of_int i with
  | Some v -> Uint32.to_string v
  | None ->
      invalid_arg
        (Printf.sprintf "%d is not a uint32 parameter (0 to 4294967295)" i)

let uint32_int =
  Jsont.map ~kind:"uint32"
    ~dec:(fun v ->
      let v = Uint32.to_int64 v in
      if Int64.compare v (Int64.of_int max_int) > 0 then
        Jsont.Error.msgf Jsont.Meta.none "%Ld is beyond an int here" v
      else Int64.to_int v)
    ~enc:(fun i ->
      match Uint32.of_int i with
      | Some v -> v
      | None -> Jsont.Error.msgf Jsont.Meta.none "%d is not a uint32" i)
    Uint32.jsont

(* A Duration: seconds with up to 9 fractional digits and the suffix s,
   negative or not ("-3.5s"), within protobuf's range (10,000 years). *)
let max_duration_s = 315_576_000_000L
let ps_per_s = 1_000_000_000_000L

let duration_of_string s =
  let fail () =
    Stdlib.Error
      (Printf.sprintf "%S is not a duration (seconds, as \"3.5s\")" s)
  in
  let n = String.length s in
  let digits t = t <> "" && String.for_all (fun c -> c >= '0' && c <= '9') t in
  if n < 2 || s.[n - 1] <> 's' then fail ()
  else
    let body = String.sub s 0 (n - 1) in
    let neg = body <> "" && body.[0] = '-' in
    let body =
      if neg then String.sub body 1 (String.length body - 1) else body
    in
    let whole, frac =
      match String.index_opt body '.' with
      | Some i ->
          ( String.sub body 0 i,
            String.sub body (i + 1) (String.length body - i - 1) )
      | None -> (body, "")
    in
    if
      (not (digits whole))
      || String.length whole > 12
      || (frac <> "" && not (digits frac))
      || String.length frac > 9
      || (String.contains body '.' && frac = "")
    then fail ()
    else
      let secs = Int64.of_string whole in
      let nanos =
        if frac = "" then 0
        else
          int_of_string frac
          * int_of_string ("1" ^ String.make (9 - String.length frac) '0')
      in
      if
        Int64.compare secs max_duration_s > 0
        || (secs = max_duration_s && nanos > 0)
      then fail ()
      else
        let d = Int64.to_int (Int64.div secs 86400L)
        and ps =
          Int64.add
            (Int64.mul (Int64.rem secs 86400L) ps_per_s)
            (Int64.mul (Int64.of_int nanos) 1000L)
        in
        match Ptime.Span.of_d_ps (d, ps) with
        | Some span -> Ok (if neg then Ptime.Span.neg span else span)
        | None -> fail ()

(* As protobuf writes it: 0, 3, 6 or 9 fractional digits (finer than a
   nanosecond is truncated). *)
let duration_to_string span =
  let neg = Ptime.Span.compare span Ptime.Span.zero < 0 in
  let d, ps = Ptime.Span.to_d_ps (if neg then Ptime.Span.neg span else span) in
  let secs =
    Int64.add (Int64.mul (Int64.of_int d) 86400L) (Int64.div ps ps_per_s)
  in
  let nanos = Int64.to_int (Int64.div (Int64.rem ps ps_per_s) 1000L) in
  let frac =
    if nanos = 0 then ""
    else if nanos mod 1_000_000 = 0 then
      Printf.sprintf ".%03d" (nanos / 1_000_000)
    else if nanos mod 1000 = 0 then Printf.sprintf ".%06d" (nanos / 1000)
    else Printf.sprintf ".%09d" nanos
  in
  Printf.sprintf "%s%Ld%ss" (if neg then "-" else "") secs frac

(* A FieldMask: paths separated by commas ("name,labels.env"); an empty
   string is no path. *)
let field_mask_of_string s =
  if s = "" then Ok []
  else
    let paths = String.split_on_char ',' s in
    if
      List.exists
        (fun p ->
          p = ""
          || String.exists
               (function ' ' | '\t' | '\n' | '\r' -> true | _ -> false)
               p)
        paths
    then
      Stdlib.Error
        (Printf.sprintf "%S is not a field mask (paths separated by commas)" s)
    else Ok paths

let field_mask_to_string = String.concat ","

let of_string ~kind ~enc of_string =
  Jsont.map ~kind
    ~dec:(fun s ->
      match of_string s with
      | Ok v -> v
      | Stdlib.Error e -> Jsont.Error.msg Jsont.Meta.none e)
    ~enc Jsont.string

let duration =
  of_string ~kind:"google-duration" ~enc:duration_to_string duration_of_string

let field_mask =
  of_string ~kind:"google-fieldmask" ~enc:field_mask_to_string
    field_mask_of_string

(* The URL-safe alphabet (RFC 4648 section 5), padded, for members
   documented as base64url (Gmail's raw, Admin's photoData); read as
   Openapi_runtime.base64 reads, in either alphabet. *)
let base64url_encode s =
  String.map
    (function '+' -> '-' | '/' -> '_' | c -> c)
    (Openapi_runtime.base64_encode s)

let base64url =
  of_string ~kind:"base64url" ~enc:base64url_encode (fun s ->
      Result.map_error json_error
        (Jsont.Json.decode' Openapi_runtime.base64 (Jsont.Json.string s)))

(* proto3 JSON's float and double (protobuf.dev, "ProtoJSON Format"): a
   number, or the strings "NaN", "Infinity", "-Infinity"; a number in a
   string is accepted too. Jsont.number writes a non-finite float as null. *)
let double_to_string f =
  if Float.is_nan f then "NaN"
  else if f = Float.infinity then "Infinity"
  else if f = Float.neg_infinity then "-Infinity"
  else Openapi_runtime.Query.float f

let double_of_string s =
  match s with
  | "NaN" -> Ok Float.nan
  | "Infinity" -> Ok Float.infinity
  | "-Infinity" -> Ok Float.neg_infinity
  | _ -> (
      let decimal =
        s <> ""
        && String.for_all
             (function
               | '0' .. '9' | '-' | '+' | '.' | 'e' | 'E' -> true | _ -> false)
             s
      in
      match if decimal then float_of_string_opt s else None with
      | Some f when Float.is_finite f -> Ok f
      | Some _ ->
          Stdlib.Error (Printf.sprintf "%S is out of the range of doubles" s)
      | None ->
          Stdlib.Error
            (Printf.sprintf
               "%S is not a double (a number, NaN, Infinity or -Infinity)" s))

let double_string =
  of_string ~kind:"double" ~enc:double_to_string double_of_string

(* A decimal beyond the range of doubles is refused, as protobuf-java's
   JsonFormat (parseDouble) refuses it, as a number or a string; below it,
   it reads as 0 or a subnormal, as there and in Python's json_format. *)
let finite_number =
  Jsont.map ~kind:"double"
    ~dec:(fun f ->
      if Float.is_finite f then f
      else
        Jsont.Error.msg Jsont.Meta.none "a number out of the range of doubles")
    ~enc:Fun.id Jsont.number

let double =
  Jsont.any ~kind:"double" ~dec_null:Jsont.number ~dec_number:finite_number
    ~dec_string:double_string
    ~enc:(fun f -> if Float.is_finite f then Jsont.number else double_string)
    ()

type error_item = {
  domain : string option;
  reason : string option;
  message : string option;
  location : string option;
  location_type : string option;
}

type api_error = {
  code : int;
  message : string;
  status : string option;
  details : Jsont.json list;
  errors : error_item list;
}

let opt name get map = Jsont.Object.opt_mem name Jsont.string ~enc:get map

let error_item_jsont =
  Jsont.Object.map ~kind:"error item"
    (fun domain reason message location location_type ->
      { domain; reason; message; location; location_type })
  |> opt "domain" (fun i -> i.domain)
  |> opt "reason" (fun i -> i.reason)
  |> opt "message" (fun (i : error_item) -> i.message)
  |> opt "location" (fun i -> i.location)
  |> opt "locationType" (fun i -> i.location_type)
  |> Jsont.Object.skip_unknown |> Jsont.Object.finish

let status_jsont =
  Jsont.Object.map ~kind:"error" (fun code message status details errors ->
      { code; message; status; details; errors })
  |> Jsont.Object.mem "code" Jsont.int ~dec_absent:0 ~enc:(fun e -> e.code)
  |> Jsont.Object.mem "message" Jsont.string ~dec_absent:"" ~enc:(fun e ->
      e.message)
  |> opt "status" (fun e -> e.status)
  |> Jsont.Object.mem "details" (Jsont.list Jsont.json) ~dec_absent:[]
       ~enc_omit:(( = ) []) ~enc:(fun e -> e.details)
  |> Jsont.Object.mem "errors" (Jsont.list error_item_jsont)
       ~dec_absent:[] ~enc_omit:(( = ) []) ~enc:(fun e -> e.errors)
  |> Jsont.Object.skip_unknown |> Jsont.Object.finish

let api_error_jsont =
  Jsont.Object.map ~kind:"error response" Fun.id
  |> Jsont.Object.mem "error" status_jsont ~enc:Fun.id
  |> Jsont.Object.skip_unknown |> Jsont.Object.finish

(* An error body: the object, or, from a server-streaming method (whose
   answer is a JSON array: Firestore's runQuery), an array whose first
   element is it. *)
let decode_error_body body =
  match decode_json api_error_jsont body with
  | Ok _ as ok -> ok
  | Error _ as e -> (
      match decode_json (Jsont.list Jsont.json) body with
      | Ok (j :: _) -> (
          match Jsont.Json.decode api_error_jsont j with
          | Ok a -> Ok a
          | Error _ -> e)
      | _ -> e)

let error_reason e =
  let mem k = function
    | Jsont.Object (m, _) ->
        List.find_map (fun ((n, _), v) -> if n = k then Some v else None) m
    | _ -> None
  in
  let info =
    List.find_map
      (fun d ->
        match (mem "@type" d, mem "reason" d) with
        | Some (Jsont.String (t, _)), Some (Jsont.String (r, _))
          when String.ends_with ~suffix:"google.rpc.ErrorInfo" t ->
            Some r
        | _ -> None)
      e.details
  in
  match info with
  | Some _ -> info
  | None -> List.find_map (fun (i : error_item) -> i.reason) e.errors

type auth_error =
  | No_credentials of string
  | Invalid_credentials of string
  | Unsupported of string
  | Refused of {
      url : string;
      status : int;
      error : string option;
      message : string;
    }
  | Unreachable of { url : string; message : string }

(* Discovery's standard query parameters include [oauth_token], an access
   token as [access_token] is. *)
let log_redact = Openapi_runner.Log.default_redact @ [ "oauth_token" ]
let redact_url = Openapi_runner.Log.redact_url log_redact

let pp_auth_error ppf = function
  | No_credentials m -> Format.fprintf ppf "no credentials: %s" m
  | Invalid_credentials m -> Format.fprintf ppf "invalid credentials: %s" m
  | Unsupported m -> Format.fprintf ppf "unsupported credentials: %s" m
  | Refused { url; status; error; message } ->
      Format.fprintf ppf "%s: HTTP %d%s%s" (redact_url url) status
        (match error with Some e -> " " ^ e | None -> "")
        (if message = "" then "" else ": " ^ message)
  | Unreachable { url; message } ->
      Format.fprintf ppf "%s: %s" (redact_url url) message

(* Members of JSON values read leniently: error details, operations. *)
module J = struct
  let mem k = function
    | Jsont.Object (ms, _) ->
        List.find_map (fun ((n, _), v) -> if n = k then Some v else None) ms
    | _ -> None

  let str k j =
    match mem k j with Some (Jsont.String (s, _)) -> Some s | _ -> None

  let str0 k j = Option.value ~default:"" (str k j)
  let list k j = match mem k j with Some (Jsont.Array (l, _)) -> l | _ -> []
  let bool k j = match mem k j with Some (Jsont.Bool (b, _)) -> b | _ -> false

  let int64 k j =
    match mem k j with
    | Some (Jsont.Number (f, _)) when Float.is_integer f ->
        Some (Int64.of_float f)
    | Some (Jsont.String (s, _)) -> Int64.of_string_opt s
    | _ -> None

  let int k j = Option.map Int64.to_int (int64 k j)

  let strings k j =
    List.filter_map
      (function Jsont.String (s, _) -> Some s | _ -> None)
      (list k j)

  let map k j =
    match mem k j with
    | Some (Jsont.Object (ms, _)) ->
        List.filter_map
          (fun ((n, _), v) ->
            match v with Jsont.String (s, _) -> Some (n, s) | _ -> None)
          ms
    | _ -> []

  let set k v = function
    | Jsont.Object (ms, meta) ->
        Jsont.Object
          ( List.filter (fun ((n, _), _) -> n <> k) ms
            @ [ (Jsont.Json.name k, v) ],
            meta )
    | j -> j

  let to_string j =
    match Jsont_bytesrw.encode_string' Jsont.json j with
    | Ok s -> s
    | Error e -> json_error e
end

(* A google.protobuf.Duration in JSON ("1.5s"), in seconds. *)
let duration_seconds = function
  | Jsont.String (s, _) ->
      let s = String.trim s in
      let n = String.length s in
      if n >= 2 && s.[n - 1] = 's' then
        match float_of_string_opt (String.sub s 0 (n - 1)) with
        | Some d when Float.is_finite d && d >= 0. -> Some d
        | _ -> None
      else None
  | Jsont.Object _ as j ->
      (* The proto form, which some APIs write. *)
      let s = Option.value ~default:0L (J.int64 "seconds" j)
      and ns = Option.value ~default:0L (J.int64 "nanos" j) in
      let d = Int64.to_float s +. (Int64.to_float ns /. 1e9) in
      if d >= 0. then Some d else None
  | _ -> None

module Details = struct
  type error_info = {
    reason : string;
    domain : string;
    metadata : (string * string) list;
  }

  type quota_violation = {
    subject : string;
    description : string;
    api_service : string;
    quota_metric : string;
    quota_id : string;
    quota_dimensions : (string * string) list;
    quota_value : int64 option;
    future_quota_value : int64 option;
  }

  type localized_message = { locale : string; message : string }

  type field_violation = {
    field : string;
    description : string;
    reason : string;
    localized_message : localized_message option;
  }

  type precondition_violation = {
    type_ : string;
    subject : string;
    description : string;
  }

  type link = { description : string; url : string }

  type resource_info = {
    resource_type : string;
    resource_name : string;
    owner : string;
    description : string;
  }

  type request_info = { request_id : string; serving_data : string }
  type debug_info = { stack_entries : string list; detail : string }

  type t =
    | Error_info of error_info
    | Retry_info of float
    | Quota_failure of quota_violation list
    | Bad_request of field_violation list
    | Precondition_failure of precondition_violation list
    | Help of link list
    | Localized_message of localized_message
    | Resource_info of resource_info
    | Request_info of request_info
    | Debug_info of debug_info
    | Other of Jsont.json

  (* type.googleapis.com/google.rpc.ErrorInfo: google.rpc.ErrorInfo *)
  let type_name j =
    match J.str "@type" j with
    | Some t -> (
        match String.rindex_opt t '/' with
        | Some i -> String.sub t (i + 1) (String.length t - i - 1)
        | None -> t)
    | None -> ""

  let localized j : localized_message =
    { locale = J.str0 "locale" j; message = J.str0 "message" j }

  let decode j =
    let s = J.str0 in
    match type_name j with
    | "google.rpc.ErrorInfo" ->
        Error_info
          {
            reason = s "reason" j;
            domain = s "domain" j;
            metadata = J.map "metadata" j;
          }
    | "google.rpc.RetryInfo" -> (
        match Option.bind (J.mem "retryDelay" j) duration_seconds with
        | Some d -> Retry_info d
        | None -> Other j)
    | "google.rpc.QuotaFailure" ->
        Quota_failure
          (List.map
             (fun v ->
               {
                 subject = s "subject" v;
                 description = s "description" v;
                 api_service = s "apiService" v;
                 quota_metric = s "quotaMetric" v;
                 quota_id = s "quotaId" v;
                 quota_dimensions = J.map "quotaDimensions" v;
                 quota_value = J.int64 "quotaValue" v;
                 future_quota_value = J.int64 "futureQuotaValue" v;
               })
             (J.list "violations" j))
    | "google.rpc.BadRequest" ->
        Bad_request
          (List.map
             (fun v ->
               {
                 field = s "field" v;
                 description = s "description" v;
                 reason = s "reason" v;
                 localized_message =
                   Option.map localized (J.mem "localizedMessage" v);
               })
             (J.list "fieldViolations" j))
    | "google.rpc.PreconditionFailure" ->
        Precondition_failure
          (List.map
             (fun v : precondition_violation ->
               {
                 type_ = s "type" v;
                 subject = s "subject" v;
                 description = s "description" v;
               })
             (J.list "violations" j))
    | "google.rpc.Help" ->
        Help
          (List.map
             (fun l : link ->
               { description = s "description" l; url = s "url" l })
             (J.list "links" j))
    | "google.rpc.LocalizedMessage" -> Localized_message (localized j)
    | "google.rpc.ResourceInfo" ->
        Resource_info
          {
            resource_type = s "resourceType" j;
            resource_name = s "resourceName" j;
            owner = s "owner" j;
            description = s "description" j;
          }
    | "google.rpc.RequestInfo" ->
        Request_info
          { request_id = s "requestId" j; serving_data = s "servingData" j }
    | "google.rpc.DebugInfo" ->
        Debug_info
          { stack_entries = J.strings "stackEntries" j; detail = s "detail" j }
    | _ -> Other j

  let of_error (e : api_error) = List.map decode e.details
  let find f e = List.find_map f (of_error e)

  let all f e =
    List.concat_map (fun d -> Option.value ~default:[] (f d)) (of_error e)

  let error_info = find (function Error_info i -> Some i | _ -> None)
  let retry_delay = find (function Retry_info d -> Some d | _ -> None)
  let quota_failure = all (function Quota_failure l -> Some l | _ -> None)
  let bad_request = all (function Bad_request l -> Some l | _ -> None)

  let precondition_failure =
    all (function Precondition_failure l -> Some l | _ -> None)

  let help = all (function Help l -> Some l | _ -> None)

  let localized_message =
    find (function Localized_message m -> Some m | _ -> None)

  let resource_info = find (function Resource_info r -> Some r | _ -> None)
  let request_info = find (function Request_info r -> Some r | _ -> None)
  let debug_info = find (function Debug_info d -> Some d | _ -> None)
end

type error =
  | Api of api_error
  | Auth of auth_error
  | Other of Openapi_runner.error
  | Page_cycle of { token : string }
  | Operation_failed of { name : string; error : api_error }
  | Operation_timeout of { name : string; waited : float }

exception Error of error

let pp_api_error ppf e =
  Format.fprintf ppf "HTTP %d%s: %s" e.code
    (match e.status with Some s -> " " ^ s | None -> "")
    e.message;
  Option.iter (Format.fprintf ppf " (%s)") (error_reason e)

(* A server stream's element carrying an error: a member "error" (the
   google.rpc.Status that ends the stream). *)
let has_error_member = function
  | Jsont.Object (m, _) -> List.exists (fun ((n, _), _) -> n = "error") m
  | _ -> false

let stream item =
  let dec j =
    if has_error_member j then
      match Jsont.Json.decode' api_error_jsont j with
      | Ok e ->
          Jsont.Error.msg Jsont.Meta.none
            (Format.asprintf "an error in the stream: %a" pp_api_error e)
      | Error (context, meta, kind) ->
          (* At its path within the element, which the stream's prefixes. *)
          raise
            (Jsont.Error
               (Jsont.Error.make_msg context meta
                  ("an error in the stream, not read: "
                  ^ plain (Jsont.Error.kind_to_string kind))))
    else
      (* The element's own error, at its path within the element. *)
      match Jsont.Json.decode' item j with
      | Ok v -> v
      | Error e -> raise (Jsont.Error e)
  in
  let enc v =
    match Jsont.Json.encode' item v with
    | Ok j -> j
    | Error e -> raise (Jsont.Error e)
  in
  Jsont.list (Jsont.map ~kind:"stream element" ~dec ~enc Jsont.json)

(* The error ending a server stream answered 200 (an array whose element
   carries it), if the body kept it. *)
let stream_error body =
  match decode_json (Jsont.list Jsont.json) body with
  | Ok l -> (
      match List.find_opt has_error_member l with
      | Some j -> Result.to_option (Jsont.Json.decode api_error_jsont j)
      | None -> None)
  | Error _ -> None

(* A rate limit (429) is Google's error too: the runner's Rate_limited
   only wraps it. *)
let of_runner_error (e : Openapi_runner.error) =
  let rec api : Openapi_runner.error -> api_error option = function
    | (Status { status; body; _ } | Unexpected { status; body; _ })
      when status >= 400 -> (
        match decode_error_body body with
        | Ok a -> Some (if a.code = 0 then { a with code = status } else a)
        | Error _ -> None)
    | Unexpected { status; body; _ } when status >= 200 && status < 300 ->
        stream_error body
    | Rate_limited { error; _ } -> api error
    | _ -> None
  in
  match (api e, e) with
  | Some a, _ -> Api a
  | None, Page_cycle { cursor = Some (_, token); _ } -> Page_cycle { token }
  | None, Page_cycle { query; cursor = None; _ } ->
      (* An operation that does not say which parameter selects the page:
         its whole query. *)
      Page_cycle
        {
          token = String.concat "&" (List.map (fun (k, v) -> k ^ "=" ^ v) query);
        }
  | None, Poll_timeout { path; waited } ->
      Operation_timeout { name = path; waited }
  | None, _ -> Other e

let pp_error ppf = function
  | Api e -> pp_api_error ppf e
  | Auth e -> pp_auth_error ppf e
  | Other e -> Openapi_runner.pp_error ppf e
  | Page_cycle { token } ->
      Format.fprintf ppf "pages: the next page token %S was already sent" token
  | Operation_failed { name; error } ->
      Format.fprintf ppf "operation %s failed: %a" name pp_api_error error
  | Operation_timeout { name; waited } ->
      Format.fprintf ppf "operation %s not done after %.1fs" name waited

let () =
  Printexc.register_printer (function
    | Error e -> Some (Format.asprintf "Google API error: %a" pp_error e)
    | _ -> None)

(* The canonical codes of google.rpc.Code, and the HTTP statuses Google
   maps them to (google/rpc/code.proto). *)
let canonical =
  [|
    ("OK", 200);
    ("CANCELLED", 499);
    ("UNKNOWN", 500);
    ("INVALID_ARGUMENT", 400);
    ("DEADLINE_EXCEEDED", 504);
    ("NOT_FOUND", 404);
    ("ALREADY_EXISTS", 409);
    ("PERMISSION_DENIED", 403);
    ("RESOURCE_EXHAUSTED", 429);
    ("FAILED_PRECONDITION", 400);
    ("ABORTED", 409);
    ("OUT_OF_RANGE", 400);
    ("UNIMPLEMENTED", 501);
    ("INTERNAL", 500);
    ("UNAVAILABLE", 503);
    ("DATA_LOSS", 500);
    ("UNAUTHENTICATED", 401);
  |]

let of_status j =
  let c = Option.value ~default:2 (J.int "code" j) in
  let c = if c >= 0 && c < Array.length canonical then c else 2 in
  let status, code = canonical.(c) in
  {
    code;
    message = J.str0 "message" j;
    status = Some status;
    details = J.list "details" j;
    errors = [];
  }

(* Retries: Openapi_runtime's classification (409 is a conflict, not
   retried; a 403 is not a rate limit), with the delay of a RetryInfo
   detail when there is no Retry-After; a 403 is Google's
   PERMISSION_DENIED, but for the rate limits of the older form. *)

(* The reasons google-api-python-client retries a 403 for (http.py,
   _should_retry_response), as Drive's and BigQuery's error docs say to,
   and BigQuery's apiLimitExceeded ("Retry failed requests with truncated
   exponential backoff"); not quotaExceeded or dailyLimitExceeded, which
   last (no retry advice; AIP-194: quota "may not be expected to work for
   several hours"). *)
let rate_limit_reasons =
  [ "rateLimitExceeded"; "userRateLimitExceeded"; "apiLimitExceeded" ]

let rate_limited_403 (e : api_error) =
  e.code = 403
  && List.exists
       (fun (i : error_item) ->
         match i.reason with
         | Some r -> List.mem r rate_limit_reasons
         | None -> false)
       e.errors

(* The verdict on a failed response whose error, if Google's, is [error]
   (decoded once by the caller). *)
let classify_error ~now ~status ~headers ~error body :
    Openapi_runner.Retry.verdict =
  (* Openapi_runner.Retry.classify takes no 403 for a rate limit: ours, as a 429
     (Retry-After if any, else backoff). *)
  let status =
    match error with
    | Some e when status = 403 && rate_limited_403 { e with code = 403 } -> 429
    | _ -> status
  in
  let retry_info () = Option.bind error Details.retry_delay in
  match Openapi_runner.Retry.classify ~now ~status ~headers body with
  | Retry ({ delay = None; _ } as r) -> Retry { r with delay = retry_info () }
  | Rate_limit ({ delay = None; _ } as r) ->
      Rate_limit { r with delay = retry_info () }
  | v -> v

let classify ~now ~status ~headers body =
  classify_error ~now ~status ~headers
    ~error:(Result.to_option (decode_error_body body))
    body

let retry_rules = { Openapi_runner.Retry.default_rules with classify }

(* What a runner raised, as classify sees the response. *)
let failure_verdict ~now ?(headers = []) : exn -> Openapi_runner.Retry.verdict =
  function
  | Error (Api a) ->
      classify_error ~now ~status:a.code ~headers ~error:(Some a) ""
  | Error (Other (Openapi_runner.Rate_limited { retry_after; reset; _ })) ->
      Rate_limit { delay = retry_after; reset; minimum = None }
  | Error
      (Other
         ( Openapi_runner.Status { status; body; _ }
         | Openapi_runner.Unexpected { status; body; _ } ))
    when status >= 400 ->
      classify ~now ~status ~headers body
  | Error (Other (Openapi_runner.Api { status; _ })) when status >= 400 ->
      classify ~now ~status ~headers ""
  | Error (Other (Openapi_runner.Transport _)) -> Openapi_runner.Retry.transport
  | _ -> Fail

module Api = struct
  let google_user_agent = user_agent
  let google_retry_rules = retry_rules
  let google_log_redact = log_redact

  (* GCLOUD_LOG; no credentials from the environment (Gcloud_auth's
     application default credentials are the clients'). *)
  include Openapi_runner.Env_api (struct
    let name = "GCLOUD"
    let base_url = None
    let credentials = []
    let headers = []
  end)

  (* Env_api's is GCLOUD_BASE_URL when set: none, whatever the
     environment (each operation has its root URL; a client's ~base_url
     replaces them). *)
  let base_url = None
  let user_agent = google_user_agent
  let retry_rules = google_retry_rules
  let log_redact = google_log_redact
end

(* Pages *)

module Page = struct
  type ('r, 'i) t = {
    response : 'r;
    items : 'i list;
    next_page_token : string option;
  }

  let jsont ~items ~next codec =
    Jsont.map ~kind:"page"
      ~dec:(fun r ->
        { response = r; items = items r; next_page_token = next r })
      ~enc:(fun p -> p.response)
      codec

  let token = "pageToken"

  let with_fields ?(next = "nextPageToken") mask op =
    let top = mask_top_level mask in
    let mask =
      if List.mem next top || List.mem "*" top then mask
      else if String.trim mask = "" then next
      else next ^ "," ^ mask
    in
    with_fields mask op

  let query =
    {
      cursor_param = Some token;
      page_param = None;
      offset_param = None;
      backward = None;
    }

  let body = { query with cursor_param = None }

  module Tokens = Set.Make (String)

  (* A token in the query: the requests sent, as openapi-gen's loops
     record them. In a JSON body, which those do not read: the tokens
     sent. *)
  type sent =
    | None_sent
    | Queries of Openapi_runner.pages_sent
    | Tokens of Tokens.t

  let none_sent = None_sent

  (* The request for the next page, the token in its JSON body, and the
     token the request sent. *)
  let body_step (op : _ op) tok =
    match op.body with
    | Some (Json_body (c, v)) ->
        let j =
          match Tagged.protect (fun () -> Jsont.Json.encode' c v) with
          | Ok j -> j
          | Error e -> invalid_arg ("Gcloud_runtime.Page.next: " ^ json_error e)
        in
        ( J.str token j,
          {
            op with
            body =
              Some
                (Json_body (Jsont.json, J.set token (Jsont.Json.string tok) j));
          } )
    | _ ->
        invalid_arg
          "Gcloud_runtime.Page.next: the page token goes in a JSON body, which \
           the request does not have"

  let follow sent (op : _ op) p =
    match p.next_page_token with
    | None | Some "" -> None
    | Some tok -> (
        match op.paging.cursor_param with
        | Some param ->
            let next = { op with query = set_query param tok op.query } in
            let queries =
              match sent with
              | Queries q -> q
              | None_sent | Tokens _ -> Openapi_runner.first_page op
            in
            let queries =
              try Openapi_runner.page_sent queries next
              with Openapi_runner.Error (Openapi_runner.Page_cycle _ as e) ->
                raise (Error (of_runner_error e))
            in
            Some (next, Queries queries)
        | None ->
            let before, next = body_step op tok in
            let tokens =
              match sent with
              | Tokens t -> t
              | None_sent | Queries _ -> Tokens.empty
            in
            let tokens =
              match before with Some t -> Tokens.add t tokens | None -> tokens
            in
            if Tokens.mem tok tokens then
              raise (Error (Page_cycle { token = tok }));
            Some (next, Tokens tokens))

  let next op p = Option.map fst (follow none_sent op p)
end

(* Long-running operations *)

module Operation = struct
  type poller =
    | Standard of {
        base_url : string;
        name : string;
        get : string;
        cancel : (string * bool) option;
        headers : (string * string) list;
      }
    | Self_link of {
        base_url : string;
        status : string;
        done_value : string;
        wait : bool;
        headers : (string * string) list;
      }
    | No_poll of string

  let standard ~base_url ?(name = "{+name}") ~get ?cancel ?(cancel_body = true)
      ?(headers = []) () =
    Standard
      {
        base_url;
        name;
        get;
        cancel = Option.map (fun c -> (c, cancel_body)) cancel;
        headers;
      }

  let self_link ~base_url ?(status = "status") ?(done_value = "DONE")
      ?(headers = []) ~wait () =
    Self_link { base_url; status; done_value; wait; headers }

  let no_poll why = No_poll why

  type 'a t = { poller : poller; json : Jsont.json; result : 'a Jsont.t }

  let jsont poller result =
    Jsont.map ~kind:"operation"
      ~dec:(fun json -> { poller; json; result })
      ~enc:(fun t -> t.json)
      Jsont.json

  let empty =
    Jsont.map ~kind:"empty"
      ~dec:(fun _ -> ())
      ~enc:(fun () -> Jsont.Json.object' [])
      Jsont.json

  let raw t = t.json
  let name t = J.str0 "name" t.json
  let with_result result t = { t with result }
  let untyped t = { t with result = Jsont.json }

  let is_done t =
    match t.poller with
    | Self_link { status; done_value; _ } ->
        J.str status t.json = Some done_value
    | Standard _ | No_poll _ -> J.bool "done" t.json

  let metadata t =
    match t.poller with
    | Self_link _ -> None
    | Standard _ | No_poll _ -> J.mem "metadata" t.json

  let metadata_as codec t =
    Option.map
      (fun j -> Result.map_error json_error (Jsont.Json.decode' codec j))
      (metadata t)

  (* Compute's error: {errors: [{code, location, message, errorDetails}]},
     with the operation's httpErrorStatusCode. *)
  let self_link_error t =
    match J.mem "error" t.json with
    | None -> None
    | Some e -> (
        match J.list "errors" e with
        | [] -> None
        | items ->
            Some
              {
                code =
                  Option.value ~default:500 (J.int "httpErrorStatusCode" t.json);
                message = String.concat "; " (List.map (J.str0 "message") items);
                status = None;
                details = List.concat_map (J.list "errorDetails") items;
                errors =
                  List.map
                    (fun i ->
                      {
                        domain = None;
                        reason = J.str "code" i;
                        message = J.str "message" i;
                        location = J.str "location" i;
                        location_type = None;
                      })
                    items;
              })

  let error t =
    let failed error = Operation_failed { name = name t; error } in
    match t.poller with
    | Self_link _ -> Option.map failed (self_link_error t)
    | Standard _ | No_poll _ ->
        Option.map (fun e -> failed (of_status e)) (J.mem "error" t.json)

  let result t =
    if not (is_done t) then None
    else
      match error t with
      | Some e -> Some (Stdlib.Error e)
      | None -> (
          let j =
            match t.poller with
            | Self_link _ -> t.json
            | Standard _ | No_poll _ -> (
                match J.mem "response" t.json with
                | Some r -> r
                | None -> Jsont.Json.object' [])
          in
          match Jsont.Json.decode' t.result j with
          | Ok v -> Some (Ok v)
          | Error e ->
              Some
                (Stdlib.Error
                   (Other
                      (Unexpected
                         {
                           status = 200;
                           reason =
                             "the result of operation " ^ name t ^ ": "
                             ^ json_error e;
                           body = J.to_string j;
                         }))))

  (* Path templates: {x} is one segment, {+x} the rest (reserved
     expansion). *)
  let segments s = String.split_on_char '/' s

  let var s =
    let n = String.length s in
    if n >= 2 && s.[0] = '{' && s.[n - 1] = '}' then
      let v = String.sub s 1 (n - 2) in
      if String.length v > 0 && v.[0] = '+' then
        Some (`Rest, String.sub v 1 (String.length v - 1))
      else Some (`One, v)
    else None

  (* The variables of a name matching a pattern
     (projects/_/buckets/{bucket}/operations/{operationId}). *)
  let bind pattern name =
    let rec go acc ps ns =
      match (ps, ns) with
      | [], [] -> Some (List.rev acc)
      | p :: ps', _ -> (
          match (var p, ns) with
          | Some (`Rest, v), _ :: _ ->
              Some (List.rev ((v, String.concat "/" ns) :: acc))
          | Some (`One, v), n :: ns' when n <> "" -> go ((v, n) :: acc) ps' ns'
          | None, n :: ns' when n = p -> go acc ps' ns'
          | _ -> None)
      | [], _ :: _ -> None
    in
    go [] (segments pattern) (segments name)

  (* Variables may be followed by a custom verb ({+name}:cancel). *)
  let expand template vars =
    let b = Buffer.create (String.length template + 32) in
    let n = String.length template in
    let rec go i =
      if i < n then
        match (template.[i], String.index_from_opt template i '}') with
        | '{', Some j ->
            let k, v =
              match var (String.sub template i (j - i + 1)) with
              | Some kv -> kv
              | None -> invalid_arg ("Gcloud_runtime.Operation: " ^ template)
            in
            (match List.assoc_opt v vars with
            | Some x ->
                Buffer.add_string b
                  (if k = `Rest then path_reserved x else path_segment x)
            | None ->
                invalid_arg
                  ("Gcloud_runtime.Operation: no " ^ v ^ " for " ^ template));
            go (j + 1)
        | c, _ ->
            Buffer.add_char b c;
            go (i + 1)
    in
    go 0;
    Buffer.contents b

  let vars t ~pattern =
    match bind pattern (name t) with
    | Some v -> v
    | None ->
        invalid_arg
          (Printf.sprintf
             "Gcloud_runtime.Operation: the name %S does not match %S" (name t)
             pattern)

  (* The path (and query) of a selfLink, which goes to the poller's base
     URL: an absolute URL's, or an absolute path. *)
  let url_path t u =
    match parse_url u with
    | Some u -> u.target
    | None when String.starts_with ~prefix:"/" u -> u
    | None ->
        invalid_arg
          (Printf.sprintf
             "Gcloud_runtime.Operation.get: operation %s has an unreadable \
              selfLink"
             (name t))

  let blocking t =
    match t.poller with
    | Self_link { wait = true; _ } -> true
    | Self_link _ | Standard _ | No_poll _ -> false

  let get t =
    let response = Json (jsont t.poller t.result) in
    match t.poller with
    | Standard { base_url; name = pattern; get; headers; _ } ->
        make ~meth:`GET ~base_url
          ~path:(expand get (vars t ~pattern))
          ~headers ~response ()
    | Self_link { base_url; wait; headers; _ } -> (
        match J.str "selfLink" t.json with
        | None ->
            invalid_arg
              ("Gcloud_runtime.Operation.get: operation " ^ name t
             ^ " has no selfLink")
        | Some link ->
            let path = url_path t link in
            (* Organization operations (locations/global/operations) have
               no wait method. *)
            let projects =
              List.mem "projects" (String.split_on_char '/' path)
            in
            if wait && projects then
              make ~meth:`POST ~base_url ~path:(path ^ "/wait") ~headers
                ~response ()
            else make ~meth:`GET ~base_url ~path ~headers ~response ())
    | No_poll why -> invalid_arg ("Gcloud_runtime.Operation.get: " ^ why)

  let cancel t =
    match t.poller with
    | Standard { base_url; name = pattern; cancel = Some (c, body); headers; _ }
      ->
        Some
          (make ~meth:`POST ~base_url
             ~path:(expand c (vars t ~pattern))
             ~headers
             ?body:
               (if body then
                  Some (Json_body (Jsont.json, Jsont.Json.object' []))
                else None)
             ~response:Empty ())
    | Standard { cancel = None; _ } | Self_link _ | No_poll _ -> None

  type backoff = Openapi_runner.Poll.backoff = {
    initial : float;
    multiplier : float;
    max_delay : float;
  }

  let default_backoff = Openapi_runner.Poll.default_backoff
end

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
    'a op ->
    'a io

  val sleep : client -> float -> unit io
  val now : client -> float
  val protect : finally:(unit -> unit) -> (unit -> 'a io) -> 'a io

  val with_response_body :
    ?timeout:float ->
    ?on_response:(status:int -> headers:(string * string) list -> unit) ->
    client ->
    'a op ->
    (int -> (string * string) list -> (unit -> string option io) -> 'b io) ->
    'b io
end

module Helpers (R : RUNNER) = struct
  let ( let* ) = R.bind

  (* Pages are reads: retried as idempotent requests. *)
  let fold_pages client f acc op =
    let rec loop sent acc op =
      let* page = R.run ~idempotent:true client op in
      let* acc = f acc page in
      match Page.follow sent op page with
      | Some (op, sent) -> loop sent acc op
      | None -> R.return acc
      | exception e -> R.fail e
    in
    loop Page.none_sent acc op

  let all client op =
    let* l =
      fold_pages client
        (fun acc (p : _ Page.t) -> R.return (List.rev_append p.items acc))
        [] op
    in
    R.return (List.rev l)

  (* Compute's wait method answers within about 2 minutes. *)
  let poll_timeout = 150.

  (* A cancel after a wait's deadline: one attempt, briefly. *)
  let cancel_timeout = 10.

  let poll_with ?timeout ?retry client op =
    let timeout =
      match timeout with
      | Some _ -> timeout
      | None -> if Operation.blocking op then Some poll_timeout else None
    in
    match Operation.get op with
    | get -> R.run ?timeout ?retry ~idempotent:true client get
    | exception e -> R.fail e

  let poll client op = poll_with client op

  let cancel_with ?timeout ?retry client op =
    match Operation.cancel op with
    | Some c -> R.run ?timeout ?retry ~idempotent:true client c
    | None ->
        R.fail
          (Invalid_argument
             ("Gcloud_runtime.Operation.cancel: operation " ^ Operation.name op
            ^ " cannot be cancelled"))
    | exception e -> R.fail e

  let cancel client op = cancel_with client op

  let wait ?(deadline = 3600.) ?(backoff = Operation.default_backoff)
      ?(cancel_on_timeout = false) client op =
    let start = R.now client in
    let timed_out op =
      let* () =
        if cancel_on_timeout && Operation.cancel op <> None then
          R.catch
            (fun () ->
              cancel_with ~timeout:cancel_timeout
                ~retry:Openapi_runner.Retry.none client op)
            (fun _ -> R.return ())
        else R.return ()
      in
      R.fail
        (Error
           (Operation_timeout
              { name = Operation.name op; waited = R.now client -. start }))
    in
    let rec loop op attempt =
      match Operation.result op with
      | Some (Ok v) -> R.return v
      | Some (Stdlib.Error e) -> R.fail (Error e)
      | None -> (
          (* A blocking poll is sent again at once. *)
          let backoff =
            if Operation.blocking op then Openapi_runner.Poll.no_delay
            else backoff
          in
          match
            Openapi_runner.Poll.next ~deadline backoff ~started:start
              ~now:(R.now client) ~attempt
          with
          | `Timeout _ -> timed_out op
          | `Sleep d ->
              let* () = R.sleep client d in
              let left = deadline -. (R.now client -. start) in
              if Operation.blocking op && left < poll_timeout then
                (* A blocking poll would outlast the deadline: one attempt,
                 cut at the deadline. *)
                let* r =
                  R.catch
                    (fun () ->
                      R.bind
                        (poll_with ~timeout:(Float.max 0.1 left)
                           ~retry:Openapi_runner.Retry.none client op)
                        (fun op -> R.return (Ok op)))
                    (fun e -> R.return (Stdlib.Error e))
                in
                match r with
                | Ok op -> loop op (attempt + 1)
                | Stdlib.Error _ when R.now client -. start >= deadline ->
                    timed_out op
                | Stdlib.Error e -> R.fail e
              else
                let* op = poll client op in
                loop op (attempt + 1))
    in
    loop op 1
end

(* Openapi_runner's names, as Openapi_runtime gave them before the split
   (this module's version is its own, above). *)
module Retry = Openapi_runner.Retry
module Redirect = Openapi_runner.Redirect
module Pacing = Openapi_runner.Pacing
module Cache = Openapi_runner.Cache
module Log = Openapi_runner.Log
module Config = Openapi_runner.Config

module type IO = Openapi_runner.IO
module type API = Openapi_runner.API

module Env_api = Openapi_runner.Env_api
module Default_api = Openapi_runner.Default_api

let poll_interval = Openapi_runner.poll_interval
let default_user_agent = Openapi_runner.default_user_agent

type message = Openapi_runner.message
type http_request = Openapi_runner.http_request

let to_http = Openapi_runner.to_http
let of_http = Openapi_runner.of_http
let rate_limit_headers = Openapi_runner.rate_limit_headers
let utc = Openapi_runner.utc
let failure_jsont = Openapi_runner.failure_jsont

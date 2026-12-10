type origin = Server | Response | Client

type t = {
  code : Code.t;
  message : string;
  details : Gcloud_runtime.Details.t list;
  details_bin : string option;
  origin : origin;
  refused : bool;
}

(* {1 google.rpc.Status and its details, in REST's JSON form} *)

let type_prefix = "type.googleapis.com/"

let obj members =
  Jsont.Json.object'
    (List.map (fun (k, v) -> Jsont.Json.mem (Jsont.Json.name k) v) members)

let jstr s = Jsont.Json.string s

(* Members whose values are the proto3 defaults are left out, as proto3's
   JSON writes them. *)
let str k s = if s = "" then [] else [ (k, jstr s) ]

let map k = function
  | [] -> []
  | l -> [ (k, obj (List.map (fun (a, b) -> (a, jstr b)) l)) ]

let int64 k = function
  | None -> []
  | Some i -> [ (k, jstr (Int64.to_string i)) ]

let list k f = function
  | [] -> []
  | l -> [ (k, Jsont.Json.list (List.map f l)) ]

let localized fs =
  obj (str "locale" (Pb.string fs 1) @ str "message" (Pb.string fs 2))

(* A google.protobuf.Duration as proto3's JSON writes it: "1.500s". *)
let duration fs =
  let s = Option.value ~default:0L (Pb.varint fs 1) in
  let ns = Option.value ~default:0L (Pb.varint fs 2) in
  let ns = Int64.to_int (Int64.of_int32 (Int64.to_int32 ns)) in
  if ns = 0 then Printf.sprintf "%Lds" s
  else Printf.sprintf "%Ld.%09ds" s (abs ns)

let detail_json type_url value =
  let name =
    match String.rindex_opt type_url '/' with
    | Some i -> String.sub type_url (i + 1) (String.length type_url - i - 1)
    | None -> type_url
  in
  let typed members = obj (("@type", jstr type_url) :: members) in
  let other () = typed [ ("value", jstr (Base64.encode_string value)) ] in
  match Pb.fields value with
  | Error _ -> other ()
  | Ok fs -> (
      let s = Pb.string fs in
      match name with
      | "google.rpc.ErrorInfo" ->
          typed
            (str "reason" (s 1)
            @ str "domain" (s 2)
            @ map "metadata" (Pb.map fs 3))
      | "google.rpc.RetryInfo" -> (
          match Pb.message fs 1 with
          | Some d -> typed [ ("retryDelay", jstr (duration d)) ]
          | None -> typed [])
      | "google.rpc.QuotaFailure" ->
          typed
            (list "violations"
               (fun v ->
                 let s = Pb.string v in
                 obj
                   (str "subject" (s 1)
                   @ str "description" (s 2)
                   @ str "apiService" (s 3)
                   @ str "quotaMetric" (s 4)
                   @ str "quotaId" (s 5)
                   @ map "quotaDimensions" (Pb.map v 6)
                   @ int64 "quotaValue"
                       (match Pb.varint v 7 with Some 0L -> None | x -> x)
                   @ int64 "futureQuotaValue" (Pb.varint v 8)))
               (Pb.messages fs 1))
      | "google.rpc.BadRequest" ->
          typed
            (list "fieldViolations"
               (fun v ->
                 let s = Pb.string v in
                 obj
                   (str "field" (s 1)
                   @ str "description" (s 2)
                   @ str "reason" (s 3)
                   @
                   match Pb.message v 4 with
                   | Some l -> [ ("localizedMessage", localized l) ]
                   | None -> []))
               (Pb.messages fs 1))
      | "google.rpc.PreconditionFailure" ->
          typed
            (list "violations"
               (fun v ->
                 let s = Pb.string v in
                 obj
                   (str "type" (s 1)
                   @ str "subject" (s 2)
                   @ str "description" (s 3)))
               (Pb.messages fs 1))
      | "google.rpc.Help" ->
          typed
            (list "links"
               (fun v ->
                 let s = Pb.string v in
                 obj (str "description" (s 1) @ str "url" (s 2)))
               (Pb.messages fs 1))
      | "google.rpc.LocalizedMessage" ->
          typed (str "locale" (s 1) @ str "message" (s 2))
      | "google.rpc.ResourceInfo" ->
          typed
            (str "resourceType" (s 1)
            @ str "resourceName" (s 2)
            @ str "owner" (s 3)
            @ str "description" (s 4))
      | "google.rpc.RequestInfo" ->
          typed (str "requestId" (s 1) @ str "servingData" (s 2))
      | "google.rpc.DebugInfo" ->
          typed (list "stackEntries" jstr (Pb.strings fs 1) @ str "detail" (s 2))
      | _ -> other ())

let decode_details bin =
  match Pb.fields bin with
  | Error e -> Error ("google.rpc.Status: " ^ e)
  | Ok fs ->
      Ok
        (List.map
           (fun any -> detail_json (Pb.string any 1) (Pb.string any 2))
           (Pb.messages fs 3))

(* The JSON of a google.rpc.Status: what Gcloud_runtime.of_status reads. *)
let status_json code message details =
  obj
    ([ ("code", Jsont.Json.number (float_of_int (Code.to_int code))) ]
    @ str "message" message
    @ list "details" Fun.id details)

let details_of_json code message details =
  Gcloud_runtime.Details.of_error
    (Gcloud_runtime.of_status (status_json code message details))

(* Writing details back: each in a google.protobuf.Any. *)
let encode_detail (d : Gcloud_runtime.Details.t) =
  let open Pb in
  let any name fs =
    Some
      (encode (str 1 (type_prefix ^ "google.rpc." ^ name) @ str 2 (encode fs)))
  in
  let localized (l : Gcloud_runtime.Details.localized_message) =
    str 1 l.locale @ str 2 l.message
  in
  let opt_int k = function None -> [] | Some i -> [ (k, Varint i) ] in
  match d with
  | Error_info e ->
      any "ErrorInfo"
        (str 1 e.reason @ str 2 e.domain @ map_entries 3 e.metadata)
  | Retry_info secs ->
      let s = truncate secs in
      let ns = truncate ((secs -. float_of_int s) *. 1e9) in
      any "RetryInfo" (msg 1 (int 1 (Int64.of_int s) @ int 2 (Int64.of_int ns)))
  | Quota_failure vs ->
      any "QuotaFailure"
        (List.concat_map
           (fun (v : Gcloud_runtime.Details.quota_violation) ->
             msg 1
               (str 1 v.subject @ str 2 v.description @ str 3 v.api_service
              @ str 4 v.quota_metric @ str 5 v.quota_id
               @ map_entries 6 v.quota_dimensions
               @ opt_int 7 v.quota_value
               @ opt_int 8 v.future_quota_value))
           vs)
  | Bad_request vs ->
      any "BadRequest"
        (List.concat_map
           (fun (v : Gcloud_runtime.Details.field_violation) ->
             msg 1
               (str 1 v.field @ str 2 v.description @ str 3 v.reason
               @
               match v.localized_message with
               | Some l -> msg 4 (localized l)
               | None -> []))
           vs)
  | Precondition_failure vs ->
      any "PreconditionFailure"
        (List.concat_map
           (fun (v : Gcloud_runtime.Details.precondition_violation) ->
             msg 1 (str 1 v.type_ @ str 2 v.subject @ str 3 v.description))
           vs)
  | Help links ->
      any "Help"
        (List.concat_map
           (fun (l : Gcloud_runtime.Details.link) ->
             msg 1 (str 1 l.description @ str 2 l.url))
           links)
  | Localized_message l -> any "LocalizedMessage" (localized l)
  | Resource_info r ->
      any "ResourceInfo"
        (str 1 r.resource_type @ str 2 r.resource_name @ str 3 r.owner
       @ str 4 r.description)
  | Request_info r ->
      any "RequestInfo" (str 1 r.request_id @ str 2 r.serving_data)
  | Debug_info d ->
      any "DebugInfo" (List.concat_map (str 1) d.stack_entries @ str 2 d.detail)
  | Other _ -> None

let encode ~code ~message details =
  let msg_text = message in
  let open Pb in
  encode
    (int 1 (Int64.of_int (Code.to_int code))
    @ str 2 msg_text
    @ List.concat_map
        (fun d ->
          match encode_detail d with Some a -> [ (3, Bytes a) ] | None -> [])
        details)

(* {1 Statuses} *)

let make ?(message = "") ?details_bin ?(origin = Client) ?(refused = false) code
    =
  let details =
    match details_bin with
    | None -> []
    | Some bin -> (
        match decode_details bin with
        | Ok json -> details_of_json code message json
        | Error _ -> [])
  in
  { code; message; details; details_bin; origin; refused }

let ok = make ~origin:Server Code.Ok
let is_ok t = t.code = Code.Ok

let find name headers =
  List.find_map
    (fun (n, v) -> if String.lowercase_ascii n = name then Some v else None)
    headers

(* Values of -bin headers: base64, padded or not. *)
let decode_bin v =
  let v = String.trim v in
  let n = ref (String.length v) in
  while !n > 0 && v.[!n - 1] = '=' do
    decr n
  done;
  match Base64.decode ~pad:false (String.sub v 0 !n) with
  | Ok s -> Some s
  | Error _ -> None

let of_headers headers =
  match find "grpc-status" headers with
  | None -> None
  | Some s ->
      let code =
        match int_of_string_opt (String.trim s) with
        | Some i -> Code.of_int i
        | None -> Code.Unknown
      in
      let message =
        match find "grpc-message" headers with
        | Some m -> Percent.decode m
        | None -> ""
      in
      let details_bin =
        Option.bind (find "grpc-status-details-bin" headers) decode_bin
      in
      Some (make ~message ?details_bin ~origin:Server code)

let is_grpc_content_type ct =
  let ct = String.lowercase_ascii (String.trim ct) in
  ct = "application/grpc"
  || String.length ct > 16
     && String.sub ct 0 16 = "application/grpc"
     && (ct.[16] = '+' || ct.[16] = ';')

let of_response ~http_status ~end_stream headers =
  match of_headers headers with
  | Some s -> Some s
  | None ->
      if http_status <> 200 then
        Some
          (make ~origin:Response
             ~message:(Printf.sprintf "HTTP status %d" http_status)
             (Code.of_http_status http_status))
      else
        let ct = Option.value ~default:"" (find "content-type" headers) in
        if not (is_grpc_content_type ct) then
          Some
            (make ~origin:Response ~message:("content-type " ^ ct) Code.Unknown)
        else if end_stream then
          Some
            (make ~origin:Response ~message:"response ended without grpc-status"
               Code.Unknown)
        else None

(* {1 As errors} *)

let to_api_error t =
  let details =
    match t.details_bin with
    | Some bin -> ( match decode_details bin with Ok d -> d | Error _ -> [])
    | None -> []
  in
  Gcloud_runtime.of_status (status_json t.code t.message details)

let to_string t =
  if t.message = "" then Code.to_string t.code
  else Code.to_string t.code ^ ": " ^ t.message

let to_error t : Gcloud_runtime.error =
  match t.origin with
  | Server | Response -> Api (to_api_error t)
  | Client -> Other (Openapi_runner.Transport ("gRPC " ^ to_string t))

let code_of_error : Gcloud_runtime.error -> Code.t option = function
  | Api { status = Some s; _ } -> Code.of_string s
  | Other (Openapi_runner.Transport m) when String.starts_with ~prefix:"gRPC " m
    ->
      let rest = String.sub m 5 (String.length m - 5) in
      let name =
        match String.index_opt rest ':' with
        | Some i -> String.sub rest 0 i
        | None -> rest
      in
      Code.of_string name
  | _ -> None

let pp ppf t = Format.pp_print_string ppf (to_string t)

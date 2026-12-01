(* Google's APIs on top of Openapi_runtime: credentials and errors. The
   runners are Cloudflare_runtime's, used with Headers credentials; their
   errors keep the body, which is decoded here. *)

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

(* The runner sends a User-Agent of its own unless the credentials' headers
   have one. *)
let runner_auth ?user_agent:app auth =
  let ua =
    match app with Some a -> a ^ " " ^ user_agent | None -> user_agent
  in
  Cloudflare_runtime.Headers
    (("User-Agent", ua)
    ::
    (match auth with
    | Bearer t -> [ ("Authorization", "Bearer " ^ t) ]
    | Anonymous | Api_key _ -> []))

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

let pp_auth_error ppf = function
  | No_credentials m -> Format.fprintf ppf "no credentials: %s" m
  | Invalid_credentials m -> Format.fprintf ppf "invalid credentials: %s" m
  | Unsupported m -> Format.fprintf ppf "unsupported credentials: %s" m
  | Refused { url; status; error; message } ->
      Format.fprintf ppf "%s: HTTP %d%s%s" url status
        (match error with Some e -> " " ^ e | None -> "")
        (if message = "" then "" else ": " ^ message)
  | Unreachable { url; message } -> Format.fprintf ppf "%s: %s" url message

type error =
  | Api of api_error
  | Auth of auth_error
  | Other of Cloudflare_runtime.error

exception Error of error

let of_runner_error (e : Cloudflare_runtime.error) =
  let decode ~status body =
    match decode_json api_error_jsont body with
    | Ok a -> Api (if a.code = 0 then { a with code = status } else a)
    | Error _ -> Other e
  in
  match e with
  | (Status { status; body; _ } | Unexpected { status; body; _ })
    when status >= 400 ->
      decode ~status body
  | _ -> Other e

let pp_error ppf = function
  | Api e ->
      Format.fprintf ppf "HTTP %d%s: %s" e.code
        (match e.status with Some s -> " " ^ s | None -> "")
        e.message;
      Option.iter (Format.fprintf ppf " (%s)") (error_reason e)
  | Auth e -> pp_auth_error ppf e
  | Other e -> Cloudflare_runtime.pp_error ppf e

let () =
  Printexc.register_printer (function
    | Error e -> Some (Format.asprintf "Google API error: %a" pp_error e)
    | _ -> None)

let retry =
  Cloudflare_runtime.Retry.make
    ~retryable:(fun s -> s = 408 || s = 429 || (s >= 500 && s <= 599))
    ()

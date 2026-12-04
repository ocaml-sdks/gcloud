(* Credentials: files, ADC lookup, JWTs (pure); providers and the cache,
   over a runner's I/O (Make). Endpoints, field names and defaults follow
   google-auth-library-python and the Go library (dev/notes/auth.md). *)

type token = { token : string; expiry : float option }

type error = Gcloud_runtime.auth_error =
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

let pp_error = Gcloud_runtime.pp_auth_error
let cloud_platform_scope = "https://www.googleapis.com/auth/cloud-platform"
let iam_scope = "https://www.googleapis.com/auth/iam"
let default_universe_domain = "googleapis.com"
let oauth_token_url = "https://oauth2.googleapis.com/token"
let refresh_margin = 225.
let jwt_bearer_grant = "urn:ietf:params:oauth:grant-type:jwt-bearer"
let token_exchange_grant = "urn:ietf:params:oauth:grant-type:token-exchange"
let access_token_type = "urn:ietf:params:oauth:token-type:access_token"
let metadata_default_host = "metadata.google.internal"
let metadata_default_ip = "169.254.169.254"

let iam_credentials_url ~universe email meth =
  Printf.sprintf "https://iamcredentials.%s/v1/projects/-/serviceAccounts/%s:%s"
    universe
    (* '@' is kept, as by the Python library. *)
    (String.concat "@"
       (List.map Openapi_runtime.path_segment (String.split_on_char '@' email)))
    meth

(* JSON, read leniently: credential files and token responses are decoded
   as generic JSON and picked apart, so that errors name the member. *)

let mem name = function
  | Jsont.Object (m, _) ->
      List.find_map (fun ((n, _), v) -> if n = name then Some v else None) m
  | _ -> None

let str j name =
  match mem name j with Some (Jsont.String (s, _)) -> Some s | _ -> None

let str_nonempty j name = match str j name with Some "" -> None | v -> v

(* Numbers, or strings holding one ([expires_in] as a string is accepted by
   the Python library). *)
let num j name =
  match mem name j with
  | Some (Jsont.Number (f, _)) -> Some f
  | Some (Jsont.String (s, _)) -> float_of_string_opt (String.trim s)
  | _ -> None

(* A number of seconds ([expires_in]): a finite number, not negative, or
   a string of digits (the Python library's [int ()]); absent or [null]:
   [None]. *)
let seconds j name =
  let digit c = c >= '0' && c <= '9' in
  match mem name j with
  | None | Some (Jsont.Null _) -> Ok None
  | Some (Jsont.Number (f, _)) when Float.is_finite f && f >= 0. -> Ok (Some f)
  | Some (Jsont.String (s, _))
    when let s = String.trim s in
         s <> "" && String.length s <= 15 && String.for_all digit s ->
      Ok (Some (float_of_string (String.trim s)))
  | Some _ -> Error ("a malformed " ^ name ^ " in the response")

let strings j name =
  match mem name j with
  | Some (Jsont.Array (l, _)) ->
      List.filter_map (function Jsont.String (s, _) -> Some s | _ -> None) l
  | _ -> []

let parse_json s =
  match Jsont_bytesrw.decode_string Jsont.json s with
  | Ok j -> Ok j
  | Error e -> (
      (* The first line: the next ones locate the error in "-". *)
      match String.split_on_char '\n' (Openapi_runtime.plain e) with
      | l :: _ -> Error l
      | [] -> Error e)

let json_to_string j =
  match Jsont_bytesrw.encode_string Jsont.json j with
  | Ok s -> s
  | Error e -> invalid_arg ("Gcloud_auth: " ^ e)

let jstr s = Jsont.Json.string s

let jobj l =
  Jsont.Json.object'
    (List.map (fun (k, v) -> Jsont.Json.mem (Jsont.Json.name k) v) l)

(* Files *)

module File = struct
  type format = Text | Json of string

  type subject_source =
    | File_source of { path : string; format : format }
    | Url_source of {
        url : string;
        headers : (string * string) list;
        format : format;
      }
    | Executable_source of {
        command : string;
        timeout_millis : int option;
        output_file : string option;
      }
    | Aws_source of {
        environment_id : string;
        region_url : string option;
        url : string option;
        regional_cred_verification_url : string option;
        imdsv2_session_token_url : string option;
      }

  type authorized_user = {
    client_id : string;
    client_secret : string;
    refresh_token : string;
    quota_project_id : string option;
    universe_domain : string option;
  }

  type service_account = {
    client_email : string;
    private_key : string;
    private_key_id : string option;
    token_uri : string;
    project_id : string option;
    universe_domain : string option;
  }

  type external_account = {
    audience : string;
    subject_token_type : string;
    token_url : string option;
    token_info_url : string option;
    service_account_impersonation_url : string option;
    token_lifetime_seconds : int option;
    credential_source : subject_source;
    quota_project_id : string option;
    workforce_pool_user_project : string option;
    client_id : string option;
    client_secret : string option;
    universe_domain : string option;
  }

  type external_authorized_user = {
    audience : string option;
    refresh_token : string;
    token_url : string;
    token_info_url : string option;
    client_id : string;
    client_secret : string;
    quota_project_id : string option;
    universe_domain : string option;
  }

  type t =
    | Authorized_user of authorized_user
    | Service_account of service_account
    | Impersonated of impersonated
    | External_account of external_account
    | External_authorized_user of external_authorized_user

  and impersonated = {
    service_account_impersonation_url : string;
    source_credentials : t;
    delegates : string list;
    scopes : string list option;
    quota_project_id : string option;
  }

  let kind = function
    | Authorized_user _ -> "authorized_user"
    | Service_account _ -> "service_account"
    | Impersonated _ -> "impersonated_service_account"
    | External_account _ -> "external_account"
    | External_authorized_user _ -> "external_account_authorized_user"

  let impersonation_target url =
    let suffix = ":generateAccessToken" in
    match String.rindex_opt url '/' with
    | Some i when String.ends_with ~suffix url ->
        let s = String.sub url (i + 1) (String.length url - i - 1) in
        let s = String.sub s 0 (String.length s - String.length suffix) in
        if s = "" then None else Some s
    | _ -> None

  exception Bad of string

  let required what j name =
    match str_nonempty j name with
    | Some v -> v
    | None -> raise (Bad (Printf.sprintf "%s: missing member %S" what name))

  let format_of j =
    match mem "format" j with
    | None -> Text
    | Some f -> (
        match str f "type" with
        | None | Some "text" -> Text
        | Some "json" ->
            Json
              (required "credential_source.format" f "subject_token_field_name")
        | Some t -> raise (Bad ("credential_source.format: unknown type " ^ t)))

  let subject_source j =
    let what = "credential_source" in
    match
      ( str_nonempty j "file",
        str_nonempty j "url",
        mem "executable" j,
        str_nonempty j "environment_id" )
    with
    | _, _, _, Some environment_id ->
        Aws_source
          {
            environment_id;
            region_url = str_nonempty j "region_url";
            url = str_nonempty j "url";
            regional_cred_verification_url =
              str_nonempty j "regional_cred_verification_url";
            imdsv2_session_token_url = str_nonempty j "imdsv2_session_token_url";
          }
    | Some path, None, None, None -> File_source { path; format = format_of j }
    | None, Some url, None, None ->
        let headers =
          match mem "headers" j with
          | Some (Jsont.Object (m, _)) ->
              List.filter_map
                (function
                  | (k, _), Jsont.String (v, _) -> Some (k, v) | _ -> None)
                m
          | _ -> []
        in
        Url_source { url; headers; format = format_of j }
    | None, None, Some e, None ->
        Executable_source
          {
            command = required "credential_source.executable" e "command";
            timeout_millis = Option.map int_of_float (num e "timeout_millis");
            output_file = str_nonempty e "output_file";
          }
    | None, None, None, None ->
        raise (Bad (what ^ ": none of file, url, executable, environment_id"))
    | _ -> raise (Bad (what ^ ": more than one of file, url, executable"))

  let rec of_json j =
    match str j "type" with
    | None -> raise (Bad "no \"type\" member")
    | Some "authorized_user" ->
        let w = "authorized_user" in
        Authorized_user
          {
            client_id = required w j "client_id";
            client_secret = required w j "client_secret";
            refresh_token = required w j "refresh_token";
            quota_project_id = str_nonempty j "quota_project_id";
            universe_domain = str_nonempty j "universe_domain";
          }
    | Some "service_account" ->
        let w = "service_account" in
        Service_account
          {
            client_email = required w j "client_email";
            private_key = required w j "private_key";
            private_key_id = str_nonempty j "private_key_id";
            token_uri = required w j "token_uri";
            project_id = str_nonempty j "project_id";
            universe_domain = str_nonempty j "universe_domain";
          }
    | Some "impersonated_service_account" ->
        let w = "impersonated_service_account" in
        let source =
          match mem "source_credentials" j with
          | Some s -> of_json s
          | None -> raise (Bad (w ^ ": missing member \"source_credentials\""))
        in
        (match source with
        | Authorized_user _ | Service_account _ | External_authorized_user _ ->
            ()
        | s ->
            raise
              (Bad
                 (Printf.sprintf "%s: source credentials of type %s" w (kind s))));
        let url = required w j "service_account_impersonation_url" in
        if impersonation_target url = None then
          raise
            (Bad (w ^ ": no service account in " ^ Gcloud_runtime.redact_url url));
        Impersonated
          {
            service_account_impersonation_url = url;
            source_credentials = source;
            delegates = strings j "delegates";
            scopes =
              (match mem "scopes" j with
              | Some (Jsont.Array _) -> Some (strings j "scopes")
              | _ -> None);
            quota_project_id = str_nonempty j "quota_project_id";
          }
    | Some "external_account" ->
        let w = "external_account" in
        let source =
          match mem "credential_source" j with
          | Some s -> subject_source s
          | None -> raise (Bad (w ^ ": missing member \"credential_source\""))
        in
        External_account
          {
            audience = required w j "audience";
            subject_token_type = required w j "subject_token_type";
            token_url = str_nonempty j "token_url";
            token_info_url = str_nonempty j "token_info_url";
            service_account_impersonation_url =
              str_nonempty j "service_account_impersonation_url";
            token_lifetime_seconds =
              Option.bind (mem "service_account_impersonation" j) (fun s ->
                  Option.map int_of_float (num s "token_lifetime_seconds"));
            credential_source = source;
            quota_project_id = str_nonempty j "quota_project_id";
            workforce_pool_user_project =
              str_nonempty j "workforce_pool_user_project";
            client_id = str_nonempty j "client_id";
            client_secret = str_nonempty j "client_secret";
            universe_domain = str_nonempty j "universe_domain";
          }
    | Some "external_account_authorized_user" ->
        let w = "external_account_authorized_user" in
        External_authorized_user
          {
            audience = str_nonempty j "audience";
            refresh_token = required w j "refresh_token";
            token_url = required w j "token_url";
            token_info_url = str_nonempty j "token_info_url";
            client_id = required w j "client_id";
            client_secret = required w j "client_secret";
            quota_project_id = str_nonempty j "quota_project_id";
            universe_domain = str_nonempty j "universe_domain";
          }
    | Some t -> raise (Bad ("unsupported credential type " ^ t))

  let of_string s =
    match parse_json s with
    | Error e -> Error ("not JSON: " ^ e)
    | Ok (Jsont.Object _ as j) -> ( try Ok (of_json j) with Bad m -> Error m)
    | Ok _ -> Error "not a JSON object"

  let authorized_user_to_string (u : authorized_user) =
    let opt k = function Some v -> [ (k, jstr v) ] | None -> [] in
    json_to_string
      (jobj
         ([
            ("type", jstr "authorized_user");
            ("client_id", jstr u.client_id);
            ("client_secret", jstr u.client_secret);
            ("refresh_token", jstr u.refresh_token);
          ]
         @ opt "quota_project_id" u.quota_project_id
         @ opt "universe_domain" u.universe_domain))
end

(* What a credential file may name (review-auth 1). *)

let normal_universe u = String.lowercase_ascii (String.trim u)

let file_universe (file : File.t) =
  let rec go : File.t -> string option = function
    | Authorized_user u -> u.universe_domain
    | Service_account k -> k.universe_domain
    | External_account e -> e.universe_domain
    | External_authorized_user e -> e.universe_domain
    (* Its IAM Credentials URL is rebuilt in its source's universe. *)
    | Impersonated i -> go i.source_credentials
  in
  normal_universe (Option.value (go file) ~default:default_universe_domain)

(* A file's universe domain decides the hosts its credentials go to
   (STS, IAM Credentials, the APIs): it must be the one the caller
   expects, as Google's client libraries compare the client's universe
   (GOOGLE_CLOUD_UNIVERSE_DOMAIN, else googleapis.com) with the
   credentials' (google-api-core universe.py, compare_domains). *)
let check_universe ~universe_domain (file : File.t) =
  let expected = normal_universe universe_domain in
  let u = file_universe file in
  match Gcloud_runtime.Endpoint.check_universe expected with
  | exception Invalid_argument m ->
      Error (Invalid_credentials (File.kind file ^ ": " ^ m))
  | _ when u = expected -> Ok ()
  | _ ->
      Error
        (Invalid_credentials
           (Printf.sprintf
              "%s: universe_domain %s, not the expected %s (to accept it: \
               ~universe_domain:%S, or GOOGLE_CLOUD_UNIVERSE_DOMAIN=%s)"
              (File.kind file) u expected u u))

(* The hosts of STS and IAM Credentials in universe U, from
   google-auth-library-python 2.7.0 to 2.16.0 (google/auth/external_account.py
   at 7ca711f, lines 439-445 and 454-460; removed in 2.16.1, 8b95515, for
   other universes): L.svc, svc, svc.L, L-svc, svc-L.p, then .U, where STS
   may have .mtls before .U. Since documented (2026-12-02,
   dev/notes/review.md): sts.L.rep[.mtls].U, the regional STS endpoints
   (docs.cloud.google.com/iam/docs/best-practices-for-using-workload-identity-federation,
   gcloud 594.0.1 cred_config.py lines 39-67, --sts-location), and
   iamcredentials.mtls.U (google-auth google/auth/iam.py lines 39-56 at
   google-cloud-python 16a402dc; cred_config.py lines 91-103 with mTLS). A
   label is [^.\s/\\]+ there; Gcloud_runtime.parse_url allows fewer
   characters. *)
let google_host ~universe service host =
  let suffix = "." ^ universe in
  let shape = function
    | ([ _; s ] | [ s ]) when s = service -> true
    | [ s; _ ] when s = service -> true
    | [ s; _; "rep" ] when s = service && service = "sts" -> true
    | [ l ] ->
        String.length l > String.length service + 1
        && String.ends_with ~suffix:("-" ^ service) l
    | [ l; "p" ] ->
        String.length l > String.length service + 1
        && String.starts_with ~prefix:(service ^ "-") l
    | _ -> false
  in
  String.ends_with ~suffix host
  &&
  let labels =
    String.split_on_char '.'
      (String.sub host 0 (String.length host - String.length suffix))
  in
  List.for_all (( <> ) "") labels
  && (shape labels
     ||
     match List.rev labels with
     | "mtls" :: r -> (
         match List.rev r with
         | [ s ] when s = service -> true
         | l -> service = "sts" && shape l)
     | _ -> false)

(* Where a subject token may come from over plain http: a cloud's metadata
   server, at its link-local address (Azure's and AWS's 169.254.169.254,
   AWS's IPv6 fd00:ec2::254: what gcloud's create-cred-config --azure and
   --aws write), or this machine. IP literals only, in their usual
   spelling. *)
let metadata_host host =
  Gcloud_runtime.is_loopback host
  || host = "[fd00:ec2::254]"
  ||
  match String.split_on_char '.' host with
  | [ "169"; "254"; c; d ] ->
      List.for_all
        (fun s ->
          s <> ""
          && String.length s <= 3
          && String.for_all (fun c -> c >= '0' && c <= '9') s
          && (s = "0" || s.[0] <> '0')
          && int_of_string s < 256)
        [ c; d ]
  | _ -> false

let check_urls ?(universe_domain = default_universe_domain) (file : File.t) =
  let universe = normal_universe universe_domain in
  let check kind field ?service url =
    let ok =
      match Gcloud_runtime.parse_url url with
      | None -> false
      | Some u -> (
          match service with
          | Some s -> u.scheme = "https" && google_host ~universe s u.host
          | None -> u.scheme = "https" || metadata_host u.host)
    in
    if ok then None
    else
      Some
        (Invalid_credentials
           (Printf.sprintf
              "%s: %s %s is not %s (if the file is trusted: ~trust_urls:true)"
              kind field
              (Gcloud_runtime.redact_url url)
              (match service with
              | Some "sts" -> "an https URL of STS in " ^ universe
              | Some s -> "an https URL of " ^ s ^ " in " ^ universe
              | None ->
                  "an https URL, or an http URL of a metadata server \
                   (169.254.0.0/16, fd00:ec2::254, loopback)")))
  in
  let first l = List.find_map Fun.id l in
  let rec go : File.t -> error option = function
    | External_account e ->
        let k = "external_account" in
        first
          [
            Option.bind e.token_url (check k "token_url" ~service:"sts");
            Option.bind e.token_info_url
              (check k "token_info_url" ~service:"sts");
            Option.bind e.service_account_impersonation_url
              (check k "service_account_impersonation_url"
                 ~service:"iamcredentials");
            (match e.credential_source with
            | Url_source { url; _ } -> check k "credential_source.url" url
            | File_source _ | Executable_source _ | Aws_source _ -> None);
          ]
    | External_authorized_user e ->
        let k = "external_account_authorized_user" in
        first
          [
            check k "token_url" ~service:"sts" e.token_url;
            Option.bind e.token_info_url
              (check k "token_info_url" ~service:"sts");
          ]
    | Impersonated i -> go i.source_credentials
    | Authorized_user _ | Service_account _ -> None
  in
  match go file with Some e -> Error e | None -> Ok ()

(* Where ADC looks *)

type source = Env_file of string | Well_known_file of string | Metadata_server

let nonempty getenv k =
  match getenv k with Some v when String.trim v <> "" -> Some v | _ -> None

let gcloud_dir ?(getenv = Sys.getenv_opt) ?(windows = Sys.win32) () =
  match nonempty getenv "CLOUDSDK_CONFIG" with
  | Some d -> Some d
  | None when windows -> (
      match nonempty getenv "APPDATA" with
      | Some d -> Some (Filename.concat d "gcloud")
      | None ->
          Option.map
            (fun d -> Filename.concat d "gcloud")
            (nonempty getenv "SystemDrive"))
  | None ->
      Option.map
        (fun h -> Filename.concat (Filename.concat h ".config") "gcloud")
        (nonempty getenv "HOME")

let well_known_file ?getenv ?windows () =
  Option.map
    (fun d -> Filename.concat d "application_default_credentials.json")
    (gcloud_dir ?getenv ?windows ())

let adc_source ?(getenv = Sys.getenv_opt) ?(file_exists = Sys.file_exists)
    ?windows () =
  match nonempty getenv "GOOGLE_APPLICATION_CREDENTIALS" with
  | Some f -> Env_file f
  | None -> (
      match well_known_file ~getenv ?windows () with
      | Some f when file_exists f -> Well_known_file f
      | _ -> Metadata_server)

let read_file_default path =
  match In_channel.with_open_bin path In_channel.input_all with
  | s -> Ok s
  | exception Sys_error m -> Error m

(* [project] in [core] of an INI file. *)
let ini_core_project s =
  let section = ref "" in
  List.find_map
    (fun line ->
      let line = String.trim line in
      if
        String.length line >= 2
        && line.[0] = '['
        && String.ends_with ~suffix:"]" line
      then (
        section := String.trim (String.sub line 1 (String.length line - 2));
        None)
      else
        match String.index_opt line '=' with
        | Some i when !section = "core" ->
            let k = String.trim (String.sub line 0 i) in
            let v =
              String.trim (String.sub line (i + 1) (String.length line - i - 1))
            in
            if k = "project" && v <> "" then Some v else None
        | _ -> None)
    (String.split_on_char '\n' s)

let env_project ?(getenv = Sys.getenv_opt) () =
  let nonempty k = match getenv k with Some "" -> None | v -> v in
  match nonempty "GOOGLE_CLOUD_PROJECT" with
  | Some p -> Some p
  | None -> nonempty "GCLOUD_PROJECT"

let gcloud_project ?(getenv = Sys.getenv_opt) ?(read_file = read_file_default)
    ?windows () =
  match nonempty getenv "CLOUDSDK_CORE_PROJECT" with
  | Some p -> Some p
  | None ->
      Option.bind (gcloud_dir ~getenv ?windows ()) (fun dir ->
          let active =
            match nonempty getenv "CLOUDSDK_ACTIVE_CONFIG_NAME" with
            | Some n -> n
            | None -> (
                match read_file (Filename.concat dir "active_config") with
                | Ok s when String.trim s <> "" -> String.trim s
                | _ -> "default")
          in
          match
            read_file
              (Filename.concat
                 (Filename.concat dir "configurations")
                 ("config_" ^ active))
          with
          | Ok s -> ini_core_project s
          | Error _ -> None)

(* JWTs *)

module Jwt = struct
  type signer = string -> (string, string) result

  let base64_with alphabet ~pad s =
    let n = String.length s in
    let b = Buffer.create ((n + 2) / 3 * 4) in
    let byte i = Char.code s.[i] in
    let emit v = Buffer.add_char b alphabet.[v land 63] in
    let i = ref 0 in
    while !i + 2 < n do
      let v = (byte !i lsl 16) lor (byte (!i + 1) lsl 8) lor byte (!i + 2) in
      emit (v lsr 18);
      emit (v lsr 12);
      emit (v lsr 6);
      emit v;
      i := !i + 3
    done;
    (match n - !i with
    | 1 ->
        let v = byte !i lsl 16 in
        emit (v lsr 18);
        emit (v lsr 12);
        if pad then Buffer.add_string b "=="
    | 2 ->
        let v = (byte !i lsl 16) lor (byte (!i + 1) lsl 8) in
        emit (v lsr 18);
        emit (v lsr 12);
        emit (v lsr 6);
        if pad then Buffer.add_char b '='
    | _ -> ());
    Buffer.contents b

  let base64url =
    base64_with
      "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
      ~pad:false

  let base64 =
    base64_with
      "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
      ~pad:true

  let base64url_decode s =
    let value = function
      | 'A' .. 'Z' as c -> Some (Char.code c - 65)
      | 'a' .. 'z' as c -> Some (Char.code c - 97 + 26)
      | '0' .. '9' as c -> Some (Char.code c - 48 + 52)
      | '-' | '+' -> Some 62
      | '_' | '/' -> Some 63
      | _ -> None
    in
    let s =
      match String.index_opt s '=' with Some i -> String.sub s 0 i | None -> s
    in
    let b = Buffer.create (String.length s * 3 / 4) in
    let acc = ref 0 and bits = ref 0 in
    try
      String.iter
        (fun c ->
          match value c with
          | None -> raise Exit
          | Some v ->
              acc := (!acc lsl 6) lor v;
              bits := !bits + 6;
              if !bits >= 8 then (
                bits := !bits - 8;
                Buffer.add_char b (Char.chr ((!acc lsr !bits) land 255))))
        s;
      if String.length s mod 4 = 1 then None else Some (Buffer.contents b)
    with Exit -> None

  let signing_input ~header ~claims =
    base64url (json_to_string header) ^ "." ^ base64url (json_to_string claims)

  let encode signer ~header ~claims =
    let input = signing_input ~header ~claims in
    Result.map (fun s -> input ^ "." ^ base64url s) (signer input)

  let header ?kid () =
    jobj
      ([ ("alg", jstr "RS256"); ("typ", jstr "JWT") ]
      @ match kid with Some k -> [ ("kid", jstr k) ] | None -> [])

  let claims jwt =
    match String.split_on_char '.' jwt with
    | [ _; c; _ ] ->
        Option.bind (base64url_decode c) (fun s ->
            Result.to_option (parse_json s))
    | _ -> None

  let expiry jwt =
    Option.bind (claims jwt) (fun c ->
        Option.join (Result.to_option (seconds c "exp")))
end

(* Dates *)

let days_from_civil y m d =
  let y = if m <= 2 then y - 1 else y in
  let era = (if y >= 0 then y else y - 399) / 400 in
  let yoe = y - (era * 400) in
  let doy = (((153 * ((m + 9) mod 12)) + 2) / 5) + d - 1 in
  let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
  (era * 146097) + doe - 719468

let parse_rfc3339 s =
  let s = String.trim s in
  try
    Scanf.sscanf s "%4d-%2d-%2d%c%2d:%2d:%2d%s%!" (fun y mo d t h mi sec rest ->
        if not (t = 'T' || t = 't' || t = ' ') then raise Exit;
        if mo < 1 || mo > 12 || d < 1 || d > 31 || h > 23 || mi > 59 || sec > 60
        then raise Exit;
        (* fraction *)
        let frac, rest =
          if rest <> "" && rest.[0] = '.' then (
            let i = ref 1 in
            while
              !i < String.length rest && rest.[!i] >= '0' && rest.[!i] <= '9'
            do
              incr i
            done;
            if !i = 1 then raise Exit;
            ( float_of_string ("0" ^ String.sub rest 0 !i),
              String.sub rest !i (String.length rest - !i) ))
          else (0., rest)
        in
        let offset =
          match rest with
          | "Z" | "z" -> 0
          | _ ->
              Scanf.sscanf rest "%c%2d:%2d%!" (fun sign oh om ->
                  let o = (oh * 3600) + (om * 60) in
                  match sign with '+' -> o | '-' -> -o | _ -> raise Exit)
        in
        Some
          ((float (days_from_civil y mo d) *. 86400.)
          +. float ((h * 3600) + (mi * 60) + sec - offset)
          +. frac))
  with _ -> None

(* Providers *)

module type IO = sig
  include Openapi_runner.IO

  val protect : 'a t -> 'a t

  type mutex

  val mutex : unit -> mutex
  val with_lock : mutex -> (unit -> 'a t) -> 'a t
end

let url_encode s =
  let b = Buffer.create (String.length s) in
  String.iter
    (function
      | ('A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '_' | '.' | '~') as c ->
          Buffer.add_char b c
      | c -> Printf.bprintf b "%%%02X" (Char.code c))
    s;
  Buffer.contents b

let form_encode fields =
  String.concat "&"
    (List.map (fun (k, v) -> url_encode k ^ "=" ^ url_encode v) fields)

(* What a token endpoint's error body says: OAuth's {"error",
   "error_description"}, or Google's {"error": {"status", "message"}}. *)
let refused ~url (r : Gcloud_runtime.raw) =
  let oauth =
    match parse_json r.body with
    | Ok j -> (
        match (mem "error" j, str j "error_description") with
        | Some (Jsont.String (e, _)), d ->
            Some (Some e, Option.value ~default:"" d)
        | Some (Jsont.Object _ as e), _ ->
            Some (str e "status", Option.value ~default:"" (str e "message"))
        | _ -> None)
    | Error _ -> None
  in
  let error, message =
    match oauth with
    | Some (e, m) -> (e, m)
    | None ->
        let b = String.trim r.body in
        (None, if String.length b > 200 then String.sub b 0 200 ^ "..." else b)
  in
  Refused { url; status = r.status; error; message }

let rec status_of_error : Openapi_runner.error -> int option = function
  | Api { status; _ } | Status { status; _ } | Unexpected { status; _ } ->
      Some status
  | Rate_limited { error; _ } -> status_of_error error
  | Transport _ | Runtime _ -> None

(* FIPS 180-4, on Int32: native ints have 31 bits under wasm_of_ocaml.
   Only short strings are hashed here. *)
let sha256_k =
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
  let ( +: ) = Int32.add and ( ^: ) = Int32.logxor and ( &: ) = Int32.logand in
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
    let e = ref h.(4) and f = ref h.(5) and g = ref h.(6) and hh = ref h.(7) in
    for t = 0 to 63 do
      let s1 = rotr !e 6 ^: rotr !e 11 ^: rotr !e 25 in
      let ch = (!e &: !f) ^: (Int32.lognot !e &: !g) in
      let t1 = !hh +: s1 +: ch +: sha256_k.(t) +: w.(t) in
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

(* The OAuth 2.0 flow of installed applications (RFC 8252, with PKCE,
   RFC 7636): what is pure. The listener (gcloud-auth-consent) and the
   code exchange (Make) do the I/O. *)

module Consent = struct
  let authorization_endpoint = "https://accounts.google.com/o/oauth2/v2/auth"

  (* What Google's client files name (the console writes the first two;
     older files the others): accepted, never used. *)
  let google_auth_uris =
    [
      "https://accounts.google.com/o/oauth2/auth";
      "https://accounts.google.com/o/oauth2/v2/auth";
    ]

  let google_token_uris =
    [
      "https://oauth2.googleapis.com/token";
      "https://accounts.google.com/o/oauth2/token";
      "https://www.googleapis.com/oauth2/v4/token";
    ]

  type client = {
    client_id : string;
    client_secret : string;
    project_id : string option;
  }

  let bad m = Error (Invalid_credentials ("OAuth client file: " ^ m))

  let client_of_string ?(trust_urls = false) ?universe_domain
      ?(getenv = Sys.getenv_opt) s =
    let expected =
      normal_universe
        (match universe_domain with
        | Some u -> u
        | None -> (
            match getenv "GOOGLE_CLOUD_UNIVERSE_DOMAIN" with
            | Some u when String.trim u <> "" -> u
            | _ -> default_universe_domain))
    in
    match parse_json s with
    | Error e -> bad ("not JSON: " ^ e)
    | Ok j -> (
        match (mem "installed" j, mem "web" j) with
        | Some (Jsont.Object _ as c), _ -> (
            let url_ok allowed field =
              match str c field with
              | None -> Ok ()
              | Some u when trust_urls || List.mem (String.trim u) allowed ->
                  Ok ()
              | Some u ->
                  bad
                    (Printf.sprintf
                       "installed.%s is %s, not Google's (~trust_urls:true to \
                        accept the file; Google's endpoints are used anyway)"
                       field
                       (Gcloud_runtime.redact_url u))
            in
            let universe =
              normal_universe
                (Option.value
                   (str_nonempty c "universe_domain")
                   ~default:
                     (Option.value
                        (str_nonempty j "universe_domain")
                        ~default:default_universe_domain))
            in
            match
              ( str_nonempty c "client_id",
                str_nonempty c "client_secret",
                url_ok google_auth_uris "auth_uri",
                url_ok google_token_uris "token_uri" )
            with
            | None, _, _, _ -> bad "missing member \"installed.client_id\""
            | _, None, _, _ -> bad "missing member \"installed.client_secret\""
            | _, _, (Error _ as e), _ | _, _, _, (Error _ as e) -> e
            | Some _, Some _, Ok (), Ok () when universe <> expected ->
                bad
                  (Printf.sprintf
                     "universe_domain %s, not the expected %s (to accept it: \
                      ~universe_domain:%S, or GOOGLE_CLOUD_UNIVERSE_DOMAIN=%s)"
                     universe expected universe universe)
            | Some _, Some _, Ok (), Ok ()
              when universe <> default_universe_domain ->
                Error
                  (Unsupported
                     (Printf.sprintf
                        "user credentials in universe %s (only %s is supported)"
                        universe default_universe_domain))
            | Some client_id, Some client_secret, Ok (), Ok () ->
                Ok
                  {
                    client_id;
                    client_secret;
                    project_id = str_nonempty c "project_id";
                  })
        | None, Some _ ->
            Error
              (Unsupported
                 "OAuth client file: a web application client (\"web\"); the \
                  consent flow of installed applications needs a Desktop app \
                  client (\"installed\")")
        | _ -> bad "no \"installed\" object (not a Desktop app client's file)")

  (* PKCE *)

  let random_bytes ~random n =
    let s = random n in
    if String.length s <> n then
      invalid_arg
        (Printf.sprintf "Gcloud_auth.Consent: ~random gave %d bytes, not %d"
           (String.length s) n);
    s

  (* 32 random bytes: 43 characters of [A-Za-z0-9-_], RFC 7636 4.1's
     recommendation. *)
  let verifier ~random = Jwt.base64url (random_bytes ~random 32)
  let challenge verifier = Jwt.base64url (sha256 verifier)

  type session = {
    client : client;
    scopes : string list;
    port : int;
    state : string;
    verifier : string;
    login_hint : string option;
    url : string;
  }

  let redirect_path = "/"

  let redirect_uri_of_port port =
    Printf.sprintf "http://127.0.0.1:%d%s" port redirect_path

  let start ~random ?login_hint ?(prompt = []) ?(params = []) ~port ~scopes
      (client : client) =
    if port < 1 || port > 65535 then
      invalid_arg "Gcloud_auth.Consent.start: a port in [1, 65535]";
    if scopes = [] then invalid_arg "Gcloud_auth.Consent.start: no scope";
    let state = Jwt.base64url (random_bytes ~random 32) in
    let verifier = verifier ~random in
    if String.equal state verifier then
      invalid_arg
        "Gcloud_auth.Consent.start: ~random gave the same bytes twice (not a \
         random source)";
    (* What start sets (login_hint and prompt: their own arguments), and
       what would change the flow: response_mode=form_post makes the
       redirect a POST, which the listener does not take. *)
    let reserved =
      [
        "client_id";
        "redirect_uri";
        "response_type";
        "response_mode";
        "scope";
        "state";
        "code_challenge";
        "code_challenge_method";
        "access_type";
        "login_hint";
        "prompt";
        "client_secret";
      ]
    in
    List.iter
      (fun (k, _) ->
        if List.mem k reserved then
          invalid_arg ("Gcloud_auth.Consent.start: ~params sets " ^ k))
      params;
    let query =
      [
        ("client_id", client.client_id);
        ("redirect_uri", redirect_uri_of_port port);
        ("response_type", "code");
        ("scope", String.concat " " scopes);
        ("state", state);
        ("code_challenge", challenge verifier);
        ("code_challenge_method", "S256");
        ("access_type", "offline");
      ]
      @ (match login_hint with Some h -> [ ("login_hint", h) ] | None -> [])
      @ (match prompt with
        | [] -> []
        | p -> [ ("prompt", String.concat " " p) ])
      @ params
    in
    {
      client;
      scopes;
      port;
      state;
      verifier;
      login_hint;
      url = authorization_endpoint ^ "?" ^ form_encode query;
    }

  let url s = s.url
  let redirect_uri s = redirect_uri_of_port s.port
  let port s = s.port
  let client s = s.client
  let scopes s = s.scopes
  let login_hint s = s.login_hint

  (* The redirect *)

  type code = { code : string; scope : string option }
  type outcome = Ignored | Code of code | Failed of error

  let constant_time_equal a b =
    String.length a = String.length b
    &&
    let d = ref 0 in
    String.iteri (fun i c -> d := !d lor (Char.code c lxor Char.code b.[i])) a;
    !d = 0

  let pct_decode s =
    let n = String.length s in
    let b = Buffer.create n in
    let hex c =
      match c with
      | '0' .. '9' -> Some (Char.code c - 48)
      | 'a' .. 'f' -> Some (Char.code c - 87)
      | 'A' .. 'F' -> Some (Char.code c - 55)
      | _ -> None
    in
    let rec go i =
      if i < n then
        match s.[i] with
        | '+' ->
            Buffer.add_char b ' ';
            go (i + 1)
        | '%' when i + 2 < n -> (
            match (hex s.[i + 1], hex s.[i + 2]) with
            | Some h, Some l ->
                Buffer.add_char b (Char.chr ((h * 16) + l));
                go (i + 3)
            | _ ->
                Buffer.add_char b '%';
                go (i + 1))
        | c ->
            Buffer.add_char b c;
            go (i + 1)
    in
    go 0;
    Buffer.contents b

  (* Text from the redirect's query (attacker-controlled), for an error
     message: printable ASCII, at most [max] characters. *)
  let sanitize ?(max = 200) s =
    let s = if String.length s > max then String.sub s 0 max ^ "..." else s in
    String.map (fun c -> if c >= ' ' && c <= '~' then c else '?') s

  let page ~status ~reason body =
    let body =
      "<!DOCTYPE html>\n<html><head><meta charset=\"utf-8\"><title>" ^ reason
      ^ "</title></head><body><p>" ^ body ^ "</p></body></html>\n"
    in
    Printf.sprintf
      "HTTP/1.1 %d %s\r\n\
       Content-Type: text/html; charset=utf-8\r\n\
       Content-Length: %d\r\n\
       Cache-Control: no-store\r\n\
       Referrer-Policy: no-referrer\r\n\
       X-Content-Type-Options: nosniff\r\n\
       Connection: close\r\n\
       \r\n\
       %s"
      status reason (String.length body) body

  let page_ok =
    page ~status:200 ~reason:"OK"
      "The authorization was received: you can close this window."

  let page_failed =
    page ~status:400 ~reason:"Bad Request"
      "The authorization failed: see the program's messages."

  let page_not_found = page ~status:404 ~reason:"Not Found" "Not found."
  let page_bad_host = page ~status:400 ~reason:"Bad Request" "Bad request."

  let page_bad_method =
    page ~status:405 ~reason:"Method Not Allowed" "Method not allowed."

  let page_too_large =
    page ~status:431 ~reason:"Request Header Fields Too Large" "Too large."

  let max_request = 8192
  let failed m = (Failed (Invalid_credentials ("consent: " ^ m)), page_failed)

  let handle s head =
    let lines = String.split_on_char '\n' head in
    let lines =
      List.map
        (fun l ->
          let n = String.length l in
          if n > 0 && l.[n - 1] = '\r' then String.sub l 0 (n - 1) else l)
        lines
    in
    let header name =
      List.find_map
        (fun l ->
          match String.index_opt l ':' with
          | Some i
            when String.lowercase_ascii (String.trim (String.sub l 0 i)) = name
            ->
              Some
                (String.trim (String.sub l (i + 1) (String.length l - i - 1)))
          | _ -> None)
        (match lines with _ :: r -> r | [] -> [])
    in
    match lines with
    | [] -> (Ignored, page_not_found)
    | request_line :: _ -> (
        match String.split_on_char ' ' request_line with
        | [ meth; target; version ]
          when String.starts_with ~prefix:"HTTP/1." version -> (
            let path, query =
              match String.index_opt target '?' with
              | Some i ->
                  ( String.sub target 0 i,
                    String.sub target (i + 1) (String.length target - i - 1) )
              | None -> (target, "")
            in
            let host_ok =
              match header "host" with
              | Some h ->
                  String.lowercase_ascii h
                  = Printf.sprintf "127.0.0.1:%d" s.port
              | None -> false
            in
            if path <> redirect_path then (Ignored, page_not_found)
            else if not host_ok then (Ignored, page_bad_host)
            else if meth <> "GET" then (Ignored, page_bad_method)
            else
              let params =
                List.filter_map
                  (fun kv ->
                    if kv = "" then None
                    else
                      match String.index_opt kv '=' with
                      | Some i ->
                          Some
                            ( pct_decode (String.sub kv 0 i),
                              pct_decode
                                (String.sub kv (i + 1)
                                   (String.length kv - i - 1)) )
                      | None -> Some (pct_decode kv, ""))
                  (String.split_on_char '&' query)
              in
              let one k =
                match List.filter (fun (n, _) -> n = k) params with
                | [] -> Ok None
                | [ (_, v) ] -> Ok (Some v)
                | _ -> Error k
              in
              match (one "state", one "code", one "error") with
              | Error k, _, _ | _, Error k, _ | _, _, Error k ->
                  failed ("the redirect has several " ^ k ^ " parameters")
              (* Not a redirect (a web page's <img> sends a bare GET /,
                 the right Host included): ignored, not the end of the
                 flow. *)
              | Ok None, Ok None, Ok None -> (Ignored, page_not_found)
              | Ok None, _, _ -> failed "the redirect has no state"
              | Ok (Some st), _, _ when not (constant_time_equal st s.state) ->
                  failed
                    "the redirect's state is not this session's (a redirect of \
                     another authorization)"
              | Ok (Some _), _, Ok (Some e) ->
                  let description =
                    match one "error_description" with
                    | Ok (Some d) -> sanitize d
                    | _ -> ""
                  in
                  ( Failed
                      (Refused
                         {
                           url = authorization_endpoint;
                           status = 302;
                           error = Some (sanitize ~max:64 e);
                           message =
                             (if description <> "" then description
                              else "the authorization was not granted");
                         }),
                    page_failed )
              | Ok (Some _), Ok (Some code), Ok None when code <> "" ->
                  let scope =
                    match one "scope" with Ok v -> v | Error _ -> None
                  in
                  (Code { code; scope }, page_ok)
              | Ok (Some _), _, Ok None -> failed "the redirect has no code")
        | _ -> (Ignored, page_bad_method))

  type identity = {
    sub : string;
    email : string option;
    email_verified : bool;
    hosted_domain : string option;
  }

  let google_issuers = [ "https://accounts.google.com"; "accounts.google.com" ]

  (* The claims of the ID token of a token response, read but not
     verified: received from Google's token endpoint over TLS, in
     exchange for the code, the client's secret and the PKCE verifier,
     which OpenID Connect Core 1.0, 3.1.3.7, item 6 allows in place of
     checking the signature ("If the ID Token is received via direct
     communication between the Client and the Token Endpoint ..., the TLS
     server validation MAY be used to validate the issuer in place of
     checking the token signature"), as Google's OpenID Connect page says
     for this case. The issuer, the audience (the client id) and the
     expiry are checked (items 2, 3, 9). Anything else: no identity. *)
  let identity_of_id_token ~client_id ~now jwt =
    match Jwt.claims jwt with
    | None -> None
    | Some c -> (
        let aud_ok =
          match mem "aud" c with
          | Some (Jsont.String (a, _)) -> a = client_id
          | Some (Jsont.Array _) -> List.mem client_id (strings c "aud")
          | _ -> false
        in
        let iss_ok =
          match str c "iss" with
          | Some i -> List.mem i google_issuers
          | None -> false
        in
        let exp_ok =
          match num c "exp" with Some e -> now < e | None -> false
        in
        match str_nonempty c "sub" with
        | Some sub when aud_ok && iss_ok && exp_ok ->
            Some
              {
                sub;
                email = str_nonempty c "email";
                email_verified =
                  (match mem "email_verified" c with
                  | Some (Jsont.Bool (b, _)) -> b
                  | Some (Jsont.String (s, _)) -> s = "true"
                  | _ -> false);
                hosted_domain = str_nonempty c "hd";
              }
        | _ -> None)

  type grant = {
    user : File.authorized_user;
    token : token;
    granted_scopes : string list;
    identity : identity option;
  }

  let check_login_hint s g =
    let fail m = Error (Invalid_credentials ("consent: " ^ m)) in
    match (s.login_hint, g.identity) with
    | None, _ -> fail "no login_hint to check the account against"
    | Some _, None ->
        fail
          "no usable ID token in the grant to check the account (ask for the \
           scopes openid and email)"
    | Some hint, Some id when not (String.contains hint '@') ->
        if String.equal hint id.sub then Ok ()
        else fail "the account that consented is not login_hint's (its sub)"
    | Some _, Some { email = None; _ } ->
        fail
          "no email in the grant's ID token to check the account (ask for the \
           email scope)"
    | Some _, Some { email_verified = false; _ } ->
        fail "the email of the grant's ID token is not verified"
    | Some hint, Some { email = Some e; _ } ->
        if String.lowercase_ascii hint = String.lowercase_ascii e then Ok ()
        else
          fail
            (Printf.sprintf
               "the account that consented (%s) is not login_hint's"
               (sanitize ~max:254 e))
end

module type S = sig
  type 'a io

  type http = {
    send :
      ?timeout:float ->
      ?attempts:int ->
      Openapi_runner.http_request ->
      (Gcloud_runtime.raw, string) result io;
    now : unit -> float;
  }

  val make_http :
    now:(unit -> float) ->
    run:
      (timeout:float option ->
      retry:Openapi_runner.Retry.t ->
      Gcloud_runtime.raw Gcloud_runtime.op ->
      (Gcloud_runtime.raw, Openapi_runner.error) result io) ->
    http

  type provider = unit -> (token, error) result io
  type credentials

  val credentials :
    ?margin:float ->
    ?cooldown:float ->
    ?quota_project:string ->
    ?project_id:(unit -> string option io) ->
    ?universe_domain:string ->
    now:(unit -> float) ->
    describe:string ->
    provider ->
    credentials

  val static : ?quota_project:string -> string -> credentials
  val token : credentials -> (token, error) result io
  val invalidate : credentials -> token -> unit
  val headers : credentials -> token -> (string * string) list

  val credentials_provider :
    credentials ->
    ?rejected:(string * string) list ->
    unit ->
    (string * string) list io

  val fixed_headers : credentials -> (string * string) list option
  val with_quota_project : string option -> credentials -> credentials
  val quota_project : credentials -> string option
  val project_id : credentials -> string option io
  val universe_domain : credentials -> string
  val describe : credentials -> string

  val authorize :
    credentials ->
    ((string * string) list -> ('a, Openapi_runner.error) result io) ->
    ('a, Gcloud_runtime.error) result io

  val authorized_user :
    http -> ?scopes:string list -> File.authorized_user -> provider

  val authorized_user_id_token : http -> File.authorized_user -> provider

  val exchange_code :
    http -> Consent.session -> Consent.code -> (Consent.grant, error) result io

  val of_grant :
    http ->
    ?quota_project:string ->
    ?describe:string ->
    Consent.grant ->
    credentials

  val external_authorized_user :
    http ->
    ?trust_urls:bool ->
    ?universe_domain:string ->
    File.external_authorized_user ->
    provider

  val service_account :
    http ->
    signer:Jwt.signer ->
    ?scopes:string list ->
    ?subject:string ->
    File.service_account ->
    provider

  val self_signed_jwt :
    now:(unit -> float) ->
    signer:Jwt.signer ->
    ?lifetime:float ->
    [ `Audience of string | `Scopes of string list ] ->
    File.service_account ->
    provider

  module Metadata : sig
    val host : ?getenv:(string -> string option) -> unit -> string

    val detect :
      http ->
      ?getenv:(string -> string option) ->
      ?read_file:(string -> (string, string) result) ->
      unit ->
      bool io

    val get :
      http ->
      ?getenv:(string -> string option) ->
      ?query:(string * string) list ->
      string ->
      (string, error) result io

    val token :
      http ->
      ?getenv:(string -> string option) ->
      ?scopes:string list ->
      ?account:string ->
      unit ->
      provider

    val id_token :
      http ->
      ?getenv:(string -> string option) ->
      ?account:string ->
      ?full:bool ->
      ?licenses:bool ->
      audience:string ->
      unit ->
      provider

    val project_id :
      http ->
      ?getenv:(string -> string option) ->
      unit ->
      (string, error) result io

    val email :
      http ->
      ?getenv:(string -> string option) ->
      ?account:string ->
      unit ->
      (string, error) result io

    val universe_domain :
      http ->
      ?getenv:(string -> string option) ->
      unit ->
      (string, error) result io
  end

  val impersonated :
    http ->
    source:credentials ->
    ?delegates:string list ->
    ?lifetime:int ->
    ?scopes:string list ->
    ?universe_domain:string ->
    ?subject:string ->
    string ->
    provider

  val impersonated_id_token :
    http ->
    source:credentials ->
    ?delegates:string list ->
    ?include_email:bool ->
    ?universe_domain:string ->
    audience:string ->
    string ->
    provider

  val sts_exchange :
    http ->
    ?url:string ->
    ?client:string * string ->
    ?options:string ->
    audience:string ->
    subject_token_type:string ->
    scopes:string list ->
    string ->
    (token, error) result io

  val external_account :
    http ->
    ?trust_urls:bool ->
    ?universe_domain:string ->
    ?read_file:(string -> (string, string) result) ->
    ?scopes:string list ->
    File.external_account ->
    provider

  val of_file :
    http ->
    ?trust_urls:bool ->
    ?universe_domain:string ->
    ?getenv:(string -> string option) ->
    ?read_file:(string -> (string, string) result) ->
    ?signer_of_pem:(string -> (Jwt.signer, string) result) ->
    ?scopes:string list ->
    ?quota_project:string ->
    ?describe:string ->
    ?subject:string ->
    File.t ->
    (credentials, error) result

  val default :
    http ->
    ?trust_urls:bool ->
    ?universe_domain:string ->
    ?getenv:(string -> string option) ->
    ?read_file:(string -> (string, string) result) ->
    ?file_exists:(string -> bool) ->
    ?windows:bool ->
    ?signer_of_pem:(string -> (Jwt.signer, string) result) ->
    ?scopes:string list ->
    ?quota_project:string ->
    ?subject:string ->
    unit ->
    (credentials, error) result io
end

module Make (Io : IO) = struct
  type 'a io = 'a Io.t

  let ( let* ) = Io.bind
  let return = Io.return

  type http = {
    send :
      ?timeout:float ->
      ?attempts:int ->
      Openapi_runner.http_request ->
      (Gcloud_runtime.raw, string) result Io.t;
    now : unit -> float;
  }

  let make_http ~now ~run =
    let send ?timeout ?(attempts = 3) (r : Openapi_runner.http_request) =
      let meth =
        match r.meth with
        | "POST" -> `POST
        | "PUT" -> `PUT
        | "PATCH" -> `PATCH
        | "DELETE" -> `DELETE
        | _ -> `GET
      in
      let is_ct (k, _) = String.lowercase_ascii k = "content-type" in
      let body =
        Option.map
          (fun data ->
            let content_type =
              match List.find_opt is_ct r.headers with
              | Some (_, v) -> v
              | None -> "application/octet-stream"
            in
            Openapi_runtime.Raw_body { content_type; data })
          r.body
      in
      match Gcloud_runtime.parse_url r.url with
      | None -> return (Error "not an absolute http(s) URL")
      | Some u ->
          (* The URL as given: its origin, then its path and query (a base
             URL would lose a final /). Token requests are safe to repeat:
             retried after a 5xx or a transport error whatever their
             method. *)
          let op =
            Openapi_runtime.make ~meth
              ~base_url:(Gcloud_runtime.url_origin u)
              ~path:u.target
              ~headers:(List.filter (fun h -> not (is_ct h)) r.headers)
              ?body ~idempotent:true ~response:Openapi_runtime.Raw ()
          in
          let retry =
            Openapi_runner.Retry.make ~max_retries:(max 0 (attempts - 1)) ()
          in
          let* r = run ~timeout ~retry op in
          let rec response : Openapi_runner.error -> _ = function
            | Status { status; body; _ } | Unexpected { status; body; _ } ->
                Ok { Gcloud_runtime.status; headers = []; body }
            | Api { status; _ } ->
                Ok { Gcloud_runtime.status; headers = []; body = "" }
            | Rate_limited { error; _ } -> response error
            | Transport m | Runtime m -> Error m
          in
          return (match r with Ok raw -> Ok raw | Error e -> response e)
    in
    { send; now }

  type provider = unit -> (token, error) result Io.t

  type credentials = {
    describe : string;
    get : unit -> (token, error) result Io.t;
    drop : token -> unit;
    refreshable : bool;
    fixed : string option;
    quota_project : string option;
    project_id : unit -> string option Io.t;
    universe_domain : string;
  }

  let credentials ?(margin = refresh_margin) ?(cooldown = 15.) ?quota_project
      ?project_id ?(universe_domain = default_universe_domain) ~now ~describe
      (provider : provider) =
    let current = ref None and pending = ref None in
    (* No refresh before this time, while the current token is valid. *)
    let quiet_until = ref neg_infinity in
    (* The refreshes completed, and the last one's result: who waited for
       the lock during a refresh takes its result (direct-style I/O
       serialises callers) rather than refresh again. A cancelled refresh
       does not complete. *)
    let generation = ref 0 and last = ref None in
    let lock = Io.mutex () in
    let within m (t : token) =
      match t.expiry with None -> false | Some e -> now () >= e -. m
    in
    let usable () =
      match !current with
      | Some t when not (within margin t) -> Some t
      | Some t when (not (within 0. t)) && now () < !quiet_until -> Some t
      | _ -> None
    in
    let refresh () =
      let finished = ref false in
      let p =
        let* r =
          Io.catch provider (fun e ->
              return
                (Error
                   (Invalid_credentials (describe ^ ": " ^ Printexc.to_string e))))
        in
        finished := true;
        pending := None;
        (* The current token, unless invalidated meanwhile. *)
        let r =
          match (r, !current) with
          | Ok t, _ when within 0. t ->
              Error
                (Invalid_credentials
                   (describe ^ ": the token received has already expired"))
          | Ok t, _ ->
              current := Some t;
              (* A token already within the margin (a metadata server may
                 hand back the one it has) would otherwise be refreshed on
                 every call. *)
              quiet_until :=
                if within margin t then now () +. cooldown else neg_infinity;
              Ok t
          | Error _, Some s when not (within 0. s) ->
              quiet_until := now () +. cooldown;
              Ok s
          | (Error _ as e), _ -> e
        in
        incr generation;
        last := Some r;
        return r
      in
      (* With promise-based I/O the refresh is still running: concurrent
         callers share it. With direct-style I/O it is over. *)
      if not !finished then pending := Some p;
      Io.protect p
    in
    let get () =
      match usable () with
      | Some t -> return (Ok t)
      | None -> (
          match !pending with
          | Some p -> Io.protect p
          | None ->
              let g = !generation in
              Io.with_lock lock (fun () ->
                  match (usable (), !pending, !last) with
                  | Some t, _, _ -> return (Ok t)
                  | None, Some p, _ -> Io.protect p
                  | None, None, Some r when !generation <> g -> return r
                  | None, None, _ -> refresh ()))
    in
    let drop (t : token) =
      match !current with
      | Some c when c.token = t.token ->
          current := None;
          quiet_until := neg_infinity
      | _ -> ()
    in
    let project_id =
      match project_id with
      | None -> fun () -> return None
      | Some f -> (
          let cached = ref None in
          fun () ->
            match !cached with
            | Some p -> return p
            | None ->
                (* Not found (a metadata server failing for a moment) is
                   asked again. *)
                let* p = f () in
                if p <> None then cached := Some p;
                return p)
    in
    {
      describe;
      get;
      drop;
      refreshable = true;
      fixed = None;
      quota_project;
      project_id;
      universe_domain;
    }

  let static ?quota_project t =
    {
      describe = "access token";
      get = (fun () -> return (Ok { token = t; expiry = None }));
      drop = ignore;
      refreshable = false;
      fixed = Some t;
      quota_project;
      project_id = (fun () -> return None);
      universe_domain = default_universe_domain;
    }

  let token c = c.get ()
  let invalidate c t = c.drop t

  let headers c t =
    ("Authorization", "Bearer " ^ t.token)
    ::
    (match c.quota_project with
    | Some p -> [ ("x-goog-user-project", p) ]
    | None -> [])

  (* The token of a request's Authorization header. *)
  let bearer headers =
    List.find_map
      (fun (k, v) ->
        let p = "Bearer " in
        if
          String.lowercase_ascii k = "authorization"
          && String.starts_with ~prefix:p v
        then
          Some
            (String.sub v (String.length p) (String.length v - String.length p))
        else None)
      headers

  let credentials_provider c ?rejected () =
    (* Only if still the current token: requests refused with the same
       token renew it once, and a late 401 does not drop a token renewed
       since. *)
    (match Option.bind rejected bearer with
    | Some token -> c.drop { token; expiry = None }
    | None -> ());
    let* t = c.get () in
    match t with
    | Ok t -> return (headers c t)
    | Error e -> Io.fail (Gcloud_runtime.Error (Gcloud_runtime.Auth e))

  let fixed_headers c =
    Option.map (fun token -> headers c { token; expiry = None }) c.fixed

  let with_quota_project q c = { c with quota_project = q }
  let quota_project c = c.quota_project
  let project_id c = c.project_id ()
  let universe_domain c = c.universe_domain
  let describe c = c.describe

  let authorize c send =
    let once () =
      let* t = c.get () in
      match t with
      | Error e -> return (Error (Gcloud_runtime.Auth e))
      | Ok t ->
          let* r = send (headers c t) in
          return (Ok (t, r))
    in
    let finish = function
      | Error e -> Error e
      | Ok (_, Ok v) -> Ok v
      | Ok (_, Error e) -> Error (Gcloud_runtime.of_runner_error e)
    in
    let* r = once () in
    match r with
    | Ok (t, Error e) when c.refreshable && status_of_error e = Some 401 ->
        c.drop t;
        let* r = once () in
        return (finish r)
    | r -> return (finish r)

  (* Token endpoints *)

  let post_form http ?(headers = []) url fields =
    http.send
      {
        meth = "POST";
        url;
        headers =
          ("Content-Type", "application/x-www-form-urlencoded") :: headers;
        body = Some (form_encode fields);
      }

  let post_json http ~headers url j =
    http.send
      {
        meth = "POST";
        url;
        headers = ("Content-Type", "application/json") :: headers;
        body = Some (json_to_string j);
      }

  (* A 2xx JSON body, decoded with [f]; errors otherwise. *)
  let answer ~url f = function
    | Error message -> Error (Unreachable { url; message })
    | Ok (r : Gcloud_runtime.raw) when r.status < 200 || r.status >= 300 ->
        Error (refused ~url r)
    | Ok r -> (
        match parse_json r.body with
        | Error e -> Error (Unreachable { url; message = "not JSON: " ^ e })
        | Ok j -> (
            match f j with
            | Ok v -> Ok v
            | Error m -> Error (Unreachable { url; message = m })))

  (* An OAuth token response. [expires_in] may be required (STS). *)
  let oauth_token http ?(require_expiry = false) ?(field = "access_token") j =
    match (str_nonempty j field, seconds j "expires_in") with
    | None, _ -> Error ("no " ^ field ^ " in the response")
    | Some _, Error m -> Error m
    | Some _, Ok None when require_expiry ->
        Error "no expires_in in the response"
    | Some token, Ok e ->
        Ok { token; expiry = Option.map (fun s -> http.now () +. s) e }

  let not_default_universe what = function
    | Some u when u <> default_universe_domain ->
        Some
          (Unsupported
             (Printf.sprintf "%s in universe %s (only %s is supported)" what u
                default_universe_domain))
    | _ -> None

  let refresh_grant http ?scopes ~decode (f : File.authorized_user) =
    let refresh_token = ref f.refresh_token in
    fun () ->
      match not_default_universe "user credentials" f.universe_domain with
      | Some e -> return (Error e)
      | None ->
          let url = oauth_token_url in
          let* r =
            post_form http url
              ([
                 ("grant_type", "refresh_token");
                 ("client_id", f.client_id);
                 ("client_secret", f.client_secret);
                 ("refresh_token", !refresh_token);
               ]
              @
              match scopes with
              | Some s -> [ ("scope", String.concat " " s) ]
              | None -> [])
          in
          return
            (answer ~url
               (fun j ->
                 Option.iter
                   (fun t -> refresh_token := t)
                   (str_nonempty j "refresh_token");
                 decode j)
               r)

  let authorized_user http ?scopes f =
    refresh_grant http ?scopes ~decode:(oauth_token http) f

  let authorized_user_id_token http f =
    refresh_grant http f ~decode:(fun j ->
        match str_nonempty j "id_token" with
        | Some token -> Ok { token; expiry = Jwt.expiry token }
        | None -> Error "no id_token in the response (no openid scope)")

  (* The authorization code grant of the consent flow (Consent), at
     Google's token endpoint whatever the client file names (as the
     refresh grant of authorized_user, which then renews the token). *)
  let exchange_code http (s : Consent.session) (c : Consent.code) =
    let url = oauth_token_url in
    let client = Consent.client s in
    let* r =
      post_form http url
        [
          ("grant_type", "authorization_code");
          ("code", c.Consent.code);
          ("client_id", client.client_id);
          ("client_secret", client.client_secret);
          ("redirect_uri", Consent.redirect_uri s);
          ("code_verifier", s.Consent.verifier);
        ]
    in
    return
      (answer ~url
         (fun j ->
           match (oauth_token http j, str_nonempty j "refresh_token") with
           | Error m, _ -> Error m
           | Ok _, None ->
               Error
                 "no refresh_token in the response (the grant gives an access \
                  token only; Google documents one for installed applications: \
                  ~prompt:[\"consent\"] asks the user again, which gives one)"
           | Ok token, Some refresh_token ->
               let granted =
                 match str j "scope" with
                 | Some s ->
                     List.filter (( <> ) "") (String.split_on_char ' ' s)
                 | None -> (
                     match c.Consent.scope with
                     | Some s ->
                         List.filter (( <> ) "") (String.split_on_char ' ' s)
                     | None -> [])
               in
               Ok
                 {
                   Consent.user =
                     {
                       File.client_id = client.client_id;
                       client_secret = client.client_secret;
                       refresh_token;
                       quota_project_id = None;
                       universe_domain = None;
                     };
                   token;
                   granted_scopes = granted;
                   identity =
                     Option.bind
                       (str_nonempty j "id_token")
                       (Consent.identity_of_id_token ~client_id:client.client_id
                          ~now:(http.now ()));
                 })
         r)

  (* The grant's access token first, then the refresh grant. *)
  let of_grant http ?quota_project ?(describe = "user credentials (consent)")
      (g : Consent.grant) =
    let first = ref (Some g.token) in
    let refresh = authorized_user http g.user in
    credentials ?quota_project ~now:http.now ~describe (fun () ->
        match !first with
        (* Not once it has expired (used late, the cache would take it
           as a failure once before refreshing). *)
        | Some { expiry = Some e; _ } when http.now () >= e ->
            first := None;
            refresh ()
        | Some t ->
            first := None;
            return (Ok t)
        | None -> refresh ())

  (* The claims of a JWT grant; [sub]: the user of a domain-wide
     delegation (google-auth service_account.py, impersonated_credentials.py
     with a subject). *)
  let grant_claims ~iss ~scopes ?subject iat =
    jobj
      ([
         ("iss", jstr iss);
         ("scope", jstr (String.concat " " scopes));
         (* Not [token_uri]: the Python library's constant. *)
         ("aud", jstr oauth_token_url);
         ("iat", Jsont.Json.number iat);
         ("exp", Jsont.Json.number (iat +. 3600.));
       ]
      @ match subject with Some s -> [ ("sub", jstr s) ] | None -> [])

  (* Domain-wide delegation needs the caller's scopes: those a Workspace
     administrator allowed the service account's client id, which
     cloud-platform (the default otherwise) almost never is (review 3,
     7). *)
  let delegation_error ?subject scopes =
    match (subject, scopes) with
    | Some "", _ ->
        Some "~subject (domain-wide delegation) is empty: no user to act as"
    | Some _, (None | Some []) ->
        Some
          "~subject (domain-wide delegation) needs ~scopes: those the domain's \
           administrator allowed the service account's client id \
           (cloud-platform, the default otherwise, almost never is)"
    | _ -> None

  let delegation_scopes what ?subject scopes =
    match delegation_error ?subject scopes with
    | Some m -> invalid_arg ("Gcloud_auth." ^ what ^ ": " ^ m)
    | None -> Option.value scopes ~default:[ cloud_platform_scope ]

  let service_account http ~signer ?scopes ?subject (f : File.service_account) =
    let scopes = delegation_scopes "service_account" ?subject scopes in
    fun () ->
      let iat = Float.round (http.now ()) in
      let claims = grant_claims ~iss:f.client_email ~scopes ?subject iat in
      match
        Jwt.encode signer ~header:(Jwt.header ?kid:f.private_key_id ()) ~claims
      with
      | Error m -> return (Error (Invalid_credentials ("signing: " ^ m)))
      | Ok assertion ->
          let url = f.token_uri in
          let* r =
            post_form http url
              [ ("grant_type", jwt_bearer_grant); ("assertion", assertion) ]
          in
          return (answer ~url (oauth_token http) r)

  let self_signed_jwt ~now ~signer ?(lifetime = 3600.) target
      (f : File.service_account) () =
    let iat = Float.round (now ()) in
    let exp = iat +. lifetime in
    let claims =
      jobj
        ([ ("iss", jstr f.client_email); ("sub", jstr f.client_email) ]
        @ (match target with
          | `Audience a -> [ ("aud", jstr a) ]
          | `Scopes s -> [ ("scope", jstr (String.concat " " s)) ])
        @ [ ("iat", Jsont.Json.number iat); ("exp", Jsont.Json.number exp) ])
    in
    return
      (match
         Jwt.encode signer ~header:(Jwt.header ?kid:f.private_key_id ()) ~claims
       with
      | Ok token -> Ok { token; expiry = Some exp }
      | Error m -> Error (Invalid_credentials ("signing: " ^ m)))

  module Metadata = struct
    let host ?(getenv = Sys.getenv_opt) () =
      match nonempty getenv "GCE_METADATA_HOST" with
      | Some h -> h
      | None -> (
          match nonempty getenv "GCE_METADATA_ROOT" with
          | Some h -> h
          | None -> metadata_default_host)

    let flavor = ("Metadata-Flavor", "Google")

    let is_google (r : Gcloud_runtime.raw) =
      List.exists
        (fun (k, v) ->
          String.lowercase_ascii k = "metadata-flavor"
          && String.trim v = "Google")
        r.headers

    let url ?getenv ?(query = []) path =
      let q = match query with [] -> "" | q -> "?" ^ form_encode q in
      Printf.sprintf "http://%s/computeMetadata/v1/%s%s" (host ?getenv ()) path
        q

    (* The Python library makes 5 attempts. *)
    let fetch http ?getenv ?query path =
      let url = url ?getenv ?query path in
      let* r =
        http.send ~attempts:5
          { meth = "GET"; url; headers = [ flavor ]; body = None }
      in
      return
        (match r with
        | Error message -> Error (Unreachable { url; message })
        | Ok r when r.status >= 200 && r.status < 300 && not (is_google r) ->
            Error
              (Unreachable
                 { url; message = "no Metadata-Flavor: Google in the answer" })
        | Ok r -> Ok (url, r))

    let get http ?getenv ?query path =
      let* r = fetch http ?getenv ?query path in
      return
        (match r with
        | Error e -> Error e
        | Ok (_, r) when r.status >= 200 && r.status < 300 -> Ok r.body
        | Ok (url, r) -> Error (refused ~url r))

    (* Set by Cloud Run (services, jobs), Cloud Functions and App Engine,
       where the DMI product name may not be readable. *)
    let serverless_vars =
      [ "K_SERVICE"; "CLOUD_RUN_JOB"; "FUNCTION_TARGET"; "GAE_SERVICE" ]

    let detect http ?(getenv = Sys.getenv_opt) ?(read_file = read_file_default)
        () =
      let google_dmi () =
        (not Sys.win32)
        &&
        match read_file "/sys/class/dmi/id/product_name" with
        | Ok s -> String.starts_with ~prefix:"Google" (String.trim s)
        | Error _ -> false
      in
      if getenv "NO_GCE_CHECK" = Some "true" then return false
        (* The Python library answers [ping || google_dmi]: with this DMI
           product name, true whatever the ping says. *)
      else if google_dmi () then return true
      else
        let ip =
          Option.value ~default:metadata_default_ip
            (nonempty getenv "GCE_METADATA_IP")
        in
        let float k = Option.bind (nonempty getenv k) float_of_string_opt in
        (* The Python library's 3 attempts of 3 s each take about 10 s off
           Google Cloud, where 169.254.169.254 is often dropped silently.
           They are kept where the environment says Google Cloud; elsewhere
           one attempt of 1 s (a metadata server answers in milliseconds). *)
        let hint =
          List.exists (fun v -> nonempty getenv v <> None) serverless_vars
        in
        let timeout =
          Option.value
            (float "GCE_METADATA_TIMEOUT")
            ~default:(if hint then 3. else 1.)
        in
        let attempts =
          match float "GCE_METADATA_DETECT_RETRIES" with
          | Some n -> max 1 (int_of_float n)
          | None -> if hint then 3 else 1
        in
        let* r =
          http.send ~timeout ~attempts
            {
              meth = "GET";
              url = "http://" ^ ip;
              headers = [ flavor ];
              body = None;
            }
        in
        return
          (match r with
          | Ok r -> r.status = 200 && is_google r
          | Error _ -> false)

    let account_path account rest =
      Printf.sprintf "instance/service-accounts/%s/%s"
        (Option.value ~default:"default" account)
        rest

    let token http ?getenv ?scopes ?account () () =
      let query =
        match scopes with
        | Some s -> [ ("scopes", String.concat "," s) ]
        | None -> []
      in
      let* r = fetch http ?getenv ~query (account_path account "token") in
      return
        (match r with
        | Error e -> Error e
        | Ok (url, r) -> answer ~url (oauth_token http) (Ok r))

    let id_token http ?getenv ?account ?(full = false) ?(licenses = false)
        ~audience () () =
      let query =
        [ ("audience", audience) ]
        @ (if full then [ ("format", "full") ] else [])
        @ if full && licenses then [ ("licenses", "TRUE") ] else []
      in
      let* r = get http ?getenv ~query (account_path account "identity") in
      return
        (match r with
        | Error e -> Error e
        | Ok jwt -> (
            let jwt = String.trim jwt in
            match Jwt.expiry jwt with
            | Some exp -> Ok { token = jwt; expiry = Some exp }
            | None ->
                Error
                  (Unreachable
                     {
                       url = url ?getenv (account_path account "identity");
                       message = "not a JWT with an exp claim";
                     })))

    let trimmed r = return (Result.map String.trim r)

    let project_id http ?getenv () =
      let* r = get http ?getenv "project/project-id" in
      trimmed r

    let email http ?getenv ?account () =
      let* r = get http ?getenv (account_path account "email") in
      trimmed r

    let universe_domain http ?getenv () =
      let* r = get http ?getenv "universe/universe-domain" in
      return
        (match r with
        | Ok s when String.trim s <> "" -> Ok (String.trim s)
        | Ok _ | Error (Refused { status = 404; _ }) ->
            Ok default_universe_domain
        | Error e -> Error e)
  end

  (* The source token refused (401): renewed, and the call made once
     more, as for API requests. *)
  let iam_call http ~source url body decode =
    let once () =
      let* t = token source in
      match t with
      | Error e -> return (Error e)
      | Ok t ->
          let* r = post_json http ~headers:(headers source t) url body in
          return (Ok (t, r))
    in
    let* r = once () in
    match r with
    | Error e -> return (Error e)
    | Ok (t, Ok { status = 401; _ }) when source.refreshable -> (
        source.drop t;
        let* r = once () in
        match r with
        | Error e -> return (Error e)
        | Ok (_, r) -> return (answer ~url decode r))
    | Ok (_, r) -> return (answer ~url decode r)

  let delegated http ~source ~delegates ~scopes ~universe_domain ~subject email
      =
    if normal_universe universe_domain <> default_universe_domain then
      return
        (Error
           (Unsupported
              (Printf.sprintf
                 "domain-wide delegation in universe %s (only %s is supported)"
                 universe_domain default_universe_domain)))
    else
      let url = iam_credentials_url ~universe:universe_domain email "signJwt" in
      let iat = Float.round (http.now ()) in
      let body =
        jobj
          ((if delegates = [] then []
            else [ ("delegates", Jsont.Json.list (List.map jstr delegates)) ])
          @ [
              ( "payload",
                jstr
                  (json_to_string
                     (grant_claims ~iss:email ~scopes ~subject iat)) );
            ])
      in
      let* signed =
        iam_call http ~source url body (fun j ->
            match str_nonempty j "signedJwt" with
            | Some jwt -> Ok jwt
            | None -> Error "no signedJwt in the response")
      in
      match signed with
      | Error e -> return (Error e)
      | Ok assertion ->
          let url = oauth_token_url in
          let* r =
            post_form http url
              [ ("grant_type", jwt_bearer_grant); ("assertion", assertion) ]
          in
          return (answer ~url (oauth_token http) r)

  let impersonated http ~source ?(delegates = []) ?(lifetime = 3600) ?scopes
      ?(universe_domain = default_universe_domain) ?subject email =
    let scopes = delegation_scopes "impersonated" ?subject scopes in
    fun () ->
      match subject with
      | Some subject ->
          delegated http ~source ~delegates ~scopes ~universe_domain ~subject
            email
      | None ->
          let url =
            iam_credentials_url ~universe:universe_domain email
              "generateAccessToken"
          in
          let body =
            jobj
              ((if delegates = [] then []
                else
                  [ ("delegates", Jsont.Json.list (List.map jstr delegates)) ])
              @ [
                  ("scope", Jsont.Json.list (List.map jstr scopes));
                  ("lifetime", jstr (Printf.sprintf "%ds" lifetime));
                ])
          in
          iam_call http ~source url body (fun j ->
              match (str_nonempty j "accessToken", str j "expireTime") with
              | Some token, Some e -> (
                  match parse_rfc3339 e with
                  | Some expiry -> Ok { token; expiry = Some expiry }
                  | None -> Error ("bad expireTime " ^ e))
              | _ -> Error "no accessToken and expireTime in the response")

  let impersonated_id_token http ~source ?(delegates = [])
      ?(include_email = false) ?(universe_domain = default_universe_domain)
      ~audience email () =
    let url =
      iam_credentials_url ~universe:universe_domain email "generateIdToken"
    in
    let body =
      jobj
        ([ ("audience", jstr audience) ]
        @ (if delegates = [] then []
           else [ ("delegates", Jsont.Json.list (List.map jstr delegates)) ])
        @ [ ("includeEmail", Jsont.Json.bool include_email) ])
    in
    iam_call http ~source url body (fun j ->
        match str_nonempty j "token" with
        | Some token -> Ok { token; expiry = Jwt.expiry token }
        | None -> Error "no token in the response")

  let basic (id, secret) =
    ("Authorization", "Basic " ^ Jwt.base64 (id ^ ":" ^ secret))

  (* The universe always; the URLs unless trusted. *)
  let checked ~trust_urls ~universe_domain file =
    Result.bind (check_universe ~universe_domain file) (fun () ->
        if trust_urls then Ok () else check_urls ~universe_domain file)

  let trusted trust_urls universe_domain file f =
    match checked ~trust_urls ~universe_domain file with
    | Error e -> return (Error e)
    | Ok () -> f ()

  let external_authorized_user http ?(trust_urls = false)
      ?(universe_domain = default_universe_domain)
      (f : File.external_authorized_user) =
    let refresh_token = ref f.refresh_token in
    fun () ->
      trusted trust_urls universe_domain (External_authorized_user f)
      @@ fun () ->
      let url = f.token_url in
      let* r =
        post_form http
          ~headers:[ basic (f.client_id, f.client_secret) ]
          url
          [ ("grant_type", "refresh_token"); ("refresh_token", !refresh_token) ]
      in
      return
        (answer ~url
           (fun j ->
             Option.iter
               (fun t -> refresh_token := t)
               (str_nonempty j "refresh_token");
             oauth_token http ~require_expiry:true j)
           r)

  let sts_exchange http ?url ?client ?options ~audience ~subject_token_type
      ~scopes subject_token =
    let url = Option.value url ~default:"https://sts.googleapis.com/v1/token" in
    let fields =
      [
        ("grant_type", token_exchange_grant);
        ("audience", audience);
        ("scope", String.concat " " scopes);
        ("requested_token_type", access_token_type);
        ("subject_token", subject_token);
        ("subject_token_type", subject_token_type);
      ]
      (* Percent-encoded before the form encoding, as by the Python and Go
         libraries. *)
      @
      match options with
      | Some o -> [ ("options", url_encode o) ]
      | None -> []
    in
    let fields = List.filter (fun (_, v) -> v <> "") fields in
    let headers = match client with Some c -> [ basic c ] | None -> [] in
    let* r = post_form http ~headers url fields in
    return (answer ~url (oauth_token http ~require_expiry:true) r)

  let subject_token http ~read_file (f : File.external_account) =
    let extract ~where format body =
      match format with
      | File.Text ->
          if String.trim body = "" then
            Error (Invalid_credentials (where ^ ": empty subject token"))
          else Ok (String.trim body)
      | Json field -> (
          match parse_json body with
          | Ok j -> (
              match str_nonempty j field with
              | Some t -> Ok t
              | None ->
                  Error
                    (Invalid_credentials
                       (Printf.sprintf "%s: no %S member" where field)))
          | Error e -> Error (Invalid_credentials (where ^ ": not JSON: " ^ e)))
    in
    match f.credential_source with
    | File_source { path; format } -> (
        match read_file path with
        | Ok s -> return (extract ~where:path format s)
        | Error m ->
            return (Error (Invalid_credentials ("subject token: " ^ m))))
    | Url_source { url; headers; format } -> (
        let* r = http.send { meth = "GET"; url; headers; body = None } in
        match r with
        | Error message -> return (Error (Unreachable { url; message }))
        | Ok r when r.status < 200 || r.status >= 300 ->
            return (Error (refused ~url r))
        | Ok r ->
            return
              (extract ~where:(Gcloud_runtime.redact_url url) format r.body))
    | Executable_source _ ->
        return
          (Error (Unsupported "external_account: executable credential sources"))
    | Aws_source _ ->
        return
          (Error
             (Unsupported "external_account: AWS credential sources (SigV4)"))

  let is_workforce_pool audience =
    let p = "//iam.googleapis.com/locations/" in
    String.starts_with ~prefix:p audience
    &&
    match String.split_on_char '/' audience with
    | _ :: _ :: _ :: _ :: _ :: "workforcePools" :: _ -> true
    | _ -> false

  let external_account http ?(trust_urls = false)
      ?(universe_domain = default_universe_domain)
      ?(read_file = read_file_default) ?(scopes = [ cloud_platform_scope ])
      (f : File.external_account) () =
    trusted trust_urls universe_domain (External_account f) @@ fun () ->
    let universe =
      Option.value f.universe_domain ~default:default_universe_domain
    in
    let url =
      Option.value f.token_url
        ~default:(Printf.sprintf "https://sts.%s/v1/token" universe)
    in
    let client =
      Option.map
        (fun id -> (id, Option.value ~default:"" f.client_secret))
        f.client_id
    in
    let options =
      match (f.workforce_pool_user_project, client) with
      | Some p, None when is_workforce_pool f.audience ->
          Some (json_to_string (jobj [ ("userProject", jstr p) ]))
      | _ -> None
    in
    let* subject = subject_token http ~read_file f in
    match subject with
    | Error e -> return (Error e)
    | Ok subject -> (
        let sts_scopes =
          match f.service_account_impersonation_url with
          | Some _ -> [ iam_scope ]
          | None -> scopes
        in
        let* t =
          sts_exchange http ~url ?client ?options ~audience:f.audience
            ~subject_token_type:f.subject_token_type ~scopes:sts_scopes subject
        in
        match (t, f.service_account_impersonation_url) with
        | Error e, _ -> return (Error e)
        | Ok t, None -> return (Ok t)
        | Ok t, Some iurl -> (
            match File.impersonation_target iurl with
            | None ->
                return
                  (Error
                     (Invalid_credentials
                        ("no service account in "
                        ^ Gcloud_runtime.redact_url iurl)))
            | Some _ ->
                let source = static t.token in
                let lifetime =
                  Option.value f.token_lifetime_seconds ~default:3600
                in
                let body =
                  jobj
                    [
                      ("scope", Jsont.Json.list (List.map jstr scopes));
                      ("lifetime", jstr (Printf.sprintf "%ds" lifetime));
                    ]
                in
                iam_call http ~source iurl body (fun j ->
                    match
                      (str_nonempty j "accessToken", str j "expireTime")
                    with
                    | Some token, Some e -> (
                        match parse_rfc3339 e with
                        | Some expiry -> Ok { token; expiry = Some expiry }
                        | None -> Error ("bad expireTime " ^ e))
                    | _ -> Error "no accessToken and expireTime in the response")
            ))

  (* The default chain *)

  let env_project getenv =
    match nonempty getenv "GOOGLE_CLOUD_PROJECT" with
    | Some p -> Some p
    | None -> nonempty getenv "GCLOUD_PROJECT"

  let no_delegation (file : File.t) =
    Error
      (Unsupported
         (Printf.sprintf
            "~subject (domain-wide delegation) with %s credentials: it needs a \
             service account (a key, or impersonation: \
             impersonated_service_account, or impersonated ~subject)"
            (File.kind file)))

  (* [scopes]: the caller's, if given. [file_scopes_first]: an
     impersonated_service_account file's scopes before the caller's, as
     google-auth's default() (with_scopes_if_required: only credentials
     without scopes take the caller's); otherwise the caller's first, as
     its load_credentials_from_file (scopes or info["scopes"], an empty
     list counting as none). With [subject], the caller's (review 3, 6). *)
  let rec provider_of_file http ~trust_urls ~universe_domain ~getenv ~read_file
      ~signer_of_pem ?scopes ?(file_scopes_first = false) ?subject
      (file : File.t) =
    let given = match scopes with Some (_ :: _ as s) -> Some s | _ -> None in
    let scopes_or_default =
      Option.value scopes ~default:[ cloud_platform_scope ]
    in
    match file with
    | (Authorized_user _ | External_account _ | External_authorized_user _)
      when subject <> None ->
        no_delegation file
    | Authorized_user u -> Ok (authorized_user http u, u.universe_domain)
    | Service_account k -> (
        match signer_of_pem with
        | None ->
            Error
              (Unsupported
                 "service_account keys need RS256 signing: link \
                  gcloud-auth-service-account and pass \
                  ~signer_of_pem:Gcloud_auth_service_account.signer")
        | Some of_pem -> (
            match of_pem k.private_key with
            | Error m ->
                Error
                  (Invalid_credentials ("service_account private_key: " ^ m))
            | Ok signer ->
                let universe =
                  Option.value k.universe_domain
                    ~default:default_universe_domain
                in
                if universe <> default_universe_domain && subject <> None then
                  Error
                    (Unsupported
                       ("domain-wide delegation in universe " ^ universe
                      ^ " (only googleapis.com is supported)"))
                else if universe <> default_universe_domain then
                  Ok
                    ( self_signed_jwt ~now:http.now ~signer
                        (`Scopes scopes_or_default) k,
                      k.universe_domain )
                else
                  Ok
                    ( service_account http ~signer ~scopes:scopes_or_default
                        ?subject k,
                      k.universe_domain )))
    | Impersonated i -> (
        match
          provider_of_file http ~trust_urls ~universe_domain ~getenv ~read_file
            ~signer_of_pem ~scopes:[ iam_scope ] i.source_credentials
        with
        | Error e -> Error e
        | Ok (p, u) -> (
            match
              File.impersonation_target i.service_account_impersonation_url
            with
            | None ->
                Error
                  (Invalid_credentials
                     ("no service account in "
                     ^ Gcloud_runtime.redact_url
                         i.service_account_impersonation_url))
            | Some email ->
                let source =
                  credentials ~now:http.now ~describe:"impersonation source" p
                in
                let file =
                  match i.scopes with Some (_ :: _ as s) -> Some s | _ -> None
                in
                let scopes =
                  match (subject, given, file) with
                  | Some _, Some s, _ -> s
                  | None, Some s, _ when not file_scopes_first -> s
                  | None, _, Some f -> f
                  | None, Some s, None -> s
                  | _ -> scopes_or_default
                in
                Ok
                  ( impersonated http ~source ~delegates:i.delegates ~scopes
                      ?universe_domain:u ?subject email,
                    u )))
    | External_account e ->
        Ok
          ( external_account http ~trust_urls ~universe_domain ~read_file
              ~scopes:scopes_or_default e,
            e.universe_domain )
    | External_authorized_user e ->
        Ok
          ( external_authorized_user http ~trust_urls ~universe_domain e,
            e.universe_domain )

  let file_quota_project : File.t -> string option = function
    | Authorized_user u -> u.quota_project_id
    | Service_account _ -> None
    | Impersonated i -> i.quota_project_id
    | External_account e -> e.quota_project_id
    | External_authorized_user e -> e.quota_project_id

  let expected_universe ?universe_domain getenv =
    match universe_domain with
    | Some u -> u
    | None -> (
        match nonempty getenv "GOOGLE_CLOUD_UNIVERSE_DOMAIN" with
        | Some u -> u
        | None -> default_universe_domain)

  let of_file_with ~file_scopes_first http ?(trust_urls = false)
      ?universe_domain ?(getenv = Sys.getenv_opt)
      ?(read_file = read_file_default) ?signer_of_pem ?scopes ?quota_project
      ?describe ?subject (file : File.t) =
    let universe_domain = expected_universe ?universe_domain getenv in
    match
      match delegation_error ?subject scopes with
      | Some m -> Error (Invalid_credentials m)
      | None ->
          Result.bind (checked ~trust_urls ~universe_domain file) (fun () ->
              provider_of_file http ~trust_urls ~universe_domain ~getenv
                ~read_file ~signer_of_pem ?scopes ~file_scopes_first ?subject
                file)
    with
    | Error e -> Error e
    | Ok (provider, universe_domain) ->
        let quota_project =
          match quota_project with
          | Some q -> Some q
          | None -> (
              match nonempty getenv "GOOGLE_CLOUD_QUOTA_PROJECT" with
              | Some q -> Some q
              | None -> file_quota_project file)
        in
        let project =
          match env_project getenv with
          | Some p -> Some p
          | None -> (
              match file with Service_account k -> k.project_id | _ -> None)
        in
        let describe = Option.value describe ~default:(File.kind file) in
        Ok
          (credentials ?quota_project ?universe_domain
             ~project_id:(fun () -> return project)
             ~now:http.now ~describe provider)

  let of_file = of_file_with ~file_scopes_first:false

  let default http ?trust_urls ?universe_domain ?(getenv = Sys.getenv_opt)
      ?(read_file = read_file_default) ?(file_exists = Sys.file_exists) ?windows
      ?signer_of_pem ?scopes ?quota_project ?subject () =
    let from_file ~what path =
      match read_file path with
      | Error m -> return (Error (Invalid_credentials (what ^ ": " ^ m)))
      | Ok s -> (
          match File.of_string s with
          | Error m -> return (Error (Invalid_credentials (path ^ ": " ^ m)))
          | Ok file ->
              let describe = Printf.sprintf "%s (%s)" (File.kind file) path in
              return
                (of_file_with ~file_scopes_first:true http ?trust_urls
                   ?universe_domain ~getenv ~read_file ?subject ?signer_of_pem
                   ?scopes ?quota_project ~describe file))
    in
    let source =
      match adc_source ~getenv ~file_exists ?windows () with
      (* gcloud's file named explicitly: still gcloud's project, as in the
         Python library. *)
      | Env_file path when Some path = well_known_file ~getenv ?windows () ->
          Well_known_file path
      | s -> s
    in
    match delegation_error ?subject scopes with
    | Some m -> return (Error (Invalid_credentials m))
    | None -> (
        match source with
        | Env_file path ->
            from_file ~what:("GOOGLE_APPLICATION_CREDENTIALS=" ^ path) path
        | Well_known_file path -> (
            let* c = from_file ~what:path path in
            match c with
            | Error _ as e -> return e
            | Ok c ->
                let* p = project_id c in
                if p <> None then return (Ok c)
                else
                  let project = gcloud_project ~getenv ~read_file ?windows () in
                  return (Ok { c with project_id = (fun () -> return project) })
            )
        | Metadata_server when subject <> None ->
            (* Python's compute_engine credentials have no subject either. *)
            return
              (Error
                 (Unsupported
                    "~subject (domain-wide delegation) with the metadata \
                     server's credentials: impersonate the attached service \
                     account (impersonated ~subject, which signs with signJwt)"))
        | Metadata_server ->
            let* on_gce = Metadata.detect http ~getenv ~read_file () in
            if not on_gce then
              return
                (Error
                   (No_credentials
                      "GOOGLE_APPLICATION_CREDENTIALS is not set, gcloud's \
                       application_default_credentials.json does not exist, \
                       and no metadata server answers"))
            else
              let quota_project =
                match quota_project with
                | Some q -> Some q
                | None -> nonempty getenv "GOOGLE_CLOUD_QUOTA_PROJECT"
              in
              let project_id () =
                match env_project getenv with
                | Some p -> return (Some p)
                | None ->
                    let* r = Metadata.project_id http ~getenv () in
                    return (Result.to_option r)
              in
              (* Scopes only if asked for: the instance's otherwise. *)
              return
                (Ok
                   (credentials ?quota_project ~project_id ~now:http.now
                      ~describe:
                        ("metadata server (" ^ Metadata.host ~getenv () ^ ")")
                      (Metadata.token http ~getenv ?scopes ()))))
end

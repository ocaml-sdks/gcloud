(* Gcloud_auth's pure parts: credential files, where ADC looks, dates;
   JWTs (Openapi_oauth2.Jwt) signed with RS256 by
   Gcloud_auth_service_account against a signature made by openssl with
   the same throwaway key (test_key.pem). *)

module A = Gcloud_auth
module Jwt = Openapi_oauth2.Jwt

let show_file s =
  match A.File.of_string s with
  | Error m -> Printf.printf "error: %s\n" m
  | Ok f -> (
      Printf.printf "%s" (A.File.kind f);
      match f with
      | Authorized_user u ->
          Printf.printf " client_id=%s quota=%s universe=%s\n" u.client_id
            (Option.value ~default:"-" u.quota_project_id)
            (Option.value ~default:"-" u.universe_domain)
      | Service_account k ->
          Printf.printf " %s kid=%s token_uri=%s project=%s\n" k.client_email
            (Option.value ~default:"-" k.private_key_id)
            k.token_uri
            (Option.value ~default:"-" k.project_id)
      | Impersonated i ->
          Printf.printf " target=%s source=%s delegates=[%s] scopes=%s\n"
            (Option.value ~default:"?"
               (A.File.impersonation_target i.service_account_impersonation_url))
            (A.File.kind i.source_credentials)
            (String.concat "," i.delegates)
            (match i.scopes with
            | None -> "-"
            | Some l -> "[" ^ String.concat "," l ^ "]")
      | External_account e ->
          Printf.printf " audience=%s source=%s impersonation=%s lifetime=%s\n"
            e.audience
            (match e.credential_source with
            | File_source { path; format = Text } -> "file " ^ path
            | File_source { path; format = Json f } ->
                "file " ^ path ^ " json." ^ f
            | Url_source { url; headers; _ } ->
                Printf.sprintf "url %s (%d headers)" url (List.length headers)
            | Executable_source { command; _ } -> "executable " ^ command
            | Aws_source { environment_id; _ } -> "aws " ^ environment_id)
            (Option.value ~default:"-" e.service_account_impersonation_url)
            (Option.fold ~none:"-" ~some:string_of_int e.token_lifetime_seconds)
      | External_authorized_user e ->
          Printf.printf " audience=%s token_url=%s client_id=%s quota=%s\n"
            (Option.value ~default:"-" e.audience)
            e.token_url e.client_id
            (Option.value ~default:"-" e.quota_project_id))

let user =
  {|{"type":"authorized_user","client_id":"cid.apps.googleusercontent.com","client_secret":"sec","refresh_token":"1//rt","quota_project_id":"quota-p"}|}

let () =
  print_endline "== files";
  show_file user;
  show_file
    {|{"type":"authorized_user","client_id":"c","client_secret":"s","refresh_token":"r","universe_domain":"example.com","token_uri":"https://ignored.example/token"}|};
  show_file
    {|{"type":"service_account","project_id":"p","private_key_id":"k1","private_key":"PEM","client_email":"sa@p.iam.gserviceaccount.com","client_id":"1","token_uri":"https://oauth2.googleapis.com/token"}|};
  show_file
    ({|{"type":"impersonated_service_account","service_account_impersonation_url":"https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/target@p.iam.gserviceaccount.com:generateAccessToken","delegates":["projects/-/serviceAccounts/d@p.iam.gserviceaccount.com"],"source_credentials":|}
   ^ user ^ "}");
  show_file
    {|{"type":"external_account","audience":"//iam.googleapis.com/projects/1/locations/global/workloadIdentityPools/pool/providers/prov","subject_token_type":"urn:ietf:params:oauth:token-type:jwt","token_url":"https://sts.googleapis.com/v1/token","credential_source":{"file":"/var/run/token","format":{"type":"json","subject_token_field_name":"id_token"}},"service_account_impersonation_url":"https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com:generateAccessToken","service_account_impersonation":{"token_lifetime_seconds":600}}|};
  show_file
    {|{"type":"external_account","audience":"a","subject_token_type":"t","credential_source":{"url":"http://169.254.169.254/token","headers":{"Metadata":"True"}}}|};
  show_file
    {|{"type":"external_account","audience":"a","subject_token_type":"t","credential_source":{"executable":{"command":"/bin/tok","timeout_millis":5000}}}|};
  show_file
    {|{"type":"external_account","audience":"a","subject_token_type":"urn:ietf:params:aws:token-type:aws4_request","credential_source":{"environment_id":"aws1","region_url":"http://169.254.169.254/latest/meta-data/placement/availability-zone"}}|};
  show_file
    {|{"type":"external_account_authorized_user","audience":"//iam.googleapis.com/locations/global/workforcePools/pool/providers/prov","refresh_token":"rt","token_url":"https://sts.googleapis.com/v1/oauth/token","token_info_url":"https://sts.googleapis.com/v1/introspect","client_id":"cid","client_secret":"sec","quota_project_id":"q"}|};
  print_endline "-- malformed";
  show_file "";
  show_file "[1]";
  show_file "{\"client_id\":\"x\"";
  show_file {|{"client_id":"x"}|};
  show_file {|{"type":"authorized_user","client_id":"c","client_secret":"s"}|};
  show_file
    {|{"type":"authorized_user","client_id":"c","client_secret":"s","refresh_token":""}|};
  show_file {|{"type":"gdch_service_account"}|};
  show_file
    {|{"type":"external_account_authorized_user","refresh_token":"rt","client_id":"c","client_secret":"s"}|};
  show_file
    {|{"type":"impersonated_service_account","service_account_impersonation_url":"https://x/y","source_credentials":{"type":"authorized_user","client_id":"c","client_secret":"s","refresh_token":"r"}}|};
  show_file
    {|{"type":"external_account","audience":"a","subject_token_type":"t","credential_source":{"file":"f","url":"u"}}|};
  show_file
    {|{"type":"external_account","audience":"a","subject_token_type":"t","credential_source":{"file":"f","format":{"type":"json"}}}|}

let env l k = List.assoc_opt k l

let () =
  print_endline "== where ADC looks";
  let show ?(exists = []) ~windows l =
    let s =
      A.adc_source ~getenv:(env l) ~windows
        ~file_exists:(fun f -> List.mem f exists)
        ()
    in
    print_endline
      (match s with
      | Env_file f -> "GOOGLE_APPLICATION_CREDENTIALS " ^ f
      | Well_known_file f -> "well-known file " ^ f
      | Metadata_server -> "metadata server")
  in
  show ~windows:false
    [ ("GOOGLE_APPLICATION_CREDENTIALS", "/k.json"); ("HOME", "/h") ];
  show ~windows:false [ ("HOME", "/h") ];
  show ~windows:false
    ~exists:[ "/h/.config/gcloud/application_default_credentials.json" ]
    [ ("HOME", "/h") ];
  show ~windows:false
    ~exists:[ "/c/application_default_credentials.json" ]
    [ ("HOME", "/h"); ("CLOUDSDK_CONFIG", "/c") ];
  show ~windows:false [];
  Printf.printf "windows: %s\n"
    (Option.value ~default:"-"
       (A.well_known_file ~windows:true
          ~getenv:(env [ ("APPDATA", "C:\\Users\\u\\AppData\\Roaming") ])
          ()));
  let files =
    [
      ("/c/active_config", "work\n");
      ( "/c/configurations/config_work",
        "[core]\n\
         account = me@example.com\n\
         project = from-config\n\n\
         [compute]\n\
         zone = z\n" );
      ("/c/configurations/config_default", "[compute]\nproject = not-core\n");
      (* Not a section header: still [core]. *)
      ("/c/configurations/config_odd", "[core]\n[not a header\nproject = odd\n");
    ]
  in
  let read_file f =
    match List.assoc_opt f files with
    | Some s -> Ok s
    | None -> Error (f ^ ": no such file")
  in
  let project l =
    print_endline
      (Option.value ~default:"-"
         (A.gcloud_project ~windows:false ~getenv:(env l) ~read_file ()))
  in
  project [ ("CLOUDSDK_CONFIG", "/c") ];
  project
    [ ("CLOUDSDK_CONFIG", "/c"); ("CLOUDSDK_ACTIVE_CONFIG_NAME", "default") ];
  project [ ("CLOUDSDK_CONFIG", "/c"); ("CLOUDSDK_CORE_PROJECT", "from-env") ];
  project [ ("CLOUDSDK_CONFIG", "/nothing") ];
  project [ ("CLOUDSDK_CONFIG", "/c"); ("CLOUDSDK_ACTIVE_CONFIG_NAME", "odd") ]

let () =
  print_endline "== dates";
  List.iter
    (fun s ->
      Printf.printf "%s -> %s\n" s
        (match A.parse_rfc3339 s with
        | Some f -> Printf.sprintf "%.3f" f
        | None -> "none"))
    [
      "1970-01-01T00:00:00Z";
      "2026-12-01T16:00:00Z";
      "2026-12-01T16:00:00.25Z";
      "2026-12-01T17:00:00+01:00";
      "2024-02-29T23:59:59.999999999Z";
      "2026-13-01T00:00:00Z";
      "2026-12-01 16:00:00";
      "tomorrow";
    ]

let () =
  print_endline "== base64url";
  let decoded = function Ok d -> Printf.sprintf "%S" d | Error _ -> "none" in
  List.iter
    (fun s ->
      let e = Jwt.base64url s in
      Printf.printf "%S -> %s -> %s\n" s e (decoded (Jwt.base64url_decode e)))
    [ ""; "f"; "fo"; "foo"; "foob"; "\xff\xfe\xfd" ];
  Printf.printf "padded: %s\n"
    (match Jwt.base64url_decode "Zm9vYg==" with Ok d -> d | Error _ -> "none");
  Printf.printf "invalid: %s\n"
    (match Jwt.base64url_decode "Zm9v*" with Ok d -> d | Error _ -> "none")

(* Made with:
   printf %s "$INPUT" | openssl dgst -sha256 -sign test_key.pem | base64url *)
let openssl_signature =
  "GvVtB4T-2Y_ikUhsG9Nf6sN3HxHWFegTmu-fzmBLsROCjMiUcGaPkh_FXfY733kSOgdUqR4YgBCF92Z7fauzGgGGko-hRPy7qDLF-yh0BoHLEUEJqY608f6Rb0Gt5pOW0qLcMLDK5hbii7cnYwKuR0YwD_IdAvGtw0gCASGk-zIXWyamksDETzAHuCWXP9o67g_HSxUPLEQ8u0N6h3RgH7CbjvBdyUNMlw830YloKl_-rASL0D7ZsVhqeF2wzgnZiuAUyDtfBwMaZ8qSbea3sWyWWgxxnSNU6C5Qwd6GuyDi7WNSalhSE5wlHqrWlehQSvIVzJ2Igr7urC-QIn6Xnw"

let () =
  print_endline "== JWT (RS256)";
  let pem = In_channel.with_open_bin "test_key.pem" In_channel.input_all in
  let signer =
    match Gcloud_auth_service_account.signer pem with
    | Ok s -> s
    | Error m -> failwith m
  in
  let claims =
    Jsont.Json.object'
      [
        Jsont.Json.mem (Jsont.Json.name "iss")
          (Jsont.Json.string "test@example.iam.gserviceaccount.com");
      ]
  in
  (match Jwt.encode ~kid:"test-key-id" signer claims with
  | Error m -> print_endline m
  | Ok jwt ->
      let input, signature =
        match String.split_on_char '.' jwt with
        | [ h; c; s ] -> (h ^ "." ^ c, s)
        | _ -> ("", "")
      in
      print_endline input;
      Printf.printf "same signature as openssl: %b\n"
        (signature = openssl_signature));
  Printf.printf "exp claim: %s\n"
    (match
       Jwt.expiry
         (Jwt.base64url "{}" ^ "."
         ^ Jwt.base64url {|{"exp":1800003600}|}
         ^ ".sig")
     with
    | Ok e -> Printf.sprintf "%.0f" (Ptime.to_float_s e)
    | Error _ -> "none");
  match Gcloud_auth_service_account.signer "not a key" with
  | Ok _ -> print_endline "accepted?!"
  | Error _ -> print_endline "not a key: refused"
